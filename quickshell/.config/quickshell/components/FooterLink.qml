import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services

// The line at the bottom of a dropdown: on the right a link that opens the full app (or
// refreshes), on the left the dropdown's status ("Scanning Wi-Fi…", an error in red), when there
// is one
Item {
    id: link

    property alias text: label.text
    property alias status: statusText.text
    property alias statusColor: statusText.color
    signal clicked

    Layout.fillWidth: true
    implicitHeight: Math.max(label.implicitHeight, statusText.implicitHeight)

    StyledText {
        id: statusText

        anchors.left: parent.left
        width: Math.max(0, parent.width - label.width - Theme.spacing)
        color: Theme.subtext
        font.pixelSize: Theme.smallSize
        wrapMode: Text.Wrap
        maximumLineCount: 2
        elide: Text.ElideRight
    }

    StyledText {
        id: label

        anchors.right: parent.right
        width: Math.min(implicitWidth, parent.width)
        color: area.containsMouse ? Qt.lighter(Theme.accent, 1.15) : Theme.accent
        font.pixelSize: Theme.smallSize
        elide: Text.ElideLeft

        MouseArea {
            id: area

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: link.clicked()
        }
    }
}
