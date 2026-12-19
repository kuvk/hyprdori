import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.components
import qs.services

// Settings > Power & Sleep: when the screen locks and the machine sleeps (Idle; a second pair on
// battery where there is one)
ColumnLayout {
    // the Settings window: its helpers (clamp, cycle, minutesText, ...) and shared state
    required property var settings

    Layout.fillWidth: true
    spacing: 12

    SettingsSection {
        title: "Idle"

        Repeater {
            model: [
                { label: "Lock", key: "idleLock", battery: false },
                { label: "Sleep", key: "idleSuspend", battery: false },
                { label: "Lock on battery", key: "idleLockBattery", battery: true },
                { label: "Sleep on battery", key: "idleSuspendBattery", battery: true }
            ]

            SettingRow {
                id: idleRow

                required property var modelData

                visible: !modelData.battery || Battery.available
                label: modelData.label

                Stepper {
                    text: settings.minutesText(Config[idleRow.modelData.key])
                    onStep: d => Config[idleRow.modelData.key] = settings.cycle(settings.idleSteps, Config[idleRow.modelData.key], d)
                }
            }
        }
    }
}
