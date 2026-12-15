import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth as BT
import qs.config
import qs.components
import qs.services

// Bluetooth: on or off, the devices under Connected, Paired and Other (new devices the search
// found), and a search for new ones when it opens, for 30 s (Bluetooth.search), the footer saying how
// it went
Dropdown {
    id: root

    name: "bluetooth"
    onShownChanged: {
        if (shown) {
            Bluetooth.forgetUnreachable();
            Bluetooth.search();
        } else {
            Bluetooth.stopSearch();
        }
    }

    Hero {
        icon: !Bluetooth.enabled ? Icons.bluetoothOff : (Bluetooth.connected.length > 0 ? Icons.bluetoothConnected : Icons.bluetooth)
        iconColor: Hues.bluetooth
        title: Bluetooth.connected.length > 0 ? Bluetooth.connected.map(d => d.name).join(", ") : "Bluetooth"
        status: {
            if (!Bluetooth.available)
                return "NO BLUETOOTH ADAPTER";
            if (!Bluetooth.enabled)
                return "BLUETOOTH IS OFF";
            if (Bluetooth.connected.length > 0)
                return "CONNECTED";
            return "NOT CONNECTED";
        }

        IconButton {
            visible: Bluetooth.enabled
            icon: Icons.refresh
            // in the accent while searching; a click searches (again) for 30 s
            color: Bluetooth.discovering ? Theme.accent : Theme.subtext
            tooltip: "Search"
            onClicked: Bluetooth.search()
        }

        Switch {
            visible: Bluetooth.available
            checked: Bluetooth.enabled
            onToggled: Bluetooth.toggle()
        }
    }

    Separator {
        visible: Bluetooth.enabled
    }

    Item {
        Layout.fillWidth: true
        implicitHeight: Math.min(list.implicitHeight, 360)
        visible: Bluetooth.enabled && Bluetooth.devices.length > 0

        Flickable {
            id: deviceList

            anchors.fill: parent
            contentHeight: list.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            ColumnLayout {
                id: list

                width: deviceList.width
                spacing: 2

                // the devices in order (connected, paired, other), each section's title above its
                // first device
                Repeater {
                    model: Bluetooth.devices

                    ColumnLayout {
                        id: row

                        required property var modelData
                        required property int index
                        readonly property var device: modelData
                        readonly property var previous: index > 0 ? Bluetooth.devices[index - 1] : null

                        function group(d: var): string {
                            return !d ? "" : d.connected ? "connected" : d.paired ? "paired" : "other";
                        }

                        Layout.fillWidth: true
                        spacing: 2

                        Caption {
                            visible: row.group(row.device) !== row.group(row.previous)
                            Layout.topMargin: row.index > 0 ? 6 : 0
                            text: ({ connected: "CONNECTED", paired: "PAIRED", other: "OTHER" })[row.group(row.device)]
                        }

                        ListItem {
                            id: dev

                            Layout.fillWidth: true
                            icon: Bluetooth.iconFor(row.device)
                            label: row.device.name
                            sublabel: {
                                if (row.device.pairing)
                                    return "Pairing…";
                                if (row.device.state === BT.BluetoothDeviceState.Connecting)
                                    return "Connecting…";
                                if (row.device.state === BT.BluetoothDeviceState.Disconnecting)
                                    return "Disconnecting…";
                                if (row.device.connected)
                                    return row.device.batteryAvailable ? `Connected · ${Math.round(row.device.battery * 100)}%` : "Connected";
                                if (Bluetooth.unreachable.includes(row.device.address))
                                    return "Not in range or off";
                                return "";
                            }
                            highlighted: row.device.connected
                            onClicked: Bluetooth.activate(row.device)

                            // Forget a paired device
                            IconButton {
                                visible: row.device.paired && !row.device.connected && dev.containsMouse
                                icon: Icons.close
                                color: Theme.dimText
                                tooltip: "Remove"
                                size: 26
                                onClicked: row.device.forget()
                            }
                        }
                    }
                }
            }
        }

        ScrollBar {
            flick: deviceList
        }
    }

    // Bluetooth turned on with the dropdown open: search then
    Connections {
        target: Bluetooth

        function onEnabledChanged(): void {
            if (root.shown && Bluetooth.enabled)
                Bluetooth.search();
        }
    }

    FooterLink {
        // what the search is doing, as Wi-Fi's footer says what its scan is
        status: !Bluetooth.enabled ? "" : Bluetooth.discovering ? "Searching…" : Bluetooth.others.length === 0 ? "No new devices nearby" : ""
        statusColor: Theme.subtext
        text: "Bluetooth manager"
        onClicked: {
            Panels.dropdown = "";
            System.run(["blueman-manager"]);
        }
    }
}
