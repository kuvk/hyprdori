import QtQuick
import Quickshell
import qs.config
import qs.services

// Bar item. With `indicator`, an open dropdown (`active`) shows an animated
// accent line underneath. Hovering for a moment shows `tooltip` (one line per
// "\n"). While its dropdown is open, the dropdown follows it when the bar's layout
// moves it (the drawer sliding, a player's title changing length, a module revealed).
MouseArea {
    id: root

    default property alias content: row.data
    property bool active: false
    property bool indicator: true
    property string tooltip: ""
    // the space on each side of the content (the bar's icons on the right use less)
    property real sidePadding: Theme.barPadding

    implicitWidth: row.implicitWidth + sidePadding * 2
    implicitHeight: Theme.barHeight
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    // left clicks; a module with right or middle click actions takes those buttons too
    acceptedButtons: Qt.LeftButton

    onContainsMouseChanged: {
        if (containsMouse) {
            tooltipDelay.restart();
        } else {
            tooltipDelay.stop();
            Panels.hideTooltip();
        }
    }
    onPressed: {
        tooltipDelay.stop();
        Panels.hideTooltip();
    }
    // Keep a visible tooltip in sync with the value it shows
    onTooltipChanged: if (containsMouse && Panels.tooltip !== "") showTooltip()

    // Its middle in its window while active: every position on the way up is read, so a change
    // in any of them updates it (inactive, it follows nothing and costs nothing)
    readonly property real windowCenter: {
        if (!active)
            return 0;
        let x = width / 2;
        for (let item = root; item; item = item.parent)
            x += item.x;
        return x;
    }

    // the open dropdown is this one's: centered under it again (Dropdown keeps it on the screen)
    function follow(): void {
        if (active && Panels.dropdown !== "" && Panels.dropdownScreen === QsWindow.window?.screen)
            Panels.dropdownX = windowCenter + Theme.barMargin;
    }

    onWindowCenterChanged: follow()
    Component.onCompleted: follow()

    function showTooltip(): void {
        if (tooltip === "" || Panels.dropdown !== "")
            return;
        const pos = mapToItem(null, width / 2, 0);
        Panels.showTooltip(tooltip, QsWindow.window?.screen ?? null, pos.x + Theme.barMargin);
    }

    Timer {
        id: tooltipDelay

        interval: 450
        onTriggered: root.showTooltip()
    }

    Row {
        id: row

        anchors.centerIn: parent
        spacing: Theme.barSpacing
    }

    // Open dropdown
    Rectangle {
        visible: root.indicator
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 2
        height: 2
        radius: 1
        color: Theme.accent
        width: root.active ? row.implicitWidth + 10 : 0

        Behavior on width {
            NumberAnimation {
                duration: Theme.animDuration * 1.6
                easing.type: Easing.OutCubic
            }
        }
    }
}
