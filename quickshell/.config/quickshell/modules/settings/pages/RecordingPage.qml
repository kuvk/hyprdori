import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components

// Settings > Recording: how screen recordings (hyprdori-record, SUPER+PRINT) are made. Read when
// a recording starts.
ColumnLayout {
    // the Settings window: its helpers (cycle, ...) and shared state
    required property var settings

    Layout.fillWidth: true
    spacing: 12

    SettingsSection {
        title: "Video"

        SettingRow {
            label: "Frame rate"
            hint: "Fewer frames make smaller files"

            Stepper {
                text: `${Config.recordFps} fps`
                onStep: d => Config.recordFps = settings.cycle([24, 30, 60], Config.recordFps, d)
            }
        }
    }

    SettingsSection {
        title: "Sound"

        SettingRow {
            label: "Desktop sound"

            Switch {
                checked: Config.recordDesktopAudio
                onToggled: Config.recordDesktopAudio = !Config.recordDesktopAudio
            }
        }

        SettingRow {
            label: "Microphone"
            hint: "With desktop sound, mixed into one track"

            Switch {
                checked: Config.recordMicrophone
                onToggled: Config.recordMicrophone = !Config.recordMicrophone
            }
        }
    }
}
