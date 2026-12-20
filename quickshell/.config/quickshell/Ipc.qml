import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.services

// Every `qs ipc call <target> <function> [args]` command (keybindings in hypr/configs/
// bindings.lua and the scripts use them). Here rather than in each service: services are
// created on first use, and a command must exist from the start.
Scope {
    id: root

    // the OSD line for a wallpaper set through `wallpaper apply`, shown once its switch is revealed
    property string wallpaperMessage: ""

    Connections {
        target: SwitchFx

        function onPhaseChanged(): void {
            if (SwitchFx.phase === "idle" && root.wallpaperMessage !== "") {
                Osd.message("image", root.wallpaperMessage, 0);
                root.wallpaperMessage = "";
            }
        }
    }

    IpcHandler {
        target: "clipboard"

        function toggle(): void {
            Panels.toggleClipboard();
        }
    }

    IpcHandler {
        target: "launcher"

        function toggle(): void {
            Panels.toggleLauncher("apps");
        }

        // the theme carousel
        function themes(): void {
            Panels.toggleThemes();
        }

        // the app menu dropdown with categories
        function menu(): void {
            Panels.toggleAppMenu();
        }
    }

    IpcHandler {
        target: "notifications"

        function toggle(): void {
            Panels.toggleControlCenter();
        }

        function clear(): void {
            Notifs.clearAll();
        }

        function dnd(enabled: bool): void {
            Notifs.dnd = enabled;
        }

        function toggleDnd(): void {
            Notifs.dnd = !Notifs.dnd;
        }
    }

    IpcHandler {
        target: "bar"

        // SUPER+SHIFT+B: full width / floating
        function floating(): void {
            Config.barFloating = !Config.barFloating;
        }

        // not "show": `qs ipc call bar show` would run qs's own `ipc show`
        function reveal(): void {
            Panels.barVisible = true;
        }

        function hide(): void {
            Panels.closeAll();
            Panels.barVisible = false;
        }

        function toggle(): void {
            Panels.barVisible = !Panels.barVisible;
        }
    }

    // hyprdori-screenshot, when a screenshot starts ("on") and when it's saved or cancelled ("off")
    IpcHandler {
        target: "screenshot"

        function state(on: string): void {
            System.screenshotting = on === "on";
        }
    }

    // hyprdori-record, when a recording starts ("on") and when it ends ("off")
    IpcHandler {
        target: "record"

        function state(on: string): void {
            System.recording = on === "on";
        }

        // the selection being recorded, "X Y W H"; framed until the recording stops
        function frame(geometry: string): void {
            System.recordFrame = geometry;
        }
    }

    IpcHandler {
        target: "theme"

        function reload(): void {
            Theme.reload();
        }

        // "default" or "game", from hyprdori-mode
        function mode(name: string): void {
            Theme.gamemode = name !== "default";
            System.setMode(name);
        }
    }

    // SUPER+`, the idle timer, and hyprdori-sleep-lock before every suspend
    IpcHandler {
        target: "lock"

        function lock(): void {
            Lock.lock();
        }

        function isLocked(): bool {
            return Lock.locked;
        }

        // { requested, secure }: hyprdori-sleep-lock waits for secure before letting the machine sleep
        function status(): string {
            return JSON.stringify({ requested: Lock.locked, secure: Lock.secure });
        }

        // after a wake (hyprdori-sleep-monitor): the lock screen takes the keys again
        function focus(): void {
            Lock.takeKeyboard();
        }
    }

    IpcHandler {
        target: "idle"

        // what idle is doing, and what holds it off
        function status(): string {
            return Idle.status();
        }
    }

    IpcHandler {
        target: "power"

        function toggle(): void {
            Panels.togglePowerMenu();
        }
    }

    IpcHandler {
        target: "displays"

        function toggle(): void {
            Panels.toggleDisplays();
        }
    }

    IpcHandler {
        target: "wallpaper"

        function static(): void {
            Panels.toggleWallpapers("static");
        }

        function live(): void {
            Panels.toggleWallpapers("live");
        }

        // SUPER+W: opens on static wallpapers, Tab switches to live
        function toggle(): void {
            Panels.toggleWallpapers(Panels.wallpapers !== "" ? Panels.wallpapers : "static");
        }

        // `hyprdori-wallpaper add` (swayimg's b and B): a static picture set as the picker sets
        // one, with its switch animation, then `message` on the OSD; monitor "" for every one.
        // Background follows the theme stays on only for the theme's own background everywhere.
        function apply(path: string, monitor: string, message: string): void {
            Config.wallpaperFollowsTheme = Config.wallpaperFollowsTheme && monitor === "" && path === Theme.backgroundImage;
            const cmd = [Quickshell.env("HOME") + "/.local/bin/hyprdori-wallpaper", "set", "static", path];
            if (monitor !== "")
                cmd.push(monitor);
            if (SwitchFx.run(cmd, 1, 100))
                root.wallpaperMessage = message;
            else if (message !== "")
                Osd.message("image", message, 0);
        }
    }

    IpcHandler {
        target: "settings"

        function toggle(): void {
            Panels.toggleSettings();
        }

        // a page by its sidebar id: style, fonts, bar, displays, power, screen
        function open(page: string): void {
            Panels.openSettings(page);
        }
    }

    IpcHandler {
        target: "themes"

        function toggle(): void {
            Panels.toggleThemes();
        }
    }

    IpcHandler {
        target: "sysinfo"

        function toggle(): void {
            System.showSysinfo();
        }
    }

    IpcHandler {
        target: "keybinds"

        function toggle(): void {
            Panels.toggleKeybinds();
        }
    }

    IpcHandler {
        target: "osd"

        // a line on the on-screen display (hyprdori-osd): an icon's name in Icons, the text,
        // and how long in ms (0: the usual)
        // (not "show": qs ipc takes that word for its own command)
        function message(icon: string, text: string, ms: int): void {
            Osd.message(icon, text, ms);
        }
    }

    IpcHandler {
        target: "panels"

        function close(): void {
            Panels.closeAll();
        }
    }
}
