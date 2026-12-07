# Keys

The keys that hold across the desktop and the terminal. `SUPER+/` lists every Hyprland binding.

## Window manager

The main modifier is `SUPER`, set by `mainMod` in `hypr/.config/hypr/configs/bindings.lua`. Alt and
Super are swapped (`altwin:swap_alt_win` in `input.lua`), so `SUPER` is the physical Alt key, and
Alt+Space switches keyboard layout. In Game mode (`SUPER+CTRL+G`) the keyboard is plain US with no
swap and no layout switching, so games get Alt where it's printed and `SUPER` is Super key; Work
mode (`SUPER+G`) keeps the keyboard as it is. `SUPER+/` lists every binding.

## Terminal

- **Panes:** `Ctrl+H/J/K/L` moves across tmux panes and Neovim splits. The tmux prefix is `Ctrl+S`.
- **Clipboard:** `y` copies and `p`/`P` paste the system clipboard in zsh, Neovim and tmux copy mode
  (tmux pastes with prefix `P`). `Ctrl+Shift+V` pastes anywhere.
- **Neovim:** `x`, `c` and `s` leave the clipboard alone, and `<leader>d` deletes without copying.
- **zsh:** vi mode, with history in `~/.local/state/zsh/history`. Prompt and tool init output is
  cached in `~/.cache/zsh`. `y` opens yazi and moves the shell to where you left it.
- **herdr:** runs beside tmux with the same prefix and moves the same way, `Ctrl+H/J/K/L` across its
  panes and Neovim splits through its navigation plugin (`herdr/`). It draws in the terminal's
  colors, so it follows the theme with kitty. `install.sh` installs it (`herdr-bin`) and the plugin.
