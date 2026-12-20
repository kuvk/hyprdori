import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services

// The laptop's graphics: the NVIDIA card's state, each GPU, what keeps the card awake, the
// graphics mode (services/Gpu.qml), and a link to ROG Control Center where it's installed
Dropdown {
    id: root

    name: "gpu"
    contentWidth: 340

    onShownChanged: if (shown) Gpu.refreshUsers()

    function powerLabel(gpu: var): string {
        if (gpu.power === "D0")
            return "Running";
        if (gpu.blocked)
            return "Disabled";
        return gpu.power ? "Suspended" : "--";
    }

    Hero {
        icon: Icons.gpu
        iconColor: Hues.gpu
        title: Gpu.modeLabel
        status: "GRAPHICS"
    }

    // Hyprland opened its GPUs at login: in Hybrid without the card its monitor ports stay dark,
    // in Eco with it the card can't power off until the desktop lets go
    StyledText {
        Layout.fillWidth: true
        visible: Gpu.mode === "hybrid" ? !Gpu.desktop : Gpu.desktop
        wrapMode: Text.Wrap
        color: Theme.orange
        font.pixelSize: Theme.smallSize
        text: "Log out or reboot for full effect"
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 2
        columnSpacing: 12
        rowSpacing: 4

        Repeater {
            model: Gpu.gpus

            Label {
                required property var modelData
                required property int index

                Layout.row: index
                Layout.column: 0
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: modelData.name
            }
        }

        Repeater {
            model: Gpu.gpus

            Value {
                required property var modelData
                required property int index

                Layout.row: index
                Layout.column: 1
                Layout.fillWidth: false
                text: root.powerLabel(modelData)
            }
        }
    }

    // what has the card open now (asked when the dropdown opens): the label, the programs under it,
    // as close as the rows above
    ColumnLayout {
        Layout.fillWidth: true
        visible: Gpu.state === "running"
        spacing: 4

        Label {
            Layout.fillWidth: true
            text: "Running on dGPU"
        }

        StyledText {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            font.pixelSize: Theme.smallSize
            text: Gpu.users.length > 0 ? Gpu.users.join(", ") : "--"
        }
    }

    Separator {}

    Caption {
        text: "MODE"
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 6

        Repeater {
            model: [
                { mode: "eco", label: "Eco", icon: Icons.leaf },
                { mode: "hybrid", label: "Hybrid", icon: Icons.gpu }
            ]

            Chip {
                required property var modelData

                Layout.preferredWidth: 1
                visible: Gpu.modes.includes(modelData.mode)
                icon: modelData.icon
                text: modelData.label
                current: Gpu.mode === modelData.mode
                onClicked: Gpu.setMode(modelData.mode)
            }
        }
    }

    FooterLink {
        visible: Gpu.rogControl
        text: "ROG Control"
        onClicked: {
            Panels.dropdown = "";
            System.run(["rog-control-center"]);
        }
    }
}
