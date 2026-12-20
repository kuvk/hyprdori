import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.config
import qs.components
import qs.services
import qs.modules.displays
import qs.modules.dropdowns
import qs.modules.audio
import qs.modules.network

PanelWindow {
    id: barWindow

    required property ShellScreen modelData
    // The status icons on the right (not the tray, not media): each in a slot of one width, so
    // their open-dropdown underline is the same length; the font's icons are 6 to 14 px wide at
    // the bar's 12 px. Less padding than other bar items keeps them no wider than before.
    readonly property int iconSlot: Math.ceil(Theme.barIconSize * 1.2)
    readonly property int iconPadding: Theme.barIconPadding
    // Settings > Bar > Modules: enabled, and on for this monitor (all of them for one not set yet)
    function shows(id: string): bool {
        return Config.barShows(screen?.name ?? "", id);
    }

    // A module with states (Config.barModules' `reveals`) that is active now: Wi-Fi, Bluetooth or
    // audio on; the dGPU suspended or running (not disabled in Eco); Game or Stay Awake on; a
    // screenshot being taken; a screen recording running; a track playing; a keyboard layout other
    // than the first
    function isActive(id: string): bool {
        switch (id) {
        case "network":
            return !Network.hasWifi || Network.wifiEnabled;
        case "bluetooth":
            return Bluetooth.enabled;
        case "audio":
            return !Audio.muted;
        case "graphics":
            return Gpu.state === "running" || Gpu.state === "suspended";
        case "workGame":
            return System.gamemode;
        case "stayAwake":
            return System.stayAwake;
        case "screenshot":
            return System.screenshotting;
        case "recording":
            return System.recording;
        case "media":
            return Media.active?.isPlaying ?? false;
        case "layout":
            return Hypr.layout !== "" && Hypr.layout !== Hypr.mainLayout;
        }
        return false;
    }

    // Hidden: behind the tray's arrow, or beside the clock until it's hovered; out while active
    // with Reveal when active. Beside a clock that isn't shown, nothing could reveal them: they
    // show.
    function tucked(id: string): bool {
        if (Config.barSection(id) === "center" && !shows("clock"))
            return false;
        return Config.barTucked.includes(id) && !(Config.barRevealActive.includes(id) && isActive(id));
    }

    // Shown here, hidden (true) or in the bar (false)
    function placed(id: string, hidden: bool): bool {
        return shows(id) && tucked(id) === hidden;
    }

    // Open a dropdown centered under `item`
    function toggle(name: string, item: Item): void {
        const pos = item.mapToItem(null, item.width / 2, 0);
        // window coordinates, plus the floating bar's margin
        Panels.toggleDropdown(name, screen, pos.x + Theme.barMargin);
    }

    // the Displays icon, in the bar or behind the arrow (ModuleSlot); null while it isn't shown
    property Item displaysButton: null

    // the module each dropdown belongs to: one of a hidden module's keeps the center or the
    // arrow's drawer open
    readonly property var owners: ({
            traymenu: "tray",
            weather: "weather",
            media: "media",
            gpu: "graphics",
            audio: "audio",
            bluetooth: "bluetooth",
            network: "network",
            battery: "battery",
            displays: "displays"
        })

    // the open dropdown on this monitor is one of these modules'
    function dropdownOf(ids: var): bool {
        return Panels.dropdownScreen === screen && Panels.dropdown in owners && ids.includes(owners[Panels.dropdown]);
    }

    // SUPER+CTRL+M: the Displays dropdown from this bar's monitor icon, or at the bar's right end
    // without one
    function toggleDisplays(): void {
        if (displaysButton)
            toggle("displays", displaysButton);
        else
            Panels.toggleDropdown("displays", screen, width - 120);
    }

    function isOpen(name: string): bool {
        return Panels.dropdown === name && Panels.dropdownScreen === screen;
    }

    screen: modelData
    visible: Panels.barVisible
    anchors {
        top: true
        left: true
        right: true
    }
    margins {
        top: Theme.barMargin
        left: Theme.barMargin
        right: Theme.barMargin
    }
    implicitHeight: Theme.barHeight
    color: "transparent"
    WlrLayershell.namespace: "quickshell-bar"

    // Background: full width and square, or floating with rounded corners
    Rectangle {
        anchors.fill: parent
        z: -1
        color: Theme.barBg
        radius: Theme.barRadius

        // the bar is part of the dropdowns' focus grab, so a click on its
        // empty space closes them here
        MouseArea {
            anchors.fill: parent
            onClicked: {
                Panels.dropdown = "";
                Panels.appMenu = false;
                Panels.controlCenter = false;
            }
        }
    }

    Component.onCompleted: Panels.registerBar(barWindow)
    Component.onDestruction: Panels.unregisterBar(barWindow)

    // Left: launcher, workspaces, focused window (no hover dots here)
    Row {
        anchors.left: parent.left
        anchors.leftMargin: Theme.barEdge
        anchors.verticalCenter: parent.verticalCenter

        BarButton {
            id: launcherButton

            visible: barWindow.shows("launcher")
            indicator: false
            tooltip: "Applications"
            onClicked: Panels.toggleAppMenu()

            Icon {
                text: Distro.logo
                color: Hues.launcher
                font.pixelSize: Theme.iconSize
            }
        }

        Workspaces {
            anchors.verticalCenter: parent.verticalCenter
            visible: barWindow.shows("workspaces")
            screen: barWindow.screen
        }

        WindowTitle {
            anchors.verticalCenter: parent.verticalCenter
            shown: barWindow.shows("windowTitle")
            screen: barWindow.screen
        }
    }

    // Center: the clock sits exactly in the middle, the modules before it in barOrdered("center")
    // to its left and those after it to its right (ModuleSlot, those dragged there from the right
    // side too). Hidden ones slide out from the clock while it or they are hovered, and stay a
    // moment after, or while a dropdown of theirs is open.
    readonly property var centerOrder: Config.barOrdered("center").map(m => m.id)
    property int centerHovers: 0
    readonly property bool centerOpen: centerHovers > 0 || centerDelay.running || dropdownOf(centerOrder)

    function centerHover(on: bool): void {
        centerHovers = Math.max(0, centerHovers + (on ? 1 : -1));
        if (!on)
            centerDelay.restart();
    }

    Timer {
        id: centerDelay

        interval: 500
    }

    BarButton {
        id: clockButton

        anchors.centerIn: parent
        visible: barWindow.shows("clock")
        active: barWindow.isOpen("calendar")
        tooltip: Qt.formatDateTime(Time.date, "dddd\nd MMMM yyyy")
        onClicked: barWindow.toggle("calendar", clockButton)
        onContainsMouseChanged: barWindow.centerHover(containsMouse)

        BarText {
            text: Qt.formatDateTime(Time.date, Config.clockFormat)
            color: Theme.foreground
        }
    }

    Row {
        anchors.right: clockButton.left
        anchors.verticalCenter: parent.verticalCenter

        Repeater {
            model: barWindow.centerOrder.slice(0, barWindow.centerOrder.indexOf("clock"))

            ModuleSlot {
                required property string modelData

                moduleId: modelData
                bar: barWindow
                inCenter: true
                towardLeft: true
            }
        }
    }

    Row {
        anchors.left: clockButton.right
        anchors.verticalCenter: parent.verticalCenter

        Repeater {
            model: barWindow.centerOrder.slice(barWindow.centerOrder.indexOf("clock") + 1)

            ModuleSlot {
                required property string modelData

                moduleId: modelData
                bar: barWindow
                inCenter: true
            }
        }
    }

    // Right: its modules in barOrdered("right")'s order (ModuleSlot), with the arrow in its place
    // there: the Hidden modules before it slide out to its left, those after it to its right
    // (ArrowDrawer)
    readonly property var rightOrder: Config.barOrdered("right").map(m => m.id)
    readonly property var beforeArrow: rightOrder.slice(0, rightOrder.indexOf("arrow"))
    readonly property var afterArrow: rightOrder.slice(rightOrder.indexOf("arrow") + 1)

    Row {
        anchors.right: parent.right
        anchors.rightMargin: Theme.barEdge
        anchors.verticalCenter: parent.verticalCenter

        Repeater {
            model: barWindow.beforeArrow

            ModuleSlot {
                required property string modelData

                moduleId: modelData
                bar: barWindow
                towardLeft: true
            }
        }

        ArrowDrawer {
            bar: barWindow
        }

        Repeater {
            model: barWindow.afterArrow

            ModuleSlot {
                required property string modelData

                moduleId: modelData
                bar: barWindow
            }
        }
    }

    BarTooltip {
        bar: barWindow
    }

    // Dropdowns belong to the bar of their screen
    NetworkDropdown {
        bar: barWindow
    }

    BluetoothDropdown {
        bar: barWindow
    }

    AudioDropdown {
        bar: barWindow
    }

    MediaDropdown {
        bar: barWindow
    }

    CalendarDropdown {
        bar: barWindow
    }

    WeatherDropdown {
        bar: barWindow
    }

    BatteryDropdown {
        bar: barWindow
    }

    GpuDropdown {
        bar: barWindow
    }

    DisplaysDropdown {
        bar: barWindow
    }

    TrayMenu {
        bar: barWindow
    }
}
