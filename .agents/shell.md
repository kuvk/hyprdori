# The shell (Quickshell)

Read this before changing anything under `quickshell/.config/quickshell/`. `docs/shell.md` has the
layout, "Where to change what" and every IPC call; `docs/design.md` has the looks and the shared
components. Quickshell is 0.3.2.

## Where things go

- A look comes from one component in `components/` (`docs/design.md`, "Building blocks"): change
  that component, and grep for one-off copies of it. A new standard gets a row in that table.
- Sizes, colors, radii and durations are `Theme` tokens: `config/Theme.qml` defines them (`radius`,
  `animDuration`, `panelBg`, `border` and the rest). They follow Game mode (square, opaque, no
  animations) and the Settings; a raw value doesn't. Gate a new animation on `Theme.animDuration`.
- Colors use the themes' names (`Theme.accent`, `Theme.foreground`, ...). `hyprdori-check` fails the
  old palette names (`Theme.text`, `Theme.mauve`, ...).
- Glyphs go in `config/Icons.qml` by code point (`g(0x...)`), never pasted into a file.
- IPC handlers go in `Ipc.qml`, never in a service: services are lazy singletons, so a handler in
  one isn't there until something uses the service.
- A bar item's color, and its dropdown header's, comes from `services/Hues.qml`.
- Which overlay is open is kept in one place, `services/Panels.qml`. An overlay picks its screen
  when it opens (`pinScreen()`) and stays there: moving a layer window drops its focus grab.
- QML draws; deciding lives elsewhere. Work with real logic (parsing a tool's output, talking to the
  system, anything worth running by hand) goes into a command the shell calls (`hyprdori-network`,
  `hyprdori-monitors`) or a service; a component only shows state and sends what the user did. Pure
  computation a component needs and nothing else can go in a `.js` file beside it.
- One file per component. A feature with more than one file gets its own folder under `modules/`
  (`modules/network/`, `modules/settings/`); one-file dropdowns sit together in
  `modules/dropdowns/`. A large file is split when work brings a change to it anyway
  (`services/Network.qml`, `modules/network/NetworkDropdown.qml`), never as a pass of its own.

## Keeping state current without polling

The shell runs all day, often on battery, and the bar and its dropdowns are built once per monitor:
a `Timer` that starts a `Process` costs that process times the monitors, every tick. Take the first
of these that fits:

1. A Quickshell service that signals on change: `UPower` (`services/Battery.qml`), `Pipewire`
   (`services/Audio.qml`), `Mpris` (`services/Media.qml`), `Quickshell.Bluetooth`,
   `Quickshell.Networking` (`services/Network.qml`), `Quickshell.Hyprland` and its events.
2. A stream the shell already reads, through a long-running `Process` and `SplitParser`
   (`services/Cava.qml`, `services/Network.qml`): extend it rather than start a second one.
3. A file watch, `FileView` with `watchChanges` (`config/Theme.qml` follows
   `~/.config/theme/current/quickshell.json` this way), when the state lives in a file.
4. A push from the command that changes the state: `hyprdori-theme-set` calls
   `qs ipc call theme reload`, `hyprdori-mode` calls `qs ipc call theme mode`. A new IPC function in
   `Ipc.qml` is cheaper than a watcher.
5. Polling, last, for state with no change signal (the OSD's keyboard light; the weather). Then run
   the timer only while its panel is shown where it can, pick the longest interval the UI can bear,
   keep it in one service rather than in a per-monitor component, and state its cost
   (`.agents/hardware-and-cost.md`).

## A new setting

1. The property in `config/Config.qml`, in its page's group, in both the alias list and the adapter.
2. Its value in `config/defaults.json`.
3. When other apps follow it: a default in `SETTING_DEFAULTS` (`theme_colors.py`) and the steps in
   `.agents/theming.md`.
4. The row in `modules/settings/pages/<Page>Page.qml`, built from `SettingRow` or `SettingSlider`.

`hyprdori-check` compares the three starting values (`Config.qml`, `defaults.json`,
`SETTING_DEFAULTS`).

## A bar item, a dropdown

- A bar item: an entry in `Config.barModules` (`config/Config.qml`, in the bar's order, with its
  `id`, label and `section`; `hides` if it can be Hidden, `reveals` if it has an active state,
  which `Bar.isActive` then names), and a `BarButton` in `modules/bar/Bar.qml` with
  `visible: barWindow.shows(id)`. In the center or on the right it's a component in
  `modules/bar/ModuleSlot.qml` instead (its `sourceComponent` map, and `shown` for a condition of
  its own): the bar builds those in the order dragged in Settings, the right side's both in the bar
  and in the arrow's drawers, and a right-side one with `reveals` may be dragged to the center, so
  it must work in both. Its dropdown goes in `Bar.qml`'s `owners`, so a hidden one's open dropdown
  keeps the center or the drawer open. Settings > Bar > Modules lists it from `barModules` on its
  own.
- A dropdown: a file in `modules/dropdowns/` (or the feature's folder) whose root is `Dropdown` with
  a `name`, instantiated in `Bar.qml` with the others; the item opens it with
  `barWindow.toggle(name, item)`, which goes through `Panels.toggleDropdown`.

## Values kept in more than one place

<!-- prettier-ignore -->
| Value | Places | Checked |
|---|---|---|
| a setting's starting value | `Config.qml`, `defaults.json`, `SETTING_DEFAULTS` | `hyprdori-check` |
| a shell window's title | its window (`title:`), `hypr/.config/hypr/configs/rules.lua`, `services/Hypr.qml` `shellWindows`, `modules/bar/WindowTitle.qml` `shellIcons` | `hyprdori-check` |
| layer namespaces (`quickshell-bar`, `quickshell-dropdown`, ...) | the window, `hypr/.config/hypr/configs/rules.lua` (`quickshell-.*`) | by hand: grep |
| IPC targets and functions | `Ipc.qml`, `hypr/.config/hypr/configs/bindings.lua`, the commands (`hyprdori-mode`, `hyprdori-osd`, `theme_apply.py`, ...), `docs/shell.md` | by hand: grep |
| Hyprland's borders | the generated `theme.lua` (`hyprland.lua.tpl`), read again by `theme_apply.py` and on every config reload | by hand |
| notification senders | `hyprdori-notify`, `services/Notifs.qml` | by hand |

## Traps

- **An inline `component X: ...`** fails with a misleading "X is not a type" in a file whose root is
  a custom type with a default alias (`Dropdown`, `NetworkOverlay`) or a `PanelWindow`. Put the
  piece in its own file (as `modules/network/WifiRow.qml`, `modules/osd/OsdBar.qml`).
- **Lists from `Quickshell.Networking`** (`.values`) and JS arrays kept in `var` properties don't
  work with `for…of` or `.find`: use index loops.
- **A layer window never changes size while shown**: Hyprland draws it as if it reopened (a flash).
  Dropdowns (`components/Dropdown.qml`) have a fixed height (the space below the bar) and a mask
  around the drawn panel (`panelRegion`), and animate the panel's height instead.
- **A window's background is one `Rectangle`**, with the window's own `color: "transparent"`, as in
  every shell window (`Dropdown.qml`, `SettingsWindow.qml`). A see-through `color` on the window
  itself (`Theme.panelBg`) showed as fully transparent in Settings; painted in both places, the two
  layers made it more opaque than Shell opacity says.
- **No shadows** anywhere.
- **Settings load after the shell starts**: until `Config.ready`, every setting holds its built-in
  value (`radius` 6). Anything sent out from a setting at startup waits for it: `shell.qml`'s
  `--shape` once sent both, and the two `hyprdori-theme-set` runs racing left rounded corners at
  radius 0.
- **A Hyprdori command started and left to run goes through `System.launch([...])`**, not
  `Quickshell.execDetached`: its output then reaches the journal (`.agents/commands.md`, "Logging").
- **Text from others is never markup.** `StyledText` is plain text; Qt's default would draw a Wi-Fi
  name, window title or notification that looks like HTML as HTML, and load an `<img>` from the
  network. Where markup is wanted (`textFormat: Text.StyledText`), escape what others wrote first,
  as `BarTooltip.qml` does, or keep only pictures from local files, as `Notifs.bodyOf` does. A
  script putting such text in a notification body escapes it (`hyprdori-bluetooth`,
  `hyprdori-session`).
- **An SVG `Image` with a computed `sourceSize`** gets no `source` until that size is above 0: at 0,
  Qt decodes the SVG at its own size and keeps it. The power menu's former 1000 x 1000 icons held
  about 75 MB that way while hidden; it draws Nerd Font glyphs now.
- **`qmllint`** is `/usr/lib/qt6/bin/qmllint` (`/usr/bin/qmllint` is Qt 5). Beyond syntax it can't
  resolve `qs.*` imports and reports wrong things (an import in use called unused): trust only its
  `[syntax]` lines, which `hyprdori-check` runs.

## Seeing the change live

The shell reloads when a file it has loaded is saved. Check that it did:

```bash
qs log | wc -l                                         # before saving
qs log | grep -E 'ERROR|Configuration Loaded' | tail   # after
```

A new "Configuration Loaded" after the count means it reloaded. Otherwise:

- **An ERROR** (often "module qs.modules.X is not installed" or "Type Bar unavailable" after several
  files were saved at once): the shell keeps running the old code without saying so. `touch` one of
  the files to reload again.
- **Nothing new**: the save didn't trigger a reload (it happens with a single edit too).
  `touch quickshell/.config/quickshell/shell.qml`.
- **A lazily loaded file** (Settings pages, regular windows loaded by `LazyLoader`) is watched only
  once it has loaded: `touch shell.qml` after editing one.

Touching a file to reload is fine; restarting the shell (`hyprdori-shell`, `qs kill`) is not done
without asking. Then follow `.agents/verification.md` (screenshots).

## After the change

- `hyprdori-check`.
- `docs/shell.md`: a new file, a new IPC call (its table), a changed "Where to change what".
  `docs/design.md` for a new look or component.
- List what else uses the component or token that changed.
