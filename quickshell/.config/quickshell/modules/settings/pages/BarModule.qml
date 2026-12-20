import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.components
import qs.services

// One bar module in Settings > Bar > Modules: in the center and on the right a grip to drag it by,
// its name, muted while Disabled, and an arrow at the right (down while shut, up while open, lined
// up with the switches' knobs). A click on the name or the arrow slides its options open or shut,
// as a folded section does: Enabled or Disabled; Hidden, where it can hide (locked beside a
// disabled clock); Reveal when active, for one with states, locked while it isn't hidden; a
// switch per connected monitor. The options of a disabled module are muted too, and stay usable.
// The hidden icons' arrow (Config.barModules' `arrow`) has only its grip, the bar's arrow icon and
// its name: it has no options.
// While dragged it follows the pointer over the others, on the window's background with a hover
// frame; BarPage moves the others out of its way and saves the order on release.
ColumnLayout {
    id: root

    // its entry in Config.barModules
    required property var module
    property bool open: false
    // in the center or on the right: it has a grip
    property bool draggable: false
    // how far it's moved from its place: the pointer's way while dragged, out of the dragged
    // one's way otherwise
    property real shift: 0
    // where a row dragged over from the other part will land: above this one, or below the last
    property bool dropAbove: false
    property bool dropBelow: false
    readonly property bool dragging: grip.pressed
    signal toggled
    // the grip's drag: begun, moved by `dy` from where it began, let go
    signal dragStarted
    signal dragMoved(real dy)
    signal dragEnded

    readonly property bool on: !Config.barDisabled.includes(module.id)
    readonly property bool tucked: Config.barTucked.includes(module.id)

    Layout.fillWidth: true
    spacing: 0
    z: dragging ? 2 : 0
    transform: Translate {
        y: root.shift
    }

    Behavior on shift {
        enabled: !root.dragging
        NumberAnimation {
            duration: Theme.animDuration * 1.6
            easing.type: Easing.OutCubic
        }
    }

    Item {
        Layout.fillWidth: true
        // as tall as a row with its arrow, the hidden icons' arrow too
        implicitHeight: Math.max(headerRow.implicitHeight, 26)

        // the landing line, in the accent, halfway to the next row
        Rectangle {
            visible: root.dropAbove || root.dropBelow
            y: root.dropAbove ? -7 : parent.height + 5
            width: parent.width
            height: 2
            radius: 1
            color: Theme.accent
        }

        Rectangle {
            anchors.fill: parent
            anchors.leftMargin: -8
            anchors.topMargin: -4
            anchors.bottomMargin: -4
            visible: root.dragging
            radius: Theme.smallRadius
            color: Theme.background
            border.width: Theme.controlBorder
            border.color: Theme.hoverBorder

            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                color: Theme.hoverFill
            }
        }

        RowLayout {
            id: headerRow

            anchors.fill: parent
            spacing: 12
            opacity: root.on ? 1 : 0.4

            Icon {
                id: gripIcon

                visible: root.draggable
                text: Icons.drag
                color: Theme.subtext
            }

            Icon {
                visible: root.module.arrow ?? false
                text: Icons.chevronLeft
                color: Theme.subtext
                font.pixelSize: Theme.barSmallIconSize
            }

            StyledText {
                Layout.fillWidth: true
                text: root.module.label
            }

            // as wide as a switch's knob area at the right, as a folded section's arrow is
            Item {
                visible: !(root.module.arrow ?? false)
                implicitWidth: 26
                implicitHeight: 26

                Icon {
                    anchors.centerIn: parent
                    text: root.open ? Icons.chevronUp : Icons.chevronDown
                    color: Theme.subtext
                }
            }
        }

        MouseArea {
            visible: !(root.module.arrow ?? false)
            anchors.fill: parent
            anchors.leftMargin: root.draggable ? gripIcon.width + headerRow.spacing : 0
            cursorShape: Qt.PointingHandCursor
            onClicked: root.toggled()
            // the keyboard: Enter or Space opens or shuts it
            activeFocusOnTab: true
            Keys.onPressed: event => {
                if (Nav.isActivate(event)) {
                    root.toggled();
                    event.accepted = true;
                }
            }

            FocusRing {
                leftOutset: 8
                topOutset: 4
                bottomOutset: 4
            }
        }

        // the grip, a little wider than its icon to be easy to catch
        MouseArea {
            id: grip

            property real startY: 0

            visible: root.draggable
            x: -4
            width: gripIcon.width + 8
            height: parent.height
            cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            preventStealing: true
            onPressed: mouse => {
                startY = mapToItem(null, mouse.x, mouse.y).y;
                root.dragStarted();
            }
            onPositionChanged: mouse => root.dragMoved(mapToItem(null, mouse.x, mouse.y).y - startY)
            onReleased: root.dragEnded()
            onCanceled: root.dragEnded()
        }
    }

    // Shut by its height, as SettingsSection's options are, and out of the keyboard's reach
    Item {
        Layout.fillWidth: true
        implicitHeight: root.open ? options.implicitHeight : 0
        enabled: root.open
        opacity: implicitHeight > 0.5 ? 1 : 0
        clip: true

        Behavior on implicitHeight {
            NumberAnimation {
                duration: Theme.animDuration * 1.6
                easing.type: Easing.OutCubic
            }
        }

        ColumnLayout {
            id: options

            x: 16
            width: parent.width - 16
            spacing: 12

            SettingRow {
                Layout.topMargin: 12
                label: root.on ? "Enabled" : "Disabled"

                Switch {
                    checked: root.on
                    onToggled: {
                        const disabling = root.on;
                        Config.setBarList("barDisabled", root.module.id, disabling);
                        // the clock off: the enabled modules hidden beside it show, since
                        // nothing could reveal them
                        if (disabling && root.module.id === "clock") {
                            for (const m of Config.barModules)
                                if (Config.barSection(m.id) === "center" && !Config.barDisabled.includes(m.id) && Config.barTucked.includes(m.id))
                                    Config.setBarList("barTucked", m.id, false);
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.bottomMargin: 4
                spacing: 12
                opacity: root.on ? 1 : 0.4

                SettingRow {
                    visible: root.module.hides ?? false
                    // beside a disabled clock nothing could reveal it
                    locked: Config.barSection(root.module.id) === "center" && Config.barDisabled.includes("clock")
                    label: "Hidden"

                    Switch {
                        checked: root.tucked
                        onToggled: Config.setBarList("barTucked", root.module.id, !root.tucked)
                    }
                }

                SettingRow {
                    visible: root.module.reveals ?? false
                    locked: !root.tucked
                    label: "Reveal when active"

                    Switch {
                        checked: Config.barRevealActive.includes(root.module.id)
                        onToggled: Config.setBarList("barRevealActive", root.module.id, !checked)
                    }
                }

                Caption {
                    Layout.fillWidth: true
                    text: "Monitors"
                }

                Repeater {
                    model: Quickshell.screens

                    SettingRow {
                        id: monitorRow

                        required property ShellScreen modelData
                        readonly property bool shown: !(Config.barHidden[modelData.name] ?? []).includes(root.module.id)

                        Layout.leftMargin: 16
                        label: modelData.name

                        Switch {
                            checked: monitorRow.shown
                            onToggled: Config.setBarModule(monitorRow.modelData.name, root.module.id, !checked)
                        }
                    }
                }
            }
        }
    }
}
