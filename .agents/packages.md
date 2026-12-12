# Packages

Read this before adding, moving or dropping a package in `packages/`. `docs/install.md` ("The
installers") says what each section is for; `install.sh` reads them.

## Which section

Two files, read together: `packages/system.conf` (what Hyprdori needs, what the hardware picks, the
boot parts) and `packages/apps.conf` (the optional apps). A section is named after what installs it;
each file's opening comment says how.

- `[base]` (`system.conf`): what the Arch install must have before `install.sh` (it checks and stops
  otherwise). Only what every Arch install of any kind has or needs; nothing Hyprdori itself uses
  goes here.
- `[core]`: what Hyprdori needs to work on every machine with nothing left to do by hand. While one
  of these is missing, `install.sh` stops after the packages. Only what the config itself uses: a
  font only when the config names it.
- By hardware (picked by `hyprdori-hw`): `[nvidia]`, `[intel]`, `[amd]`, `[hybrid]`, `[guest]`
  (inside a VM); asked, with the hardware's answer as the default: `[laptop]` (ASUS ROG; its NVIDIA
  power settings are built from `packages/` by `hyprdori-nvidia-power`), `[desktop]`.
- The boot parts, each installed only when chosen: `[menu]`, `[splash]`, `[login]`, `[snapshots]` (a
  btrfs root). A section named with `+` (`[menu+snapshots]`, `[vm+nvidia]`) installs when all its
  names are chosen.
- `apps.conf`: `[apps]` (additional apps, mostly those with window rules in `rules.lua`; anything
  else to install goes here), `[gaming]`, `[vm]`, `[flatpak]`.
- A package of `[core]`, of a hardware section or of `[menu]`, `[splash]`, `[login]` is needed: the
  install stops without it (`needed_lists` in `install.sh`). The rest only say what failed.

## Format

One package per line under its section; a comment after `#` says why it's there when the name
doesn't. `# AUR` marks an AUR package (paru installs both). A name with two dots or more is a
Flathub ID, installed with flatpak. Prefer the official repos over the AUR when both have it. Arch
splits some packages (VLC's codecs are `vlc-plugins-all`): list every part the config needs. In
Neovim each section is a fold (`conf` files, `lua/config/autocmds.lua`).

## What follows

- `install.sh --dry-run` lists the packages not installed yet: check that the new one is found and
  in the right section.
- A package the config calls is in `[core]`, or the caller checks for it and degrades quietly (and
  says so, as yazi's office preview does without LibreOffice).
- A new section, or a change in how sections are picked, is an installer change
  (`.agents/boot-install.md`).
- `hyprdori-update` upgrades what is installed; it doesn't install a newly listed package. Tell the
  user to install it by hand (`paru -S NAME`) on machines installed earlier, or ask whether a
  migration should.
