import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services

// The top of a dropdown, after the network one: a large icon, a bold title, a status line
// in small capitals under it (a detail after it as written: "WI-FI: No internet"), and the
// dropdown's controls on the right (its children)
RowLayout {
    id: hero

    property string icon
    property color iconColor: Theme.accent
    property string title
    property string status
    property string statusDetail: ""
    property color statusColor: Theme.labelText
    default property alias controls: controlsRow.data

    Layout.fillWidth: true
    spacing: 14

    Icon {
        text: hero.icon
        color: hero.iconColor
        font.pixelSize: Theme.displaySize
        Layout.preferredWidth: Math.round(Theme.displaySize * 1.15)
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 1

        StyledText {
            Layout.fillWidth: true
            text: hero.title
            font.pixelSize: Theme.titleSize
            font.weight: Font.Bold
        }

        Caption {
            id: statusLabel

            Layout.fillWidth: true
            visible: text !== ""
            text: hero.status
            detail: hero.statusDetail
            color: hero.statusColor
            font.capitalization: Font.AllUppercase
        }
    }

    RowLayout {
        id: controlsRow

        spacing: 8
    }
}
