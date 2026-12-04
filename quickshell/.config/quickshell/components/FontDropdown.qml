import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services

// Compact font chooser: shows the current family in its own font; a click
// unfolds the list of `options` (each drawn in its font), a pick folds it.
// Typing while it's unfolded narrows the list to the families with that text, shown in the
// search well at its top.
ColumnLayout {
    id: root

    property string value
    property var options: []
    property string sample: ""
    property bool open: false
    // the entry the keyboard is on while unfolded
    property int cursor: 0
    // what was typed while unfolded, and the families with it in their name
    property string query: ""
    readonly property var shown: {
        const q = query.toLowerCase();
        return q === "" ? options : options.filter(f => f.toLowerCase().includes(q));
    }
    signal picked(string family)

    readonly property bool installed: Qt.fontFamilies().includes(value)

    function pick(family: string): void {
        open = false;
        picked(family);
    }

    // unfolded: the keys go to the button, for typing (a click gives it the focus too)
    onOpenChanged: {
        query = "";
        cursor = Math.max(0, shown.indexOf(value));
        if (open)
            button.forceActiveFocus();
    }
    onQueryChanged: {
        cursor = query === "" ? Math.max(0, shown.indexOf(value)) : 0;
        list.positionViewAtIndex(cursor, ListView.Contain);
    }

    Layout.fillWidth: true
    spacing: 4
    opacity: enabled ? 1 : 0.4

    onEnabledChanged: if (!enabled) open = false

    MouseArea {
        id: button

        Layout.fillWidth: true
        implicitHeight: 34
        hoverEnabled: true
        cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.open = !root.open

        // the keyboard: Enter or Space unfolds the list; in it Up / Down (Ctrl+K / J) move, Enter
        // picks (Space too, before anything is typed), typing narrows it, Backspace takes a
        // letter back, Esc empties what was typed, then folds it (Nav moves on from the button
        // while it's folded)
        activeFocusOnTab: true
        Keys.onPressed: event => {
            const ctrl = event.modifiers & Qt.ControlModifier;
            if (!root.open) {
                if (Nav.isActivate(event)) {
                    root.open = true;
                    event.accepted = true;
                }
                return;
            }
            const typed = !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) && event.text.length === 1 && event.text >= " " && (event.key !== Qt.Key_Space || root.query !== "");
            if (event.key === Qt.Key_Down || (ctrl && event.key === Qt.Key_J))
                root.cursor = Math.min(root.shown.length - 1, root.cursor + 1);
            else if (event.key === Qt.Key_Up || (ctrl && event.key === Qt.Key_K))
                root.cursor = Math.max(0, root.cursor - 1);
            else if (typed)
                root.query += event.text;
            else if (event.key === Qt.Key_Backspace)
                root.query = root.query.slice(0, -1);
            else if (Nav.isActivate(event)) {
                if (root.shown.length > 0)
                    root.pick(root.shown[root.cursor]);
            } else if (event.key === Qt.Key_Escape) {
                if (root.query !== "")
                    root.query = "";
                else
                    root.open = false;
            } else
                return;
            list.positionViewAtIndex(root.cursor, ListView.Contain);
            event.accepted = true;
        }

        FocusRing {}

        Rectangle {
            anchors.fill: parent
            radius: Theme.smallRadius
            color: button.containsMouse && root.enabled ? Theme.hoverBg : Theme.cardBg
            border.color: root.open ? Theme.accent : "transparent"
            border.width: Theme.borderWidth
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.right: chevron.left
            anchors.rightMargin: 8
            text: root.installed ? root.value : `${root.value} (not installed)`
            color: root.installed ? Theme.foreground : Theme.orange
            font.family: root.value
            elide: Text.ElideRight
        }

        Icon {
            id: chevron

            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            anchors.rightMargin: 10
            text: root.open ? Icons.chevronUp : Icons.chevronDown
            color: Theme.subtext
        }
    }

    Rectangle {
        Layout.fillWidth: true
        visible: root.open
        implicitHeight: search.height + (list.visible ? Math.min(220, list.contentHeight) + 4 : 0) + 8
        radius: Theme.smallRadius
        color: Theme.cardBg

        // what was typed, at the top of the list in a well of its own, as wide and tall as an
        // entry: "Search..." until then
        Rectangle {
            id: search

            x: 4
            y: 4
            width: parent.width - 18
            height: 28
            radius: Theme.smallRadius
            color: Theme.panelBg

            Icon {
                id: searchIcon

                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: 8
                text: Icons.search
                color: root.query === "" ? Theme.dimText : Theme.accent
            }

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: searchIcon.right
                anchors.leftMargin: 8
                anchors.right: parent.right
                anchors.rightMargin: 8
                text: root.query === "" ? "Search..." : root.shown.length > 0 ? root.query : `${root.query}: no font has this in its name`
                color: root.query === "" ? Theme.dimText : root.shown.length > 0 ? Theme.foreground : Theme.orange
                elide: Text.ElideRight
            }
        }

        ListView {
            id: list

            anchors.top: search.bottom
            anchors.topMargin: 4
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 4
            visible: root.shown.length > 0
            clip: true
            model: root.shown
            boundsBehavior: Flickable.StopAtBounds
            currentIndex: root.shown.indexOf(root.value)
            onVisibleChanged: if (visible) positionViewAtIndex(Math.max(0, currentIndex), ListView.Center)

            delegate: MouseArea {
                id: entry

                required property string modelData
                required property int index

                width: list.width - 10
                height: 28
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.pick(modelData)

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.smallRadius
                    color: entry.modelData === root.value ? Theme.selectedFill : entry.containsMouse || (entry.index === root.cursor && button.activeFocus) ? Theme.hoverBg : "transparent"
                }

                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 8
                    width: parent.width - 16
                    text: root.sample ? `${entry.modelData}   ${root.sample}` : entry.modelData
                    color: entry.modelData === root.value ? Theme.accent : Theme.foreground
                    font.family: entry.modelData
                    elide: Text.ElideRight
                }
            }
        }

        ScrollBar {
            flick: list
        }
    }
}
