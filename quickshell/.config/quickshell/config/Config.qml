pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// User preferences, edited in the Settings window (gear in the control
// center) and saved to ~/.local/state/quickshell/.../settings.json.
Singleton {
    id: root

    // The aliases follow the Settings pages and their sections.

    // Style > System: what the shell and Hyprland share
    // per theme, another of its colors as the accent: { "catppuccin": "magenta" }, read by hyprdori-theme-set
    property alias accentOverrides: adapter.accentOverrides
    // the theme's background on the desktop, redrawn on theme change; set by the wallpaper picker
    property alias wallpaperFollowsTheme: adapter.wallpaperFollowsTheme
    property alias radius: adapter.radius
    property alias borderWidth: adapter.borderWidth
    // read by hyprdori-theme-set, like the fonts and colors
    property alias cursorTheme: adapter.cursorTheme
    property alias cursorSize: adapter.cursorSize
    property alias iconTheme: adapter.iconTheme
    // Hyprland's blur in Default (Game mode has none); services/Hypr.qml
    property alias blur: adapter.blur
    property alias animations: adapter.animations
    property alias windowButtons: adapter.windowButtons

    // Style > Shell
    property alias barOpacity: adapter.barOpacity
    property alias shellOpacity: adapter.shellOpacity
    // seconds a popup stays up; critical ones stay until closed
    property alias notificationTimeout: adapter.notificationTimeout

    // Style > Hyprland: windows in Default (fullscreen ones stay opaque), gaps in Default and in
    // Game mode
    property alias activeOpacity: adapter.activeOpacity
    property alias inactiveOpacity: adapter.inactiveOpacity
    property alias gapsIn: adapter.gapsIn
    property alias gapsOut: adapter.gapsOut
    property alias gameGapsIn: adapter.gameGapsIn
    property alias gameGapsOut: adapter.gameGapsOut

    // Style > Lock screen, also the login screen's (hyprdori-theme-set --login); the colors are
    // the theme's
    // the background: the theme's own (Theme.backgroundImage) until an image is chosen
    property alias lockFollowsTheme: adapter.lockFollowsTheme
    property alias lockImage: adapter.lockImage
    property alias lockAvatar: adapter.lockAvatar
    // the password field's corners, also on the login and boot screens, and the login screen's buttons
    // percent, to a tenth
    property alias lockInputOpacity: adapter.lockInputOpacity
    // the login screen's power buttons
    property alias lockPowerOpacity: adapter.lockPowerOpacity

    // Fonts (hyprdori-theme-set --fonts): the monospace font, the terminals'; the display font for
    // the shell's, Hyprland's, the login screen's and apps' text. monoOnly puts the monospace font
    // in the shell, Hyprland and the login screen too, never in apps
    property alias font: adapter.font
    property alias displayFont: adapter.displayFont
    property alias monoOnly: adapter.monoOnly
    property alias fontHinting: adapter.fontHinting
    property alias fontAntialiasing: adapter.fontAntialiasing

    // Bar > General
    // margins around the bar and rounded corners
    property alias barFloating: adapter.barFloating
    property alias barMargin: adapter.barMargin
    // no background at all, Bar opacity aside (not in Game mode)
    property alias barTransparent: adapter.barTransparent
    property alias clockFormat: adapter.clockFormat
    // empty: detect from IP (wttr.in)
    property alias weatherLocation: adapter.weatherLocation
    property alias weatherFahrenheit: adapter.weatherFahrenheit
    property alias trayMonochrome: adapter.trayMonochrome
    property alias trayTint: adapter.trayTint
    // tray apps whose icon colors carry meaning (the ROG dGPU state) stay original when
    // monochrome or tinted; comma separated
    property alias trayKeepColors: adapter.trayKeepColors
    property alias cava: adapter.cava
    property alias cavaBars: adapter.cavaBars

    // Bar > Modules, each module by its id in barModules:
    // Disabled: off on every monitor
    property alias barDisabled: adapter.barDisabled
    // Hidden: on the right, behind the tray's arrow; in the center, beside the clock while it's
    // hovered
    property alias barTucked: adapter.barTucked
    // Reveal when active: a hidden module with states (`reveals`) shows in the bar while on
    property alias barRevealActive: adapter.barRevealActive
    // Monitors: modules off per monitor, by its connector name ({ "HDMI-A-1": ["displays"] }); a
    // monitor not in it shows every module, and a choice stays while the monitor is unplugged
    property alias barHidden: adapter.barHidden
    // the order of the center's and the right side's modules, dragged in Settings
    // ({ "right": ["tray", "media", ...] }); a part not in it, or a module missing from its list,
    // keeps barModules' order. A right-side module with an active state can be dragged to the
    // center and back: the list it's in says its part (barSection).
    property alias barOrder: adapter.barOrder

    // Power & Sleep > Idle: minutes until the screen locks and the machine sleeps, 0 is never;
    // *Battery on battery (services/Idle.qml)
    property alias idleLock: adapter.idleLock
    property alias idleSuspend: adapter.idleSuspend
    property alias idleLockBattery: adapter.idleLockBattery
    property alias idleSuspendBattery: adapter.idleSuspendBattery

    // Screen > Night light
    property alias nightlightSchedule: adapter.nightlightSchedule
    // the schedule may cross midnight
    property alias nightlightStart: adapter.nightlightStart
    property alias nightlightEnd: adapter.nightlightEnd
    // kelvin, read by hyprdori-nightlight
    property alias nightlightTemperature: adapter.nightlightTemperature

    // Screen > Screen record, read by hyprdori-record when a recording starts: frames a second; the sound
    // besides the screen (both mixed into one track)
    property alias recordFps: adapter.recordFps
    property alias recordDesktopAudio: adapter.recordDesktopAudio
    property alias recordMicrophone: adapter.recordMicrophone

    // In the bar's order, left to right, by the part of the bar they're in. `hides`: it can be
    // Hidden; `reveals`: it has an active state (Bar.isActive), so it can be revealed while
    // active. `arrow`: the hidden modules' arrow, which only moves: those hidden before it slide
    // out to its left, those after it to its right
    readonly property var barModules: [
        { id: "launcher", label: "App launcher", section: "left" },
        { id: "workspaces", label: "Workspaces", section: "left" },
        { id: "windowTitle", label: "Window title", section: "left" },
        { id: "layout", label: "Keyboard layout", section: "center", hides: true, reveals: true },
        { id: "clock", label: "Clock", section: "center" },
        { id: "weather", label: "Weather", section: "center", hides: true },
        { id: "media", label: "Media player", section: "right", hides: true, reveals: true },
        { id: "arrow", label: "Hidden icons arrow", section: "right", arrow: true },
        { id: "tray", label: "System tray", section: "right", hides: true },
        { id: "screenshot", label: "Screenshot", section: "right", hides: true, reveals: true },
        { id: "recording", label: "Screen recording", section: "right", hides: true, reveals: true },
        { id: "stayAwake", label: "Stay Awake", section: "right", hides: true, reveals: true },
        { id: "workGame", label: "Game", section: "right", hides: true, reveals: true },
        { id: "graphics", label: "Graphics mode", section: "right", hides: true, reveals: true },
        { id: "audio", label: "Volume", section: "right", hides: true, reveals: true },
        { id: "bluetooth", label: "Bluetooth", section: "right", hides: true, reveals: true },
        { id: "network", label: "Network", section: "right", hides: true, reveals: true },
        { id: "battery", label: "Battery", section: "right", hides: true },
        { id: "displays", label: "Displays", section: "right", hides: true },
        { id: "controlCenter", label: "Control Center", section: "right", hides: true },
        { id: "power", label: "Power menu", section: "right", hides: true }
    ]

    // Enabled, and on for the monitor
    function barShows(monitor: string, id: string): bool {
        return !barDisabled.includes(id) && !(barHidden[monitor] ?? []).includes(id);
    }

    // A part's modules ("left", "center", "right") in the bar's order: barOrder's. One it doesn't
    // name (new since the order was saved) goes just before the next one in barModules' order
    // that it does name, or at the end.
    function barOrdered(section: string): var {
        const all = barModules.filter(m => barSection(m.id) === section);
        const saved = barOrder[section] ?? [];
        const rank = m => {
            const i = all.indexOf(m);
            if (saved.includes(m.id))
                return saved.indexOf(m.id);
            const next = all.slice(i + 1).find(n => saved.includes(n.id));
            return next ? saved.indexOf(next.id) - 0.5 + i * 0.001 : saved.length + i;
        };
        return all.slice().sort((a, b) => rank(a) - rank(b));
    }

    function setBarOrder(section: string, ids: var): void {
        const all = Object.assign({}, barOrder);
        all[section] = ids;
        barOrder = all;
    }

    // The part of the bar a module is in: the center's or the right side's list in barOrder holds
    // it (one dragged from the right to the center), or its own
    function barSection(id: string): string {
        for (const section of ["center", "right"])
            if ((barOrder[section] ?? []).includes(id))
                return section;
        return barModules.find(m => m.id === id)?.section ?? "";
    }

    // It can be dragged between the right side and the center: a right-side module with an active
    // state
    function barMovable(id: string): bool {
        const m = barModules.find(n => n.id === id);
        return (m?.section === "right" && m?.reveals) ?? false;
    }

    // Moves a module to `index` in a part's order, out of the other part's if it was there
    function moveBarModule(id: string, section: string, index: int): void {
        const all = Object.assign({}, barOrder);
        for (const other of ["center", "right"])
            all[other] = barOrdered(other).map(m => m.id).filter(m => m !== id);
        all[section].splice(index, 0, id);
        barOrder = all;
    }

    // Adds or removes a module in barDisabled, barTucked or barRevealActive
    function setBarList(name: string, id: string, on: bool): void {
        const list = root[name].filter(m => m !== id);
        if (on)
            list.push(id);
        root[name] = list;
    }

    function setBarModule(monitor: string, id: string, shown: bool): void {
        const all = Object.assign({}, barHidden);
        const list = (all[monitor] ?? []).filter(m => m !== id);
        if (!shown)
            list.push(id);
        if (list.length > 0)
            all[monitor] = list;
        else
            delete all[monitor];
        barHidden = all;
    }

    // How often the weather refreshes
    readonly property int weatherInterval: 30 * 60 * 1000

    // settings.json has loaded (or can't be, or there is no defaults.json to write it from):
    // the bars wait for it. Made with the starting values below, a bar would change its
    // margins a moment after it first appears, and Quickshell can drop that change.
    property bool ready: false

    // Reset (and a first start): defaults.json, saved with "Save as defaults", written in one
    // go (setting values one at a time saves after each, and the reload that causes can undo
    // the later ones). Without it the settings keep their starting values below.
    function reset(): void {
        try {
            const saved = JSON.parse(defaultsFile.text());
            saved.version = root.version;
            settingsFile.setText(JSON.stringify(saved, null, 2) + "\n");
        } catch (e) {
            console.warn("Config: no usable defaults.json; keeping the built-in defaults", e);
            root.ready = true;
        }
    }

    // Current settings become what Reset (and a first start) applies
    function saveDefaults(): void {
        const current = JSON.parse(settingsFile.text());
        delete current.version;
        defaultsFile.setText(JSON.stringify(current, null, 2) + "\n");
    }

    // Bump when defaults change; older settings files are reset once
    readonly property int version: 2

    FileView {
        id: defaultsFile

        path: Quickshell.shellPath("config/defaults.json")
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
    }

    FileView {
        id: settingsFile

        path: Quickshell.statePath("settings.json")
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoaded: {
            if (adapter.version < root.version)
                root.reset();
            else
                root.ready = true;
        }
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                root.reset();
            else
                root.ready = true;
        }

        JsonAdapter {
            id: adapter

            property int version: 0
            // The settings, by Settings page, with their built-in defaults (defaults.json overrides them)

            // Style > System
            property var accentOverrides: ({})
            property bool wallpaperFollowsTheme: true
            property int radius: 6
            property int borderWidth: 2
            property string cursorTheme: "Adwaita"
            property int cursorSize: 24
            property string iconTheme: "Papirus"
            property bool blur: true
            property bool animations: true
            property bool windowButtons: false

            // Style > Shell
            property real barOpacity: 0.98
            property real shellOpacity: 0.98
            property int notificationTimeout: 5

            // Style > Hyprland
            property real activeOpacity: 0.98
            property real inactiveOpacity: 0.956
            property int gapsIn: 5
            property int gapsOut: 10
            property int gameGapsIn: 0
            property int gameGapsOut: 0

            // Style > Lock screen
            property bool lockFollowsTheme: true
            property string lockImage: ""
            property bool lockAvatar: false
            property real lockInputOpacity: 75
            property real lockPowerOpacity: 85

            // Fonts
            property string font: "JetBrainsMono Nerd Font"
            property string displayFont: "Adwaita Sans"
            property bool monoOnly: false
            property string fontHinting: "slight"
            property string fontAntialiasing: "rgba"

            // Bar > General
            property bool barFloating: false
            property int barMargin: 4
            property bool barTransparent: false
            property string clockFormat: "dddd HH:mm"
            property string weatherLocation: ""
            property bool weatherFahrenheit: false
            property bool trayMonochrome: false
            property bool trayTint: false
            property string trayKeepColors: ""
            property bool cava: true
            property int cavaBars: 40

            // Bar > Modules (the per-monitor choices kept their name from before the Hidden toggle)
            property var barDisabled: []
            property var barTucked: ["tray", "layout", "graphics", "stayAwake", "workGame", "screenshot", "recording"]
            property var barRevealActive: ["layout", "media", "graphics", "stayAwake", "workGame", "screenshot", "recording"]
            property var barHidden: ({})
            property var barOrder: ({ "center": ["screenshot", "recording", "stayAwake", "layout", "clock", "weather"], "right": ["media", "arrow", "tray", "workGame", "graphics", "audio", "bluetooth", "network", "battery", "displays", "controlCenter", "power"] })

            // Power & Sleep > Idle
            property int idleLock: 5
            property int idleSuspend: 20
            property int idleLockBattery: 3
            property int idleSuspendBattery: 5

            // Screen > Night light
            property bool nightlightSchedule: false
            property string nightlightStart: "20:00"
            property string nightlightEnd: "07:00"
            property int nightlightTemperature: 4500

            // Screen > Screen record
            property int recordFps: 30
            property bool recordDesktopAudio: false
            property bool recordMicrophone: false
        }
    }
}
