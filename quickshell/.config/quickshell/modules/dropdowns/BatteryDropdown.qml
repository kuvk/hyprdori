import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import qs.config
import qs.components
import qs.services

// Battery details, the charge limit where the laptop has one, and power mode (both:
// services/Battery.qml)
Dropdown {
    id: root

    name: "battery"
    onShownChanged: if (shown) Battery.readChargeLimit()

    // the limit while dragging, set once the slider rests: one asusd call, not one per step
    property int pendingLimit: 0

    Timer {
        id: limitTimer

        interval: 300
        onTriggered: Battery.setChargeLimit(root.pendingLimit)
    }
    // the power mode buttons share the width equally, each wide enough for the longest label
    contentWidth: Math.max(340, modes.count * (modeWidth + 20) + (modes.count - 1) * 6 + Theme.padding * 2)

    readonly property int modeWidth: {
        // advanceWidth() alone doesn't update when the font changes
        modeMetrics.font;
        return Math.ceil(Math.max(...modes.model.map(m => modeMetrics.advanceWidth(m.label))));
    }

    FontMetrics {
        id: modeMetrics

        font.family: Theme.font
        font.pixelSize: Theme.smallSize
        font.weight: Font.DemiBold
    }

    Hero {
        icon: Battery.icon
        iconColor: Hues.battery
        title: `${Math.round(Battery.percent * 100)}%`
        status: Battery.state.toUpperCase()
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 2
        columnSpacing: 12
        rowSpacing: 4

        Label {
            text: "Remaining"
        }

        Value {
            text: Battery.timeLeft || "--"
        }

        Label {
            text: Battery.charging ? "Charging at" : "Power draw"
        }

        Value {
            text: Battery.watts > 0 ? `${Battery.watts.toFixed(1)} W` : "--"
        }

        // the full charge against when new
        Label {
            visible: Battery.health >= 0
            text: "Health"
        }

        Value {
            visible: Battery.health >= 0
            text: `${Math.round(Battery.health)}%`
        }
    }

    // Charging stops at the limit, kinder to a battery that's mostly plugged in
    Separator {
        visible: Battery.hasChargeLimit
    }

    SectionLabel {
        visible: Battery.hasChargeLimit
        text: "Charge limit"
        value: `${limitTimer.running ? root.pendingLimit : Battery.chargeLimit}%`
    }

    SliderRow {
        visible: Battery.hasChargeLimit
        value: limitTimer.running ? root.pendingLimit : Battery.chargeLimit
        to: 100
        step: 1
        onMoved: v => {
            root.pendingLimit = Math.max(Battery.chargeLimitMin, Math.round(v));
            limitTimer.restart();
        }
    }

    Separator {}

    Caption {
        text: "POWER MODE"
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 6

        Repeater {
            id: modes

            model: Battery.powerModes

            Chip {
                required property var modelData

                // equal shares of the row
                Layout.preferredWidth: 1
                visible: modelData.profile !== PowerProfile.Performance || Battery.hasPerformance
                icon: modelData.icon
                text: modelData.label
                current: Battery.powerMode.label === modelData.label
                onClicked: Battery.setPowerMode(modelData)
            }
        }
    }
}
