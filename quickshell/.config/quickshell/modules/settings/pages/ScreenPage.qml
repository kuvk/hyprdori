import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.components
import qs.services

// Settings > Screen: the night light's warmth and schedule (Night light), and how screen
// recordings are made (Screen record: hyprdori-record, SUPER+PRINT, which reads them when a
// recording starts)
ColumnLayout {
    // the Settings window: its helpers (clamp, cycle, stepTime, ...) and shared state
    required property var settings

    Layout.fillWidth: true
    spacing: 12

    SettingsSection {
        title: "Night light"

        SettingRow {
            label: "Temperature"
            hint: "Lower is warmer"

            Stepper {
                text: `${Config.nightlightTemperature} K`
                onStep: d => {
                    Config.nightlightTemperature = settings.clamp(Config.nightlightTemperature + d * 100, 1000, 6500);
                    nightlightApply.restart();
                }
            }
        }

        SettingRow {
            label: "Schedule"
            hint: "Holds until the next switch"

            Switch {
                checked: Config.nightlightSchedule
                onToggled: Config.nightlightSchedule = !Config.nightlightSchedule
            }
        }

        SettingRow {
            visible: Config.nightlightSchedule
            label: "Start"

            Stepper {
                text: Config.nightlightStart
                onStep: d => Config.nightlightStart = settings.stepTime(Config.nightlightStart, d * 15)
            }
        }

        SettingRow {
            visible: Config.nightlightSchedule
            label: "End"

            Stepper {
                text: Config.nightlightEnd
                onStep: d => Config.nightlightEnd = settings.stepTime(Config.nightlightEnd, d * 15)
            }
        }
    }

    SettingsSection {
        title: "Screen record"

        SettingRow {
            label: "Frame rate"
            hint: "Fewer frames make smaller files"

            Stepper {
                text: `${Config.recordFps} fps`
                onStep: d => Config.recordFps = settings.cycle([24, 30, 60], Config.recordFps, d)
            }
        }

        SettingRow {
            label: "Desktop audio"

            Switch {
                checked: Config.recordDesktopAudio
                onToggled: Config.recordDesktopAudio = !Config.recordDesktopAudio
            }
        }

        SettingRow {
            label: "Microphone"
            hint: Config.recordDesktopAudio && Config.recordMicrophone ? "Mixed into one track with desktop audio" : ""

            Switch {
                checked: Config.recordMicrophone
                onToggled: Config.recordMicrophone = !Config.recordMicrophone
            }
        }
    }

    // Stepping through several values applies only the last
    Timer {
        id: nightlightApply

        interval: 400
        onTriggered: System.launch([Quickshell.env("HOME") + "/.local/bin/hyprdori-nightlight", "apply"])
    }
}
