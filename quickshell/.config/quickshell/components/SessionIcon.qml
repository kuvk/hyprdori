import QtQuick
import qs.config

// Power menu / session icon: the action's Nerd Font glyph in its color (System.sessionActions),
// so a theme change recolors it and nothing is drawn per theme.
Item {
    id: root

    required property var entry // an entry of System.sessionActions
    property real size: 18

    implicitWidth: size
    implicitHeight: size

    Icon {
        anchors.centerIn: parent
        text: root.entry.icon
        color: Theme.named(root.entry.color)
        font.pixelSize: root.size
    }
}
