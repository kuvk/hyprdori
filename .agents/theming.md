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
