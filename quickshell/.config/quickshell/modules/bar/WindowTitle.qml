import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import qs.config
import qs.components
import qs.services

// Name of the focused app, shown on the focused monitor
Row {
    id: root

    required property ShellScreen screen

    readonly property Toplevel toplevel: ToplevelManager.activeToplevel
    // The shell's own windows all have Quickshell's app id, and the script windows
    // (hyprdori-present window: kitty) all have hyprdori-window: show their title and a
    // matching icon instead of "Quickshell" or "hyprdori-window"
    readonly property bool shellWindow: toplevel?.appId === "org.quickshell" || toplevel?.appId === "hyprdori-window"
    readonly property var shellIcons: ({
            "Settings": Icons.cog,
            "Keybindings": Icons.keyboard,
            "System Information": Icons.info,
            "Update": Icons.update,
            "Manage WebApps": Icons.web,
            "Wallpaper generator": Icons.image,
            "Boot screens": Icons.reboot
        })
    readonly property var entry: toplevel && !shellWindow ? DesktopEntries.heuristicLookup(toplevel.appId) : null
    // Hyprland's view of the same window: a workspace with no windows leaves the last one
    // activated, so the title shows only while its window is on the workspace in view (or on a
    // special workspace, shown over it while that window has focus)
    readonly property HyprlandToplevel hyprWindow: Hyprland.activeToplevel
    readonly property bool inView: {
        const ws = hyprWindow?.workspace;
        if (!hyprWindow)
            return false;
        return !ws || ws === Hyprland.focusedWorkspace || ws.name.startsWith("special");
    }

    property bool shown: true

    visible: shown && toplevel !== null && toplevel.activated && inView && Hyprland.focusedMonitor?.name === screen?.name
    spacing: Theme.barTitleSpacing
    leftPadding: Theme.barTitleSpacing

    IconImage {
        anchors.verticalCenter: parent.verticalCenter
        implicitSize: Theme.iconSize
        source: root.shellWindow ? "" : Apps.iconSource(root.entry?.icon ?? "", "")
        visible: source != ""
    }

    Icon {
        font.pixelSize: Theme.barIconSize
        anchors.verticalCenter: parent.verticalCenter
        visible: root.shellWindow
        text: root.shellIcons[root.toplevel?.title] ?? Distro.logo
        color: Theme.accent
    }

    BarText {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, Theme.barWindowTitleWidth)
        text: root.shellWindow ? (root.toplevel?.title ?? "") : (root.entry?.name || root.toplevel?.appId || root.toplevel?.title || "")
        // the clock's color
        color: Theme.foreground
    }
}
