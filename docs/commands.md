# Commands

Everything Hyprdori runs is a command in `~/.local/bin` (stowed from `local/.local/bin`, one link
per file), named `hyprdori-*`, plus one wrapper (`btop`). The two largest keep their code in parts
beside them, in `~/.local/lib/hyprdori` (stowed from `local/.local/lib/hyprdori`): `theme_*.py` for
`hyprdori-theme-set`, `monitors_*.py` for `hyprdori-monitors`; each finds them through its own link,
and Python keeps their compiled copies there (`__pycache__`, not in the repo). Hyprland puts
`~/.local/bin` first on PATH, but the config calls every command by its full path, so nothing
depends on PATH. Each command finds the repo through its own link when it needs it (`readlink -f`),
so the clone can live anywhere.

Every command answers `-h` or `--help` with its usage, and does nothing else then. None needs `sudo`
in front: those that need root ask for your password themselves (`sudo` wouldn't find them anyway:
its PATH has no `~/.local/bin`).

Below: what each one does, its arguments, what calls it, and every file it reads or writes outside
the repo. Paths use the defaults (`~/.local/state`, `~/.cache`, `$XDG_RUNTIME_DIR` =
`/run/user/<uid>`). The [last section](#files-outside-the-repo) lists the same files by place.

### `hyprdori`

The commands, listed: each with the first sentence of its own help, cut to the terminal's width.
With a name it runs that command, so the `hyprdori-` can be left out when typing.

`hyprdori` (the list), `hyprdori NAME [ARGS...]` (runs `hyprdori-NAME`: `hyprdori update`,
`hyprdori theme-set nord`), `hyprdori NAME -h` (that command's help). A command's opening sentence
is its line in the list, so it's kept short.

## Theme and look

### `hyprdori-theme-set`

The one place that writes colors and style into app configs. Renders every template in
`~/.config/theme/templates/*.tpl` with the current theme's colors and your settings into
`~/.config/theme/current/` (and a few files apps only read from their own folders), then tells the
running apps to reload. Details per app: [theming.md](theming.md#app-by-app).

Its parts (`local/.local/lib/hyprdori`): `theme_colors.py` (the themes, the shell's settings, a
theme's colors and strings), `theme_render.py` (the placeholders, where each file goes),
`theme_backgrounds.py` (each theme's own background), `theme_apply.py` (reloads, cursor, fonts, GTK,
browsers, corners, the notification).

<!-- prettier-ignore -->
| Arguments | Does | Called by |
|---|---|---|
| `NAME` | apply a theme | the theme picker (`SUPER+CTRL+T`, Control Center tile), with the switch animation |
| (none) | re-render the current theme (after editing a template or a setting) | autostart at login; Settings > Style > Accent; `install.sh` |
| `--list` / `--json` / `--current` | theme names / themes with a few colors (the picker) / the current one | the theme picker |
| `--cursors` / `--icon-themes` | installed cursor and icon themes as JSON | Settings > Style |
| `--cursor NAME SIZE` | the cursor everywhere: Hyprland, GTK, XWayland, the login screen | Settings > Style > Cursor |
| `--icons NAME` | the icon theme for GTK, Qt and hyprtoolkit | Settings > Style > Icons |
| `--fonts FONT DISPLAY on\|off HINTING AA` | fonts (kitty, fontconfig, GTK, Qt, Hyprland, hyprtoolkit, the login screen); `on` is Monospace only: FONT in Hyprland, hyprtoolkit and the login screen too | Settings > Fonts |
| `--login` | the login screen's colors and Lock screen settings (`/var/lib/hyprdori/theme.conf`) | Settings > Style > Lock screen |
| `--text-size` | GTK's and Qt's font size from Displays > Text size | `hyprdori-monitors` |
| `--follow-wallpaper` | the theme's own wallpaper again, while the desktop follows the theme | Settings > Style > Background > Theme's; the wallpaper generator |
| `--theme-default PATH` | make PATH (a `dori*` image in the current theme's folder) the theme's background: the lock screen at once, the desktop with `--follow-wallpaper` | the wallpaper picker (picking one), the wallpaper generator |
| `--window-buttons on\|off` | GTK's close button | Settings > Style > Window buttons |
| `--hypr` | Hyprland's gaps, border width, corners, window opacity, blur and animations into `hypr/configs/generated/theme.lua` | the shell, on a change in Settings (`services/Hypr.qml`) |
| `--shape rounded\|square` | corners of tmux, Neovim (its status line at once, windows when next opened, its command line and completion menu after a restart), yazi, LazyGit, btop and starship | the shell (`shell.qml`): square in Game mode or at radius 0 |

A theme switch does what's visible first (the shell, Hyprland's borders, kitty, the wallpaper) and
returns, so the switch animation can reveal it; the rest goes on in a background process (btop,
cava, swayimg, zathura, bat, yazi, zsh prompts, tmux, cliamp, the file dialogs' portal, browsers,
GTK settings), and ends with the theme notification. When the boot screens were built from other
colors (`hyprdori-theme-boot --check`), the notification has an **Update** button that runs
`hyprdori-theme-boot --window`. A change of the monospace font (`--fonts`) sends the same
notification, and only then: the splash draws its lines in that font.

Reads: `~/.config/theme/themes/<name>/colors.toml` and `neovim.lua`, `~/.config/theme/icons.toml`,
the shell's settings (`~/.local/state/quickshell/by-shell/*/settings.json`, then
`quickshell/config/defaults.json`), `~/.config/hypr/monitors.json` (text size).

Writes: `~/.config/theme/current/*` (with `theme`, the current name, and `shape`), the theme's
background in its own folder, `~/.local/share/hyprdori/backgrounds/default/<theme>/`: the image
chosen for it (kept by name in `~/.local/state/hyprdori/theme-backgrounds.json`), with that one gone
the newest `dori*` image there, and with none the standard one, `dori-theme-<colors>-<logo>.png`
(through `hyprdori-logo-wallpaper`; `<logo>` is a checksum of `dori-logo`, `dori-text` and the two
commands that draw them, so a changed logo or color is drawn again),
`~/.config/btop/themes/current.theme`, `~/.config/bat/themes/Current.tmTheme`,
`~/.config/yazi/theme.toml`, `~/.config/starship.toml`, `~/.config/fastfetch/config.jsonc`,
`~/.config/cava/themes/current`, `~/.config/cliamp/themes/system.toml`, `~/.config/eza/theme.yml`,
`~/.config/gtk-{3,4}.0/{gtk.css,settings.ini}`, `~/.config/qt{5,6}ct/`, `~/.config/Kvantum/`,
`~/.config/kdeglobals`, `~/.config/hypr/hyprtoolkit.conf`,
`~/.config/hypr/configs/generated/theme.lua`, tmux's theme in `~/.tmux/plugins/catppuccin/`;
`/var/lib/hyprdori/theme.conf` and `cursor.conf` for the login screen (once `sddm/install.sh` has
made that folder); the browsers' color through `/usr/local/bin/browser-theme-policy` (once
`hyprdori-browser-theme-setup` has run); Firefox's, Zen's and Thunderbird's profiles in use (links
to `current/mozilla.css` and a block in `user.js`, as `hyprdori-mozilla-theme` makes them, on every
run); Obsidian's vaults (a copy of `current/obsidian.css`, as `hyprdori-obsidian-theme` makes it, on
every run); `gsettings`. Signals: kitty (USR1), btop and cava (USR2), swayimg (USR1), zsh shells
registered in `$XDG_RUNTIME_DIR/zsh-prompt/` (USR1), yazi windows registered in
`$XDG_RUNTIME_DIR/yazi-live/`; open zathura windows get `source` over D-Bus
(`org.pwmt.zathura.PID-<pid>`), also after `--fonts` and `--text-size`.

### `hyprdori-theme-boot`

The boot splash (Plymouth) and boot menu (Limine) in the current theme, for the ones this machine
has (`hyprdori-installed`), and the login screen's QML copied where SDDM reads it. With the boot
menu it first runs `hyprdori-kernel-preset`, so a kernel installed since (`linux-lts`, ...) goes on
the ESP and the menu (one that doesn't fit is named and the rest goes on). Then it runs
`plymouth/install.sh --monospace` (the splash's lines in the system's monospace font), then
`limine/install.sh` with the options it was installed with (kept in `limine.conf`), with one
password prompt (sudo in a terminal, pkexec from the desktop). On battery it first asks whether to
go on, and it keeps the machine awake while it runs (`hyprdori-awake`).

<!-- prettier-ignore -->
| Arguments | Does | Called by |
|---|---|---|
| (none) | update, unless already built from the current theme | by hand |
| `--force` | update anyway | by hand |
| `--check` | exit 0 if an update is needed, 1 if not (also without the splash and the menu); no root | `hyprdori-theme-set` (the notification) |
| `--window` | in a `hyprdori-present` window: the text logo, what it does, Yes / No, the output | the notification's **Update**; Settings > Style > Lock screen > Update boot splash |
| `--radius PX` | with any of the above: the splash's password field and progress bar with these corners (0 square) instead of Settings > Style's | by hand |

What they were built from is a checksum in `/etc/hyprdori/boot-theme` (read from the older
`/var/lib/hyprdori/boot-theme` until the next update writes it): the theme's
`~/.config/theme/current/colors.sh`, `~/.config/theme/logo/dori-logo` and `dori-text`, `plymouth/*`,
`limine/install.sh`, `hyprdori-logo-render` and `sddm/hyprdori/*`. Writes (as root):
`/usr/share/plymouth/themes/hyprdori/`, every initramfs, the ESP's `limine.conf` (its snapshot
entries filled again by limine-snapper-sync when installed) and `EFI/limine/` (Limine, the
wallpaper), `/usr/share/sddm/themes/hyprdori/`. Reads the options Limine was installed with from the
menu (`# Options:`), the ESP's `limine.conf` or the older `EFI/limine/limine.conf` (the ESP:
`hyprdori-installed --esp`).

### `hyprdori-logo-render`

Draws a text logo (`~/.config/theme/logo/dori-logo` unless `--logo` names another, such as
`dori-text`) to a transparent PNG the way kitty draws it: braille as 2x4 dots, block characters as
exact rectangles and Nerd Font's triangles (◢ ◣ ◤ ◥) as exact triangles, on cells 45.5 % as wide as
tall (JetBrains Mono's in kitty). Shades (░ ▒ ▓), which kitty draws as dot patterns, are see-through
fills of their cell (25, 50 and 75 %); the middle dot (·) a small square where the font has it.
Other characters are left blank.

`hyprdori-logo-render --logo FILE --color '#rrggbb' --cell-height PX --out FILE`. Called by
`hyprdori-logo-wallpaper`, `plymouth/install.sh` (24 px rows) and `limine/install.sh` (12 or 24 px).

### `hyprdori-logo-wallpaper`

Wallpapers on a plain color with the middle left for the lock and login screens' password field: the
logo (`dori-logo`) above it and the text logo (`dori-text`) below, centered across. Colors are the
theme's names or hex values; lists make every combination.

`hyprdori-logo-wallpaper [--bg COLORS] [--fg COLORS] [--text-fg COLORS] [--size PERCENTS] [--res WxH] [--output-dir DIR] [--logo FILE] [--text FILE|none] [--output FILE]`:
defaults magenta on `background`, the text in the logo's color, both together 30 % of the
screen height (the logo ending 6 % of the height above the middle and the text starting 12 % below
it; with that space never more than 50 % of the height, nor 60 % of the width; the numbers at the
top of the command), the largest connected monitor's own resolution (the first of its modes, not a
larger one it only scales down), into the current theme's folder
`~/.local/share/hyprdori/backgrounds/default/<theme>` as `dori-FG-on-BG-SIZE.png`, at 8 bits a color
(ImageMagick's default 16 add nothing to flat colors and can double what loading takes).
`hyprdori-theme-set` uses `--output` for each theme's background. Reads
`~/.config/theme/current/quickshell.json` for the colors.

`hyprdori-logo-wallpaper --window` is the wallpaper generator (the app launcher's **Wallpaper
generator**), a `hyprdori-present` window: what it does, Yes / No, then the background, logo and
text logo colors (the theme's, shown as swatches; the text in the logo's color or none) and the
size; the wallpaper goes into the theme's folder (`dori-FG[-TEXT]-on-BG-SIZE.png`) and becomes the
theme's background (`hyprdori-theme-set --theme-default`, then `--follow-wallpaper`).

### `hyprdori-browser-theme-setup`

One-time, as root: lets `hyprdori-theme-set` color the Chromium-based browsers: Chromium, Brave and
Chrome (the rows of `local/.local/lib/hyprdori/browsers` with a policy folder), installed now or
later. Installs `/usr/local/bin/browser-theme-policy` (writes `{"BrowserThemeColor": "#rrggbb"}` to
`color.json` in each of those folders, which are written into it when it's installed, so after
adding a row this is run again; it accepts nothing but six hex digits) and
`/etc/sudoers.d/zz-hyprdori-browser-theme` (you may run exactly that without a password; named to
come last, as sudo applies the last matching rule and a `%wheel` rule in a later file would ask for
the password). The browsers show the color with Settings > Appearance > Theme on "Classic".

`hyprdori-browser-theme-setup` (install), `--unlock` (drop the color for now, to change the
browser's theme setting), `--remove` (undo). Run it as yourself, without `sudo` in front: it asks
for your password and runs itself through sudo by its full path (sudo's own PATH has no
`~/.local/bin`, so `sudo hyprdori-...` isn't found). Called by `install.sh` before the first theme.

### `hyprdori-mozilla-theme`

Sets up Firefox's, Zen's and Thunderbird's profiles for the theme's colors
(`local/.local/lib/hyprdori/theme_mozilla.py`). The profile each install uses, from `profiles.ini`
in `~/.config/mozilla/firefox`, `~/.mozilla/firefox`, `~/.config/zen`, `~/.zen` and `~/.thunderbird`
(the one marked default when no install names one), gets `chrome/userChrome.css` and
`chrome/userContent.css` as links to `~/.config/theme/current/mozilla.css`, and a block in `user.js`
between `// Hyprdori: begin` and `// Hyprdori: end` with two prefs:
`toolkit.legacyUserProfileCustomizations.stylesheets` (so the app reads those files) and
`widget.gtk.libadwaita-colors.enabled` off (with adw-gtk3 the apps otherwise use a built-in copy of
Adwaita's colors, not `gtk.css`). A `userChrome.css` or `userContent.css` of the profile's own is
left alone, and wins. The rest of `user.js` is kept. Shown after the app's next start; Firefox's and
Thunderbird's theme must be "System theme — auto".

`hyprdori-theme-set` does the same on every run (also at login), and the shell runs this when the
last Firefox, Zen or Thunderbird window closes (`services/System.qml`), so a profile made after the
install is themed from the app's second start. `hyprdori-mozilla-theme` does it now and says what
changed; `--remove` takes the links and the block out (the prefs stay in `prefs.js`), until
`hyprdori-theme-set` runs next. `uninstall.sh` runs `--remove`.

### `hyprdori-obsidian-theme`

Sets up Obsidian's vaults for the theme's colors and fonts
(`local/.local/lib/hyprdori/theme_obsidian.py`). Each vault in Obsidian's
`~/.config/obsidian/obsidian.json` gets `~/.config/theme/current/obsidian.css` copied as the theme
"Hyprdori" (`.obsidian/themes/Hyprdori/theme.css`, with its `manifest.json`): a copy, not a link, so
a vault synced to another machine keeps it. A theme of that name that Hyprdori didn't write (its
manifest names another author) is left alone. The theme is chosen once in Obsidian: Settings >
Appearance > Themes > Hyprdori.

`hyprdori-theme-set` does the same on every run (also at login), so a vault opened after the install
is set up at the next login or theme switch. `hyprdori-obsidian-theme` does it now and says what
changed; `--remove` takes the theme out of the vaults, until `hyprdori-theme-set` runs next.
`uninstall.sh` runs `--remove`.

## Wallpapers

### `hyprdori-wallpaper`

Static wallpapers (hyprpaper) and live ones (mpvpaper, a process per monitor), the lock screen's
background and the login screen's copy.

<!-- prettier-ignore -->
| Arguments | Does | Called by |
|---|---|---|
| `list static\|live` | JSON list for the picker | the wallpaper picker |
| `thumbs static\|live` | make missing thumbnails | the wallpaper picker |
| `set static\|live PATH [MONITOR]` | apply, on every monitor or one | the picker (with the switch animation); `hyprdori-theme-set` (the theme's background) |
| `add PATH [MONITOR\|focused]` | set a picture from anywhere, on every monitor, one, or the focused one, with a line on the OSD: one in a listed folder as it is, else its copy in `backgrounds/added` (the one there with the same bytes, or a new one; other formats than JPEG, PNG and WebP as PNG); set through the shell (`qs ipc call wallpaper apply`: the picker's animation, Background follows the theme off), directly when the shell isn't running | swayimg's `b` and `B` |
| `stop [MONITOR]` | stop live wallpapers | `SUPER+CTRL+W` |
| `pause [on\|off]` | pause or resume live wallpapers | `SUPER+SHIFT+W`; `hyprdori-mode` (on in Game) |
| `lock PATH` | the lock screen's background, small enough to load at once; prints it and a stamp | the shell (`services/Lock.qml`) |
| `export-greeter` | copy the lock screen's background for the login screen (`lock` does it each time it makes one) | by hand |
| `default [PATH]` | first run: PATH or the theme's background, unless one is chosen | `install.sh` |
| `restore` | the saved static wallpapers again | autostart at login |

Folders: `~/.local/share/hyprdori/backgrounds/default` (its subfolders named after themes listed
only for the current theme), `/added` (the pictures `add` copied, static) and `/live`, plus those in
`~/.config/hyprdori/backgrounds.json` (`{"static": [...], "live": [...]}`, made empty if missing).
State: `~/.local/state/wallpaper/state.json` (the choice, per monitor) and `current` (a link to it,
which `hypr/hyprpaper.conf` reads), `lock.jpg` and `lock.json`. Cache: `~/.cache/wallpaper-thumbs/`.
Errors go to the journal (`journalctl -t hyprdori-wallpaper`), and every step too with
`WALLPAPER_DEBUG=1`. Runtime: `$XDG_RUNTIME_DIR/wallpaper/mpvpaper-<monitor>.pid` and
`mpv-<monitor>.sock`. Login screen: `/var/lib/hyprdori/wallpaper`. mpvpaper runs with `no-config`:
it would read the mpv player's config and scripts otherwise, and `mpv-mpris` would show the
wallpaper in the bar's media controls.

### `hyprdori-convert-live-wallpapers`

Makes lighter copies of videos for live wallpapers (2560 px wide, 30 fps, H.264, no sound) with
ffmpeg: `--source-dir DIR` (needed; every video in it and its subfolders, left as they are) into
`--out-dir DIR`, `~/.local/share/hyprdori/backgrounds/live` by default, which the picker lists.
Another output folder is listed once it's a `live` one in `~/.config/hyprdori/backgrounds.json`,
e.g. `--source-dir ~/Videos --out-dir ~/Pictures/Live`; it may not be the source folder or inside
it. A copy made before is made again. Settings by environment: `TARGET_W`, `TARGET_FPS`, `CRF`,
`PRESET`. Run by hand.

## Monitors

### `hyprdori-monitors`

A profile per combination of connected monitors in `~/.config/hypr/monitors.json`, matched by EDID
description: layout, modes, scale, rotation, variable refresh, colors, depth, the primary monitor,
workspaces and the text size. Writes Hyprland's rules to
`~/.config/hypr/configs/generated/monitors.lua` (read by `hyprland.lua`) and reloads Hyprland when
they change. No HDR anywhere (`supports_hdr = -1`).

<!-- prettier-ignore -->
| Arguments | Does | Called by |
|---|---|---|
| `apply` (or none) | apply the profile for what's connected | `SUPER+=` |
| `startup` | the same at login, after late outputs show up | autostart |
| `hotplug` | the same when a monitor comes or goes (after unlocking, if locked) | `autostart.lua` (`monitor.added`, `monitor.removed`) |
| `lid` | the lid opened or closed: clamshell, the laptop's screen off with another connected | the lid switch (`bindings.lua`), `hyprdori-lid-close` |
| `state` | the profile as JSON | the shell (Displays) |
| `set '<json>'` | save and apply changes | Displays > Apply |
| `reset` | the setup as if new: Hyprland places the monitors, the profile is made again | Displays > Reset |
| `export-greeter` | the layout for the login screen (every apply writes it too: at login, on hotplug, Apply in Displays) | by hand |
| `brightness` / `brightness NAME PCT` | read / set brightness (backlight, or DDC/CI on the screen's own scale) | Displays (the Control Center's slider uses `brightnessctl` for the laptop's screen itself) |

The text size goes to the shell (it reads `monitors.json`), to kitty
(`~/.config/kitty/text-size.conf`, 0.75 pt a px) and to GTK and Qt
(`hyprdori-theme-set --text-size`). Brightness isn't saved: the screen keeps it. Also: the journal
(`journalctl -t hyprdori-monitors`: each profile applied and why),
`$XDG_RUNTIME_DIR/hypr-monitors.lock` and `.last` (one run at a time; the same monitors again within
10 s are skipped), `/var/lib/hyprdori/monitors.conf` (the login screen's layout).

Its parts (`local/.local/lib/hyprdori`): `monitors_base.py` (files, limits, asking Hyprland, the
log), `monitors_screens.py` (EDID, names, modes, scales), `monitors_profiles.py` (`monitors.json`, a
new setup's profile and workspaces), `monitors_apply.py` (Hyprland's rules, text size, the login
screen's layout, the closed lid, what Displays reads and saves), `monitors_brightness.py`,
`monitors_events.py` (plugging, login, the lid).

## Shell and session

### `hyprdori-shell`

Starts Quickshell (`qs`) and starts it again if it crashes: the lock screen is part of it, and
Hyprland keeps a locked session locked until a new shell takes over. Stops with Hyprland, when the
shell quits on its own, or after 5 failed starts in a row (logged as `hyprdori-shell` in the
journal). Reads Hyprland's pid from `$XDG_RUNTIME_DIR/hypr/<instance>/hyprland.lock`. Started by
autostart.

### `hyprdori-sleep-monitor`

Locks the screen before every suspend: holds a logind delay inhibitor, and when logind announces a
sleep (`PrepareForSleep`) runs `hyprdori-sleep-lock`, then lets go. After every wake
(`PrepareForSleep` false) the lock screen takes the keys again (`qs ipc call lock focus`, at once
and half a second later), as a wake could leave it typing nowhere until a click; that listener is
its own `dbus-monitor`, outside the inhibitor (every child of `systemd-inhibit` holds its lock, and
would hold off the sleep). One per session (`$XDG_RUNTIME_DIR/sleep-monitor.lock`); stops with
Hyprland. Started by autostart. Each sleep and wake is a line in the journal, with how long the lock
took (`journalctl -t hyprdori-sleep-monitor`).

### `hyprdori-sleep-lock`

Locks through the shell (`qs ipc call lock lock`) and waits until the lock is up on every screen
(`qs ipc call lock status`), within logind's inhibit delay: 15 s with `install.sh`'s
`/etc/systemd/logind.conf.d/20-inhibit-delay.conf` (5 s without). Called by
`hyprdori-sleep-monitor`.

### `hyprdori-lid-close`

The lid closed: locks at once, unless an external monitor is connected (a docked laptop), then the
laptop's screen goes off instead (`hyprdori-monitors lid`). Called by the lid switch in
`bindings.lua`.

### `hyprdori-mode`

Mode: Default or Game. Game: no animations, blur or rounding, opaque windows and shell, Game's gaps
(Settings), live wallpapers paused, the bar full width and Stay Awake on; and the machine's own
`~/.config/hypr/user/hyprdori-game.lua` in place of Default's `hyprdori-default.lua` (keyboard
layouts, a mouse's acceleration, tearing: anything Hyprland can set).

`game` (on, or off when on: `SUPER+G`, the bar and Control Center), `default`. Game is the flag
`$XDG_RUNTIME_DIR/hyprdori-mode` (gone at logout): while it exists `hyprland.lua` loads
`configs/game.lua` (the look) and `hyprdori-game.lua`, so switching reloads Hyprland's config, which
undoes on the way back whatever Game set, and a reload in Game (a saved config file, Displays) keeps
it. The script then tells the shell (`qs ipc call theme mode MODE`), which sets the gaps, the bar
and Stay Awake, and pauses or resumes live wallpapers (`hyprdori-wallpaper pause`). The new mode
shows on the on-screen display (`hyprdori-osd`). Game turned on while the laptop's graphics are in
Eco (`hyprdori-gpu-mode current`) gets a notification (`graphics`): Game mode works properly only in
Hybrid.

### `hyprdori-gpu-mode`

The laptop's graphics mode, through Cardwire (`cardwired`, from the `[ogc]` repo), on a laptop with
two GPUs, where `install.sh` sets it up. **Eco** is Cardwire's Integrated: apps can't open the dGPU,
the graphics card, so it stays asleep. **Hybrid**: apps may use it, and it sleeps while unused. The
firmware stays in its own Hybrid mode throughout, so a switch takes no password or reboot, and no
GPU disappears from under the session. Only what opens the card afterwards sees a switch: apps
already open keep it until they restart, and Hyprland picks its GPUs at login, so in a session
started in Eco the monitors on the card's ports work after logging out and in. Tested only on a ROG
Strix G16.

`hyprdori-gpu-mode` prints the mode and the GPUs as JSON for the shell (`services/Gpu.qml`), with
whether Hyprland has the card open; without Cardwire, no modes and exit 1. `eco` and `hybrid` switch
(`cardwire set integrated|hybrid`); a notification (`graphics`) asks for a logout or reboot whenever
the desktop's GPUs differ from the new mode, and after a switch to Eco names the apps still on the
card. `current` prints the mode alone (for `hyprdori-mode`). `users` lists what has the card open,
without the system's own holders. `watch` prints the JSON again at every change Cardwire announces
on the system D-Bus (the mode, a GPU waking or sleeping): one `dbus-monitor`, asleep in between, for
the whole shell; Cardwire itself reads the card's power state twice a second. The shell shows the
switch on the on-screen display, whoever made it.

### `hyprdori-session`

Logs out, reboots or shuts down once the open apps have closed. Every window is asked to close, as
its own close button would; when all are gone within 5 seconds, and their apps have ended (2 seconds
more at most), the session ends: Hyprland's exit, `systemctl reboot` or `systemctl poweroff`. A
window still open then (an app asking about unsaved work) cancels it: nothing is lost, and a
notification names the apps still open. The on-screen display says what's happening.

`hyprdori-session logout|reboot|shutdown`. Called by the power menu and the Control Center
(`services/System.qml`).

### `hyprdori-osd`

A line on the shell's on-screen display, gone by itself and kept nowhere: for what a key just
switched on or off, where a notification would pile up. `hyprdori-osd ICON TEXT [MS]`: ICON is a
name in the shell's `config/Icons.qml` (or the glyph itself), MS how long (1500). Without the shell
running, a notification. Called by `hyprdori-mode`, `hyprdori-single-window`,
`hyprdori-wallpaper pause`, `hyprdori-session`.

### `hyprdori-notify`

A notification from one of the commands, with the sender's name and icon kept in one place, so every
notification of a kind looks the same. The shell knows the senders by these names
(`services/Notifs.qml` gives Theme, Wallpapers, Screenshot, Screen recording, Bluetooth, Web apps
and Graphics the bar's own icons). Without `notify-send` installed nothing happens.

`hyprdori-notify SENDER TITLE [BODY] [notify-send's options...]`. What follows SENDER goes to
`notify-send` as it is (`-u critical`, `-A update=Update` for a button, `-c x-hyprdori.hint` for a
smaller key hint as the body), and the button clicked is printed.

<!-- prettier-ignore -->
| Sender | Shown as | Used by |
|---|---|---|
| `theme` | Theme | `hyprdori-theme-set` |
| `wallpapers` | Wallpapers | `hyprdori-wallpaper` |
| `update` | System update | `hyprdori-update --notify` |
| `boot` | Boot screens | `hyprdori-theme-boot` |
| `lock` | Lock screen | `hyprdori-sleep-lock` |
| `session` | Session | `hyprdori-session` |
| `spotify` | Spotify | `hyprdori-spicetify` |
| `sysinfo` | System Information | `hyprdori-sysinfo` |
| `osd` | Hyprdori | `hyprdori-osd`, without the shell running |
| `hyprland` | Hyprland | `hyprland.lua`, when `~/.config/hypr/user/hyprdori-default.lua` or `hyprdori-game.lua` has a mistake |
| `screenshot` | Screenshot | `hyprdori-screenshot`: saved and copied, with an Edit button (satty) |
| `record` | Screen recording | `hyprdori-record`: saved (a frame, its length and size, an Open button), or failed |
| `bluetooth` | Bluetooth | `hyprdori-bluetooth`: a pairing to confirm (Confirm, Deny), a code to type on the device, or a failed pairing |
| `webapps` | Web apps | `hyprdori-webapp`: a web app that can't open, with no Chromium-based browser installed |
| `graphics` | Graphics | `hyprdori-gpu-mode` after a switch, and the shell (`services/Gpu.qml`) as the dGPU wakes or sleeps |

### `hyprdori-nightlight`

The night light (hyprsunset) at Settings > Screen > Night light's temperature, read from the shell's
settings file.

`hyprdori-nightlight` (toggle: `SUPER+CTRL+N`, the Control Center tile), `on|off` (the schedule,
from `services/System.qml`), `apply` (again at a new temperature, from Settings).

### `hyprdori-switch-layout`

The next keyboard layout on every keyboard (`hyprctl switchxkblayout ... next`), of the machine's
own (`~/.config/hypr/user/hyprdori-default.lua` and `hyprdori-game.lua`; plain US has one). Called
by `ALT+Space` (`bindings.lua`) and the shell (the bar's layout button, `services/Hypr.qml`).

### `hyprdori-pick`

Picks `output` (a monitor), `window` (one on any monitor's shown workspace) or `region` (dragged; a
click without dragging picks the window under it, or the whole monitor on the bar or a gap, the
windows and monitors outlined while it waits) and prints it, by default in grim's format
(`%x,%y %wx%h`), or in the format given (`%x`, `%y`, `%w`, `%h` in Hyprland's layout pixels; `%o`,
the monitor's name, with `output`). Escape prints nothing and exits 1. The picker is slurp in the
theme's colors (`~/.config/theme/current/colors.sh`): the screen dimmed in `darker_background` at
60%, the outline in the accent, the selection clear; `rules.lua` keeps its layer (`selection`)
unblurred. Called by `hyprdori-screenshot` and `hyprdori-record`.

### `hyprdori-screenshot`

A screenshot: `output` (the monitor clicked, `PRINT`), `window` (the window clicked, `CTRL+PRINT`)
or `region` (a dragged region, `SHIFT+PRINT`), picked with `hyprdori-pick`, or a left, right or
middle click on the bar's screenshot icon; Escape cancels. The screen freezes first (`hyprpicker -r
-z`), so whatever the shell has open (dropdowns, launchers, the Control Center) is in the picture
even though the picker takes the keyboard and closes it. grim saves
`~/Pictures/Screenshots/DATE_hyprdori.png`, wl-copy puts it on the clipboard, and a notification
(sender `screenshot`) offers **Edit**, which opens it in satty (floated and centered at 80% of the
screen by `rules.lua`): draw arrows, boxes and text, crop or blur parts, then save it over the file
or copy it, which closes it. One at a time (`$XDG_RUNTIME_DIR/hyprdori-screenshot.lock`). From the
start until it's saved or cancelled it tells the shell (`qs ipc call screenshot state on|off`),
which shows the bar's screenshot icon in the text color; it's lit 0.2 s before the screen freezes,
so a revealed icon has slid out by then, and is in the picture.

### `hyprdori-record`

Records the screen: `output` (the monitor clicked, `SUPER+PRINT`), `window` (the window clicked,
`SUPER+CTRL+PRINT`) or `region` (dragged, or the window or monitor clicked, `SUPER+SHIFT+PRINT`),
picked with `hyprdori-pick`, or a left, right or middle click on the bar's recording dot; any of
them again, `stop` or a click on the dot while it's red stops it. A window is recorded as the
rectangle it has when picked: what moves into it is recorded, the window moved away isn't. A region
that is a whole monitor is recorded as that monitor. Any other region is framed in the accent while
it records (the shell's `record frame`), just outside it, so the frame isn't recorded.

gpu-screen-recorder encodes on the GPU the monitor is connected to (on a hybrid laptop the
integrated one for its own screen), H.264 at a constant frame rate, into
`~/Videos/Recordings/DATE_hyprdori.mp4`. Where it can't start (not installed, or a GPU it doesn't
know) and no stop came first, wf-recorder records instead, on the CPU; it takes one sound device, so
desktop and microphone together go through a sink made for the recording (`pactl`), unloaded after.
Settings > Screen > Screen record: the frame rate (30 to start with), the sound (the desktop's, the
microphone's, both mixed into one AAC track, or none, the default).

While it records it holds logind's idle lock (`systemd-inhibit --what=idle`), so idle doesn't lock
or sleep, and tells the shell (`qs ipc call record state on|off`) for the bar's dot; `status` prints
`recording` or `idle` (the shell asks once when it starts). When the recorder exits, a notification
(sender `record`) shows a frame from its start (as its image) and its duration and size on rows of
their own, and offers **Open**; or it says what failed.

Files: `$XDG_RUNTIME_DIR/hyprdori-record.pid` (the recorder, while it runs), `.stopped` (a stop
came), `.mixer` (wf-recorder's sink), `.log` (the recorders' output, for the failure message),
`.lock`, and `hyprdori-record/` (the notifications' frames, removed the next day). The log's first
line is what it was asked to record.

### `hyprdori-single-window`

A lone tiled window keeps the shape in `hypr/configs/single-window.lua` instead of filling the
screen. `hyprdori-single-window` (toggle, `SUPER+SHIFT+S`) or `on|off`. On while
`~/.local/state/hyprdori/single-window` exists, which `hyprland.lua` checks at every (re)load.

### `hyprdori-sysinfo`

System information: fastfetch in a kitty window (class `hyprdori-sysinfo`, floated by `rules.lua`)
sized to its output; any key closes it, and running it again while open closes it. The size that fit
is kept in `~/.local/state/hyprdori/sysinfo.fit` and set as a window rule before the next launch.
Called by `SUPER+SHIFT+I` and the ⓘ buttons (app menu, Control Center).

### `hyprdori-keybinds`

Every binding in `hypr/configs/bindings.lua` as JSON, by section: a `-- Name` comment line starts a
section, a `-- description` after `hl.bind(...)` names a binding, `--> keys | description` describes
one made in a loop. Called by the shell's Keybindings window (`SUPER+/`).

### `hyprdori-network`

The Network dropdown's details and actions, through NetworkManager (nmcli).

<!-- prettier-ignore -->
| Arguments | Does |
|---|---|
| `status` | JSON: wired devices, VPNs, details, DNS |
| `wired on\|off IFACE` | connect or disconnect a wired device |
| `vpn up\|down\|delete NAME`, `vpn import FILE.conf` | VPNs; WireGuard configs from `~/.config/wireguard` or `~/Downloads` |
| `dns auto\|cloudflare\|google\|quad9`, `dns custom "1.1.1.1 9.9.9.9"` | DNS for the active connections. A provider only over TLS, the certificate checked by its name (systemd-resolved, `hyprdori-resolved`); custom servers too when each is written with its name (`1.1.1.1#cloudflare-dns.com`); Automatic leaves it to resolved (TLS where the server has it). `status` says whether the DNS is encrypted |
| `speedtest` | JSON lines: ping, download, upload (Cloudflare's endpoints). Measured as omarchy-speedtest does: 8 connections, connecting and warm-up left out of a 5 s window, downloads from the first byte, uploads by what the server's TCP acknowledged (`TCP_INFO`). A connection that fails while measured fails the test; Cloudflare's limit on tests per address (HTTP 429) says so |
| `stats` | JSON: the default route's interface, addresses, byte counters, a ping to the router and 1.1.1.1 |
| `band [auto\|2.4\|5\|6]` | the Wi-Fi band in use and available, and the bands of each network in range; or pin one |
| `qr [IFACE]` | the connected Wi-Fi as a QR matrix (qrencode) |
| `password IFACE` | the connected Wi-Fi's password |
| `eap SSID IDENTITY` | join a WPA-Enterprise network, the password on stdin |

Called by the shell (`services/Network.qml`, `modules/network/`).

### `hyprdori-bluetooth`

Pairs a Bluetooth device for the Bluetooth dropdown: pair, trust, connect. BlueZ asks a pairing
agent to confirm a pairing or to show a code, and Quickshell has none, so this command is the agent
while it pairs, and only then (the D-Bus path `/org/hyprdori/bluetooth/agent`, KeyboardDisplay). A
confirmation is a notification with Confirm and Deny; a code to type on a keyboard is a notification
that shows it; a device that wants a PIN typed on this side is refused with a message. The code is
in the notification's title, and the device's name in its body is one line of at most 40 characters,
without control or text-direction marks: a device names itself, and a name with a line break, a
length that pushes the code out of the popup, or U+202E (which draws what follows backwards) could
otherwise show a code of its choosing. A device without a screen accepts the code on its own, so the
confirmation asks only to check the code where the device shows one. Pairing waits up to 60 s,
connecting 30 s; a failure is a notification. Each step goes to the journal
(`journalctl -t hyprdori-bluetooth`): the device's name as it gave it, what BlueZ asked, the answer
(Confirm, Deny, or closed), and the pairing's and connection's result.

`hyprdori-bluetooth pair ADDRESS`. Called by the shell (`services/Bluetooth.qml`) for a device that
isn't paired; a paired one is trusted and connected by the shell itself. Needs `python-dbus` and
`python-gobject`.

### `hyprdori-resolved`

DNS through systemd-resolved, encrypted (DNS over TLS) where the server has it. `on` writes
`/etc/systemd/resolved.conf.d/hyprdori-dns.conf` (TLS tried with every server, plain where it has
none; Quad9 and Cloudflare when no connection has DNS servers; mDNS and LLMNR left to Avahi), turns
resolved on, links `/etc/resolv.conf` to its stub (the old file kept as
`/etc/resolv.conf.hyprdori-dns-bak`) and reloads NetworkManager, which then hands resolved each
connection's servers. When names don't resolve after that, everything is put back and it exits 1.
`off [--disable]` puts NetworkManager's own `/etc/resolv.conf` back (or the machine's own file from
before) and removes the settings file; `--disable` also turns resolved off. `status` prints on or
off. Root through sudo.

Called by `install.sh` (which records the changes), a migration for machines installed earlier, and
`uninstall.sh` (`--disable` when the record shows Hyprdori turned resolved on).

### `hyprdori-yazi-live`

yazi that reopens in the same folder when the theme changes (yazi can't reload its theme): it
registers in `$XDG_RUNTIME_DIR/yazi-live/<pid>.client`; `hyprdori-theme-set` touches `<pid>.restart`
and tells it to quit, and this starts it again. `hyprdori-yazi-live [yazi args]`;
`YAZI_LIVE_CWD_OUT=FILE` writes the last folder there. Called by `SUPER+E` (in kitty), zsh's `y`,
and `yazi.desktop` (`local/.local/share/applications/`), which opens folders from other apps
(`inode/directory`).

### `hyprdori-autostart`

The rest of what starts at login: clipboard history (`wl-paste --watch cliphist store`, kept in RAM
in `/tmp/cliphist-<uid>`, which `~/.config/cliphist/config` points cliphist at), with
limine-snapper-sync installed its two notifications (`limine-snapper-restore --notify`: after
booting a snapshot, an offer to restore it; `limine-snapper-notify`: menu sync errors, following the
journal) as Hyprland doesn't run their autostart entries, Spotify's theme setup
(`hyprdori-spicetify`, until done), in a virtual machine `hyprdori-vm-clipboard` (the clipboard
shared with the host, which the spice-vdagent package's own agent carries through Xwayland, to and
from Wayland apps; a second agent started here kept one busy until the first copy). ROG Control
Center isn't started: it's opened from the launcher when needed. Your own additions go here. Called
by autostart.

### `hyprdori-browser`

The default browser, opened, named or changed. Whatever the system has as its default web browser
(`xdg-settings`, kept in `~/.config/mimeapps.list`) is what the browser key opens, links open in,
and web apps prefer when it's a Chromium-based one. A fresh install's is the one picked first.

`hyprdori-browser [URL...]` (opens it: `SUPER+CTRL+Return`), `default` (its launcher entry), `list`
(the Chromium-based browsers installed, the default marked), `set NAME` (a command from the list, or
any browser's launcher entry: `firefox`).

The known Chromium-based browsers are the rows of `local/.local/lib/hyprdori/browsers` (command,
launcher entry, process, web app window class, policy folder): those can hold web apps and get the
theme's color. A browser is added by its row, then `hyprdori-browser-theme-setup` once more.

### `hyprdori-webapp`

Web apps: a site in its own browser window, with a launcher entry and an icon.

`hyprdori-webapp` (asks), `--window` (Manage WebApps: a `hyprdori-present` window from the Control
Center or the app launcher: list them, install (the browser, then name, address and icon for as many
as you like) or uninstall, back to the choice after each until Close),
`install NAME URL [ICON] [--browser B]`, `list`, `remove NAME`, `launch [--browser B] URL` (the
entries run this, with the browser they were made for). B: an installed Chromium-based browser
(`chromium`, `brave`, `google-chrome-stable`, `vivaldi-stable`: the rows of
`local/.local/lib/hyprdori/browsers`; web apps need its `--app` mode); without it the default
browser when it's one of those, else the first installed. Their windows are named `brave-<site>…` in
Brave and `chrome-<site>…` in Chromium and Chrome (the entries' `StartupWMClass`, which the bar uses
for their icon and name; Hyprland's web app rules match both). Entries:
`~/.local/share/applications/webapp-*.desktop`; icons: `~/.local/share/icons/hicolor/256x256/apps/`.
Icons from a URL, a file, dashboardicons.com, or the site's favicon. With no Chromium-based browser
installed, the window says so above its choices (and Install does), and an entry's launch fails with
a notification (`webapps`) naming the site and how to install one (`paru -S chromium`).

### `hyprdori-spicetify`

Spotify in the theme's colors through Spicetify: its "hyprdori" theme
(`~/.config/spicetify/Themes/hyprdori/`, `color.ini` and `user.css`), which `hyprdori-theme-set`
writes for every theme from `templates/spicetify-*.tpl` and refreshes on every switch
(`spicetify refresh`; an open Spotify shows it when restarted). This sets it up once: Spicetify's
config pointed at Spotify as spotify-launcher installs it
(`~/.local/share/spotify-launcher/install/usr/share/spotify`) and at that theme, then patched:
`spicetify apply` with a backup of this Spotify, `restore backup apply` when Spicetify's
preprocessing is outdated, and when Spotify updated itself (spotify-launcher, on opening; that also
undoes the patch) the old backup cleared and a new one made (`clear`, `backup apply`). Only once
Spotify has run with you logged in (`autologin.` in `~/.config/spotify/prefs`) and is closed;
otherwise nothing (in a terminal it says what's missing). Without `spicetify-cli` (Spotify installed
by hand, without its `[spotify-launcher]` companion), the first close of Spotify brings a
notification saying so, once (`~/.local/state/hyprdori/spicetify-missing` until it's installed).
Done means our theme and a backup from the Spotify installed now (spotify-launcher's `state.json`):
after Spotify updates itself, it's not done, and the next chance applies it again.
`hyprdori-spicetify` (if not done), `--force` (again), `--wait` (after up to 20 s for Spotify to
exit), `--check` (exit 0 if done). Called by `hyprdori-autostart` at every login, by the shell with
`--wait` whenever Spotify's window closes (`services/System.qml`; a few file checks once done), by
the update window's **Spotify's theme**; `hyprdori-update` runs `--force` once it's set up (Spotify
closed; open, it says to close it and run that).

### `hyprdori-vm-clipboard`

In a virtual machine: the clipboard between X11 and Wayland apps, which Hyprland's bridge doesn't
carry there, so the one shared with the host (spice-vdagent, X11 only) reaches every app. Text only,
both ways, each copied only when it differs from the other side (no loops); it waits for changes
(`clipnotify` for X11, `wl-paste --watch` for Wayland, which runs `--to-x11`), no polling. Started
by `hyprdori-autostart` in a VM (`xclip` and `clipnotify` from `[guest]`); remove that line to go
without.

### `hyprdori-sysmon`

System monitor: btop (through `~/.local/bin/btop`, which keeps a sleeping NVIDIA card asleep) in a
kitty window (class `hyprdori-sysmon`, floated, centered, 60 % × 65 % of the screen below the bar by
`rules.lua`). Only one: run again while it's open, it's brought to the front. btop's own launcher
entry is hidden (`local/.local/share/applications/btop.desktop`), so the app launcher's **System
monitor** is the one.

## Upkeep

### `hyprdori-update`

Updates everything: pacman and AUR packages (paru, which shows Arch news first), Flatpak apps, the
Limine menu (the ESP's `limine.conf`, when it's Hyprdori's: `hyprdori-installed menu`) when Limine
or a kernel changed (its Snapshots folder doesn't count), Neovim's plugins (`Lazy sync` on the
machine marked by `~/.config/hyprdori/plugin-updates`, which then commits `lazy-lock.json`;
elsewhere `Lazy restore` and `clean`, the committed versions, the file left alone, so pulling never
clashes on it) and Mason tools, spicetify, Hyprdori itself (on `main` only, which it brings up to
GitHub's with `git fetch` and `git merge --ff-only`; uncommitted changes stay, such as Settings'
Save as defaults or btop saving its own settings, and when a new commit changes one of those files
git changes nothing and the update names the file to commit or undo; local commits not pushed, or
another branch checked out, leave the repo as it is, with a note), the links (the repo's folders
stowed again, as `install.sh` does: files added since the install linked, removed ones unlinked;
with a file in the way it lists it and changes nothing), then Hyprdori's new migrations
(`hyprdori-migrate`), what goes with an app installed by hand since (a section of
`packages/apps.conf` named after an installed app, such as `[spotify-launcher]`'s `spicetify-cli`,
and herdr's navigation plugin), and the NVIDIA power settings and the NumberPad's driver where
they're installed (`hyprdori-nvidia-power install`, `hyprdori-numberpad install`, which build them
again only when the repo's PKGBUILD is newer); lists new `.pacnew` files and says when to reboot.
With snapshots (snapper's `root` config, `install.sh` on a btrfs root) it first takes one of `/`
("Before update DATE", the newest 5 kept, cleaned up at once), which limine-snapper-sync puts in the
boot menu. On battery it first asks whether to go on, keeps the machine awake while it runs
(`hyprdori-awake`), and asks for the password once at the start (`hyprdori-sudo-hold`). Ctrl+C stops
it; when a step that runs through sudo (the snapshot, the packages, the boot menu) didn't finish, it
asks whether to go on, as Ctrl+C there reaches only pacman: Ctrl+C or n stops, no answer in 30 s (or
`--yes`) goes on. In the window, Ctrl+C ends the update and leaves its output to read. Flathub's app
catalogue is refreshed behind a spinner before the apps' update, as on a slow connection it takes a
while and prints nothing. DaVinci Resolve is left out of the packages
(`paru --ignore davinci-resolve`) and of the counts below: `hyprdori-davinci` installs it from the
zip downloaded by hand, whatever the AUR has. `hyprdori-update [--yes]`. Run by hand;
`hyprdori-maintenance --upgrade` runs it first. `hyprdori-update --notify`: counts the updates
waiting (`checkupdates`, `paru -Qua`, Flatpak; nothing installed) and, with any, a notification
whose Update opens the update window; run every Saturday at 10:00 (or the next login after) by
`hyprdori-update-check.timer` (`local/.local/share/systemd/user/`, enabled by `install.sh`).
`hyprdori-update --window`: a `hyprdori-present` window (`SUPER+CTRL+U`, the Control Center's update
button, the app launcher's **Update**) to choose: Check for updates (lists what's waiting in the
repos, the AUR and Flatpak, with no password, keeps the count for the update button, then asks
whether to update; counted as `--notify` counts), this, the boot menu and splash
(`hyprdori-theme-boot --force`), maintenance (`hyprdori-maintenance`) or Spotify's theme
(`hyprdori-spicetify --force`, with Spotify closed), then its output.

### `hyprdori-kernel-preset`

A kernel installed later (`linux-lts`, `linux-zen`, `linux-g14`, ...) onto the boot menu. The kernel
package's install writes the stock mkinitcpio preset, which puts the kernel and image in `/boot`,
where Limine can't read them. This writes the preset `install.sh` writes (the ESP's `arch/`), copies
the kernel there, builds the image (`mkinitcpio -p`), removes the copies in `/boot`, and writes the
menu again (`limine/install.sh` with its `# Options:`). Later updates of that kernel go there by
themselves; with the ESP at `/boot` the stock preset already puts them on it, and only the menu is
written, unless the preset builds a unified kernel image (archinstall can set that up): then its
preset is written with the kernel and image in `/boot`, and the old unified image removed. Limine's
menu lists only kernels with an image; `limine/install.sh` names the ones it leaves out.
`hyprdori-update` adds or drops menu entries when kernels change; its "Boot menu and splash"
(`hyprdori-theme-boot`) runs this first. Install the kernel's `-headers` first where NVIDIA's DKMS
modules must be built for it. Only with Hyprdori's boot menu: another boot loader reads its kernels
where the package puts them.

`hyprdori-kernel-preset` (every installed kernel whose preset isn't Hyprdori's, and the menu written
again when a kernel on the ESP is missing from it: a reinstalled kernel gets its old preset back
from pacman's `.pacsave`, so it's already there) or `hyprdori-kernel-preset KERNEL...`. Asks for the
password; stops when the ESP lacks about 200 MB a kernel. Writes `/etc/mkinitcpio.d/KERNEL.preset`
(the old one kept as `.preset.bak`), `ESP/arch/vmlinuz-KERNEL` and `initramfs-KERNEL.img` (in
`/boot` with the ESP there), the ESP's `limine.conf`; removes the preset's unified kernel images.

### `hyprdori-present`

The look of the windows that explain, ask, then run something, in the theme's colors:
`window CLASS TITLE COMMAND...` (a floating kitty window; class `hyprdori-window` has the rule in
`rules.lua`, 900 × 600, and the bar shows TITLE with its icon from `WindowTitle.qml`'s
`shellIcons`), `header` (the text logo, `dori-text`, in magenta), `box LINE...` (framed in muted, as
Neovim's window borders), `confirm QUESTION` (Yes / No buttons, exit 0 for Yes),
`choose HEADER OPTION...` (prints the one chosen), `input PROMPT`, `step TEXT` (a heading),
`spin TITLE COMMAND...` (the command with the end's dot spinner and TITLE while it runs, its output
shown after, its exit status kept; for silent commands that ask nothing), `spin TITLE` (the same
until its input closes, for the caller's own work: the update window's check, the wallpaper
generator's drawing, Manage WebApps' install), `done [STATUS]` (Done, or that it failed; any key
closes). `header`, `box` and the questions make room for themselves first: a `hyprdori-window` too
short for them grows (centered, up to its screen's height without the bar), so the logo, the
explanation and the choices are seen at once; other terminals are left alone. Drawn with `gum`;
plain text and Y/n questions without it. Reads `~/.config/theme/current/colors.sh`. Used by
`hyprdori-theme-boot --window`, `hyprdori-update --window`, `hyprdori-logo-wallpaper --window`,
`hyprdori-webapp --window` and `hyprdori-update`'s steps.

### `hyprdori-sudo-hold`

`hyprdori-sudo-hold PID`: asks for the password once (`sudo -v`; not at all while sudo still has
it), then renews sudo's timestamp every 60 s (`sudo -n -v`, which never asks) until PID exits, so
long downloads and builds don't make sudo ask again. The timestamp is this terminal's only and ends
with the script (at most a minute later); sudo's own 5 minutes only stretch to the script's run.
Used by `install.sh`, `hyprdori-update` and `hyprdori-maintenance` with their own `$$`.

### `hyprdori-awake`

`hyprdori-awake PID WHAT`: keeps the machine awake while a long script runs. It holds logind's idle
lock (`systemd-inhibit --what=idle`) until PID exits, and the shell's idle timer waits for that lock
before locking or sleeping (checking once a minute while it's held). On a laptop running on battery
(its own battery discharging; a mouse's doesn't count) it first asks whether to go on, naming WHAT
("the update"), and exits 1 on no; with `HYPRDORI_AWAKE_ASKED` set (a script running another that
already asked) it doesn't ask again. Used by `install.sh`, `hyprdori-update`, `hyprdori-maintenance`
and `hyprdori-theme-boot`, before their password. Any other long command can hold the same lock:
`systemd-inhibit --what=idle --why="Copying" rsync ...`.

### `hyprdori-migrate`

Runs the files in `migrations/` that haven't run on this machine, oldest first: one-time changes an
update needs (a renamed folder, a removed system file). Done ones are kept in
`~/.local/state/hyprdori/migrations/`. A failed one stops the run and runs again next time; with
none to run it says so. `migrations/` is empty (or missing) until an update needs one.
`hyprdori-migrate`, or `--mark-done` (a fresh install: `install.sh`). Called by `hyprdori-update`.

### `hyprdori-maintenance`

Monthly clean-up, each step showing what it frees and asking first: the package cache (paccache,
keeping the last versions), AUR build folders (`~/.cache/paru/clone`), orphaned packages, unused
Flatpak runtimes, download and build caches (pip, go, npm, winetricks, thumbnails), crash dumps
(`/var/lib/systemd/coredump`), the journal; then lists failed services and `.pacnew` files to merge.
Leaves browser, shader and Spotify caches. On battery it first asks whether to go on, keeps the
machine awake while it runs (`hyprdori-awake`), and asks for the password once
(`hyprdori-sudo-hold`). Its output also goes to
`~/.local/state/hyprdori/logs/sysmaintenance-<date>.log`; it keeps the newest 10 of those and the
newest 3 of `install.sh`'s logs there (each with its PKGBUILDs). `hyprdori-maintenance [--upgrade]`
(`--upgrade` runs `hyprdori-update` first).

### `hyprdori-davinci`

Installs or updates DaVinci Resolve from the zip downloaded from Blackmagic Design's site, whatever
its version: the AUR's version plays no part. It's built as a pacman package (`davinci-resolve`) by
Hyprdori's own PKGBUILD, `packages/davinci-resolve/` (made from the AUR package's), which says what
goes where: the program in `/opt/resolve`, its launchers, menu entries, icons and udev rules. That
folder is copied to `~/.cache/hyprdori/davinci-resolve` with the zip's version written into `pkgver`
and the zip linked in beside it, then `makepkg --syncdeps --install --force --cleanbuild --clean`
runs there (its work folders in `build/`, the package beside the PKGBUILD). The zip isn't checked
against a checksum, as it's downloaded by hand. On battery it first asks whether to go on, keeps the
machine awake while it runs (`hyprdori-awake`), and asks for the password once
(`hyprdori-sudo-hold`). A build takes several minutes and about six times the zip's size in free
space (some 26 GB, checked first). Its work folders are removed after, whether it worked, failed or
was stopped with Ctrl+C, and so is a package it began and didn't finish. The package just built and
the newest one before it stay in that folder, to install again or go back to
(`sudo pacman -U FILE`); other ones are removed. The zip stays where it is. `hyprdori-update` leaves
DaVinci Resolve to this. It covers the free version only, not Studio. `hyprdori-davinci` takes the
newest `DaVinci_Resolve_VERSION_Linux.zip` in the Downloads folder (`xdg-user-dir DOWNLOAD`), when
it's newer than the installed version; `hyprdori-davinci --archive ZIP` (`-a`) takes that zip,
whatever version is installed (an older one too). Run by hand.

### `hyprdori-numberpad`

Installs or removes the driver for the NumberPad, the number keys lit up on some ASUS laptops'
touchpads. It's asus-linux-drivers'
[asus-numberpad-driver](https://github.com/asus-linux-drivers/asus-numberpad-driver) at a tested
commit, built as a pacman package (`hyprdori-asus-numberpad`) by Hyprdori's own PKGBUILD,
`packages/asus-numberpad/`, which says what goes where: the driver in
`/usr/share/hyprdori-asus-numberpad/`, a user service in the Hyprland session
(`hyprdori-asus-numberpad.service`, `graphical-session.target`; it logs warnings and errors only,
since upstream's INFO level records every key typed on the pad), udev rules giving the logged-in
user the touchpad's own devices and `/dev/uinput` (no `input`, `i2c` or `uinput` group needed), and
`uinput` loaded at boot. Upstream's own installer isn't used: it reports the machine's UUID to
Google Analytics without asking and installs X11 and ibus parts Hyprland doesn't need. Only on the
touchpad it's tested on (`hyprdori-hw numberpad`: `ASCF1400 2808:0242`, a ROG Strix G16 G615LR's,
with a layout of its own, `hyprdori_g615lr.py`: upstream's `g635` keys, with the grid and the
top-right on/off corner measured from a photo of the lit pad. `g635`'s grid sat up to 4 mm above and
left of the printed keys, and its corner caught only the right half of the NUMLK print; `g533`'s
grid is further off); elsewhere it says so and does nothing.

`hyprdori-numberpad install`: when the repo's version is newer than the installed one (or none is),
its dependencies with paru (`python-periphery` is in the AUR), then the PKGBUILD folder copied to
`~/.cache/hyprdori/hyprdori-asus-numberpad` and built there (`makepkg`, its work folders in
`build/`, removed after), installed with `pacman -U`; upstream's installer's leftovers removed (its
user service, udev rules, module files, `/usr/share/asus-numberpad-driver`,
`/var/log/asus-numberpad-driver`, the `numberpad` group: both drivers would take the same touchpad);
the rules applied at once; the service enabled, and started in a Hyprland session (from a console it
starts with the next one). Up to date, it says so and changes nothing. One password
(`hyprdori-sudo-hold`). `hyprdori-numberpad remove`: the service stopped, the package removed with
its dependencies (pacman asks); the settings stay. Called by `install.sh` (asked with the ASUS
laptop), `hyprdori-update` (where it's installed) and `uninstall.sh` (the service and the package);
run by hand.

On the touchpad: hold the top-right corner a second to turn the NumberPad on or off; while it's on,
hold the top-left corner to step its light through 8 levels. Its settings are
`~/.config/hyprdori/numberpad/numberpad_dev` (upstream's options, read again when the file changes),
copied from the package's the first time; the driver also keeps its state there (on or off, the
brightness). It always starts off: restoring "on" at start left the pad unlit while the driver took
it as on, so the first hold after login only turned it off. Hyprdori's settings:

<!-- prettier-ignore -->
| Option | Value | Why |
|---|---|---|
| `sys_numlock_enables_numpad`, `numpad_disables_sys_numlock` | 0, 0 | apart from NumLock: on Hyprland a NumLock sent through the driver's keyboard doesn't change the touchpad's LED, which turned the pad straight back on (flicker); Hyprland's NumLock stays as it is |
| `enabled_touchpad_pointer` | 0 | the whole touchpad is number keys while it's on: tap-to-click can only be turned off on GNOME, KDE or X11, so taps would click too |
| `press_key_when_is_done_untouch`, `key_repetitions` | 0, 1 | a key goes on touch and repeats while held |
| `multitouch` | 1 | each finger's key is let go of; with one finger tracked, a second one left the first key held down |
| `top_left_icon_slide_func_disabled` | 1 | no calculator key from a slide out of the top-left corner (none is printed there) |
| `top_right_icon_slide_func_activation_radius` | 9999 | no turning on or off by a slide out of the top-right corner (the radius is past the touchpad's size): with the corner widened to the printed NUMLK, a pointer movement starting there would toggle the pad |
| `touchpad_disables_numpad` | 0 | no check every half second, while the pad is on, whether the touchpad was turned off (it asks KDE, then `gsettings`, which Hyprland doesn't use) |

The package patches one driver bug (`finger-position.patch`): a touch at the same height or column
as the previous one in its slot arrives without that position, since the kernel sends only what
changed, so a hold in the corner or a key tap was sometimes missed.

### `hyprdori-nvidia-power`

Installs or removes the NVIDIA card's power settings for laptops, so the card powers off while
nothing uses it. It's asus-linux's
[nvidia-laptop-power-cfg](https://gitlab.com/asus-linux/nvidia-laptop-power-cfg) at a tested commit,
built as a pacman package by Hyprdori's own PKGBUILD, `packages/nvidia-laptop-power-cfg/`, from
upstream's files unchanged: `/etc/modprobe.d/nvidia.conf` (the driver's runtime power management,
`NVreg_DynamicPowerManagement=0x02`, and S0ix) and `/usr/lib/udev/rules.d/80-nvidia-pm.rules` (the
kernel may power the card down, `power/control` = `auto`). The rule acts on `add` as well as `bind`:
with the driver loaded in the initramfs (`install.sh`'s `/etc/mkinitcpio.conf.d/nvidia.conf`) the
`bind` happens before the rule is there, and only the `add` that follows the switch to the real
system reaches it. The g14 repo's build of the same version acted on `bind` only, so the card never
powered off. Only on a laptop with an NVIDIA card next to another GPU (`hyprdori-hw hybrid`); tested
on a ROG Strix G16 G615LR.

`hyprdori-nvidia-power install`: when the repo's version is newer than the installed one (or none
is), the PKGBUILD folder copied to `~/.cache/hyprdori/nvidia-laptop-power-cfg` and built there
(`makepkg`, which fetches the two files from the pinned commit and checks them; its work folders in
`build/`, removed after), installed with `pacman -U`, then a `bind` event sent again for the NVIDIA
devices so the card may power off at once (the driver's options apply from the next boot). Up to
date, it says so and changes nothing. One password (`hyprdori-sudo-hold`).
`hyprdori-nvidia-power remove`: the package removed. Called by `install.sh` (with the ASUS laptop)
and `hyprdori-update` (where it's installed); run by hand.

### `hyprdori-ogc`

Adds or removes the Open Gaming Collective's pacman repo, `[ogc]`, where the ASUS-Linux project
publishes its packages (asusctl and ROG Control Center as soon as they're released, the `linux-ogc`
kernel, `cardwire`), following its
[Arch guide](https://opengamingcollective.github.io/asusctl/distributions/arch.html). Optional:
Arch's own repos have asusctl and ROG Control Center, and as the last repo in `/etc/pacman.conf`
(where the guide puts it) `[ogc]` supplies only what they don't, since pacman takes a package from
the first repo that has it.

`hyprdori-ogc` says whether it's there. `hyprdori-ogc add`: the repo's signing key
(`F79100EF8C802DAB81C323BB8EEA5962FE510E19`) fetched by its whole fingerprint (from the keyserver
pacman's `gpg.conf` names, else `keyserver.ubuntu.com`) and trusted (`pacman-key --lsign-key`), then
`[ogc]` added at the end of `/etc/pacman.conf`; its package list comes with the next full upgrade
(`hyprdori-update`), never with `pacman -Sy` alone, which would leave a partial upgrade.
`hyprdori-ogc remove`: `[ogc]` taken out again (the new file read back with `pacman-conf` first);
the key and anything installed from it stay. Run by hand, and by `install.sh` with the graphics
modes (Cardwire comes from `[ogc]`) and `uninstall.sh` once Cardwire is removed, where `install.sh`
added the repo.

### `hyprdori-hw`

What the machine is, answered in one place, by exit status: `hyprdori-hw laptop && ...`. With
several checks all must hold. Nothing is cached; a check reads a few files under `/sys`.

<!-- prettier-ignore -->
| Arguments | What |
|---|---|
| (none) | everything found, a line each |
| `laptop` `asus` `vm` | a laptop's case; a laptop made by ASUS; inside a virtual machine |
| `numberpad` | an ASUS touchpad with the NumberPad `hyprdori-numberpad` is set up for (`ASCF1400 2808:0242`, a ROG Strix G16 G615LR's) |
| `nvidia` `intel` `amd` `hybrid` | a GPU of that maker; a laptop with NVIDIA next to another GPU |
| `dual-gpu` | a laptop with two GPUs of any maker (the built-in one and a graphics card: Cardwire's graphics modes) |
| `intel-wifi` | an Intel Wi-Fi card (the `iwlwifi` driver has one) |
| `battery` `on-battery` | a battery of its own (a mouse's doesn't count); running on it |
| `btrfs` `encrypted` | the root file system is btrfs; the initramfs unlocks encrypted drives |
| `gpus` | every GPU's PCI vendor id |
| `boot-gpu` | the vendor id and driver of the GPU the firmware's screen is on |
| `firmware` | the `linux-firmware-*` packages the loaded drivers draw from, and the installed ones they don't, with sizes; changes nothing |

Used by `install.sh` (the package lists, the questions' defaults), `hyprdori-awake` (on battery),
`hyprdori-autostart` (in a virtual machine), `hyprdori-numberpad` (its touchpad).

### `hyprdori-installed`

Which of Hyprdori's boot and login parts this machine has, by exit status:
`hyprdori-installed menu && ...`; with several, all must hold. Each part is set up only when chosen
at install, and each leaves a mark this reads (a file or two, nothing cached).

<!-- prettier-ignore -->
| Arguments | Set up when |
|---|---|
| (none) | each part, a line each: yes or no |
| `menu` | the ESP's `limine.conf` was written by `limine/install.sh` (Hyprdori's Limine menu; a plain one, `--plain`, is no longer Hyprdori's); with an ESP only root reads, `/etc/hyprdori/menu`, which it leaves |
| `--esp` | prints where the ESP is mounted: the first of `/efi`, `/boot` and `/boot/efi` whose partition is an EFI system partition by its type (a FAT `/boot` of the XBOOTLDR type isn't); exit 1 with none |
| `--kernels` | prints where the boot menu's kernels are: `/boot` with the ESP there (the stock presets' place, on the ESP already), else `ESP/arch` |
| `splash` | Plymouth's `hyprdori` theme is installed and the `plymouth` hook is in `/etc/mkinitcpio.conf` |
| `login` | `/etc/sddm.conf.d/hyprdori.conf` is there (SDDM with Hyprdori's settings) |

Used by `install.sh` (parts set up already aren't asked about again), `uninstall.sh`,
`hyprdori-update` (Limine's menu), `hyprdori-theme-boot`, `hyprdori-kernel-preset`.

### `hyprdori-check`

Checks the repo before a commit, in about a second: every shell, Python, Lua, TOML, JSON and QML
file parses; scripts start with `#!/usr/bin/env bash`, `#!/usr/bin/env python3` or `#!/bin/sh`;
shellcheck finds nothing in the scripts (`.shellcheckrc` lists what it leaves alone; without
shellcheck installed only their syntax is checked); every theme renders every template; the
settings' starting values agree (`Config.qml`, `defaults.json`, `theme_colors.py`'s
`SETTING_DEFAULTS`); the shell windows' titles agree (`rules.lua`, `Hypr.qml`, `WindowTitle.qml`);
the shell uses the themes' color names; no old names or paths; every path to a Hyprdori command
exists, and no shell variable runs into a command's name. Says all is well or lists what's wrong.
Writes nothing.

As git's pre-commit hook, once per clone (hooks aren't part of the repo); `git commit --no-verify`
skips it:

```bash
ln -s ../../local/.local/bin/hyprdori-check .git/hooks/pre-commit
```

### `btop`

A wrapper in front of `/usr/bin/btop` on hybrid laptops: btop's NVIDIA support would wake the card
and keep it on. While the card sleeps, btop runs on a copy of its config without nvidia in
`shown_gpus` (`$XDG_RUNTIME_DIR/btop-without-nvidia.conf`), and settings changed meanwhile are
copied back into `~/.config/btop/btop.conf` afterwards. With the card awake, it's btop as usual.
btop given a config file (`-c`) doesn't look in `~/.config/btop/themes` by itself, so the wrapper
names it (`--themes-dir`), and the current theme shows. While it waits for btop it's a process named
`btop` too, so it ignores the theme switch's reload signal (`pkill -USR2 -x btop`), which btop
itself handles; the switch's corner style goes into the copy as well.

## Logs

Hyprdori's commands write to the journal, each under its own name: `journalctl -t hyprdori-NAME`
(`-b -1` for the boot before, `-f` to follow). Hyprland and the shell send the output of what they
start to `/dev/null`, so they start Hyprdori's commands through `systemd-cat`: Hyprland through
`journal()` (`hypr/.config/hypr/configs/journal.lua`, in `bindings.lua` and `autostart.lua`), the
shell through `System.launch`. What a command prints on stdout is then information, on stderr a
warning; `systemd-cat` takes the command's place, so nothing more keeps running. Python commands
that log from anywhere they're started write to the journal themselves (`syslog`):
`hyprdori-bluetooth`, `hyprdori-monitors`, `hyprdori-wallpaper`.

What's logged is events (a sleep, a pairing step, a profile applied, a shell restart, a failure),
never a poll. What stays in files: the install and clean-up output (`~/.local/state/hyprdori/logs/`,
read like a terminal), `hyprdori-record`'s recorder output (`$XDG_RUNTIME_DIR`, read back for a
failed recording's reason), `/etc/hyprdori/install.log` (the record `uninstall.sh` reads, not a
log), and the installer's `/var/log/hyprdori-archinstall.log`. The shell keeps its own messages and
warnings (`qs log`) and runs without its detailed log (`--no-detailed-logs`), which would keep every
debug line in memory until logout; Hyprland keeps its own in `$XDG_RUNTIME_DIR/hypr/`.

## Files outside the repo

Everything Hyprdori keeps or makes, by place. Your settings are in the first two groups; the rest is
rebuilt as needed.

<!-- prettier-ignore -->
| Path | What | Written by |
|---|---|---|
| `~/.local/state/quickshell/by-shell/<id>/settings.json` | every setting from the Settings window | the shell |
| `~/.config/hypr/monitors.json` | monitor profiles, the text size | `hyprdori-monitors`, Displays |
| `~/.config/mimeapps.list` | what opens what, the default browser among it; copied from `packages/mimeapps.list` when there is none | `install.sh`, then apps, `xdg-settings`, `hyprdori-browser set` |
| `~/.config/hyprdori/backgrounds.json` | extra wallpaper folders | you (made empty) |
| `~/.config/hyprdori/numberpad/numberpad_dev` | the NumberPad driver's settings and state | `hyprdori-asus-numberpad.service` (Hyprdori's copied the first time), you |
| `~/.config/hypr/user/hyprdori-default.lua` | this machine's own Hyprland settings in Default (keyboard layouts and options, devices, bindings, rules), loaded last by `hyprland.lua`; saving it reloads Hyprland; a mistake in it is said in a notification. In the repo's folder when `~/.config/hypr` is a link to it (git ignores `user/`) | `install.sh` from `~/.config/hypr/user-templates/` (every setting commented out), then you |
| `~/.config/hypr/user/hyprdori-game.lua` | the same for Game mode, in place of `hyprdori-default.lua`, after Game's look; undone when Game goes off | `install.sh` from `~/.config/hypr/user-templates/`, then you |
| `~/.config/hyprdori/plugin-updates` | marks the machine whose updates update Neovim's plugins and `lazy-lock.json` | by hand |
| `~/.local/state/wallpaper/` | the wallpaper choice (`state.json`, `current`), the lock screen's background (`lock.jpg`, `lock.json`) | `hyprdori-wallpaper` |
| `~/.local/state/hyprdori/` | the weekly check's (or the update window's Check for updates') count of waiting updates (`updates-waiting`, gone once they're installed; the Control Center's update button shows it), done migrations (`migrations/`), Single window's flag, System information's size (`sysinfo.fit`), each theme's chosen background (`theme-backgrounds.json`) | `hyprdori-update`, `hyprdori-migrate`, `hyprdori-single-window`, `hyprdori-sysinfo`, `hyprdori-theme-set` |
| `~/.config/theme/current/` | every app's rendered theme, the theme's name (`theme`), corners (`shape`) | `hyprdori-theme-set` |
| `~/.local/share/hyprdori/backgrounds/` | Hyprdori's backgrounds, removed by `uninstall.sh`: `default/` (each theme's own in `default/<theme>/`, and copies of pictures made the default), `added/` (pictures set from elsewhere, `hyprdori-wallpaper add`), `live/` (`hyprdori-convert-live-wallpapers`' copies, by default); pictures of your own go in the folders of `backgrounds.json` | you, `hyprdori-theme-set`, `hyprdori-logo-wallpaper`, `hyprdori-convert-live-wallpapers`, `hyprdori-wallpaper` |
| `~/.local/share/applications/hyprdori-*.desktop`, `herdr.desktop`, `btop.desktop`, `yazi.desktop` | the shell's windows in the app launcher (Settings, Displays, Keybindings, System information, System monitor, Update, Manage WebApps, Wallpaper generator), herdr in kitty (tiled), btop's own entry hidden, folders in yazi; links into `local/.local/share/applications` | stow (`local`) |
| `~/.config/hypr/configs/generated/` | `monitors.lua`, `theme.lua` (Hyprland reads both) | `hyprdori-monitors`, `hyprdori-theme-set` |
| `~/.config/kitty/text-size.conf` | kitty's font size | `hyprdori-monitors` |
| `~/.cache/wallpaper-thumbs/` | thumbnails | `hyprdori-wallpaper` |
| `~/.local/state/hyprdori/logs/` | each install's output (`install-<date>.log`, its PKGBUILDs in `install-<date>-pkgbuilds/`) and each clean-up's (`sysmaintenance-<date>.log`); the newest 3 and 10 kept | `install.sh`, `boot.sh`, `hyprdori-maintenance` |
| `~/.cache/hyprdori/nvidia-laptop-power-cfg/` | the NVIDIA power settings' PKGBUILD (copied from `packages/nvidia-laptop-power-cfg/`), the two files it fetched and the package built; its work folders (`build/`) only while it builds | `hyprdori-nvidia-power` |
| `~/.cache/hyprdori/hyprdori-asus-numberpad/` | the NumberPad driver's PKGBUILD and files (copied from `packages/asus-numberpad/`) and the package built; its work folders (`build/`) only while it builds | `hyprdori-numberpad` |
| `~/.cache/hyprdori/davinci-resolve/` | DaVinci Resolve's PKGBUILD and files (copied from `packages/davinci-resolve/`), the package just built and the newest one before it; the zip's link and the work folders (`build/`) only while it builds | `hyprdori-davinci` |
| `$XDG_RUNTIME_DIR/` (`/run/user/<uid>`) | `wallpaper/` (mpvpaper pids and sockets), `zsh-prompt/`, `yazi-live/`, `sleep-monitor.lock`, `hypr-monitors.lock` and `.last`, `hyprdori-screenshot.lock`, `hyprdori-record.pid`, `.stopped`, `.mixer`, `.log`, `.lock` and `hyprdori-record/`, `btop-without-nvidia.conf`, `hyprdori-mode` (Game mode's flag; Default has none) | the commands above; gone at logout |
| `/tmp/cliphist-<uid>/` | clipboard history | `hyprdori-autostart` |
| `/var/lib/hyprdori/` | for the login screen, which can't read your home: `theme.conf`, `cursor.conf`, `wallpaper`, `monitors.conf`, once `sddm/install.sh` has made it | `hyprdori-theme-set`, `hyprdori-wallpaper`, `hyprdori-monitors` |
| `/etc/hyprdori/` | `boot-theme` (what the boot splash and menu were built from), `install.log` (what `install.sh` changed and added, for `uninstall.sh`), `limine-entries.conf` (other systems' boot menu entries) | `hyprdori-theme-boot`, `install.sh`, by hand |
| `/etc/systemd/resolved.conf.d/hyprdori-dns.conf`, `/etc/resolv.conf` (a link; `/etc/resolv.conf.hyprdori-dns-bak`) | DNS through systemd-resolved, over TLS where the server has it | `hyprdori-resolved` |
| `/usr/local/bin/browser-theme-policy`, `/etc/sudoers.d/zz-hyprdori-browser-theme`, `/etc/{chromium,brave,opt/chrome}/policies/managed/color.json` | the browsers' color | `hyprdori-browser-theme-setup`, `hyprdori-theme-set` |
| `<profile>/chrome/userChrome.css`, `userContent.css`, the Hyprdori block in `<profile>/user.js`, in Firefox's, Zen's and Thunderbird's profiles in use | Firefox's, Zen's and Thunderbird's colors (links to `current/mozilla.css`) | `hyprdori-theme-set`, `hyprdori-mozilla-theme` |
| `<vault>/.obsidian/themes/Hyprdori/` (`theme.css`, `manifest.json`), in each vault Obsidian has opened | Obsidian's colors and fonts (a copy of `current/obsidian.css`) | `hyprdori-theme-set`, `hyprdori-obsidian-theme` |

The installers' own system files (login screen, splash, boot menu, initramfs, logind, pacman) are in
[install.md](install.md#what-the-installers-change-outside-your-home-folder).
