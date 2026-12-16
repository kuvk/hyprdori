# How it fits together

What calls what: at login, when a setting or the theme changes, before a suspend, during an update.

**At login** (`hypr/configs/autostart.lua`), in this order: the session's environment for systemd;
workspace 1; `hyprdori-monitors startup` (the monitor profile, after late outputs);
`hyprdori-theme-set` (`~/.config/theme/current/` fresh); `hyprdori-shell` (Quickshell, restarted if
it crashes), `hyprdori-sleep-monitor` (the lock before every suspend), hyprpaper and udiskie;
`hyprdori-wallpaper restore`; `hyprdori-autostart` (clipboard history, the snapshot notifications,
Spotify's theme setup, in a VM the shared clipboard, ROG Control Center). The shell is also the
polkit agent (the password for programs acting as root). When a monitor comes or goes,
`hyprdori-monitors hotplug`.

**Hyprland's config** reads what the commands write: `configs/generated/monitors.lua`
(`hyprdori-monitors`) and `configs/generated/theme.lua` (`hyprdori-theme-set --hypr`: borders, gaps,
border width, corners, opacity, blur, animations from Settings). The shell applies Settings' changes
to the running Hyprland at once (`hyprctl eval`, `services/Hypr.qml`) and writes them for the next
start.

**Windows** (`hypr/configs/rules.lua`): apps that float are sized for the screen they open on, as
fractions of the area below the bar within the outer gaps (`fit = { width, height }`; 1 is a lone
tiled window's height): a rule floats, centers and tags the window, and a `window.open` handler sets
the exact size from the bar's space, the gaps and the border at that moment. Dialogs float centered
over the window that opened them (Hyprland's own), modal ones without a parent centered; an app
whose dialogs share its class gets its size by its main window's title, and its other windows, which
have no parent and would tile, float centered at their own size (qBittorrent's Add torrent window,
titled with the torrent's name). A rule's class and title patterns match the whole name, as if
between `^` and `$`: part of a title needs `.*` around it. An X11 app's floating window is centered
as it opens (loading windows); DaVinci Resolve and Remmina, whose menus are such windows too, get it
only when no other window of theirs is open, and Steam not at all. X11 apps are drawn 1:1
(`xwayland.force_zero_scaling`): sharp, but small on a scaled screen.

**The shell** keeps every setting in `~/.local/state/quickshell/by-shell/<id>/settings.json`
(defaults: `quickshell/config/defaults.json`) and reads the theme from
`~/.config/theme/current/quickshell.json`. A setting that other apps follow runs a command: fonts,
cursor, icons, accent and the lock screen go through `hyprdori-theme-set`; monitors through
`hyprdori-monitors`; the night light through `hyprdori-nightlight`. The commands talk back over
`qs ipc call` (the mode, the lock, the theme reload), and Hyprland's keys call the shell the same
way (`qs ipc call launcher toggle`, ...). Every IPC target: [shell.md](shell.md#ipc).

**A theme switch** (the picker, `SUPER+CTRL+T`): the shell captures the screens, runs
`hyprdori-theme-set NAME`, which renders the templates, reloads the shell, Hyprland's borders and
kitty, and sets the theme's wallpaper; the shell then reveals the new look while the command reloads
the other apps in the background and sends the notification. Its **Update** rebuilds the boot
screens (`hyprdori-theme-boot`), which keep the colors they were built with.

**The lock and login screens** look alike: the lock screen is the shell's (`modules/lock/`), the
login screen SDDM's when it's Hyprdori's (`sddm/hyprdori/`, chosen at install), reading what the
commands copy into `/var/lib/hyprdori` (colors, cursor, wallpaper, monitor layout), since SDDM can't
read your home folder. Both center the password field, sized for each screen as the default
background is, which leaves the middle for it (the logo above, the text logo below); its corners are
Settings' corner radius. The boot splash draws the same field when it's built.

**Before a suspend** (the power menu, idle, the lid): logind announces it, `hyprdori-sleep-monitor`
runs `hyprdori-sleep-lock`, which locks through the shell and waits until the lock is up on every
screen, then the machine sleeps. After the wake the lock takes the keys again, so the password can
be typed without a click. Closing the lid locks at once (`hyprdori-lid-close`), or with another
monitor connected turns the laptop's screen off.

**Updates:** `hyprdori-update` (with snapshots, after one of `/`) updates the packages, Neovim's
plugins and the boot menu, links files added to the repo since the install (stow again), then runs
the new migrations; pulling the repo is yours to do (`git pull` in the clone). Every Saturday a
check (`hyprdori-update-check.timer`) counts what's waiting and, with anything, shows a notification
whose Update opens the update window. `SUPER+CTRL+U`, the Control Center's update button or
**Update** in the app launcher open a window to check for updates (listed, then it asks to update),
update, the boot menu and splash, maintenance or Spotify's theme (`hyprdori-update --window`); these
windows (with the theme notification's **Update**, the Wallpaper generator and Manage WebApps) share
one look, `hyprdori-present`. The shell's own windows (Settings, Displays, Keybindings, System
information, System monitor, Update, Manage WebApps, Wallpaper generator) are in the app launcher
too, and every one of them works from the keyboard (arrows or Ctrl+H/J/K/L, Enter, Esc).

**The logos** are two text files in `theme/.config/theme/logo/`: `dori-logo` (the dog, braille) and
`dori-text` (the name, block characters). Every space and blank line in them is part of the logo.
fastfetch, System Information and the Neovim dashboard show `dori-logo` as text;
`hyprdori-logo-render` draws both as images, on kitty's cells, for the backgrounds, the boot menu
and the splash, and the update windows show `dori-text`.
