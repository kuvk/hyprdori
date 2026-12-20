import QtQuick
import qs.config
import qs.components
import qs.services

// The player: its visualizer (Settings can turn it off; idle bar bottoms while nothing sounds),
// a space's width apart from its title, bright cyan while playing; in the bar or behind the arrow
// (ModuleSlot, which shows it while there's a track). Click: its dropdown; right click: play or
// pause; middle click: the next player; scroll: the previous or next track
BarButton {
    id: root

    // the bar it's in: its dropdowns
    required property var bar

    active: bar.isOpen("media")
    tooltip: `${Media.active?.identity ?? ""}\n${Media.label}`
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    onClicked: mouse => {
        if (mouse.button === Qt.LeftButton)
            bar.toggle("media", root);
        else if (mouse.button === Qt.RightButton)
            Media.active?.togglePlaying();
        else
            Media.cyclePlayer();
    }
    onWheel: wheel => wheel.angleDelta.y > 0 ? Media.active?.previous() : Media.active?.next()
    Component.onCompleted: Cava.barUsers++
    Component.onDestruction: Cava.barUsers--

    Row {
        spacing: Math.round(space.advanceWidth)

        CavaBars {
            anchors.verticalCenter: parent.verticalCenter
            visible: Config.cava
            width: Theme.barVisualizerWidth
            height: Theme.iconSize
            count: 8
            spacing: 1
            minHeight: 2
        }

        BarText {
            id: title

            width: Math.min(implicitWidth, Theme.barMediaTitleWidth)
            text: Media.label
            color: Media.active?.isPlaying ? Theme.brightCyan : Theme.subtext
        }

        TextMetrics {
            id: space

            font: title.font
            text: " "
        }
    }
}
