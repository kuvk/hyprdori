import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.config
import qs.components
import qs.services

// System tray behind a left arrow, followed by the graphics mode icon, and Stay Awake and Game while
// they're off (StatusToggles; while on, those two are in the bar). Hovering slides the icons out to
// the right of the arrow; they stay while the pointer is over them or a menu or the graphics
// dropdown is open. The arrow is there while any of them may show: the tray with apps in
// it, or one of the three modules on in Settings > Bar.
Item {
    id: root

    // the bar it's in: which modules this monitor shows, the icon slot, its dropdowns
    required property var bar

    readonly property bool menuOpen: (Panels.dropdown === "traymenu" || Panels.dropdown === "gpu") && Panels.dropdownScreen === QsWindow.window?.screen
    readonly property bool expanded: hover.hovered || menuOpen || collapseDelay.running

    readonly property bool trayShown: bar.shows("tray") && SystemTray.items.values.length > 0
    readonly property bool graphicsModule: bar.shows("graphics") && Gpu.available

    visible: trayShown || graphicsModule || bar.shows("stayAwake") || bar.shows("workGame")
    implicitWidth: arrow.implicitWidth + drawer.width
    implicitHeight: Theme.barHeight

    HoverHandler {
        id: hover

        onHoveredChanged: if (!hovered) collapseDelay.restart()
    }

    Timer {
        id: collapseDelay

        interval: 500
    }

    BarButton {
        id: arrow

        implicitWidth: 26
        indicator: false
        tooltip: root.expanded ? "" : "System tray"

        Icon {
            text: Icons.chevronLeft
            color: Theme.subtext
            font.pixelSize: Theme.barSmallIconSize
        }
    }

    Item {
        id: drawer

        anchors.left: arrow.right
        height: parent.height
        width: root.expanded ? icons.implicitWidth : 0
        clip: true

        Behavior on width {
            NumberAnimation {
                duration: Theme.animDuration * 2
                easing.type: Easing.OutCubic
            }
        }

        Row {
            id: icons

            Repeater {
                model: root.bar.shows("tray") ? SystemTray.items : null

                BarButton {
                    id: item

                    required property SystemTrayItem modelData

                    implicitWidth: 30
                    tooltip: modelData.tooltipTitle || modelData.title || modelData.id
                    active: root.menuOpen && Panels.trayItem === modelData
                    onClicked: mouse => {
                        if (mouse.button === Qt.LeftButton && !modelData.onlyMenu) {
                            modelData.activate();
                        } else if (mouse.button === Qt.MiddleButton) {
                            modelData.secondaryActivate();
                        } else if (modelData.hasMenu) {
                            // themed menu (modules/dropdowns/TrayMenu.qml); the
                            // reopen guard only applies to the same app's menu
                            if (Panels.trayItem !== modelData)
                                Panels.lastClosed = "";
                            Panels.trayItem = modelData;
                            const pos = item.mapToItem(null, item.width / 2, 0);
                            Panels.toggleDropdown("traymenu", QsWindow.window.screen, pos.x + Theme.barMargin);
                        }
                    }

                    TrayIcon {
                        item: item.modelData
                    }
                }
            }

            // graphics, and Stay Awake and Game while they're off
            StatusToggles {
                bar: root.bar
                off: true
            }
        }
    }
}
