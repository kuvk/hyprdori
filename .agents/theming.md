# Theming

Read this before changing what colors, fonts, cursors, icons or corners any app gets: a template, a
theme, `hyprdori-theme-set` or its parts (`local/.local/lib/hyprdori/theme_*.py`), or a Settings
choice other apps follow. `docs/theming.md` covers the palette, what each color is for, the
placeholders and each app; `docs/design.md` has "When I change X, what updates?".

## The one way in

`hyprdori-theme-set` is the only writer of colors and style into app configs. It renders
`theme/.config/theme/templates/*.tpl` with the theme (`themes/<name>/colors.toml`, then Hyprdori's
changes in `overrides/<name>.toml`, colors left out worked out), the accent chosen in Settings and
the shell's settings, into `~/.config/theme/current/`, copies the files apps want elsewhere
(`EXTRA_DESTINATIONS` in `theme_render.py`), reloads what is on screen, then reloads the rest in the
background (`reload_apps()` in `theme_apply.py`).

- The output is generated: edit the template, `fastfetch/.config/fastfetch/base.jsonc` or
  `starship/.config/starship/base.toml`, never a file in `current/` or a destination (`AGENTS.md`,
  "Never").
- `themes/<name>/` holds the themes as they were synced, unchanged; Hyprdori's color changes go in
  `overrides/<name>.toml`.
- Chrome is neutral (the text color at low opacity); a color only where it means something, in the
  role `docs/theming.md` gives it.

## An app

1. `templates/<output-file>.tpl` with placeholders (`docs/theming.md`, "Template placeholders").
2. A destination in `EXTRA_DESTINATIONS` when the app reads the file somewhere other than `current/`
   (`ONLY_IF_PRESENT` when only once the app's folder exists).
3. A reload in `reload_apps()` when the app can reload live; nothing slow in `reload_visible()`,
   which the switch waits for.
4. A row in `docs/theming.md`'s "App by app", and the app in `docs/design.md`'s "When I change X"
   table.

`hyprdori-check` renders every theme with every template in memory and fails a placeholder left
unfilled.

## Firefox and Thunderbird

`templates/mozilla.css.tpl` swaps Mozilla's palette (the grey scale, white, black and their
see-through steps, the hues) for the theme's colors; `theme_mozilla.py` links it into the profiles
(`docs/commands.md`, `hyprdori-mozilla-theme`).

- Swap palette colors, not the tokens built on them: what shares a color by default then still does,
  and the apps keep their own structure (sidebars lighter than the panes, the message list darkest).
  A token set on its own broke that each time. A token whose default is a fixed color rather than a
  palette one (Thunderbird's named colors) points at the palette step its default is (`#27272a` is
  `--color-gray-80`).
- To find what a default color is used for, unzip the archives below, resolve the dark side of each
  `light-dark()`, and follow the variables down to the palette.
- After an app update, compare the palettes the apps define (every `--color-NAME-STEP:` in their
  CSS) with the ones the template swaps: a new one (Firefox's `violet-desaturated` was missed once)
  shows as Mozilla's own color in the places that use it. Thunderbird's `ink` is left alone: only
  its Settings' accent choice of that name uses it.
- The tokens are in the apps' CSS, inside their archives: `/usr/lib/firefox/omni.ja`,
  `/usr/lib/firefox/browser/omni.ja` and `/usr/lib/thunderbird/omni.ja`. Unzip into the scratch
  directory and grep for a token's name (`--layout-background-0:`). After an app update, a part that
  shows Mozilla's own colors again usually means a renamed token: find the new name there.
- Never the layout of the apps' windows: a renamed token falls back to Mozilla's look, a changed
  layout breaks. A rule with a selector only where the app writes a color into the rule itself
  (Thunderbird's hovered tab and top bar), and only its color.
- Both apps read the same file, and many tokens have the same name in both with different uses. A
  change for one app only: inside `@-moz-document url-prefix("chrome://browser/")` (Firefox's
  window), or `@media -moz-pref("PREF")` on a pref only that app has (`browser.nova.enabled`,
  Firefox's design; it works in these user sheets). Thunderbird's own pages and Firefox's are both
  `about:`, so the URL alone can't tell them apart.
- A Firefox window without focus takes GTK's backdrop colors (`headerbar_backdrop_color`, the
  window's background in `gtk.css`) for its tab strip: check a change unfocused too.
- Testing the profile code with a fake `HOME`: set `XDG_CONFIG_HOME` to `$HOME/.config` as well.
  Firefox's newer profiles are found through it, and the session sets it, so a test with only `HOME`
  changed writes into the real Firefox profile.
- Not testable here: how the apps look. They read the files when they start, and are the user's open
  windows; ask for a restart and a screenshot of each.

## Obsidian

`templates/obsidian.css.tpl` swaps Obsidian's palette (`--color-base-00` to `-100`, the hues and
their `-rgb`, the accent) as the Mozilla template does; `theme_obsidian.py` copies it into each
vault (`docs/commands.md`, `hyprdori-obsidian-theme`).

- Its defaults are in `app.css` inside `/usr/lib/obsidian/obsidian.asar`. An asar is a JSON header
  (its length at bytes 12 to 16), then the files at the offsets it lists: a few lines of Python read
  `app.css` out into the scratch directory. `.theme-dark` and `.theme-light` hold the palette.
- The accent is built from `--accent-h`, `-s` and `-l`; the template sets the four colors made from
  them (`--color-accent`, `-1`, `-2`, `--color-accent-hsl`), so a theme's accent needs no HSL parts
  of its own. `{{ accent.hsl }}` gives the last.
- Fonts go in the `--font-*-theme` variables. Obsidian puts each Appearance font first in its list,
  `"??"` when empty; the theme's comes after it, so it depends on fontconfig leaving a missing name
  missing ("Fonts" below).
- Fonts and layout can be measured without Obsidian's window: the Electron that `/usr/bin/obsidian`
  starts, run with `--ozone-platform=headless` on a page with `app.css` and the theme, code in
  `.cm-s-obsidian .HyperMD-codeblock`; ten `i` as wide as ten `M` is a monospace font.
- The vault is the user's: the theme is a copy (it may be synced elsewhere), and a theme folder
  named Hyprdori that Hyprdori didn't write is never touched. Test with `XDG_CONFIG_HOME` pointing
  at an `obsidian/obsidian.json` in the scratch directory that lists vaults there.
- Not testable here: how it looks in Obsidian itself. Obsidian is the user's window; ask them to
  choose the theme and send a screenshot.

## A theme

`docs/theming.md`, "Adding a theme": `colors.toml` with the color names, a `neovim.lua` (its plugin
in `nvim/.config/nvim/lua/plugins/themes.lua`), `hyprdori-theme-icons <name>` for the power menu's
icons.

## A Settings choice other apps follow

1. The setting in the shell (`.agents/shell.md`, "A new setting").
2. A default in `SETTING_DEFAULTS` (`theme_colors.py`), and a `{{ placeholder }}` in the templates
   that use it.
3. The Settings row calls the matching `hyprdori-theme-set` flag after a short delay, so the shell
   has saved the file first.

## Fonts

Settings > Fonts gives the display and monospace fonts as defaults, which an app's own font setting
overrides: in the app's config where Hyprdori writes one (a template), else through GTK
(`gsettings`, `settings.ini`), qt5ct and qt6ct, and fontconfig.

- fontconfig's rules put each font just before `sans-serif` or `monospace` in the request
  (`mode="prepend"`), never first (`prepend_first`). First replaces fonts that are installed and
  named by an app or a document (Liberation Sans, DejaVu Sans Mono, Symbols Nerd Font), and
  Chromium-based apps then take a missing font as found and stop there in their CSS font lists
  (Obsidian's code came out in the display font).
- Checking a rule without changing the live one: a copy of `~/.config/fontconfig/fonts.conf` in the
  scratch directory whose `include` names the rendered rule there, and `fc-match` run with
  `XDG_CONFIG_HOME` pointing at it, before and after. `sans-serif`, `monospace` and a name that
  isn't installed give the Settings fonts; an installed font asked for by name stays itself (Arial
  its metric twin, Liberation Sans). The same `XDG_CONFIG_HOME` works for a headless Electron
  (Obsidian, above).

## Checking it

- `hyprdori-check`.
- The sandboxed run before and after, and `diff -r` (`.agents/verification.md`): the only proof that
  every theme's every file is as intended. A change meant to touch one app's file shows there and
  nowhere else.
- Not run as a test: a real theme switch (`hyprdori-theme-set NAME` on the live system), which
  reloads every app on screen. After the change, tell the user what to switch to and what to look
  at.
- The login screen takes the new colors at the next logout (from `/var/lib/hyprdori/`). The boot
  splash and the boot menu keep the colors they were built with until `hyprdori-theme-boot` or their
  installers run (`.agents/boot-install.md`).
