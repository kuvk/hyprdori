# Keys

The keys that hold across the desktop and the terminal. `SUPER+/` lists every Hyprland binding.

## Window manager

The main modifier is `SUPER`, set by `mainMod` in `hypr/.config/hypr/configs/bindings.lua`. The
keyboard is plain US with no options (`input.lua`); a users's own layouts and options (e.g. Caps
Lock as Ctrl, Alt and Super swapped) go in `~/.config/hypr/user/hyprdori-default.lua`, and in Game
mode (`SUPER+G`) in `hyprdori-game.lua`, which is loaded in its place. `ALT+Space` switches layout.
`SUPER+/` lists every binding.

`PRINT` takes a screenshot of a monitor, `CTRL+PRINT` of a window and `SHIFT+PRINT` of a region
(dragged, or a click on a window, or on the bar for its monitor); `SUPER` with the same keys records
the screen instead, and pressing it again stops the recording.

## Terminal

- **Panes:** `Ctrl+H/J/K/L` moves across tmux panes and Neovim splits. The tmux prefix is `Ctrl+S`.
- **Clipboard:** `y` copies and `p`/`P` paste the system clipboard in zsh, Neovim and tmux copy mode
  (tmux pastes with prefix `P`). `Ctrl+Shift+V` pastes anywhere.
- **Neovim:** `x`, `c` and `s` leave the clipboard alone, and `<leader>d` deletes without copying.
- **zsh:** vi mode, with history in `~/.local/state/zsh/history`. Prompt and tool init output is
  cached in `~/.cache/zsh`, and so are its plugins' compiled copies (the plugins are packages). `y`
  opens yazi and moves the shell to where you left it.
- **herdr:** runs beside tmux with the same prefix and moves the same way, `Ctrl+H/J/K/L` across its
  panes and Neovim splits through its navigation plugin (`herdr/`). It draws in the terminal's
  colors, so it follows the theme with kitty. `install.sh` installs it (`herdr-bin`, in `[core]`),
  and the plugin.
- **yazi:** `M` plays the hovered folder or file, or everything selected, in mpv as one list.
- **yazi:** `I` opens the hovered folder of pictures, or the hovered image's folder, in swayimg's
  gallery (`Enter` there shows one picture).
- **swayimg:** `b` makes the shown or selected picture the wallpaper on all monitors, `B` on the
  monitor its window is on, as the wallpaper picker's `Enter` and `Shift+Enter`. A picture from
  outside the picker's folders is copied to `~/.local/share/hyprdori/backgrounds/added` first, so
  the picker lists it (`hyprdori-wallpaper add`).
- **mpv:** `h`/`l` seek 5 s and `H`/`L` a minute, `j`/`k` change the volume, `J`/`K` play the next
  or previous file, `g g`/`G` go to the start or the end. After `g`, a list to pick from: `g p` the
  playlist, `g s` subtitles, `g a` sound, `g b` every key. `Q` quits and goes on from there next
  time (`mpv/.config/mpv/input.conf`).
