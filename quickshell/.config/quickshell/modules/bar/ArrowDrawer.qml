import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.services

// The arrow of the bar's right side, where it's dragged to in Settings > Bar > Modules, with the
// Hidden modules (the system tray to start with) in two drawers: those before it in the bar's
// order to its left, those after it to its right. Hovering the arrow slides both out from it;
// they stay while the pointer is over them or a menu, dropdown or panel of theirs is open. The
// arrow is there while something is hidden.
Row {
    id: root

    // the bar it's in: where this monitor shows each module, the order, its dropdowns
    required property var bar

    readonly property var screen: QsWindow.window?.screen ?? null
    // a hidden module's menu, dropdown or panel is open on this monitor
    readonly property bool menuOpen: bar.dropdownOf(bar.rightOrder.filter(id => bar.placed(id, true))) || (Panels.overlayScreen === screen && ((Panels.controlCenter && bar.placed("controlCenter", true)) || (Panels.powerMenu && bar.placed("power", true))))
    readonly property bool expanded: hover.hovered || menuOpen || collapseDelay.running

    visible: leftIcons.implicitWidth > 0 || rightIcons.implicitWidth > 0

    HoverHandler {
        id: hover

        onHoveredChanged: if (!hovered) collapseDelay.restart()
    }

    Timer {
        id: collapseDelay

        interval: 500
    }

    // Each drawer is as wide as its icons while out, nothing while in; the icons keep to the
    // arrow's side, so they slide out from it
    Item {
        height: Theme.barHeight
        width: root.expanded ? leftIcons.implicitWidth : 0
        clip: true

        Behavior on width {
            NumberAnimation {
                duration: Theme.animDuration * 2
                easing.type: Easing.OutCubic
            }
        }

        Row {
            id: leftIcons

            anchors.right: parent.right

            Repeater {
                model: root.bar.beforeArrow

                ModuleSlot {
                    required property string modelData

                    moduleId: modelData
                    bar: root.bar
                    hidden: true
                }
            }
        }
    }

    BarButton {
        implicitWidth: Theme.barArrowWidth
        indicator: false
        tooltip: root.expanded ? "" : "Hidden icons"

        Icon {
            text: Icons.chevronLeft
            color: Theme.subtext
            font.pixelSize: Theme.barSmallIconSize
        }
    }

    Item {
        height: Theme.barHeight
        width: root.expanded ? rightIcons.implicitWidth : 0
        clip: true

        Behavior on width {
            NumberAnimation {
                duration: Theme.animDuration * 2
                easing.type: Easing.OutCubic
            }
        }

        Row {
            id: rightIcons

            Repeater {
                model: root.bar.afterArrow

                ModuleSlot {
                    required property string modelData

                    moduleId: modelData
                    bar: root.bar
                    hidden: true
                }
            }
        }
    }
}
