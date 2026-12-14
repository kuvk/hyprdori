# Theming

Every theme names the same colors (four backgrounds, four foregrounds, one `accent`, `selection`,
`muted`, and the terminal's eight hues with their bright versions), and every app's template uses
those names. Chrome is neutral (the text color at a low opacity); color goes where it means
something: the accent for what's selected or focused, `green`/`red`/`yellow` for states, each bar
icon in its own hue, the logos in `magenta`. Settings > Style can replace a theme's accent with
another of its colors.

```
themes/<name>/colors.toml   the colors; missing ones are worked out
themes/<name>/neovim.lua    the theme's Neovim colorscheme
overrides/<name>.toml       Hyprdori's changes to a theme's colors (Catppuccin: mauve as magenta, peach as yellow)
templates/*.tpl             one per app, rendered into current/
current/                    generated (gitignored); app configs point here
```

## The palette

**Files:** `~/.config/theme/themes/<name>/`, one folder per theme: `colors.toml` (the colors),
`neovim.lua` (the Neovim colorscheme the theme names) and `icons.theme`. 23 themes: Catppuccin (the
default) and Catppuccin Latte, and Omarchy's, copied unchanged by `hyprdori-theme-sync`. Hyprdori's
own changes to a theme's colors live apart, in `~/.config/theme/overrides/<name>.toml` (Catppuccin:
its mauve as `magenta`, its peach as `yellow`), so a sync never undoes them.

```toml
mode = "dark"                 # dark or light: GTK/Qt mode, icon variant

accent = "#89b4fa"            # what's selected or focused, borders, folders
selection = "#45475a"         # selected text
muted = "#585b70"             # window borders and dividers in Neovim, the script windows' box

background = "#1e1e2e"        # four backgrounds
dark_background = "#161622"
darker_background = "#101019"
lighter_background = "#313244"

foreground = "#cdd6f4"        # four foregrounds
dark_foreground = "#6c7086"
light_foreground = "#bac2de"
bright_foreground = "#cdd6f4"

red = "#f38ba8"               # eight hues, and bright_ versions of six
yellow = "#f9e2af"
orange = "#f6b6ab"
green = "#a6e3a1"
cyan = "#94e2d5"
blue = "#89b4fa"
magenta = "#f5c2e7"
brown = "#7b5b55"
```

- **Missing colors** are worked out from the others, so a theme only needs what it has.
- **Optional:** `hyprland_active_border` and `hyprland_inactive_border`, a Hyprland color or
  gradient for window borders.
- **Templates** use these names: `{{ accent }}`, `{{ magenta }}`, ...
  ([the placeholders](#template-placeholders)).

### Accent choice (Settings > Style > Accent)

One row: the running theme's own accent, or another of its colors (or a hex value). The choice is
stored per theme in the shell's settings (`accentOverrides`, e.g. `{"catppuccin": "magenta"}`);
`hyprdori-theme-set` applies it when it loads the palette, so every app below sees it.

### What the colors color

Chrome is neutral (the text color at a low opacity); color goes where it means something.

<!-- prettier-ignore -->
| | |
|---|---|
| **accent** | the active window's border (unless the theme has a gradient; inactive ones grey), the shell's borders and selections, folders (yazi, neo-tree, ls, eza), paths while typing in zsh, NORMAL in lualine and yazi, the dashboard's buttons, the splash's password field and progress bar, the boot menu's text and the login screen's outlines |
| **magenta** | the logos (fastfetch, wallpapers, splash, boot menu), VISUAL in lualine and yazi's select modes, `sudo` and the like while typing, the dashboard's footer |
| **cyan** | links (names, icons, targets in yazi, ls, eza, neo-tree), options while typing, the prompt while typing, the dashboard's logo |
| **green** | executable files, commands while typing, INSERT in lualine |
| **yellow** | quoted text while typing, COMMAND in lualine, the dashboard's keys, eza's read bits and owner, the login screen's Caps Lock line, the splash's first wrong-password line |
| **red** | broken links, unknown commands, eza's write bits and root, a wrong password (lock, login, the splash's last line) |
| **muted** | Neovim's window borders and dividers, the script windows' box |
| **dark_foreground** | fastfetch's keys, redirections and separators while typing, eza's dates |

Other apps (kitty, btop, lazygit, GTK, Qt, ...) use the names through their templates, as each
template sets out.

### Mode colors

<!-- prettier-ignore -->
| Mode | lualine (Neovim) | yazi | starship's prompt (zsh vi mode) |
|---|---|---|---|
| NORMAL | accent | accent | orange |
| INSERT / typing | green | | cyan |
| VISUAL / select | magenta | magenta | magenta |
| COMMAND | yellow | | |

### Files and the command line

yazi, `ls`, eza and zsh's tab completion (`templates/yazi-theme.toml.tpl`,
`templates/dir_colors.tpl`, `templates/zsh-colors.zsh.tpl`):

- **Names** are text, except: folders accent, links cyan, executable files green, broken links red.
  A link's target is accent (eza) or cyan (yazi), red when it's missing.
- **Icons** show the type. Folders accent; links cyan (a linked folder, a working link without an
  icon of its own); broken links red. Every other file keeps yazi's own icon and color, which come
  from nvim-web-devicons, the same as Neovim's.

**One file for icons:** `theme/.config/theme/icons.toml` holds the folder icons by name (one entry
can list `Projects`, `projects` and `PROJECTS`), the link icons, and any icon or color for a file
name or extension. `hyprdori-theme-set` applies it to yazi and Neovim (neo-tree's folders and links,
nvim-web-devicons for files) on every theme change; eza's `theme.yml` comes from yazi's own icons
plus this file, made by `theme/.config/theme/eza-icons.py` (run it after changing `icons.toml` or
updating yazi).

**Highlight:** yazi's hovered file has a bar in neo-tree's cursor line color (`cursorline`), the
text keeping its color; rounded ends, square in Game mode. Files from exFAT or NTFS drives and from
Windows are often executable, so their names show green until their executable bit is removed.

**zsh while typing:** commands green, `sudo` and the like magenta, paths accent, options cyan,
quoted text yellow, redirections and separators dimmed, unknown commands red. **eza's long
listing:** read yellow, write red, execute green, size in the text color, user and group yellow
(root red), date dimmed. Open shells pick these up on a theme change.

## hyprdori-theme-set: from palette to apps

`hyprdori-theme-set` is the one place that writes style into app configs.

```sh
hyprdori-theme-set <name>       # switch theme (SUPER+CTRL+T or the Theme tile does this)
hyprdori-theme-set              # re-apply the current one (after editing a template)
```

**What a run does, in order:**

1. **Loads the palette:** reads `colors.toml` and the theme's override, works out missing colors,
   applies the accent choice.
2. **Reads the settings:** the shell's settings (fonts, cursor, icons, lock screen, window buttons,
   Hyprland's look) and the text size from `~/.config/hypr/monitors.json`.
3. **Renders the templates:** every `~/.config/theme/templates/*.tpl` goes into
   `~/.config/theme/current/<name>`. The ones an app wants elsewhere are also copied there, for
   example `~/.config/btop/themes/current.theme`, `~/.config/gtk-3.0/gtk.css`, the tmux flavor and
   `/var/lib/hyprdori/theme.conf` for SDDM.
4. **Renders the generated configs:** `quickshell.json` (what the shell reads),
   `~/.config/starship.toml` from `starship/base.toml`, and `~/.config/fastfetch/config.jsonc` from
   `fastfetch/base.jsonc`.
5. **Tells running apps:** Quickshell (IPC), Hyprland borders (`hyprctl eval`), kitty, btop, cava,
   swayimg (signals), tmux (`source-file`), yazi, cliamp, herdr, the GTK file dialog portal, the
   Chromium-based browsers (managed policy: Chromium, Brave, Chrome), Firefox's and Thunderbird's
   profiles (linked to `current/mozilla.css`, shown at their next start), Obsidian's vaults (a copy
   of `current/obsidian.css` as their Hyprdori theme), GTK's light or dark mode, and the theme's
   wallpaper if it names one.

### Template placeholders

- `{{ background }}` gives `#1e1e2e`; `{{ background.hex }}` or `{{ background_strip }}` give
  `1e1e2e`.
- `{{ background.rgb }}` gives `30, 30, 46`; `{{ background.hsl }}` gives `240, 21.1%, 14.9%` (hue,
  saturation, lightness); `{{ accent.ansi }}` gives a 24-bit terminal color code (`38;2;r;g;b`).
- `{{ mix foreground background 30% }}` mixes two colors (also `mix_strip`, `mix_rgb`, `mix.ansi`).
- `{{ hypr_gradient hyprland_active_border accent }}` and `{{ shell_gradient ... }}` for borders:
  the theme's gradient, or the fallback color.
- `{{ color0 }}`..`{{ color15 }}`, `{{ mode }}`, `{{ theme_name }}`, and strings from the settings
  such as `{{ text_font }}`, `{{ cursor_theme }}`, `{{ gtk_font_pt }}` and the `login_*` colors.

A typo in a placeholder stops that file with a message naming it.

**Rule:** edit `templates/*.tpl`, `fastfetch/base.jsonc` and `starship/base.toml`, never what's
generated from them. Generated files are gitignored and rewritten on every run.

Which file each app reads and how it reloads: [App by app](#app-by-app).

**Narrow commands Quickshell calls when one setting changes:** `--fonts`, `--cursor`, `--icons`,
`--login` (lock and login colors), `--text-size`, `--window-buttons`, `--hypr`,
`--follow-wallpaper`, `--theme-default` and `--shape`. Each re-renders what that setting affects
(every one: [commands.md](commands.md#hyprdori-theme-set)).

## Switching

```sh
hyprdori-theme-set tokyo-night   # apply
hyprdori-theme-set               # re-render the current theme
hyprdori-theme-set --list
```

Or press `SUPER+CTRL+T`, or use the Theme tile in the control center.

## Themes from Omarchy

All themes are Omarchy's, copied unchanged with their licence (`themes/LICENSE-omarchy`).
`hyprdori-theme-sync` brings in new and changed ones from a checkout of Omarchy:

```sh
git clone --depth 1 https://github.com/basecamp/omarchy ~/.src/omarchy
hyprdori-theme-sync              # lists new, changed and removed themes, then asks
```

It copies `colors.toml`, `neovim.lua`, `icons.theme`, `keyboard.rgb` and `shell.lock.toml`, not
Omarchy's backgrounds (about 160 MB): each theme's background is the logos drawn in its colors.

## App by app

<!-- prettier-ignore -->
| App | Reads | Reload |
|---|---|---|
| Quickshell | `current/quickshell.json` | live (file watch + IPC) |
| Hyprland borders | `~/.config/hypr/configs/generated/theme.lua`: the theme's border gradient or the accent, inactive in grey; the same in Default and Game mode | live (`hyprctl eval`) |
| kitty | `current/kitty.conf` | live (SIGUSR1) |
| Neovim | `current/nvim.lua` | live (`lua/theme.lua` watches it) |
| btop | `~/.config/btop/themes/current.theme` | live (SIGUSR2) |
| bat | `~/.config/bat/themes/Current.tmTheme` | next run (`bat cache --build`, also whenever its cache is missing or older than the theme) |
| tmux | `~/.tmux/plugins/catppuccin/tmux/themes/catppuccin_current_tmux.conf`, a catppuccin/tmux flavor (the plugin is loaded by `.tmux.conf`, not TPM) | live (`source-file`) |
| starship | `~/.config/starship.toml` (generated from `~/.config/starship/base.toml` + palette) | next prompt |
| lazygit | `current/lazygit.yml` (via `LG_CONFIG_FILE`) | next start |
| yazi | `~/.config/yazi/theme.toml` | live for yazi started with `hyprdori-yazi-live` (`SUPER+E`, `y`): it reopens in the same folder |
| cava | `~/.config/cava/themes/current` | live (SIGUSR2) |
| Chromium, Brave, Chrome | managed policy `BrowserThemeColor` (one-time `hyprdori-browser-theme-setup`) | live |
| Firefox, Thunderbird | `current/mozilla.css` as each profile's `userChrome.css` and `userContent.css`: Mozilla's palette (its grey scale, white, black, the hues; Firefox's violet is the accent) swapped for the theme's colors, so the apps keep their own layout of light and dark parts; on their own pages only (`chrome:`, `about:`), not websites or mail; the window frame from `gtk.css`, the title bar keeping its focused color without focus. `hyprdori-theme-set` links the profiles in use on every run (`hyprdori-mozilla-theme`); the theme must be "System theme — auto" | when the app next starts |
| Obsidian | `current/obsidian.css`, copied into each vault in Obsidian's `obsidian.json` as `.obsidian/themes/Hyprdori/theme.css` (`hyprdori-obsidian-theme`): Obsidian's palette (its grey scale, the hues, the accent) swapped for the theme's, so it keeps its own layout; the display font for text and the interface, the terminals' for code, unless a font is chosen in Obsidian's Appearance settings. A copy, not a link, so a synced vault keeps it; a same-named theme Hyprdori didn't write is left alone. Chosen once in Settings > Appearance > Themes; "Adapt to system" follows the theme's mode | the copy is rewritten on every run |
| cliamp | `~/.config/cliamp/themes/system.toml` | live (`cliamp theme system`) |
| Spotify | `~/.config/spicetify/Themes/hyprdori/color.ini` and `user.css` (Spicetify's "hyprdori" theme), once Spicetify's folder exists; `hyprdori-spicetify` sets it up after Spotify has run with you logged in | `spicetify refresh` on the switch; an open Spotify when restarted |
| ls, eza, zsh completion | `current/ls_colors.zsh` (`dircolors` output of `current/dir_colors`): names in text, folders accent, links cyan, executables green | live in open shells (SIGUSR1) |
| zsh while typing, eza | `current/zsh-colors.zsh`: zsh-syntax-highlighting styles and `EZA_COLORS` (names, links, permissions, size, user, date) | live in open shells (SIGUSR1) |
| Icons (yazi, eza, Neovim) | `icons.toml`: folders by name (accent), the link icons (cyan: a linked folder, a working link without an icon of its own, a broken link; eza can't tell a broken link and uses the name's icon), file and extension overrides; everything else is each program's own. eza's `theme.yml` comes from yazi's icons plus this file (run `eza-icons.py` after changing it) | yazi on restart, eza next run, Neovim live |
| herdr | the terminal's colors (`herdr/.config/herdr/config.toml` sets `theme.name = "terminal"`) | with kitty |
| Qt apps | Kvantum theme `current` (`templates/kvantum-current.*`), `qt5ct.conf` and `qt6ct.conf`: edit the templates, not the output | when an app next starts |
| KDE apps | `~/.config/kdeglobals` | when an app next starts |
| Hyprland's update and donation windows | `~/.config/hypr/hyprtoolkit.conf` | when a window next opens |
| Cursor | Settings > Style; `hyprdori-theme-set` writes it to Hyprland, GTK, XWayland and the login screen | now; open apps when restarted |
| Icons | Settings > Style; `hyprdori-theme-set` writes it to GTK, Qt and hyprtoolkit | GTK now; Qt when restarted |
| Fonts | Settings > Fonts: the terminals' font goes to kitty (`current/kitty-font.conf`) and what `current/fontconfig.conf` gives for `monospace` and a monospace font that isn't installed (with hinting and antialiasing; one that is installed and named stays itself), zathura and swayimg; the display font to `gsettings`, `settings.ini`, qt5ct and qt6ct, and the same for `sans-serif` (not in browsers), at the shell's text size (Displays > Text size, 0.75 pt a px); the display font, or the monospace font with "Monospace only" (Style > System), to Hyprland (`misc.font_family`, through `generated/theme.lua`), hyprtoolkit and SDDM | kitty and the shell now; other apps when reopened |
| File dialogs | `xdg-desktop-portal-gtk`, restarted when `gtk.css` changes | live |
| Screen share picker | `hyprland-share-picker`, a Qt app using the Qt theme | next open |
| Window buttons | Settings > Style; `hyprdori-theme-set` writes `gtk-decoration-layout` and `gsettings` (close only); `gtk.css` styles the button | GTK apps with a title bar, when reopened |
| Login screen (SDDM) | `/var/lib/hyprdori/theme.conf`, once `sddm/install.sh` has run: the theme's colors, as the lock screen, and what Settings > Style > Lock screen shows | next logout; skipped with autologin (`sddm/install.sh --autologin`) |
| swayimg | `current/swayimg.lua` (loaded by `~/.config/swayimg/init.lua`): colors and the monospace font | live (SIGUSR1) |
| zathura | `current/zathurarc` (included by `~/.config/zathura/zathurarc`): colors, the recolor colors (Ctrl+R) and the terminals' font at the GTK apps' size | live (D-Bus `source` to each open window), also on a font or text size change |
| scripts | `current/colors.sh` | sourced by `hyprdori-theme-boot`, `hyprdori-present` (the update and other script windows) and the boot screens' installers |
| Boot splash (Plymouth), boot menu (Limine) | `current/colors.sh` and the logos (`logo/dori-logo`, `logo/dori-text`), and for the splash's lines the monospace font, read when their installers run | after a theme or monospace font change: **Update** in the notification, or `hyprdori-theme-boot` |
| Hyprland look | gaps, border width, corners, window opacity, blur and animations from Settings, in `generated/theme.lua` (`--hypr`) | on change in Settings |
| Wallpaper | the theme's background (from its folder, `backgrounds/default/<theme>/`: the standard one, the logos in magenta on the dark background, or one made with the Wallpaper generator or picked there) while the desktop shows it; another wallpaper stays. Settings > Style > Background > Theme's goes back to it | on switch; the lock and login screens follow on their own |
| GTK apps | adw-gtk3 if installed, otherwise Adwaita, in the theme's mode; icons and `color-scheme` through `gsettings` and `settings.ini`; colors in `~/.config/gtk-{3,4}.0/gtk.css` | mode live; colors when an app next starts |

fastfetch uses `~/.config/fastfetch/config.jsonc`, generated from `base.jsonc` on each theme switch.

`hyprdori-theme-set --shape rounded|square` sets the status line corners in tmux, nvim and yazi,
LazyGit's, btop's and the starship prompt's at once. Quickshell calls it: square in Game mode or
with the corner radius at 0. Neovim's windows take the new corners when they're next opened (an open
one keeps its own until closed), except the command line, search and confirm popups and the
completion menu, which change only after Neovim restarts.

Selected text uses the theme's `selection_background` and `selection_foreground` in kitty, tmux,
zsh, Neovim, GTK and Qt.

## Power menu icons

The power menu and the Control Center use icons from wlogout, recolored per theme (lock green, sleep
orange, log out cyan, reboot magenta, shut down red). The sources are in `icons/source/`, and
`~/.local/bin/hyprdori-theme-icons` writes `icons/<theme>/*.svg` for every theme (`--missing` only
for themes without a folder, or name the themes). A theme without icons uses Catppuccin's.

## Adding a theme

1. Make `themes/<name>/colors.toml` with these color names (copy `themes/catppuccin`): `background`,
   `dark_background`, `darker_background`, `lighter_background`, `foreground`, `dark_foreground`,
   `light_foreground`, `bright_foreground`, `accent`, `selection`, `muted`, the hues `red` `yellow`
   `orange` `green` `cyan` `blue` `magenta` `brown` and their `bright_` versions, and
   `mode = "dark"` or `"light"`. Leave out what you don't have: it's worked out. Optional:
   `hyprland_active_border` and `hyprland_inactive_border`, a Hyprland color or gradient
   (`"rgba(26a269ee) rgba(2ec27eee) 45deg"`).
2. For Neovim, a `neovim.lua` like the others (the colorscheme plugin and its name); its plugin goes
   in `nvim/lua/plugins/themes.lua` if it isn't there.
3. Run `~/.local/bin/hyprdori-theme-icons <name>` for its power menu icons.
4. `hyprdori-theme-set <name>`.

## Adding an app

1. Add `templates/<output-file>.tpl` with [placeholders](#template-placeholders), and point the app
   at `~/.config/theme/current/<output-file>`.
2. If the app wants the file outside `current/`, add it to `EXTRA_DESTINATIONS` in
   `theme_render.py`.
3. If it can reload live, add that to `reload_apps()` in `theme_apply.py`.
4. Add a row to [App by app](#app-by-app).

## Adding a Settings choice other apps follow

1. Add the property to `config/Config.qml`.
2. Add a default to `SETTING_DEFAULTS` (`theme_colors.py`), and a `{{ placeholder }}` to the
   templates that need it.
3. Have the Settings row call the matching `hyprdori-theme-set` command after a short delay, so
   Quickshell has saved the file.
