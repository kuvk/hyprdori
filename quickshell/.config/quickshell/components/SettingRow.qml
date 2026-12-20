import QtQuick
import QtQuick.Layouts
import qs.config

// An option in Settings: its label in small capitals (Caption, as SettingSlider's), its hint
// below, its control on the right. Every option in Settings is one of these or a SettingSlider.
RowLayout {
    id: root

    property string label
    property string hint: ""
    // Only used in Default: dimmed and locked in Game mode
    property bool normalOnly: false
    // dimmed and locked for a reason of the page's own (Reveal when active while not hidden)
    property bool locked: false
    default property alias control: holder.data

    Layout.fillWidth: true
    enabled: !locked && (!normalOnly || !Theme.gamemode)
    opacity: enabled ? 1 : 0.4
    spacing: 12

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 0

        Caption {
            Layout.fillWidth: true
            text: root.label
        }

        StyledText {
            Layout.fillWidth: true
            visible: text !== ""
            text: root.normalOnly && Theme.gamemode ? "Not used in Game mode" : root.hint
            color: Theme.dimText
            font.pixelSize: Theme.captionSize
        }
    }

    Item {
        id: holder

        implicitWidth: childrenRect.width
        implicitHeight: childrenRect.height
    }
}
