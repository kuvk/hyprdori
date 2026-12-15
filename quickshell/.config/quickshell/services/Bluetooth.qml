pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth as BT
import qs.config

Singleton {
    id: root

    readonly property BT.BluetoothAdapter adapter: BT.Bluetooth.defaultAdapter
    readonly property bool available: adapter !== null
    readonly property bool enabled: adapter?.enabled ?? false
    readonly property bool discovering: adapter?.discovering ?? false

    // Paired/connected first, then by name; unnamed devices are noise
    readonly property var devices: (adapter?.devices.values ?? []).filter(d => d.name && d.name !== d.address).sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || a.name.localeCompare(b.name))
    readonly property var connected: devices.filter(d => d.connected)
    // The dropdown's sections. A paired device in range doesn't answer a search (it only answers
    // when connected to), so nothing tells one in range from one that's off or away until a
    // connection is tried: one that failed is in `unreachable` until it's tried again.
    readonly property var paired: devices.filter(d => d.paired && !d.connected)
    readonly property var others: devices.filter(d => !d.paired && !d.connected)
    property var unreachable: []
    property BT.BluetoothDevice trying: null
    property bool tryingStarted: false

    function toggle(): void {
        if (adapter)
            adapter.enabled = !adapter.enabled;
    }

    // Called when the dropdown opens: what failed before may be back in range
    function forgetUnreachable(): void {
        unreachable = [];
    }

    // A search for new devices, 30 s long: searching shares the radio with what's connected,
    // and headphones can stutter meanwhile. Started again from the dropdown's Search button.
    function search(): void {
        if (!adapter || !adapter.enabled)
            return;
        adapter.discovering = true;
        searchTime.restart();
    }

    function stopSearch(): void {
        searchTime.stop();
        if (adapter && adapter.discovering)
            adapter.discovering = false;
    }

    Timer {
        id: searchTime

        interval: 30000
        onTriggered: root.stopSearch()
    }

    // Pairing goes through hyprdori-bluetooth: BlueZ asks a pairing agent to confirm it, which
    // Quickshell doesn't have, and the command connects the device after pairing it
    function activate(device: BT.BluetoothDevice): void {
        if (device.connected) {
            device.disconnect();
        } else if (device.paired) {
            unreachable = unreachable.filter(a => a !== device.address);
            trying = device;
            tryingStarted = false;
            device.trusted = true;
            device.connect();
        } else {
            Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/hyprdori-bluetooth", "pair", device.address]);
        }
    }

    // The connection being tried: connected, or back to disconnected after trying (not in range,
    // or off)
    Connections {
        target: root.trying

        function onStateChanged(): void {
            const device = root.trying;
            if (device.connected) {
                root.trying = null;
            } else if (device.state === BT.BluetoothDeviceState.Connecting) {
                root.tryingStarted = true;
            } else if (device.state === BT.BluetoothDeviceState.Disconnected && root.tryingStarted) {
                root.unreachable = root.unreachable.concat([device.address]);
                root.trying = null;
            }
        }
    }

    function iconFor(device: BT.BluetoothDevice): string {
        const icon = device.icon ?? "";
        if (icon.includes("headset") || icon.includes("headphone") || icon.includes("audio"))
            return Icons.headphones;
        if (icon.includes("keyboard"))
            return Icons.keyboard;
        if (icon.includes("gaming") || icon.includes("joystick"))
            return Icons.gamepad;
        return Icons.bluetooth;
    }
}
