pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// The laptop's graphics mode and its GPUs, through Cardwire (hyprdori-gpu-mode): Eco (apps can't
// open the NVIDIA card) or Hybrid. One `hyprdori-gpu-mode watch` for the whole shell reports the
// state at start and again at each change Cardwire announces on D-Bus (the mode, the card waking
// or sleeping); it sleeps in between, no timer. Without Cardwire it reports no modes and ends.
Singleton {
    id: root

    readonly property string script: Quickshell.env("HOME") + "/.local/bin/hyprdori-gpu-mode"

    // "eco", "hybrid", or "" without Cardwire
    property string mode: ""
    property var modes: []
    // { id, name, discrete, default, blocked, power ("D0", "D3cold", ...) } for each GPU
    property var gpus: []
    // Hyprland has the NVIDIA card open: monitors on its ports work (it picks GPUs at login)
    property bool desktop: false
    readonly property bool available: modes.length > 0

    // The card apps offload to: discrete, not the one driving the built-in screen
    readonly property var dgpu: {
        for (let i = 0; i < gpus.length; i++) {
            if (gpus[i].discrete && !gpus[i].default)
                return gpus[i];
        }
        return null;
    }
    // "running" (awake), "suspended" (asleep in Hybrid), "disabled" (asleep in Eco)
    readonly property string state: {
        if (!dgpu)
            return "";
        if (dgpu.power === "D0")
            return "running";
        return mode === "eco" ? "disabled" : "suspended";
    }

    // A notification each time the card's state changes (running, suspended, disabled), mode
    // switches included: one card, replaced in place (notify-send's id, kept from the last one), so
    // the list doesn't fill up. Not at start. A state is notified once it has held for `settle`
    // ms, and only if it differs from the one notified last: a card woken for a moment by a probe
    // (gpu-screen-recorder starting, a monitor reading the GPUs), even in Eco, sends none; the
    // bar's icon still shows it. One short notify-send per change; Cardwire's signal says when,
    // nothing is polled here.
    readonly property int settle: 3000
    property string notifiedState: ""
    property string notifyId: ""

    onStateChanged: {
        if (state === "")
            return;
        if (notifiedState === "")
            notifiedState = state;
        else
            settleTimer.restart();
    }

    Timer {
        id: settleTimer

        interval: root.settle
        onTriggered: {
            if (root.state !== "" && root.state !== root.notifiedState)
                root.notifyState();
        }
    }

    // A change while the last one is still being sent waits for it (its id is needed to replace)
    function notifyState(): void {
        if (notifier.running)
            return;
        notifiedState = state;
        notifier.sent = state;
        notifier.command = [Quickshell.env("HOME") + "/.local/bin/hyprdori-notify", "graphics", "dGPU " + state, "", "-p"].concat(notifyId ? ["-r", notifyId] : []);
        notifier.running = true;
    }

    Process {
        id: notifier

        property string sent: ""

        // the state changed while this was sent: notified now, unless it's still settling
        onExited: {
            if (root.state !== "" && root.state !== sent && !settleTimer.running)
                root.notifyState();
        }
        stdout: StdioCollector {
            onStreamFinished: {
                const id = text.trim();
                if (/^[0-9]+$/.test(id))
                    root.notifyId = id;
            }
        }
    }

    function label(name: string): string {
        return name === "eco" ? "Eco" : name === "hybrid" ? "Hybrid" : name;
    }
    readonly property string modeLabel: label(mode)
    readonly property string tooltip: `Mode: ${modeLabel}\ndGPU: ${state}`

    function setMode(name: string): void {
        if (name !== mode)
            System.launch([root.script, name]);
    }

    // ROG Control Center is installed (an ASUS laptop): the dropdown links to it. Asked once.
    property bool rogControl: false

    Process {
        running: true
        command: ["sh", "-c", "command -v rog-control-center"]
        onExited: code => root.rogControl = code === 0
    }

    // What has the card open, asked when the dropdown opens: a name each
    property var users: []

    function refreshUsers(): void {
        usersProc.running = true;
    }

    Process {
        id: usersProc

        command: [root.script, "users"]
        stdout: StdioCollector {
            onStreamFinished: root.users = text.split("\n").filter(s => s !== "")
        }
    }

    Process {
        id: watcher

        command: [root.script, "watch"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                try {
                    const s = JSON.parse(line);
                    root.gpus = s.gpus;
                    root.desktop = s.desktop;
                    root.modes = s.modes;
                    root.mode = s.mode;
                } catch (e) {}
            }
        }
        // ends by itself without Cardwire; otherwise started again a moment later
        onExited: code => {
            if (root.available)
                restart.start();
        }
    }

    Timer {
        id: restart

        interval: 5000
        onTriggered: watcher.running = true
    }
}
