import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.config
import qs.components
import qs.services
import qs.modules.notifications

// Quick toggles: Wi-Fi, Bluetooth, Do not disturb, Night light, Stay Awake, Game, the graphics mode
// (on a laptop with Cardwire), Theme (Control Center)
ColumnLayout {
    Layout.fillWidth: true
    spacing: 14

    GridLayout {
        Layout.fillWidth: true
        columns: 2
        columnSpacing: 8
        rowSpacing: 8

        QuickToggle {
            icon: Network.icon
            label: "Wi-Fi"
            sublabel: Network.type === "ethernet" ? "Ethernet" : (Network.type === "wifi" ? Network.connection : (Network.wifiEnabled ? "Not connected" : "Off"))
            checked: Network.wifiEnabled
            onClicked: Network.setWifiEnabled(!Network.wifiEnabled)
        }

        QuickToggle {
            icon: Bluetooth.enabled ? Icons.bluetooth : Icons.bluetoothOff
            label: "Bluetooth"
            sublabel: !Bluetooth.enabled ? "Off" : (Bluetooth.connected.length > 0 ? Bluetooth.connected[0].name : "On")
            checked: Bluetooth.enabled
            onClicked: Bluetooth.toggle()
        }

        QuickToggle {
            icon: Icons.bellDnd
            label: "Do not disturb"
            checked: Notifs.dnd
            onClicked: Notifs.dnd = !Notifs.dnd
        }

        QuickToggle {
            icon: Icons.nightlight
            label: "Night light"
            checked: System.nightlight
            onClicked: System.toggleNightlight()
        }

        QuickToggle {
            icon: Icons.coffee
            label: "Stay Awake"
            sublabel: System.stayAwake ? "On" : "Off"
            checked: System.stayAwake
            onClicked: System.stayAwake = !System.stayAwake
        }

        QuickToggle {
            icon: Icons.rocket
            label: "Game"
            sublabel: System.gamemode ? "On" : "Off"
            checked: System.gamemode
            onClicked: System.toggleMode()
        }

        // Eco or Hybrid; lit while apps may use the NVIDIA card, as the bar's icon
        QuickToggle {
            visible: Gpu.available
            icon: Gpu.mode === "eco" ? Icons.leaf : Icons.gpu
            label: "Graphics"
            sublabel: Gpu.modeLabel
            checked: Gpu.mode === "hybrid"
            onClicked: Gpu.setMode(Gpu.mode === "eco" ? "hybrid" : "eco")
        }

        QuickToggle {
            icon: Icons.palette
            label: "Theme"
            sublabel: Theme.themeName
            onClicked: Panels.toggleThemes()
        }
    }
}
