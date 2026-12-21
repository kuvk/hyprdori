# The shell (Quickshell)

Bar, notifications, launchers, panels and settings for Hyprland. The look follows the system theme
([theming.md](theming.md)). Paths are inside `quickshell/.config/quickshell/`
(`~/.config/quickshell/` once stowed).

## Packages

`install.sh` installs everything the shell needs from `[core]` in `packages/system.conf` (see
"Quickshell, and the services it talks to" and "Commands the shell and scripts run"). To install by
hand:

```sh
awk '{ sub(/#.*/, ""); gsub(/[[:space:]]/, "") } /^\[/ { s = $0; next } s == "[core]" && $0 != ""' \
  <repo>/packages/system.conf | xargs paru -S --needed
```

Brightness of external monitors over DDC/CI also needs `ddcutil` and `sudo usermod -aG i2c "$USER"`,
then log in again.

Needs Quickshell 0.2 or newer. No other notification daemon may run: only one can own the D-Bus
name.

## What's in it

<!-- prettier-ignore -->
| Part | File | Opens with |
|---|---|---|
| Top bar (one per monitor), tooltips on hover; the status icons on the right in slots of one width, so an open dropdown's underline is the same under each. The center and the right side in the order dragged in Settings > Bar > Modules. In the center the clock exactly in the middle, the keyboard layout, the weather and any module dragged there from the right side on either side of it (the layout left, the weather right to start with); their icons a step smaller than the right side's (`Theme.barSmallIconSize`), the layout's text muted while it's hidden (in the text color in the bar or revealed while active); while Hidden they slide out from the clock while it or they are hovered, and stay while a dropdown of theirs is open; beside a clock that isn't shown, they show | `modules/bar/Bar.qml`, `modules/bar/ModuleSlot.qml` (a module of the center or the right side; on the right one in the bar and one in the arrow's drawer) | starts with `qs`; `SUPER+CTRL+B` hides/shows it, `SUPER+SHIFT+B` floats it |
| Clock and calendar (week numbers, scroll for months) | `modules/dropdowns/CalendarDropdown.qml` | click the clock |
| Weather (wttr.in), fetched every `weatherInterval`; without it yet, fetched again when a connection comes up or reaches the internet, and every minute. In the bar always, dimmed with "–°" until the first fetch. The dropdown's footer: "Last updated HH:mm" on the left, a link on the right that fetches it now (`wttr.in`; "Try Again" before the first fetch) | `services/Weather.qml`, `modules/dropdowns/WeatherDropdown.qml` | click the temperature |
| Network: the connection with ping, packet loss, throughput, IP and gateway (click to copy); DNS ("DNS: Encrypted" over TLS); VPNs (import WireGuard `.conf` from `~/.config/wireguard` or `~/Downloads`); wired ports with a cable; the Wi-Fi networks, listed as Connected, Known and Other, the connected one with the band in use and, under it when that network answers on more than one band, the band's buttons (Auto, a new connection's, or one pinned to the connection), the others with the bands they answer on (a router may name its bands apart), filled in live while it's open; at the bottom left its status (scanning, no networks, an error in red). Buttons for the Wi-Fi QR code (with the password on request) and the speed test (download and upload dials) | `modules/network/NetworkDropdown.qml`, `modules/network/` + `services/Network.qml` (Quickshell.Networking) + `hyprdori-network` | click the network icon |
| Bluetooth devices under Connected, Paired and Other (new devices the search found, shown only when there are some), pair (confirmed in a notification), connect. Opening it searches for 30 s (searching can make connected headphones stutter), the button beside the switch in the accent meanwhile; a click on it (Search) searches again. The footer says "Searching…", then "No new devices nearby" when none was found; a paired device whose connection fails shows "Not in range or off" until it's tried again or the dropdown reopens, since a paired device in range doesn't answer a search | `modules/dropdowns/BluetoothDropdown.qml` + `services/Bluetooth.qml` + `hyprdori-bluetooth` (the pairing agent) | click; right-click turns it on or off |
| Volume, output and input device, per-app volume. The header's switch turns audio off (the output and the microphone muted) or on (the output unmuted, the microphone as it was before) | `modules/audio/AudioDropdown.qml` + `services/Audio.qml` | click; right-click turns audio off or on, scroll changes volume |
| Now playing: in the bar the visualizer, a space's width apart from the track's title (bright cyan while playing); in the dropdown a card per player, switched with the arrows or Left/Right (also in the Control Center), with the visualizer too (cava runs while a track plays and the bar has the player or a card shows) | `components/MediaCard.qml`, `modules/dropdowns/MediaDropdown.qml` | click the track; right-click play/pause, middle-click next player, scroll for the previous or next track |
| System tray, themed right-click menus; a module of the right side like the others. A left arrow where it's dragged to on the right side (after the player to start with), with the Hidden modules (Settings > Bar > Modules; the tray to start with) in two drawers, in the bar's order: those before it slide out to its left, those after it to its right, while it's hovered, and they stay while the pointer is over them or a menu, dropdown or panel of theirs is open. The arrow is there while something is hidden | `modules/bar/ArrowDrawer.qml`, `modules/bar/TrayButton.qml`, `modules/dropdowns/TrayMenu.qml`; a module hidden with Reveal when active slides out from the arrow's side as it turns active and back in after (`modules/bar/ModuleSlot.qml`), as those beside the clock do | hover the arrow; right-click an icon |
| Graphics mode, on a laptop with two GPUs and Cardwire: **Eco** (apps can't open the dGPU, the graphics card) or **Hybrid**. Its icon: red while the card is running, bright cyan while it's suspended in Hybrid, dimmed in Eco; the dropdown shows an orange "Log out or reboot for full effect" under its header while the session started in the other mode, then each GPU's state, what has the card open while it's awake, the two modes, and a "ROG Control" link to ROG Control Center where it's installed. Switching shows on the on-screen display, and a notification ("Switched to Eco") asks for a logout or reboot when the session started in the other mode, and names the apps still on the card after a switch to Eco. Each change of the card's state, mode switches included, gets a notification ("dGPU running", "dGPU suspended", "dGPU disabled") once it has held for 3 s, one card replaced in place; a card woken for a moment by a probe (gpu-screen-recorder starting, a monitor reading the GPUs), even in Eco, gets none. A dGPU notification's icon takes the bar icon's color for the state it names | `hyprdori-gpu-mode` + `services/Gpu.qml`, `modules/dropdowns/GpuDropdown.qml` | click the icon, the Control Center's Graphics tile, or Settings > Power & Sleep > Graphics |
| Battery: charge, time left, power draw, health (full charge against when new); power mode (Quiet / Balanced / Performance: asusd's where asusctl is installed, read from platform_profile through `services/Osd.qml` and set with `asusctl profile set`, as power-profiles-daemon is masked there; elsewhere power-profiles-daemon's). Above the power mode, on an ASUS laptop whose battery has one, a Charge limit slider (20 to 100 %): asusd's `ChargeControlEndThreshold` on the system D-Bus, as ROG Control Center and `asusctl battery limit` set it, kept by asusd and set again at boot; read from the battery's `charge_control_end_threshold` when the dropdown opens, set once the slider rests (tested only on a ROG Strix G16). UPower notices the battery starting or stopping charging only at its next poll, so after a change the battery's own `status` is read once a second (at least 10 s, at most 2 minutes, until UPower agrees) and stands in for UPower's. Held at a charge limit while plugged in, it shows its level and "Plugged in, not charging", which UPower calls fully charged; full is 98% and up | `modules/dropdowns/BatteryDropdown.qml`, `services/Battery.qml` | click the battery |
| On-screen display (bars one width; states as wide as the widest state name, at the current text size), centered 10% above the bottom of the focused monitor, gone after 1.5 s (grey while off: muted, a light at 0): a bar for volume, screen brightness and the keyboard light (with a mark at each of its levels); the state for mute, microphone mute, the power mode and the graphics mode; a line from a script (`hyprdori-osd`: the mode, Single window, live wallpapers paused, logging out). Each stays quiet while a panel with its own control for it is open | `modules/osd/OsdPopup.qml` + `services/Osd.qml` (`kinds`: what each one shows; PipeWire for sound, sysfs for brightness, the keyboard light and the power mode (platform_profile, so plugging in or out shows too), else power-profiles-daemon) | the keys, or anything else that changes them |
| Night light | `hyprdori-nightlight` + `services/System.qml` | the Control Center tile, or `SUPER+CTRL+N`; temperature and schedule in Settings |
| Stay awake | `services/System.qml` | the coffee icon or the Control Center's Stay Awake tile: no idle lock or sleep; the same while media plays. The icon is orange while on, dimmed while off |
| Screenshot: an icon in the bar (a frame), dimmed, in the text color from a screenshot's start until it's saved or cancelled (`hyprdori-screenshot`) | `services/System.qml` (`screenshotting`, set over IPC, and `screenshot`), `modules/bar/ModuleSlot.qml` | click it: a monitor; right-click: a window; middle-click: a selection |
| Screen recording: a dot in the bar, a step smaller than the icons around it (`Theme.barSmallIconSize` on the right, `Theme.barSmallestIconSize` beside the clock), dimmed, red while a recording runs (`hyprdori-record`); while a selection is recorded, a frame in the accent just outside it, on top of everything and not in the recording | `services/System.qml` (`recording` and `recordFrame`, set over IPC, and `record`), `modules/bar/ModuleSlot.qml`, `modules/osd/RecordFrame.qml` | click the dot: record a monitor; right-click: a window; middle-click: a selection; any click while recording stops it |
| Mode: **Default** and **Game** (no blur, animations or rounding, own gaps, live wallpapers paused, the bar full width, Stay Awake, then the machine's own `hyprdori-game.lua` in place of `hyprdori-default.lua`; on a laptop in Eco graphics, a notification that Game mode works properly only in Hybrid) | `hyprdori-mode` + `services/System.qml` | `SUPER+G`, the rocket or Control Center's Game tile (On or Off): Game on or off. The rocket (`Icons.rocket`, magenta in Game, dimmed in Default), the tile (accent in Game) and the on-screen display ("Game on", "Game off") |
| Displays | `modules/displays/DisplaysDropdown.qml` (a dropdown) and Settings > Displays, both `DisplaysEditor.qml` | the monitor icon, or `SUPER+CTRL+M` |
| Notification popups, with actions and inline replies; web apps show their own name and icon; a notification's own image (the `image-path` hint) in place of the app's icon; a line break in the text is one | `modules/notifications/NotificationPopups.qml` | |
| Clipboard history in RAM (a reboot wipes it): text and images, type to filter | `modules/launcher/Clipboard.qml` | `SUPER+SHIFT+V` |
| Control Center: a header like the dropdowns' (its name and the notification count on the left, time and date on the right), toggles, sliders, media (with visualizer), notifications grouped by app, session buttons | `modules/controlcenter/ControlCenter.qml` | `SUPER+N`, or the sliders icon (right-click toggles DND) |
| Search launcher (just the field; apps appear as you type) | `modules/launcher/Launcher.qml` | `SUPER+Space` |
| App menu: categories on the left, apps on the right | `modules/launcher/AppMenu.qml` + `services/Apps.qml` | the Arch icon, or `SUPER+CTRL+Space` |
| Theme carousel (each card the theme's palette as bars, type to search; other monitors are blurred) | `modules/themes/ThemePicker.qml` | `SUPER+CTRL+T`, or the Theme tile |
| Power menu (log out, reboot and shut down go through `hyprdori-session`, which closes apps first and cancels when one stays open) | `modules/powermenu/PowerMenu.qml` | `SUPER+CTRL+Q`, or the power icon |
| Lock screen (Settings > Style > Lock screen has a preview) | `modules/lock/` + `services/Lock.qml` | `` SUPER+` ``, the power menu, idle, the lid, before every sleep |
| Password for a program that asks polkit to act as root (pkexec, mounting a disk, a system service): what asks, the action's ID, the field, Cancel and Authenticate, a wrong password said in red. The session's polkit agent; nothing else (hyprpolkitagent) runs for it | `modules/polkit/PolkitDialog.qml` (Quickshell.Services.Polkit) | opens when a program asks; Esc or a click beside it refuses |
| Wallpaper carousel (type to search; other monitors are blurred) | `modules/wallpaper/WallpaperPicker.qml` | `SUPER+W`, Tab for live wallpapers |
| System information: fastfetch in a kitty window sized to its output; no cursor or prompt, the text selectable, any key closes it | `hyprdori-sysinfo` (run again, it closes the window; fitted to the output from inside kitty, the size remembered for the next time) | `SUPER+SHIFT+I`, or the ⓘ button in the app menu and Control Center |
| Update: a window to check for updates (then update), the full system update, the boot menu and splash, maintenance or Spotify's theme, then its output | `hyprdori-update --window` (`hyprdori-present`) | `SUPER+CTRL+U`, or the update button before ⓘ in the app menu and Control Center |
| Keybindings (built from `bindings.lua`, type to filter) | `modules/keybinds/KeybindsWindow.qml` + `hyprdori-keybinds` | `SUPER+/` |
| Settings | `modules/settings/SettingsWindow.qml` | `SUPER+CTRL+S`, or the gear in the Control Center |

The search launcher takes arrows, Tab, Ctrl+J/K and Ctrl+N/P to move, Enter to launch, and Esc to
clear and close. The app menu switches categories with ←/→ or Tab and filters the category as you
type. The power menu takes `l` lock, `u` sleep, `e` log out, `r` reboot, `s` shut down. In the
Control Center, `Shift+C` clears the notifications and `Shift+D` toggles do not disturb.

The Control Center (under the clock) has a row of buttons of one width for Settings, Displays
(Settings on its Displays page), Keybindings, Update (the update window: checking for updates, the
full system, the boot menu and splash, maintenance or Spotify's theme; peach with a dot while the
weekly check's updates wait, `~/.local/state/hyprdori/updates-waiting`), Manage WebApps and System
information; the app menu's sidebar has the Settings one. Those windows, the System monitor and the
Wallpaper generator are in the app launcher too, by name or keyword, and together in the app menu's
**Shell** group (`Categories=X-Hyprdori`) (`~/.local/share/applications/hyprdori-*.desktop`, from
`local`). Dropdowns stay open when you switch workspaces (a click elsewhere closes them), and
clicking another bar icon switches straight to its dropdown.

Settings and Keybindings are regular windows: a Hyprland rule (`rules.lua`) makes them float
centered; they always stay floating (tiling one reopens it), open at their default size and can grow
but not shrink below it. They have no close button unless Settings > Style > Window buttons is on;
close them with Esc or your close-window binding.

Switching the theme or the wallpaper is animated: a capture of every monitor covers it while the
switch happens underneath, then opens from the middle out along a diagonal (`services/SwitchFx.qml`,
`modules/transition/`). Off with animations or in Game mode.

Dropdowns slide out of the bar; one click anywhere outside closes them. Hovering a bar item shows a
dot under it, an open dropdown an accent line.

Chrome is neutral: controls are the text color at 4% with a hairline border at 40%, 8% and 25% on
hover, 18% without a border when selected; sliders and progress bars are the text color on an 18%
track. Selected text and focus are the theme's accent, and each bar item keeps its own hue by state
(`services/Hues.qml`), which its dropdown's header icon shares. Text sizes come from one scale
(`config/Theme.qml`): at 12 px, caption 10, small 11, subtitle 13, title 14, heading 16; the bar is
26 px high with 12 px icons.

Preferences are set in Settings, one sidebar entry per page, each page in sections:

- **Style:** System, what the shell and Hyprland share (the theme, from a list showing each
  theme's accent, switched as the theme picker does; the accent per theme, the background: the
  theme's or your choice from the wallpaper picker, corner radius, border width, cursor and size,
  icon theme, blur, animations, window buttons, Monospace only: the monospace font in the shell,
  Hyprland and the login screen, apps keeping the display font); Shell (bar and shell opacity,
  notification timeout); Hyprland (active and inactive window opacity, gaps for Default and for Game
  mode); Lock screen, which the login screen shares (background, avatar, opacity of the password
  field and the login screen's power buttons; the field's corners on the lock, login and boot
  screens are the corner radius).
- **Fonts:** the monospace font, the terminals' (any monospaced family, Mono variants included), a
  display font for apps, the shell, Hyprland and the login screen (Adwaita Sans to start with),
  hinting and antialiasing; icons always from Symbols Nerd Font. Typing in an unfolded font list
  narrows it to the families with that text.
- **Bar:** General (full width or floating with a margin, transparent or with Style's Bar opacity
  (opaque in Game mode), clock format, weather location and unit, tray icon style and the apps that
  keep their colors, the player's visualizer and its bar count); Modules (by the part of the bar,
  Left, Center and Right, a divider between them: each module's name, muted while it's off, opens
  its options, one module at a time: Enabled or Disabled; Hidden, for those in the center but the
  clock and those on the right; Reveal when active, locked while not hidden, for those with an
  active state, shown in the bar while active: the network (Wi-Fi on), Bluetooth (on), volume (audio
  on), the graphics mode (the dGPU suspended or running, not disabled in Eco), Game and Stay Awake
  (on), a screenshot (from the start until it's saved or cancelled), screen recording (recording),
  the player (playing) and the keyboard layout (another than the first); a switch per connected
  monitor, all on for a new monitor, a choice kept while the monitor is unplugged). Turning the
  clock off turns Hidden off for the enabled modules beside it, and Hidden is locked there while
  it's off. The center's and the right side's modules have a grip before their name: dragged by it,
  a module follows the pointer and the others move out of its way; let go, the bar takes the new
  order. The right side's list also holds the hidden icons' arrow, dragged the same way. A
  right-side module with an active state (the player, screenshot, screen recording, Stay Awake,
  Game, the graphics mode, volume, Bluetooth, the network) can be dragged over to the center and
  back: an accent line shows where it will land. To start with (`defaults.json`) every module is on
  everywhere and the bar is full width; screenshot, screen recording, Stay Awake and the keyboard
  layout are before the clock, hidden and revealed while active, and the weather after it; on the
  right the player is before the arrow, and behind it the tray, Game and the graphics mode, the last
  two revealed while active.
- **Displays:** the display settings, as in the bar's Displays dropdown (`DisplaysEditor`).
- **Power & Sleep:** Idle (minutes until the screen locks and the machine sleeps; on a laptop a
  second pair for battery); Graphics (Eco or Hybrid, on a laptop with Cardwire).
- **Screen:** Night light (temperature and schedule); Screen record (the frame rate, 24, 30 or 60,
  30 to start with; desktop audio and the microphone, both off to start with, with a hint that
  they're mixed into one track while both are on). Read by `hyprdori-record` when a recording
  starts.

The ones for Default are dimmed in Game mode. A section starts with its heading in capitals; while a
page doesn't fit the window its sections become dropdowns with dividers between them (the first
open, the rest folded; a click on the heading slides one open or shut, its arrow up or down). Every
option has its label in small capitals and its control on the right (`SettingRow`, `SettingSlider`).

They are saved to Quickshell's state folder
(`~/.local/state/quickshell/by-shell/<id>/settings.json`). The bars are made once it has loaded
(`Config.ready`), so each starts with its saved look: Quickshell can drop a margin change made as a
bar first appears. **Save as defaults** writes them to `config/defaults.json` in this repo; a first
start and **Reset to defaults** apply that file, then `config/Config.qml` covers anything it lacks.

Fonts apply to the shell, GTK, Qt, Hyprland's own windows and the lock and login screens; terminals
set theirs in `kitty.conf`. Slight hinting suits most screens, and grayscale antialiasing avoids
color fringes. Cursors reach the login screen only from `/usr/share/icons`. An icon theme with
`-Light` and `-Dark` versions follows the color theme. The Window buttons switch adds a close button
to shell windows and GTK apps with their own title bar; minimize and maximize never show. Windows
without a title bar (most Qt apps) have no button to show.

## Network

Wi-Fi comes from NetworkManager over D-Bus (`Quickshell.Networking`): while the dropdown is open the
Wi-Fi scanner runs and networks appear as scans report them; connecting, forgetting and the Wi-Fi
switch go through it too, and a wrong or missing password opens the network's password field again.
`hyprdori-network` covers the rest: wired, VPN and DNS (`status`), the live stats with a ping to the
router and 1.1.1.1 every 1.5 s (`stats`), the Wi-Fi band (`band`), the QR code (`qr`, needs
`qrencode`), the password (`password`), WPA-Enterprise sign-in (`eap`, the password on stdin) and
the speed test against Cloudflare (`speedtest`, 8 connections and a 5 s window, after
omarchy-speedtest).

The dropdown's header shows what the traffic goes through (the default route, so a cable and a phone
both connected show the one in use): the Wi-Fi network, or `Ethernet` with its link speed, or
`Tethering` for a phone's USB connection, which reports none (the WIRED list below names the
connection); with neither, `Network`. Under it, in capitals, its kind: `WI-FI` or `WIRED`;
`WI-FI: OFF` when the Wi-Fi switch is off and nothing is wired (the switch is Wi-Fi's alone), or
`NOT CONNECTED`. NetworkManager's connectivity check adds what's wrong after the kind, in red:
`SIGN-IN REQUIRED` (a login page, with a button to open it), `NO INTERNET` (the check failed) or
`LOCAL NETWORK ONLY` (no route out), as in `WI-FI: NO INTERNET`.

## Notifications

The shell is the notification daemon. These come from Hyprdori, every one through `hyprdori-notify`
(its sender names, as the App name below); to give one a shell icon, add its App name to `appGlyphs`
in `services/Notifs.qml`. What a key switches on or off (the mode, Single window, live wallpapers
paused) shows on the on-screen display instead and leaves no notification.

The title is plain text; the body is markup (bold, italics, links, line breaks), as the notification
spec has it, with pictures only from a local file: an `<img>` pointing anywhere else (http, another
host, a relative path) is dropped (`Notifs.bodyOf`), since Qt would load a picture from wherever it
points. Browsers write a page's picture to a file and point there, so a site's picture (a show's
artwork) still shows. A script of Hyprdori's that puts others' text in a body (a Bluetooth device's
name, a window's class) escapes it.

<!-- prettier-ignore -->
| App name | Sent by | When |
|---|---|---|
| Theme | `hyprdori-theme-set` | a theme switch or new accent colors (with an Update button while the bootloader and Plymouth have older colors), or applying fails |
| Boot screens | `hyprdori-theme-boot` | updating the bootloader and Plymouth finished or failed, when run outside a terminal |
| Wallpapers | `hyprdori-wallpaper` | mpvpaper is missing |
| System update | `hyprdori-update --notify` | the weekly check found updates; **Update** opens the update window |
| Spotify | `hyprdori-spicetify` | Spotify follows the theme now, or couldn't be styled |
| Lock screen | `hyprdori-sleep-lock` | the machine slept before the lock was up |
| System Information | `hyprdori-sysinfo` | fastfetch isn't installed |
| Screenshot | `hyprdori-screenshot` | a screenshot was saved and copied, shown as its image; **Edit** opens it in satty |
| Screen recording | `hyprdori-record` | a recording was saved (a frame from it as its image; Duration and Size on rows of their own; **Open** plays it), or failed |
| Session | `hyprdori-session` | logging out, a reboot or a shutdown was cancelled: apps still open, named |
| Hyprland | `hyprland.lua` | `~/.config/hypr/user/hyprdori-default.lua` or `hyprdori-game.lua` has a mistake and wasn't loaded |
| Hyprdori | `hyprdori-osd` | an on-screen message, when the shell isn't running |

Neovim and yazi show their notifications inside the app.

A popup goes after the timeout set in Settings, and none show during do not disturb; a critical one
(`-u critical`) stays until closed, outlined in red, and shows through do not disturb. A website can
ask that its notification stay until clicked, which Chromium sends as critical: right for a call
(WhatsApp), but not for Netflix's suggestions. Sites in `notUrgentSites` (`services/Notifs.qml`, now
`netflix.com`) get treated as normal ones.

## Keyboard

Every window and panel of the shell works without the mouse (`services/Nav.qml`, the same keys
everywhere): Up / Down, Left / Right and Ctrl+K / J, Ctrl+H / L move to the previous or next control
(Tab and Shift+Tab too), Enter or Space use it, Esc closes. A stepper or slider takes Left / Right
(Ctrl+H / L) itself to change its value; Up / Down move on. Sliders step as finely as they show:
Settings' by 0.1 % (brightness by 1 %), volume and brightness in the Control Center and dropdowns by
1 % (the media keys keep their own steps), sliders with fixed values (text size) from one value to
the next, each value marked on the track; the wheel steps the same. In Settings the focus on a page
in the sidebar shows that page, and Right, Ctrl+L or Enter goes into it; a section's header folds or
unfolds it, and a folded section's controls are skipped. The color and font menus unfold with Enter,
move with Up / Down, pick with Enter and fold with Esc. The control with the keyboard has an accent
outline on its edge (`components/FocusRing.qml`; around icon buttons and section titles), a slider
an accent fill instead. The shared controls carry all of this, so a window built from them needs
only `Nav.handle(event, root)` in its root's key handler. The launcher, clipboard, app menu, pickers
and power menu keep their own keys (arrows and Ctrl+J / K); Keybindings scrolls with them.

## Lock screen

The lock screen is part of the shell (`modules/lock/`, `services/Lock.qml`) . It's a Wayland session
lock: a surface on every monitor, with the password field on the one focused when locking (or the
first one left if that monitor is gone), moving to the one the mouse goes to. `` SUPER+` ``, the
power menu, the idle timer, the lid and every suspend lock it (`qs ipc call lock lock`). It stays on
screen until the machine sleeps: on hybrid laptops Hyprland doesn't survive the NVIDIA GPU losing
all its lit outputs.

- **Password:** checked by the system's PAM stack (`/etc/pam.d/login`, the same as hyprlock used),
  so nothing in your home folder decides it. Keys typed on any monitor count.
- **Waking up:** the monitors come back one by one, and with the laptop's screen off Hyprland can
  have only its FALLBACK output for a moment; the lock goes up only once a real screen exists, and
  once up stays until the right password, whatever the monitors do. A monitor that drops and comes
  back on a wake gets the password back: the pointer is ignored for 2 s after the monitors change
  (`Lock.followPointer`), so Hyprland moving it off a vanished monitor doesn't move the password.
  After every wake `hyprdori-sleep-monitor` has each screen take the keys again
  (`qs ipc call lock focus`, at once and half a second later): a wake could leave the lock typing
  nowhere until a click. The shell's log says whether Hyprland gave that screen the keyboard
  (`qs log | grep "lock: keys"`).
- **Reloads and crashes:** Hyprland keeps the session locked when the shell goes away, and a shell
  that starts while Hyprland still holds a lock (and no other lock program runs) locks again at once
  (`misc:allow_session_lock_restore`), as after a reload (editing a shell file) or a crash. A new
  session never starts locked. `hyprdori-shell` starts the shell again if it crashes, and gives up
  after 5 failures in a row right after starting: a Hyprland restarted after its own crash can
  refuse it; log in again from a TTY then. Each restart (with the exit status) and the giving up are
  in the journal (`journalctl -t hyprdori-shell`).

Settings > Style > Lock screen sets the **Background**: the theme's (it changes with the theme)
until you choose another, and the theme's again with **Theme's** or by choosing it; the theme's too
if yours can't be read. `hyprdori-wallpaper lock` makes it ready whenever it changes: the file
itself when it's light (the theme backgrounds), else a JPEG scaled to the largest screen, so a large
picture never holds up locking and nothing stays loaded while unlocked. It also sets the **Avatar**
(`~/.face`, off by default), the password field's and the login screen's power buttons' opacity, and
**Preview** shows it without locking.

The password field (338 × 38: the background with 5 % of the text color, an accent outline, dots for
what's typed, no text) is centered on the screen, the avatar's center 130 above it, with "Caps Lock
is on" under it when it is. Both are sized for each screen as the default background is
(`max(width / 1920, height / 1200)`, 1 on a 1920 × 1080 screen), so they keep their size against the
logos on every monitor; the theme's background leaves the middle for them. The field's corners are
Settings > Style > Corner radius (square at 0). The login screen (`sddm/hyprdori`) uses the same
settings, sizes and positions, and the lock screen's background.

## Idle and sleep

The shell does idle itself, using its own idle service and sleep lock.

- **Idle** (`services/Idle.qml`): Hyprland reports the idle time (Quickshell's `IdleMonitor`, which
  respects apps' own idle inhibitors, like a playing video). The screen locks and the machine sleeps
  after the times in Settings > Power & Sleep > Idle, the battery ones while unplugged on a laptop;
  any input starts over. Stay Awake and playing media hold both off, and so does any program holding
  logind's idle lock (`systemd-inhibit --what=idle`, as Hyprdori's long scripts do through
  `hyprdori-awake`): when the lock or sleep is due the shell asks logind once, then every minute
  while the lock is held. The screens go off when it sleeps. Displays reads monitor brightness
  (DDC/CI) only while it's open and the screen isn't locked: probing the monitors as they woke from
  sleep upset them. A change of the lock or sleep time (in Settings, or the charger plugged in or
  out) makes the monitor again with the new time: one whose time changes while it runs never reports
  idle again.
- **Before every suspend** (the power menu, idle, the lid): `hyprdori-sleep-monitor`, started at
  login, holds a logind delay inhibitor; when logind announces the sleep it runs
  `hyprdori-sleep-lock`, which locks and waits until the lock is up on every screen, within logind's
  delay window (`InhibitDelayMaxSec`: 15 s with the drop-in `install.sh` adds, 5 s otherwise). If it
  can't, a notification says the session slept unlocked. After the wake it has the lock take the
  keys again (above).
- **The lid** (`hyprdori-lid-close`, from `bindings.lua`): with no external monitor connected it
  locks at once, and logind suspends (`HandleLidSwitch`, suspend by default, on battery and plugged
  in alike). With one connected the laptop counts as docked: logind ignores the lid
  (`HandleLidSwitchDocked`), nothing locks, and the laptop's screen goes off while the lid is closed
  (clamshell: `hyprdori-monitors lid`, also run when it opens). The profile keeps your Displays
  choice for the laptop's screen, so it comes back when the lid opens; it's never the last screen
  turned off. Unplugging the monitors with the lid closed makes logind suspend after a while, and
  `hyprdori-sleep-lock` locks first.

## Web apps

`~/.local/bin/hyprdori-webapp` makes a site its own app: an `--app` window of a Chromium-based
browser (the default browser when it's one of them, else Chromium, Brave, Chrome or Vivaldi: the
rows of `local/.local/lib/hyprdori/browsers`; no tabs, address bar or extension icons) with a
launcher entry and an icon, listed under Internet in the app menu. **Manage WebApps** (the Control
Center, the app launcher) lists, installs and uninstalls them; `hyprdori-webapp` asks for name, URL
and icon; `hyprdori-webapp install NAME URL [ICON] [--browser B]`, `list`, `remove NAME`. The icon
can be a PNG URL, a file, or a name from https://dashboardicons.com; without one it tries the app's
name there, then the site's favicon. For no title bar, turn on Brave > Settings > Appearance > "Use
system title bar and borders".

## Wallpapers

`~/.local/bin/hyprdori-wallpaper` backs the carousel. It lists Hyprdori's own backgrounds, static
ones in `~/.local/share/hyprdori/backgrounds/default` (hyprpaper) and live ones in
`~/.local/share/hyprdori/backgrounds/live` (mpvpaper, one process per monitor, paused while covered
by windows); `uninstall.sh` removes that folder. Pictures and videos of your own go in folders
listed in `~/.config/hyprdori/backgrounds.json` (created with empty lists; `~` works), never
touched:

```json
{ "static": ["~/Pictures/Wallpapers"], "live": ["~/Videos/Wallpapers"] }
```

Enter applies to every monitor, Shift+Enter to the focused one only. The choice is saved and
restored at login.

Each theme has its own wallpapers in `backgrounds/default/<theme>/`, and the carousel lists only the
current theme's folder (your folders show with every theme). One of them is the theme's background:
the standard one (the logo and text logo in magenta on the theme's background, drawn by
`hyprdori-theme-set`), one made with the app launcher's **Wallpaper generator**, or any `dori*`
image there you pick in the carousel; with the chosen one deleted, the newest left, and with none
the standard one again. While the desktop shows the theme's background (the default), it changes
with the theme; another wallpaper stays through theme changes. Picking one of the theme's own, or
Settings > Style > Background > **Theme's**, makes it follow again. The lock screen does the same on
its own (Settings > Style > Lock screen > Background: the theme's until you choose one, the theme's
again with **Theme's** or by choosing it), and the login screen shows what the lock screen does.
`SUPER+CTRL+W` stops live wallpapers and `SUPER+SHIFT+W` pauses them. Put source videos in
`backgrounds/live/source` and run `hyprdori-convert-live-wallpapers` to make lighter 1440p/30fps
copies.

## Displays

`~/.local/bin/hyprdori-monitors` keeps one profile per combination of connected monitors in
`~/.config/hypr/monitors.json`. Monitors are matched by their EDID description, so a profile
survives a different port or dock. The first time a setup is seen, its profile is created from the
current layout and workspaces 1–10 are split across the screens. When a monitor is plugged in or
out, the shell re-applies the matching profile.

Workspace defaults: the primary monitor gets 1–5 and a second one 6–10; with three monitors each
gets three, starting with the primary. Click a workspace to assign it to the selected monitor, click
again to unassign it.

In Displays (the bar's dropdown, or Settings > Displays) you can drag monitors (they snap edge to
edge), turn them on or off, pick the primary, change resolution and scale (only scales Hyprland
accepts for that mode), turn them (Rotate: up, right, down or left, the picture turned clockwise
from up; its tile takes the new shape and goes back against its neighbors, and marks the bar, at the
bottom when the picture is upside down), set brightness (laptop backlight, or DDC/CI with
`ddcutil`), set variable refresh rate (off, always, fullscreen, fullscreen games and video; only
where the screen supports it) and the color mode (sRGB, or Built-in: the panel's own colors from its
EDID; no HDR, see `hyprdori-monitors`), assign workspaces, and set the text size in px (14 by
default, on steps from 9 to 20, kept per combination of monitors like the rest, so plugging a setup
in brings its size back). Text size sets the shell font, the GTK and Qt font size and kitty's in
points (0.75 pt a px, to the half point: 12 px is 9 pt, 14 px 10.5 pt). Apply writes
`~/.config/hypr/configs/generated/monitors.lua` and reloads Hyprland; Revert drops what isn't
applied; Reset treats the setup as new (`hyprdori-monitors reset`): Hyprland places the monitors
itself (preferred mode, automatic position and scale) and the workspaces are split again. The
workspaces' own Defaults only splits them again. The options run: on or off, primary and the
workspaces; resolution, refresh rate, scale, rotation, brightness and text size; variable refresh,
colors and color depth. Brightness changes right away.

## Layout

```
shell.qml          entry point: loads the windows
Ipc.qml            every `qs ipc call` command
config/            Theme (colors, states, sizes), Icons (Nerd Font glyphs), Config (settings, grouped
                   by Settings page), defaults.json (what Reset applies)
services/          state singletons: Apps, Audio, Battery, Bluetooth, Cava, Displays, Distro, Gpu, Hues,
                   Hypr, Idle, Lock, Media, Network, Notifs, Osd, Panels, SwitchFx, System, Time,
                   Weather
components/        shared widgets: buttons, switches, steppers, dropdowns (font, color), the
                   Dropdown panel base and its parts (Hero, Caption, Chip, Label + Value,
                   Separator, InputField, FooterLink)
modules/
  bar/             the bar and its modules (workspaces, window title, tray, media)
  dropdowns/       one-file bar dropdowns: battery, Bluetooth, calendar, graphics, media, weather,
                   tray menu
  audio/           volume dropdown and its rows
  network/         network dropdown, Wi-Fi rows, QR code and speed test
  controlcenter/   ControlCenter (header, player) with Toggles, Sliders, NotificationList,
                   SessionRow
  displays/        DisplaysDropdown (the bar's) and DisplaysEditor (its logic, Apply; also
                   Settings > Displays) with MonitorCanvas, MonitorPicker, MonitorOptions, TextSize
  settings/        SettingsWindow (sidebar), pages/ with one <Name>Page.qml per sidebar entry and
                   SettingsSection for the sections in them
  wallpaper/       WallpaperPicker (list, keys) with WallpaperCard, PickerTabs, the backdrop
  osd/             OsdPopup: volume, brightness, keyboard light, mute, mic, power mode (services/Osd.qml)
  launcher/ keybinds/ lock/ notifications/ powermenu/ themes/ transition/
```

### Where to change what

<!-- prettier-ignore -->
| To change | Edit |
|---|---|
| A setting's default | `config/defaults.json` (and its starting value in `config/Config.qml`) |
| A new setting | `config/Config.qml` (the shortcut and the stored value, in its page's group), the row in `modules/settings/pages/<Page>Page.qml` |
| Colors, states, sizes, radii used everywhere | `config/Theme.qml` |
| A bar item's color (and its dropdown header's) | `services/Hues.qml` |
| An icon | `config/Icons.qml` |
| A bar module | `modules/bar/Bar.qml` (or its own file there) |
| A bar dropdown | `modules/dropdowns/`, `modules/audio/` or `modules/network/` |
| A Control Center part | `modules/controlcenter/<Part>.qml` |
| A Displays option | `modules/displays/MonitorOptions.qml`, and `local/.local/bin/hyprdori-monitors` that applies it |
| Notification look | `modules/notifications/NotificationCard.qml` |
| A `qs ipc` command | `Ipc.qml` |
| An OSD (icon, text, when it shows) | `services/Osd.qml` (`kinds`) |
| A shared widget | `components/` |

## IPC

Every `qs ipc call TARGET FUNCTION [ARG]` the shell answers (`Ipc.qml`), and what calls it. Keys are
in `hypr/configs/bindings.lua`.

<!-- prettier-ignore -->
| Call | Does | Called by |
|---|---|---|
| `launcher toggle` / `menu` / `themes` | the search launcher / the app menu / the theme carousel | `SUPER+Space` and the like (`SUPER+/` lists them) |
| `themes toggle` | the theme carousel | `SUPER+CTRL+T` |
| `clipboard toggle` | clipboard history | `SUPER+SHIFT+V` |
| `notifications toggle` / `clear` / `toggleDnd` / `dnd true\|false` | the Control Center's notifications, clearing them, do not disturb | keys |
| `bar toggle` / `reveal` / `hide` / `floating` | the bar shown or hidden, briefly shown, floating or full width | keys (`SUPER+CTRL+B` shown or hidden, `SUPER+SHIFT+B` floating) |
| `power toggle` | the power menu | keys |
| `displays toggle` | the Displays dropdown on the focused monitor's bar | `SUPER+CTRL+M` |
| `wallpaper toggle` / `static` / `live` | the wallpaper picker, on its last tab or a given one | `SUPER+W` |
| `wallpaper apply PATH MONITOR MESSAGE` | a static picture set as the picker sets one: its switch animation, Background follows the theme off (unless it's the theme's own everywhere), then `MESSAGE` on the OSD; `MONITOR` `""` for all | `hyprdori-wallpaper add` (swayimg's `b` and `B`) |
| `settings toggle` / `open PAGE` | Settings, or Settings on a page: `style`, `fonts`, `bar`, `displays`, `power`, `screen` | keys; by hand |
| `keybinds toggle` | the Keybindings window | `SUPER+/` |
| `sysinfo toggle` | System information | keys |
| `panels close` | every open panel | keys |
| `osd message ICON TEXT MS` | a line on the on-screen display: an icon by its name in `config/Icons.qml`, for MS ms (0: 1.5 s) | `hyprdori-osd` |
| `theme reload` | read `~/.config/theme/current/quickshell.json` again | `hyprdori-theme-set` |
| `theme mode default\|game` | the mode's look in the shell | `hyprdori-mode` |
| `screenshot state on\|off` | a screenshot started, or saved or cancelled: the bar's screenshot icon in the text color or dimmed | `hyprdori-screenshot` |
| `record state on\|off` | a screen recording started or ended: the bar's dot red or dimmed | `hyprdori-record` |
| `record frame "X Y W H"` | the selection being recorded, framed in the accent until the recording ends | `hyprdori-record region` |
| `lock lock` / `isLocked` / `status` / `focus` | lock; whether locked; `{requested, secure}` as JSON; every screen takes the keys again (only while locked) | `` SUPER+` ``, `hyprdori-lid-close`, `hyprdori-sleep-lock`; `focus` from `hyprdori-sleep-monitor` after a wake |
| `idle status` | what the idle timer is doing and what holds it off | by hand |

## Notes

- With a Lua Hyprland config, workspace clicks dispatch Lua (`hl.dsp.focus({ workspace = N })`);
  with hyprlang they use `workspace N`.
- Debug with `qs -d` or `qs log`. Quickshell reloads on save.
