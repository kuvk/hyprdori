# Repository structure

Every top-level folder is a [GNU Stow](https://www.gnu.org/software/stow/) package, linked into the
home folder by `install.sh`, unless it says "not stowed" below. Each has one job, and each fact
lives in one place: where a thing exists, it is referenced, not copied.

## Folders

<!-- prettier-ignore -->
| Folder | Lands at | What it has | Doc |
|---|---|---|---|
| `local` | `~/.local/bin`, `~/.local/lib/hyprdori`, `~/.local/share/applications`, `~/.local/share/systemd/user` | Hyprdori's own programs: every command (`hyprdori-*`, and the `btop` wrapper), the Python parts the larger ones share, the desktop entries for the shell's windows, the weekly update check's user units | [commands.md](commands.md) |
| `hypr` | `~/.config/hypr` | Hyprland in Lua: `hyprland.lua` loads `configs/*.lua` (environment, input, general, decoration, animations, rules, bindings, autostart; `game.lua` in Game mode), `configs/generated/` (written by the commands) and the machine's own `user/hyprdori-default.lua` or, in Game mode, `user/hyprdori-game.lua` (not in git; started from `user-templates/`); hyprpaper, hyprtoolkit, the startup cursor | [overview.md](overview.md), [keys.md](keys.md) |
| `quickshell` | `~/.config/quickshell` | the shell: bar, dropdowns, notifications, launchers, clipboard history, Control Center, lock screen, Settings | [shell.md](shell.md) |
| `theme` | `~/.config/theme` | the themes, their templates for every app, the logo; `current/` is generated | [theming.md](theming.md), [design.md](design.md) |
| `browsers` | `~/.config/chromium-flags.conf`, `brave-flags.conf` | launch flags for Chromium and Brave (web apps use them too): native Wayland, and `--disable-gpu-memory-buffer-video-frames` against flicker in fullscreen video | |
| `fontconfig` | `~/.config/fontconfig` | font folders; the font and its rendering come from Settings > Fonts (`~/.config/theme/current/fontconfig.conf`) | [design.md](design.md#2-text-size-and-fonts) |
| `kitty`, `tmux`, `zsh`, `herdr` | `~/.config/kitty`, `~/.tmux.conf`, `~/.zshenv` and `~/.config/zsh`, `~/.config/herdr` | the terminal, the multiplexers, the shell | [keys.md](keys.md#terminal) |
| `nvim`, `lazygit`, `yazi`, `bat`, `btop`, `cava`, `fastfetch`, `starship`, `swayimg`, `mpv`, `zathura`, `spotify`, `cliamp`, `paru` | `~/.config/<app>` (`spotify`: `~/.config/spotify-launcher.conf`) | each app's config; those with colors follow the theme | [theming.md](theming.md#app-by-app) |
| `sddm`, `plymouth`, `limine` | system files, through their installers (not stowed) | the login screen, the boot splash, the boot menu | [install.md](install.md#the-installers) |
| `packages` | read by `install.sh` (not stowed) | the packages, a section each for what installs them: `system.conf` (`[base]`, what the Arch install must have already; `[core]`, needed; by hardware; the boot menu, splash and login screen, by choice) and `apps.conf` (the optional apps: `[browsers]`, `[email]`, `[music]`, `[git-tools]`, `[office]`, `[image-editor]`, `[sharing]`, `[extras]`, picked one by one; `[cuda]`, `[gaming]`, `[vm]`); `mimeapps.list` (what opens what, copied once); `davinci-resolve/` (DaVinci Resolve's PKGBUILD, for `hyprdori-davinci`); `asus-numberpad/` (the ASUS NumberPad driver's PKGBUILD, for `hyprdori-numberpad`); `nvidia-laptop-power-cfg/` (the NVIDIA card's power settings on laptops, for `hyprdori-nvidia-power`) | [install.md](install.md#install) |
| `migrations` | run by `hyprdori-migrate` (not stowed) | one-time changes for machines installed before an update, run once each and in order | [commands.md](commands.md#hyprdori-migrate) |
| `docs` | nowhere (not stowed) | these documents | [README.md](README.md) |
| `.agents` | nowhere (a dot-folder: `install.sh` stows only visible folders) | task guides for coding agents: how to do each kind of work here | `AGENTS.md` |

At the top: `boot.sh` (the one-command install: clones the repo, runs `install.sh`), `install.sh`
(the installer), `uninstall.sh` (takes it out again), `hyprdori-archinstall` (installs Arch from the
ISO, optional: [arch-install.md](arch-install.md)), `README.md`, `LICENSE` (MIT), `AGENTS.md` and
`CLAUDE.md` (the rules for coding agents), `.shellcheckrc` (the codes shellcheck leaves alone),
`.prettierrc` (Markdown wrapped at 100 columns), `.gitignore` (generated files among them).

## Stowing some of it

```sh
cd ~/.src/hyprdori
stow local hypr quickshell theme fontconfig kitty tmux zsh nvim yazi   # or any you want
~/.local/bin/hyprdori-theme-set catppuccin
```

Install the programs stowed (the lists in `packages/`). `hyprdori-theme-set` renders every app's
colors even for apps that aren't installed (it only creates their config folders), and tmux and
cliamp are skipped until their folders exist. `bat`, `btop`, `cava`, `lazygit`, `starship` and
`fastfetch` are separate packages; stow them too for their themes to be picked up. `local`, `hypr`,
`quickshell` and `theme` belong together: Hyprland starts the shell and calls the commands, the
shell calls the commands, and the commands render the theme the others read.

Folders others write into (`~/.local/bin`, `~/.local/lib`, `~/.local/share/applications`,
`~/.local/share/systemd/user`, `~/.config/herdr`) are made before stowing, so stow links the files
in them and the commands and files of your own or of other apps stay out of the repo.

## Where to change what

- A command, or a file one keeps: [commands.md](commands.md), and
  [Files outside the repo](commands.md#files-outside-the-repo).
- Anything in the shell: [Where to change what](shell.md#where-to-change-what).
- A color, or what an app gets from the theme: [theming.md](theming.md); a look shared across the
  shell: [design.md](design.md#building-blocks-one-place-for-each-look).
- A key: `hypr/.config/hypr/configs/bindings.lua` ([keys.md](keys.md)).
- A package: `packages/` ([install.md](install.md#the-installers)).
- A system file: [install.md](install.md#what-the-installers-change-outside-your-home-folder).
