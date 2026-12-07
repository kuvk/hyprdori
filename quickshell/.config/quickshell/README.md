# The shell

Hyprdori's desktop shell: one Quickshell process (`shell.qml`) for the bar, dropdowns,
notifications, launchers, the Control Center, the lock screen and Settings.

- `config/`: the singletons every part reads (`Theme`, `Config`, `Icons`) and `defaults.json`
- `services/`: shared state (audio, network, panels, Hyprland, ...), loaded when first used
- `components/`: the shared widgets, one per look
- `modules/<feature>/`: each part of the shell
- `Ipc.qml`: every `qs ipc call` the shell answers

How it works, where to change what, and every IPC call: [docs/shell.md](../../../docs/shell.md). The
look's standards and the shared components: [docs/design.md](../../../docs/design.md).
