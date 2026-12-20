# Design

How the look is put together: where each choice lives, what reads it, and what changes when you
change something. Paths are as they are after stow (`~/.config/...`); in the repo they sit under the
package folder of the same name (`theme/.config/theme/...`, `local/.local/bin/hyprdori-*`). The
palette and how it reaches each app: [theming.md](theming.md).

## The big picture

There are five sources of style and one program that turns most of them into every app's format.

```
 Theme palette ──────────┐
 (themes/<name>/colors.toml)
                         │
 Settings (Quickshell) ──┼──►  hyprdori-theme-set  ──►  ~/.config/theme/current/*      ──► apps read these
 (fonts, cursor, icons,  │     (renders templates)  + copies where apps look       (many reload live)
  accents, lock colors)  │                          + reloads running apps
                         │
 Displays (text size) ───┘
 (hyprdori-monitors)

 Game mode / corner radius ──► square or rounded corners (hyprdori-theme-set --shape, Quickshell, Hyprland)

 Logos (theme/logo/dori-logo, dori-text) ──► hyprdori-logo-render ──► wallpaper, boot splash, boot menu
                              └─► fastfetch (kitty, System Information window)
```

The boot splash (Plymouth), the boot menu (Limine) and the login screen (SDDM) are system files
outside your home. They are built from the same sources, but by their own installers, run with sudo
(see [Boot and login](#boot-and-login)).

---

## 1. Settings (Quickshell)

The page's name shows only in the sidebar; the content starts with its first section.

**Where it's stored:** `~/.local/state/quickshell/by-shell/<id>/settings.json`. **Save as defaults**
writes `quickshell/.config/quickshell/config/defaults.json` in the repo, which is what a fresh
install starts with; **Reset to defaults** goes back to it.

<!-- prettier-ignore -->
| Page > section | Choices | Applied by |
|---|---|---|
| Style > System (the shell and Hyprland) | the theme (a list by each theme's accent; a pick switches as the theme picker does); accent per theme; Background (the theme's, or your choice from the wallpaper picker); corner radius (6); border width; cursor and size; icon theme; blur; animations; window buttons; Monospace only ("Applied to shell and Hyprland": the monospace font in the shell, Hyprland and the login screen) | `hyprdori-theme-set` (theme, accent, cursor, icons, window buttons; `--fonts` for Monospace only); the shell and `services/Hypr.qml` (radius, border, blur, animations) |
| Style > Shell | bar opacity (locked, with a hint, while Bar > General > Transparent is on); shell opacity (dropdowns, launchers, Settings, Displays, Keybindings); notification timeout | the shell |
| Style > Hyprland | active and inactive window opacity; gaps, in Default and in Game mode | `services/Hypr.qml` live, `hyprdori-theme-set --hypr` for the next start |
| Style > Lock screen ("Applies to login screen") | background (the theme's or your image); avatar; password field and power button opacity; preview (the field's corners are the corner radius) | the lock screen live; `--login` for SDDM; the boot splash at the next `hyprdori-theme-boot` |
| Fonts | the monospace font (the terminals', Mono variants included); the display font; hinting; antialiasing | `hyprdori-theme-set --fonts` |
| Bar > General | floating or full width, margin, transparent, clock, weather location and unit, tray icon style and apps in their own colors, the player's visualizer and its bars | the shell |
| Bar > Modules | each module, by the part of the bar it's in: on or off (`barDisabled`), Hidden (`barTucked`; the tray to start with), Reveal when active (`barRevealActive`), on each connected monitor (`barHidden`, by connector name; a new monitor shows all), and the center's and right side's order (`barOrder`, dragged by a module's grip; a right-side module with an active state can go to the center, and the list it's in says its part) | the shell |
| Displays | the display settings, the same editor as the bar's Displays dropdown (`DisplaysEditor`): every option a `SettingRow`/`SettingSlider`, the selected monitor's name beside the monitor buttons; enabled, primary, workspaces (centered, Defaults on the right) | resolution, refresh rate, scale, rotation, brightness, text size | variable refresh, colors, color depth; Reset, Revert, Apply | `hyprdori-monitors` on Apply, `reset` on Reset |
| Power & Sleep > Idle | lock and sleep times (a battery pair on laptops) | the shell |
| Power & Sleep > Graphics | Eco or Hybrid (a laptop with Cardwire) | Cardwire, through `hyprdori-gpu-mode` |
| Screen > Night light | night light temperature and schedule | `hyprdori-nightlight` |

**Shell windows and opacity:** Settings, Displays and Keybindings draw their own background at Shell
opacity; `rules.lua` overrides Hyprland's window opacity for them (`org.quickshell`) and for
browsers to full (`opacity = "1.0 override 1.0 override"`). Hyprland's opacity applies to every
other window.

**Hyprland's look from Settings** (Default only; those rows are dimmed in Game mode): gaps, corner
radius, active and inactive window opacity (fullscreen stays 1), blur and animations; the border
width in every mode. Each option under Style > System reaches both the shell and Hyprland.
`services/Hypr.qml` applies them at once, and `hyprdori-theme-set --hypr` writes them to
`configs/generated/theme.lua`, which `general.lua`, `decoration.lua` and `animations.lua` read.
Shell opacity is every shell surface but the bar (dropdowns, launchers, Control Center, Settings,
Keybindings, tooltips, the on-screen display, notification popups), each painted once; Bar opacity
is the bar alone, unless Bar > Transparent clears it.

### Building blocks (one place for each look)

<!-- prettier-ignore -->
| Component | Use |
|---|---|
| `SettingsSection` | a section: its heading in capitals in the text color, a step above the options' labels, 16 px above its options; a hint only where it says something (Lock screen: "Applies to login screen"). While the page doesn't fit (the window's `foldSections`, from every section's `fullHeight`) sections become dropdowns: the first open and the rest folded, a click on the heading slides one open or shut in one move (the gap under the heading slides with it), a divider under an open section's options only, its arrow down or up, lined up with steppers' arrows and switches' knobs. The Settings window has one height, enough for Displays |
| `Separator` | a faint line: between sections, under Settings' title row, and `vertical` between its sidebar and page (the sidebar sits on the window's background, its entries bold) |
| Settings' title row | across the window: the cog in the accent, SETTINGS in bold capitals a step above a dropdown's title (`Theme.titleSize + 1`), the close button with window buttons on |
| `Stepper` | every "‹ value ›" carousel; its value a step smaller than option labels' text (`Theme.smallSize`) |
| `InputField` | a one-line text field, in dropdowns and Settings (`edited` when typing ends) |
| `FontDropdown` | Settings > Fonts' font lists: the current family in its own font; unfolded, each family in its font, typing narrows the list (shown at its top in a darker well, as wide and tall as an entry: "Search..." until then), Backspace takes a letter back, Esc empties what was typed, then folds it |
| `Caption` | a section's label in small capitals; a state the section is in after a colon, as written (`detail`: "DNS: Encrypted", the network's "WI-FI: No internet" through `Hero`'s `statusDetail`) |
| `SettingRow` | every option: label in small capitals (`Caption`), the control on the right; a hint below only where it tells something the label can't (accent's theme, background state, restart notes, notification timeout, lock background and avatar) |
| `SettingSlider` | an option set by dragging: the label and value above (`SectionLabel`), a `SliderRow` below, no hint; the fill shows the value itself (90% fills 90%), and dragging stops at `from`; Displays' text size snaps to its steps through it |
| `StyledSlider` | every slider's look: a bar in the text color on a faint track, no knob |
| `SliderRow` | a slider framed while hovered, in dropdowns and Displays |
| `Dropdown` | every bar dropdown: centered under the item that opened it, or as near that as fits, against the monitor's nearer side; it follows the item while open, when the bar's layout moves it (`BarButton`'s `follow`); at most `Theme.popupHeight(screen)` tall (the Control Center's height), its content scrolling past that; Settings is never taller than the smallest of those across the screens |
| `ScrollBar` | every list's scroll bar; finds the bordered surface around it and sits 1 px inside its right border, in the padding |
| `StyledText` | every text in the shell, plain: markup only where it's set, in a notification's body and the bar's tooltips (escaped there, then the line breaks as `<br>`). Names and titles come from others (Wi-Fi, Bluetooth, windows, media), and Qt draws text that looks like HTML as HTML, loading the pictures it names |
| `BarText` | every text in the bar: semibold at the text size; workspace dots, the hidden icons' arrow, the recording dot on the right and the icons of the modules beside the clock a step smaller (`Theme.barSmallIconSize`), the recording dot beside the clock a step smaller again (`Theme.barSmallestIconSize`). No shadows anywhere: Hyprland's are off, the shell draws none |
| `TextButton`, `Switch`, `Stepper`, `IconButton`, `ListItem` | controls: hairline border while idle, lighter under the cursor, the selected fill when chosen |
| `FooterLink` | a dropdown's last line: its status on the left, when there is one; on the right a link in the accent that opens the full app or acts (Weather's `wttr.in` and "Try Again" fetch it again), each word capitalized (Volume Control, Network Connections, Bluetooth Manager, ROG Control) |
| A Background choice | hint "Theme's default active" with a **Choose** button, or "User's choice active" with **Theme's** (Style > Background and Style > Lock screen) |

---

## 2. Text size and fonts

**Text size:** Displays > Text size, in px (9–20, 14 by default). Each combination of monitors keeps
its own in `~/.config/hypr/monitors.json`. It drives:

- **Quickshell:** every font size (`Theme.qml`'s scale).
- **kitty:** `~/.config/kitty/text-size.conf`, 0.75 pt a px to the half point (14 px = 10.5 pt), reloaded live.
- **GTK and Qt:** the same points (14 px = 10.5 pt) in `gsettings`, `settings.ini`, qt5ct and qt6ct;
  GTK's text scaling stays 1.0 (Electron apps on Wayland leave an empty strip otherwise). Browsers
  take it for their own interface.

**Fonts:** Settings > Fonts.

Both are defaults: a font chosen in an app, or named by a document, that is installed stays itself.

- **Monospace font:** the terminals' (`current/kitty-font.conf`, bold from the family's Bold face),
  zathura's and swayimg's, GTK's and Qt's fixed-width font, and what `current/fontconfig.conf` gives
  for `monospace` and for a monospace font that isn't installed, except in browsers, whose pages
  keep their own fonts.
- **Display font:** apps' text (GTK, Qt, the browsers' tabs and menus), what
  `current/fontconfig.conf` gives for `sans-serif` and for a sans font that isn't installed (mail,
  documents; not browser pages, which keep the browser's fonts), and the shell's, Hyprland's (its
  messages, group bars, its dialogs through hyprtoolkit) and the login screen's text. Adwaita Sans
  (`adwaita-fonts`) to start with; any installed family can be picked.
- **Not reached:** apps that bring their own fonts (Spotify, Steam, Heroic, Flutter apps such as
  LocalSend, DaVinci Resolve).
- **Monospace only** (Style > System, "Applied to shell and Hyprland"): the monospace font in the
  shell, Hyprland and the login screen instead; apps keep the display font, and use the monospace
  font wherever they ask for monospace.
- **Icons in Quickshell:** always Symbols Nerd Font.
- **Hinting and antialiasing:** fontconfig and GTK.

---

## 3. Corners: rounded or square

**Two triggers:**

- **Game mode:** SUPER+G, or the bar.
- **Corner radius 0** in Settings.

**What changes:**

- **Hyprland** (`hyprdori-mode`): rounding, blur and animations go off and every window goes opaque
  (active and inactive opacity 1): `configs/game.lua`, which `hyprland.lua` loads while the mode is
  on, so a config reload keeps it. Live wallpapers pause. Leaving reloads the config, then the shell
  sets the corners and blur from Settings.
- **Quickshell:** `Theme.gamemode` makes surfaces opaque, corners square and animations instant.
  Notification countdown bars span the full width when corners are square, and sit between the
  rounded corners otherwise.
- **Terminal tools** (`hyprdori-theme-set --shape square|rounded`): the status lines in tmux, Neovim
  and yazi, LazyGit, btop (`rounded_corners` in btop.conf) and the starship prompt switch between
  `╭╮╰╯` and `┌┐└┘` at once, and yazi's hover highlight gets square ends (full blocks instead of
  rounded caps). yazi's `g` popup stays rounded: yazi 26 draws that border itself.
- **Neovim's windows** (`nvim/lua/theme.lua`, on the change): only windows opened after it take the
  new corners.
  - **The next window opened:** floating windows (hover, diagnostics, Mason), Lazy, Telescope and
    which-key. One that's open keeps its corners until it's closed and opened again.
  - **An open LazyGit** rereads its config and follows.
  - **Only after Neovim restarts:** the command line and search popups and the confirm window
    (noice), and the completion menu (blink.cmp).

Game mode also switches to a plain US keyboard and keeps the screen awake. Neither is styling.

---

## 4. Wallpapers

- **Picker:** the Quickshell carousel (`hyprdori-wallpaper`) lists
  `~/.local/share/hyprdori/backgrounds/default` (static, shown by hyprpaper), `/added` (pictures set
  from elsewhere: swayimg's `b`, copied there by `hyprdori-wallpaper add`) and
  `~/.local/share/hyprdori/backgrounds/live` (videos, played by mpvpaper), plus the folders in
  `~/.config/hyprdori/backgrounds.json` (`{"static": [...], "live": [...]}`, created empty).
- **The choice:** stored in `~/.local/state/wallpaper/state.json`;
  `~/.local/state/wallpaper/current` links to it.
  - **Desktop:** hyprpaper reads that link (`hypr/hyprpaper.conf`), and `hyprdori-wallpaper restore`
    reapplies per-monitor choices at login.
- **Theme backgrounds:** each theme has its own folder,
  `~/.local/share/hyprdori/backgrounds/default/<theme>/`, and the picker lists only the current
  theme's (your folders show with every theme). Its background is the image chosen for it
  (`~/.local/state/hyprdori/theme-backgrounds.json`: set by the Wallpaper generator,
  `hyprdori-logo-wallpaper --window`, or by picking a `dori*` image in the folder), with that one
  gone the newest `dori*` image there, and with none the standard one: the logos in magenta on
  `background`, 30 % of the screen's height (`dori-theme-<magenta>-on-<background>-<logo>.png`,
  drawn again when the colors or logos change). `hyprdori-theme-set` passes its path to Quickshell (`quickshell.json`,
  `Theme.backgroundImage`).
- **Desktop follows the theme** while it shows the theme's background (on in the saved defaults):
  picking another wallpaper stops that, picking the theme's own, or Settings > Style > Background >
  **Theme's**, starts it again (`wallpaperFollowsTheme`, set by the picker).
- **Lock screen:** Settings > Style > Lock screen > Background, the theme's background until you
  choose another (`lockFollowsTheme`, `lockImage`); the theme's again with **Theme's** or by
  choosing it. `hyprdori-wallpaper lock` prepares it whenever it changes: the file itself when
  light, else a JPEG scaled to the largest screen (`~/.local/state/wallpaper/lock.jpg`), so locking
  loads it at once.
- **Login screen:** gets the lock screen's background at `/var/lib/hyprdori/wallpaper`, since SDDM
  can't read your home folder.
- **Logo wallpapers:** `hyprdori-logo-wallpaper` draws `dori-logo` above the middle and `dori-text`
  below it on a plain color, from theme color names or hex values (`--fg`, `--text-fg`, `--bg`),
  both together a share of the screen height (`--size`). The layout's numbers are at the top of the
  command. The resolution defaults to the highest any connected monitor has, read from the kernel,
  so it works without Hyprland.
  ```sh
  hyprdori-logo-wallpaper --fg accent,magenta --bg background --size 20,30   # 4 files, every combination
  hyprdori-logo-wallpaper --res 3840x2160 --output-dir ~/tmp
  ```
  Files are named `dori-<fg>-on-<bg>-<size>.png` (`dori-<fg>-<text fg>-on-...` with a text color of
  its own). A logo wallpaper is a fixed image: after a theme or accent change, draw it again to
  match.
- **First install:** `hyprdori-theme-set` draws the theme's background and `install.sh` picks it for
  the desktop, lock and login screens, so everything from the boot menu on uses the same colors and
  logo. It only does this when no wallpaper has been chosen yet. There's no bundled wallpaper.

---

## 5. The logo

**Files:** `~/.config/theme/logo/`: `dori-logo` (the dog, braille) and `dori-text` (the name, block
characters). Every space and blank line is part of the logo: nothing trims them.

**How it's drawn:** text renderers draw these from font glyphs, which don't fit a character cell
exactly, so rows overlap and leave seams. kitty draws them itself as exact shapes, and so does
everything else here.

<!-- prettier-ignore -->
| Where | How |
|---|---|
| fastfetch in kitty | kitty's own drawing of `dori-logo`, centered beside the 24 info lines by its top and bottom padding, 5 rows each (`fastfetch/base.jsonc`) |
| System Information window | `hyprdori-sysinfo` runs fastfetch in a kitty window of its own, so it looks like fastfetch in kitty |
| Neovim dashboard | `dori-logo` read from the file under two empty rows (`nvim/lua/plugins/alpha.lua`) |
| Update windows | `dori-text` on top (`hyprdori-present header`) |
| Wallpapers | `hyprdori-logo-wallpaper`: the middle left clear for the lock and login screens' password field: `dori-logo` ending 6 % of the height above it, `dori-text` starting 12 % below, centered across on the same grid, both together 30 % of the height; with that space at most 50 % of the height and 60 % of the width; each its own color (`--fg`, `--text-fg`). The lock and login screens show this background unless you choose another |
| Boot splash | magenta, everything given for 1920×1080 and scaled with the screen as the lock screen's field (`max(width / 1920, height / 1200)`), so each shape of screen shows the same picture: 18 px rows (24 on 2560×1600 and 2560×1440; drawn at 18, 24, 27 and 36, the others scaled from the next larger), the field centered, `dori-logo` 40 px above it, `dori-text` 45 px from the bottom, either drawn smaller where the screen is too small; the password dots the font's ●, drawn at every size from 4 to 24 px (Plymouth shrinks an image by sampling it, which leaves a small dot square); the progress bar 14 px high in the field's place, rounded or square as the field (`plymouth/`) |
| Boot menu background | 12 px rows (24 on 2560×1440 and up), magenta: `dori-logo` ending 2 rows above the kernel tree (which Limine centers), `dori-text` 4 rows from the bottom, a row clear of the countdown; no branding line (`limine/install.sh`) |

`hyprdori-logo-render --color '#rrggbb' --cell-height PX --out FILE [--logo FILE]` gives a
transparent PNG of the whole grid (every space and blank line is part of the logo) on cells 45.5 %
as wide as tall (JetBrains Mono's in kitty): braille as dots, block characters as rectangles, Nerd
Font's triangles (◢ ◣ ◤ ◥) as triangles, shades (░ ▒ ▓) as see-through fills (25, 50, 75 %), the
middle dot (·) and the black square (■) as squares where JetBrains Mono puts them. Other characters
are left blank. To use another logo, replace the file, or pass `--logo` to the scripts.

---

## 6. Lock screen

**The lock screen is part of the shell** (`modules/lock/`, `services/Lock.qml`), drawn live from the
theme and Settings > Style > Lock screen:

- **Background:** the theme's, or an image you choose.
- **Avatar:** `~/.face`, in an accent ring; on or off.
- **Password field:** 338 × 38 on a 1920×1080 screen, the field and avatar scaled with each screen
  as the default background is (`max(width / 1920, height / 1200)`), so they keep their size
  against the logos on every monitor (450 × 51 on 2560×1600 and 2560×1440); the boot splash's
  field, dots, lines and progress bar scale the same way; the background with 5% of the text color at the field opacity, a 2 px accent
  outline (red on a wrong password), no text in it; its corners the windows' corner radius (square
  at 0), the same on the lock and login screens at once and on the boot splash after its update
  (`hyprdori-theme-boot --radius PX` sets another). The login screen and boot splash draw the same
  field.
- **Caps Lock:** a line under the field in yellow.

## Boot and login

Each of the three is Hyprdori's only when chosen at install ([install.md](install.md#install));
`hyprdori-installed` says which a machine has, and what follows is for those. These read your theme
when their installer runs, not live. After a theme or accent change, the theme notification adds
"Click Update for the bootloader and Plymouth to follow the new theme." (with a splash or menu of
Hyprdori's), and a change of the monospace font (Settings > Fonts) a notification of its own, only
while the splash is out of date; the **Update** button runs `hyprdori-theme-boot` in a kitty window, which asks for your
password and runs their installers. From a terminal:

```sh
hyprdori-theme-boot                          # boot splash and menu in the current theme (skips if already)
hyprdori-theme-boot --force                  # update anyway; --check says whether it's needed
sudo <repo>/sddm/install.sh          # login screen files (only after the sddm/ folder changes)
```

`hyprdori-theme-boot` keeps a checksum of what they were built from (the theme's colors, the
monospace font, the logo, the installers) in `/etc/hyprdori/boot-theme`, and skips the work when nothing changed: Plymouth
rebuilds every initramfs, which takes about a minute. It never runs without a password: the
installers live in your home folder, so a password-free rule for them would hand root to anything
running as you.

- **Plymouth** (`plymouth/`):
  - **Images:** built from `current/colors.sh` (your theme and accents; Catppuccin Mocha before
    `hyprdori-theme-set` has ever run): the logo, the password field, dots, hint lines, the progress
    bar and the farewell. The lines under the field and the farewell are in the system's monospace
    font (`--monospace`, which `hyprdori-theme-boot` always passes; JetBrains Mono without it), drawn
    at twice their size and scaled to the screen by the script, as the lock screen's field is.
    `plymouth/install.sh --preview FILE --size WxH` draws the password step for a given screen.
  - **Behavior** (`hyprdori.script`):
    - with encrypted drives, the password field shows first, then the progress bar;
    - with unencrypted drives, the progress bar shows from the start;
    - the bar fills to 90% (fast at first, slower towards the end) in the time this machine's boot
      takes from the drives unlocking (or the splash starting) to its end, measured from the journal
      each time `plymouth/install.sh` runs (3 to 20 s; 8 s on a first install), then completely when
      the boot is done; shutdown and reboot fill it in 4 s;
    - the splash stays on screen until the login screen or the desktop draws over it
      (`plymouth quit --retain-splash`, a drop-in in
      `/etc/systemd/system/plymouth-quit.service.d/`), so no text console shows in between; should
      those not start, `Ctrl+Alt+F2` gives a text login;
    - the field stays while a password is checked; a wrong one gets a new line under it (one for the
      first, another for the second);
    - three wrong passwords, or 90 seconds without one, show "Go back to the Shadow!" alone in the
      middle of the screen, then the machine powers off (`luks-poweroff`, with the systemd initramfs
      or busybox's).
- **Limine** (`limine/`):
  - **Look:** the menu's colors (`limine.conf`) and a background image with `dori-logo` just above
    the kernel tree and `dori-text` near the bottom, centered, sized for the boot screen's
    resolution (or `--resolution WxH`); no branding line.
  - **Reruns:** `hyprdori-update` reruns it with the same options when Limine or the kernels change;
    `hyprdori-theme-boot` after a theme change.
- **SDDM** (`sddm/`):
  - **Layout:** the lock screen's sizes and positions: the password field centered on the screen and
    the avatar's center 130 px above it (off by default), both scaled for each screen as the lock
    screen's.
  - **Look:** the theme QML is installed once. Its colors, font, corner radius and the avatar's
    on/off live in `/var/lib/hyprdori/theme.conf`, which `hyprdori-theme-set` rewrites on every
    theme or lock-color change. The wallpaper, cursor and monitor layout sit in the same folder,
    written by `hyprdori-wallpaper`, `hyprdori-theme-set` and `hyprdori-monitors`.
  - **When changes show:** at the next logout, with no sudo needed for these.
  - **Power buttons:** their own background (with opacity), icon and outline colors in Settings >
    Style > Lock screen (their opacity). The icon turns the typing-dots color on hover.

---

## When I change X, what updates?

<!-- prettier-ignore -->
| Change | Updates live | Updates later | Needs a rerun |
|---|---|---|---|
| Theme (SUPER+CTRL+T) | shell, Hyprland borders, kitty, Neovim, btop, cava, tmux, yazi, browsers, GTK mode, fastfetch output, the wallpaper (when it follows the theme) | GTK/Qt/KDE app colors, Firefox and Thunderbird when reopened; Obsidian's vaults (its Hyprdori theme); login screen at logout; starship next prompt; lazygit and mpv next start | Plymouth, Limine (the Update notification, or `hyprdori-theme-boot`) |
| Accent or second accent | same as a theme change | same | same |
| Fonts | shell, kitty, GTK (gsettings) | Qt apps when reopened; login screen at logout | |
| Text size | shell, kitty, GTK font size | Qt apps and apps that cache fonts, when reopened | |
| Cursor, icons | Hyprland, GTK | Qt apps, XWayland apps when reopened; login screen at logout | |
| Corner radius / Game mode | shell, Hyprland, tmux, yazi, starship, btop, LazyGit, Neovim's status line | mpv's lists at its next start; Neovim's windows when next opened; its command line, search and completion menu after a restart | |
| Lock screen settings (Style) | lock screen (also one that's up) | login screen at logout | |
| Wallpaper | desktop (the lock and login screens show the theme's background or their own image, not the wallpaper) | | |
| Logo file | | fastfetch next run | wallpaper, Plymouth, Limine |

---

## Adding things

A theme, an app that follows the theme, or a Settings choice other apps follow:
[theming.md](theming.md#adding-a-theme). A shared component:
[Building blocks](#building-blocks-one-place-for-each-look).

---

## Script windows

Windows that explain something, ask, then run it (the boot screens' and the system's updates) look
the same: `hyprdori-present` draws them. A floating kitty window (class `hyprdori-window`, 100
columns wide, centered), opened as tall as its first screen needs (the caller passes its
explanation's lines and choices: `hyprdori-present rows`), so it doesn't grow as it draws; later
content that doesn't fit still grows it, so all of it is seen at once. The explanation is short:
what each choice does in a line, what it asks for (a password, closing an app), nothing more; the
screen cleared, then `dori-text` in magenta two columns in; the explanation in a rounded box
outlined in muted (as Neovim's window borders); Yes / No buttons (`gum confirm`: the chosen one
filled in the accent) or a list (`gum choose`: the cursor and chosen line in the accent, the rest in
the secondary text color); headings between steps in the accent, bold; while something runs that
prints nothing meanwhile (counting updates, a snapshot, Flathub's catalogue, Lazy's sync, drawing a
wallpaper, adding a web app), the end's dot spinner in the accent with a line in the secondary text
color beside it (`hyprdori-present spin`), its output shown after; at the end "Done" in green, or a
failure in red, and any key closes. Opening one from the shell closes its panels first, so the
window gets the keyboard.

## Keyboard navigation

Every shell window answers the same keys (`services/Nav.qml`): Up / Down / Left / Right and Ctrl+K /
J / H / L to the previous or next control, Tab and Shift+Tab, Enter or Space to use it, Esc to
close. Steppers and sliders take Left / Right (Ctrl+H / L) to change their value. The focused
control has a 2 px accent outline on its own edge, with the shell's corners (square with sharp
corners and in Game mode; a switch's pill shape for switches) (`components/FocusRing.qml`); around
it (`outset`) where an icon or text reaches the edge (icon buttons, section titles); a focused
slider shows an accent fill instead of an outline, so its rounded ends stay visible. Every shared
control is focusable (`activeFocusOnTab`) and handles Enter / Space itself; close buttons aren't
(Esc closes). A new window gets all of this by calling `Nav.handle(event, root)` in its root's
`Keys.onPressed`.

## Sliders

One look (`components/StyledSlider.qml`): the fill in the text color on a track of the selected
fill, rounded, no knob. Keys and the wheel move it by `step`: Settings' by 0.1 % (they show one
decimal), brightness in Displays and every volume and brightness slider in a panel by 1 %;
Hyprland's volume and brightness keys keep their own steps. Fixed values (`ticks`: the text size;
the keyboard light in the OSD) are marked on the track by `components/Ticks.qml`: a 2 px line at
each point, 4 px past the track above and below, in the track's color, and in the fill's once the
level reaches it; keys step from one point to the next.

## Screenshots

`PRINT`, `CTRL+PRINT` and `SHIFT+PRINT` run `hyprdori-screenshot`: the screen freezes first, so
whatever the shell has open (dropdowns, launchers, the Control Center) is in the picture even though
the picker takes the keyboard and closes it. The picker (`hyprdori-pick`, also for screen
recordings) dims the screen in the color of the power menu's and wallpaper picker's backdrop
(`darker_background`), lighter (60%) and never blurred, so what's under it can be told apart; its
outline is the accent and the selection stays clear.

## Bar icons

The status icons on the right (not the tray or media) each sit in a slot of one width, 1.2 × the
bar's icon size (17 px at 14 px), with 9 px on each side at 14 px, so the open-dropdown underline is
the same length under every one (`iconSlot`, `iconPadding` in `modules/bar/Bar.qml`; `sidePadding`
in `BarButton`). The font's icons are 6 to 14 px wide, so without the slot each underline differed.

Every size in the bar follows the text size (Displays). The icons and the bar's height are
fractions of it (`barIconSize`, `barSmallIconSize`, `barSmallestIconSize`, `barHeight`); the rest
were set at 14 and scale from there (`Theme.barScale`): tray icons and their buttons, the arrow's
and the workspace dots' widths, the visualizer's width, the longest titles, and the paddings and
gaps (`barPadding`, `barIconPadding`, `barSpacing`, `barTitleSpacing`, `barEdge`). At 14 they're
the numbers they were set at; a new size in the bar joins them, never a number of its own.
