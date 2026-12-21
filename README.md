# Hyprdori

Arch Linux config I use daily.

Hyprland, a Quickshell desktop shell and one theme for everything.

## Install

On an Arch install, after the first boot, as yourself with the network up (no Arch yet:
[hyprdori-archinstall](docs/arch-install.md) installs it from the Arch ISO):

```sh
curl -fsSL https://raw.githubusercontent.com/kuvk/hyprdori/main/boot.sh | bash
```

It clones Hyprdori to `~/.src/hyprdori` and installs it; to keep it elsewhere, clone it there and
run its `install.sh` (not inside `~/.config`, `~/.local` or `~/.cache`). Any boot loader, login
screen, file system and drive layout, encrypted or not: Hyprdori's boot menu, splash and login
screen are offered, on by default where nothing else is in their place. What it does, step by step,
and every file it changes: [docs/install.md](docs/install.md).

Hyprdori is made for a fresh Arch install. It also works on one already in use, but it replaces the
config of every app it covers (the files in the way are kept in `~/.hyprdori-backup`), adds its
packages and services, and can replace the boot menu, splash and login screen. Dual-booting with
Windows isn't tested yet. Back up first, and proceed with care: the same command ending in
`| bash -s -- --dry-run` shows what it would change, and changes nothing.

## Uninstall

```sh
curl -fsSL https://raw.githubusercontent.com/kuvk/hyprdori/main/uninstall.sh | bash
```

It removes what the install changed, keeps the machine bootable, and offers to remove the packages
the install added.

## Documentation

How each part works and what it does: [docs/](docs/README.md).

## Credits

Hyprdori ships [Omarchy](https://github.com/basecamp/omarchy)'s (MIT) themes and learns from its way
of theming and picks up some tricks from its shell and setup.

## License

Hyprdori is MIT-licensed: [LICENSE](LICENSE). Omarchy's themes, and the code adapted from Omarchy,
keep its MIT license: [LICENSE-omarchy](theme/.config/theme/themes/LICENSE-omarchy).
