pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import qs.config

Singleton {
    id: root

    readonly property UPowerDevice device: UPower.displayDevice
    readonly property bool available: device?.isLaptopBattery ?? false
    readonly property real percent: device?.energyCapacity > 0 ? Math.min(1, device.energy / device.energyCapacity) : 0
    readonly property bool charging: kernelStatus ? kernelStatus === "Charging" : device?.state === UPowerDeviceState.Charging
    // Plugged in and not charging: held at a charge limit (ROG Control Center's, set below the
    // charge it has), or waiting to charge. UPower calls a battery above its limit "fully
    // charged" at any level, so only one that's (almost) full counts as full.
    readonly property bool held: kernelStatus ? kernelStatus === "Not charging" : device?.state === UPowerDeviceState.PendingCharge
        || (device?.state === UPowerDeviceState.FullyCharged && percent < 0.98)
    readonly property bool full: device?.state === UPowerDeviceState.FullyCharged && !held
    readonly property real watts: Math.abs(device?.changeRate ?? 0)

    // Health: the battery's full charge against its design capacity. Read from the battery
    // itself; UPower's combined display device doesn't report it. -1 when unknown.
    readonly property UPowerDevice battery: {
        const all = UPower.devices.values;
        for (let i = 0; i < all.length; i++) {
            if (all[i].isLaptopBattery)
                return all[i];
        }
        return null;
    }
    readonly property real health: battery?.healthSupported ? battery.healthPercentage : -1

    // Charge limit, on an ASUS laptop whose battery has one (the kernel's
    // charge_control_end_threshold): asusd sets it, as ROG Control Center and `asusctl battery
    // limit` do, keeps it and sets it again at boot. 20 to 100 %; 0 where there's none. Read when
    // the battery dropdown opens (readChargeLimit), nothing is polled. Tested only on a ROG Strix
    // G16.
    readonly property int chargeLimitMin: 20
    property int chargeLimit: 0
    readonly property bool hasChargeLimit: asusd && chargeLimit > 0

    function readChargeLimit(): void {
        if (asusd && battery)
            limitFile.reload();
    }

    function setChargeLimit(percent: int): void {
        const p = Math.max(chargeLimitMin, Math.min(100, Math.round(percent)));
        if (!hasChargeLimit || p === chargeLimit)
            return;
        chargeLimit = p;
        Quickshell.execDetached(["busctl", "--system", "set-property", "xyz.ljones.Asusd", "/xyz/ljones", "xyz.ljones.Platform", "ChargeControlEndThreshold", "y", String(p)]);
        statusPoll.left = 120;
        statusPoll.restart();
    }

    // A new limit starts or stops charging without telling UPower, which notices only at its next
    // poll, up to minutes later. Until it agrees, the battery's own status (sysfs) is read once a
    // second and stands in for UPower's: charging, or held. At least 10 s (the battery can take a
    // few seconds to switch, and its old status still agrees), at most 2 minutes.
    property string kernelStatus: ""
    readonly property bool upowerAgrees: (kernelStatus === "Charging") === (device?.state === UPowerDeviceState.Charging)
        && (kernelStatus === "Discharging") === (device?.state === UPowerDeviceState.Discharging)

    Timer {
        id: statusPoll

        property int left: 0

        interval: 1000
        repeat: true
        onTriggered: {
            if (--left <= 0 || (left <= 110 && root.kernelStatus && root.upowerAgrees)) {
                stop();
                root.kernelStatus = "";
            } else {
                statusFile.reload();
            }
        }
    }

    FileView {
        id: statusFile

        path: root.battery ? `/sys/class/power_supply/${root.battery.nativePath}/status` : ""
        onLoaded: root.kernelStatus = text().trim()
    }

    FileView {
        id: limitFile

        path: root.asusd && root.battery ? `/sys/class/power_supply/${root.battery.nativePath}/charge_control_end_threshold` : ""
        onLoaded: {
            const n = parseInt(text());
            root.chargeLimit = n >= root.chargeLimitMin && n <= 100 ? n : 0;
        }
        onLoadFailed: root.chargeLimit = 0
    }

    // Power modes, for the battery dropdown and the OSD. Where asusctl is installed (an ASUS
    // laptop) asusd sets them, and power-profiles-daemon is masked (install.sh, as the ASUS-Linux
    // guide says: the two would fight): the mode is the kernel's platform_profile, which the OSD
    // reads anyway and passes on (`kernelProfile`, services/Osd.qml), and changes with asusctl.
    // Elsewhere power-profiles-daemon's. `kernel`: the names in /sys/firmware/acpi/platform_profile;
    // `label` is asusctl's name too.
    property bool asusd: false
    property string kernelProfile: ""

    // once at startup
    Process {
        running: true
        command: ["sh", "-c", "command -v asusctl"]
        onExited: code => root.asusd = code === 0
    }

    readonly property var powerModes: [
        { label: "Quiet", profile: PowerProfile.PowerSaver, kernel: ["quiet", "low-power"], icon: Icons.moon },
        { label: "Balanced", profile: PowerProfile.Balanced, kernel: ["balanced"], icon: Icons.sliders },
        { label: "Performance", profile: PowerProfile.Performance, kernel: ["performance"], icon: Icons.bolt }
    ]

    // The mode with this kernel name, or the current one
    function modeFor(kernelName: string): var {
        for (let i = 0; i < powerModes.length; i++) {
            if (powerModes[i].kernel.includes(kernelName))
                return powerModes[i];
        }
        return powerMode;
    }

    // the current one (index loop: var arrays don't take .find here)
    readonly property var powerMode: {
        for (let i = 0; i < powerModes.length; i++) {
            if (asusd ? powerModes[i].kernel.includes(kernelProfile) : powerModes[i].profile === PowerProfiles.profile)
                return powerModes[i];
        }
        return powerModes[1];
    }

    // whether Performance is offered (asusd has it on every ROG laptop)
    readonly property bool hasPerformance: asusd || PowerProfiles.hasPerformanceProfile

    function setPowerMode(mode: var): void {
        if (asusd)
            Quickshell.execDetached(["asusctl", "profile", "set", mode.label]);
        else
            PowerProfiles.profile = mode.profile;
    }

    readonly property string state: {
        if (kernelStatus === "Charging" || kernelStatus === "Discharging")
            return kernelStatus;
        if (kernelStatus === "Not charging")
            return "Plugged in, not charging";
        switch (device?.state) {
        case UPowerDeviceState.Charging:
            return "Charging";
        case UPowerDeviceState.Discharging:
            return "Discharging";
        case UPowerDeviceState.FullyCharged:
            return root.held ? "Plugged in, not charging" : "Fully charged";
        case UPowerDeviceState.PendingCharge:
            return "Plugged in, not charging";
        case UPowerDeviceState.Empty:
            return "Empty";
        default:
            return "Unknown";
        }
    }

    readonly property string timeLeft: {
        const secs = charging ? device?.timeToFull : device?.timeToEmpty;
        if (!secs || secs <= 0)
            return "";
        const h = Math.floor(secs / 3600), m = Math.round((secs % 3600) / 60);
        const t = h > 0 ? `${h}h ${m}m` : `${m}m`;
        return charging ? `${t} until full` : `${t} left`;
    }

    // full, or its level, with a bolt while charging (held at a limit: just its level)
    readonly property string icon: full ? Icons.batteryFull : Icons.batteryLevels[Math.round(percent * 10)] + (charging ? Icons.batteryCharging : "")


    readonly property string summary: [`${Math.round(percent * 100)}%`, state, timeLeft].filter(s => s).join(" · ")
}
