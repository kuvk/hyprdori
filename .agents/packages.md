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
  power settings are built from `packages/` by `hyprdori-nvidia-power`), `[graphics-modes]` (a
  laptop with two GPUs: Cardwire, from the `[ogc]` repo `install.sh` adds for it), `[desktop]`.
- The boot parts, each installed only when chosen: `[menu]`, `[splash]`, `[login]`, `[snapshots]` (a
  btrfs root). A section named with `+` (`[menu+snapshots]`, `[vm+nvidia]`) installs when all its
  names are chosen.
- `apps.conf`: the lists picked from name by name (`pick_lists` in `install.sh`, with each one's
  heading and notes in its `choose` call): `[browsers]`, `[email]`, `[music]`, `[git-tools]`,
  `[office]`, `[image-editor]`, `[sharing]`, `[extras]`. A new app goes in the list it belongs to. A
  list's name must not be a package's: `hyprdori-update` installs a section named after an installed
  package as what goes with it (hence `[git-tools]`, not `[git]`). Then, a question each: `[cuda]`
  (NVIDIA only), `[gaming]`, `[vm]`. What an app of a list needs beside it goes in a section named
  after the app (`[spotify-launcher]`), shown as `+ ...` beside it.
- A package of `[core]`, of a hardware section or of `[menu]`, `[splash]`, `[login]` is needed: the
  install stops without it (`needed_lists` in `install.sh`). The rest only say what failed.

## Format

One package per line under its section; a comment after `#` says why it's there when the name
doesn't. `# AUR` marks an AUR package (paru installs both). A name with two dots or more is a
Flathub ID, installed with flatpak, which its section lists too. Prefer the official repos over the
AUR when both have it. Arch splits some packages (zathura's formats are a package each,
`zathura-djvu`): list every part the config needs. In Neovim each section is a fold (`conf` files,
`lua/config/autocmds.lua`).

In the lists the comment is what the installer shows beside the name: a few words on what the app
is, `AUR` first for an AUR package.

## What follows

- A key or a command for a package of `apps.conf` says so when it isn't installed (`chosen_app` in
  `bindings.lua`).
- The default browser's launcher entry comes from the picked package itself (`first_browser` in
  `install.sh`); a Chromium-based one also needs its row in `local/.local/lib/hyprdori/browsers`.
- `install.sh --dry-run` lists the packages not installed yet: check that the new one is found and
  in the right section.
- A package the config calls is in `[core]`, or the caller checks for it and degrades quietly (and
  says so, as yazi's office preview does without LibreOffice).
- A new section, or a change in how sections are picked, is an installer change
  (`.agents/boot-install.md`).
- `hyprdori-update` upgrades what is installed; it doesn't install a newly listed package. Tell the
  user to install it by hand (`paru -S NAME`) on machines installed earlier, or ask whether a
  migration should.
