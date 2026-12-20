import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

// While a selection is being recorded (hyprdori-record region), a frame in the accent just
// outside it, so it's clear where to move what should be recorded. It's only on the screen: it
// starts `gap` pixels out from the selection, so the recording, which takes the same layout
// coordinates, never holds it, even where a fractional scale rounds the selection's edges. One
// per monitor, drawn where the selection is on it; above every window, and clicks go through it.
// Made only while there's a frame to show.
Scope {
    id: root

    required property ShellScreen modelData
    // System.recordFrame, "X Y W H" in the layout's coordinates; [] for none
    readonly property var area: System.recordFrame.split(" ").map(Number).filter(n => !isNaN(n))
    readonly property int line: Math.max(2, Theme.borderWidth)
    readonly property int gap: 2
    // the frame's rectangle on this monitor, the gap and line included
    readonly property int out: gap + line
    readonly property rect local: area.length === 4 ? Qt.rect(area[0] - modelData.x - out, area[1] - modelData.y - out, area[2] + out * 2, area[3] + out * 2) : Qt.rect(0, 0, 0, 0)
    readonly property bool onThisScreen: area.length === 4 && local.x < modelData.width && local.y < modelData.height && local.x + local.width > 0 && local.y + local.height > 0

    LazyLoader {
        active: root.onThisScreen

        PanelWindow {
            screen: root.modelData
            color: "transparent"
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            mask: Region {}
            WlrLayershell.namespace: "quickshell-record-frame"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            Rectangle {
                x: root.local.x
                y: root.local.y
                width: root.local.width
                height: root.local.height
                color: "transparent"
                border.color: Theme.accent
                border.width: root.line
            }
        }
    }
}
