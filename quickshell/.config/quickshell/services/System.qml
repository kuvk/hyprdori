pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.config

// Small bits of system state driven by Hyprdori's commands in ~/.local/bin
Singleton {
    id: root

    readonly property string scripts: Quickshell.env("HOME") + "/.local/bin/"

    property bool nightlight: false
    // Holds idle off: no idle lock or sleep (services/Idle.qml)
    property bool stayAwake: false
    // Mode: "default" or "game" (hyprdori-mode reports it over IPC)
    property string mode: "default"
    readonly property bool gamemode: mode !== "default"
    // For the bar's tooltip
    readonly property string modeLabel: gamemode ? "Game on" : "Game off"
    // Stay Awake was switched on by Game mode, so leaving it switches it off
    property bool awakeForGamemode: false
    // A screen recording runs (hyprdori-record reports it over IPC): the bar's red dot
    property bool recording: false
    // A screenshot is being taken, from the start until it's saved or cancelled (hyprdori-screenshot
    // reports it over IPC): the bar's screenshot icon in the text color
    property bool screenshotting: false
    // the selection being recorded, "X Y W H" in the layout's coordinates (hyprdori-record region
    // reports it): RecordFrame draws a frame around it; "" for none
    property string recordFrame: ""
    onRecordingChanged: if (!recording) recordFrame = ""
    // Something is playing: idle is held off too
    readonly property bool mediaPlaying: Media.players.some(p => p.isPlaying)

    // Game mode makes the bar full width; SUPER+SHIFT+B can
    // still float it, returning to Default restores it to how it was set last
    property var floatingBeforeGame: null

    function setMode(name: string): void {
        const on = name !== "default";
        if (on && !gamemode) {
            floatingBeforeGame = Config.barFloating;
            Config.barFloating = false;
        } else if (!on && gamemode && floatingBeforeGame !== null) {
            Config.barFloating = floatingBeforeGame;
            floatingBeforeGame = null;
        }
        mode = name;
        if (name === "game" && !stayAwake) {
            stayAwake = true;
            awakeForGamemode = true;
        } else if (name !== "game" && awakeForGamemode) {
            stayAwake = false;
            awakeForGamemode = false;
        }
        Hypr.applyLook();
    }

    // Spotify's theme (hyprdori-spicetify): set up as soon as Spotify closes, once it has run
    // with an account logged in; it waits for Spotify to exit, and does nothing once done
    readonly property bool spotifyOpen: ToplevelManager.toplevels.values.some(t => (t.appId ?? "").toLowerCase() === "spotify")
    onSpotifyOpenChanged: {
        if (!spotifyOpen)
            root.launch([Quickshell.env("HOME") + "/.local/bin/hyprdori-spicetify", "--wait"]);
    }

    // Firefox's, Zen's and Thunderbird's colors (hyprdori-mozilla-theme): a profile made since
    // login is set up when the app's last window closes, so its next start is in the theme's
    // colors without waiting for the next login or theme switch; nothing to do once set up
    readonly property bool mozillaOpen: ToplevelManager.toplevels.values.some(t => /^(firefox|zen|thunderbird)$/i.test(t.appId ?? ""))
    onMozillaOpenChanged: {
        if (!mozillaOpen)
            root.launch([Quickshell.env("HOME") + "/.local/bin/hyprdori-mozilla-theme"]);
    }

    // Updates the weekly check found (hyprdori-update --notify keeps the count in
    // ~/.local/state/hyprdori/updates-waiting until they're installed): the update button's dot
    property int updatesWaiting: 0

    FileView {
        path: `${Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state"}/hyprdori/updates-waiting`
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.updatesWaiting = parseInt(text().trim()) || 0
        onLoadFailed: root.updatesWaiting = 0
    }

    // The update window: the full system or the boot screens (hyprdori-update --window)
    function showUpdate(): void {
        Panels.closeAll();
        root.launch([Quickshell.env("HOME") + "/.local/bin/hyprdori-update", "--window"]);
    }

    // Manage WebApps: list, install or uninstall web apps (hyprdori-webapp --window)
    function showWebapp(): void {
        Panels.closeAll();
        root.launch([Quickshell.env("HOME") + "/.local/bin/hyprdori-webapp", "--window"]);
    }

    // System Information: fastfetch in a kitty window (hyprdori-sysinfo), opened or closed
    function showSysinfo(): void {
        Panels.closeAll();
        root.launch([Quickshell.env("HOME") + "/.local/bin/hyprdori-sysinfo"]);
    }
    property bool hasBrightness: false
    property real brightness: 0

    function refresh(): void {
        statusProc.running = true;
        brightnessProc.running = true;
    }

    function inNightlightHours(): bool {
        const minutes = value => {
            const [h, m] = value.split(":").map(Number);
            return h * 60 + m;
        };
        const d = new Date();
        const now = d.getHours() * 60 + d.getMinutes();
        const start = minutes(Config.nightlightStart);
        const end = minutes(Config.nightlightEnd);
        return start <= end ? now >= start && now < end : now >= start || now < end;
    }

    // Night light schedule: acts only when the hours start or end, so a manual
    // toggle holds until then. On startup it only turns on, never off.
    property var wasInNightlightHours: null

    function checkNightlightSchedule(): void {
        if (!Config.nightlightSchedule) {
            wasInNightlightHours = null;
            return;
        }
        const inHours = inNightlightHours();
        if (inHours !== wasInNightlightHours && (inHours || wasInNightlightHours !== null)) {
            root.launch([scripts + "hyprdori-nightlight", inHours ? "on" : "off"]);
            nightlight = inHours;
            delayedRefresh.restart();
        }
        wasInNightlightHours = inHours;
    }

    Connections {
        target: Config

        function onNightlightScheduleChanged(): void {
            root.checkNightlightSchedule();
        }

        function onNightlightStartChanged(): void {
            root.checkNightlightSchedule();
        }

        function onNightlightEndChanged(): void {
            root.checkNightlightSchedule();
        }
    }

    Timer {
        interval: 30 * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            root.checkNightlightSchedule();
            statusProc.running = true;
        }
    }

    function toggleNightlight(): void {
        root.launch([scripts + "hyprdori-nightlight"]);
        nightlight = !nightlight;
        delayedRefresh.restart();
    }

    function stopRecording(): void {
        root.launch([scripts + "hyprdori-record", "stop"]);
    }

    // a screenshot of "output", "window" or "region" (hyprdori-screenshot)
    function screenshot(kind: string): void {
        root.launch([scripts + "hyprdori-screenshot", kind]);
    }

    // a recording of "output", "window" or "region", picked as for a screenshot (hyprdori-record)
    function record(kind: string): void {
        root.launch([scripts + "hyprdori-record", kind]);
    }

    // Game mode on or off; the script reports back through `qs ipc call theme mode`
    function toggleMode(): void {
        root.launch([scripts + "hyprdori-mode", "game"]);
    }

    function setBrightness(value: real): void {
        const pct = Math.round(Math.max(0.01, Math.min(1, value)) * 100);
        brightness = pct / 100;
        Quickshell.execDetached(["brightnessctl", "-q", "s", `${pct}%`]);
    }

    // Shared by the power menu and the control center. `key` is the power
    // menu shortcut, `color` a Theme color name.
    readonly property var sessionActions: [
        { id: "lock", label: "Lock", icon: Icons.lock, key: "l", color: "green" },
        { id: "suspend", label: "Sleep", icon: Icons.bed, key: "u", color: "orange" },
        { id: "logout", label: "Log out", icon: Icons.signOut, key: "e", color: "cyan" },
        { id: "reboot", label: "Reboot", icon: Icons.reboot, key: "r", color: "magenta" },
        { id: "shutdown", label: "Shut down", icon: Icons.power, key: "s", color: "red" }
    ]

    function runAction(id: string): void {
        switch (id) {
        case "lock":
            Lock.lock();
            break;
        case "suspend":
            // hyprdori-sleep-lock locks before sleeping
            Quickshell.execDetached(["systemctl", "suspend"]);
            break;
        // hyprdori-session asks every app to close, and ends the session once all have; an app
        // still open (asking about unsaved work) cancels it, with a notification
        case "logout":
        case "reboot":
        case "shutdown":
            root.launch([scripts + "hyprdori-session", id]);
            break;
        }
    }

    function run(cmd: var): void {
        Quickshell.execDetached(cmd);
    }

    // A Hyprdori command started and left to run: its output goes to the journal under its name
    // (journalctl -t hyprdori-NAME), stdout as information, stderr as a warning; the shell's
    // own would lose it. systemd-cat takes the command's place once it has connected it.
    function launch(cmd: var): void {
        const name = cmd[0].split("/").pop();
        Quickshell.execDetached(["systemd-cat", "-t", name, "--stderr-priority=warning"].concat(cmd));
    }

    Component.onCompleted: refresh()

    Timer {
        id: delayedRefresh

        interval: 800
        onTriggered: root.refresh()
    }

    Process {
        id: statusProc

        command: ["sh", "-c", "pgrep -x hyprsunset >/dev/null && echo nightlight; f=${XDG_RUNTIME_DIR:-/tmp}/hyprdori-mode; test -e \"$f\" && echo \"mode:$(cat \"$f\")\"; \"$HOME/.local/bin/hyprdori-record\" status; true"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.nightlight = text.includes("nightlight");
                const found = text.match(/mode:(\w*)/);
                root.mode = found ? "game" : "default";
                // a recording that started before the shell did
                root.recording = /^recording$/m.test(text);
            }
        }
    }

    Process {
        id: brightnessProc

        // intel_backlight,backlight,12000,50%,24000
        command: ["brightnessctl", "-m", "-c", "backlight"]
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim().split(",");
                root.hasBrightness = f.length >= 5;
                if (root.hasBrightness)
                    root.brightness = parseInt(f[2]) / parseInt(f[4]);
            }
        }
    }
}
