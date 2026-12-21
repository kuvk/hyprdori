# Installing

What `install.sh` and the other installers do, every file they change outside the home folder, and
how `uninstall.sh` takes it all out again.

## Install

On an Arch install, after the first boot, as yourself with the network up:

```sh
curl -fsSL https://raw.githubusercontent.com/kuvk/hyprdori/main/boot.sh | bash
```

`boot.sh` installs git if it's missing, clones the repo to `~/.src/hyprdori` (or uses the clone
there) and runs `install.sh` with the terminal for its questions. Installing git, it starts the
install's log itself (below) and runs the rest in it, so the sudo password is asked once: sudo keeps
it for one terminal, and the log's `script` is a terminal of its own. `... | bash -s -- --dry-run`
shows what an install would do and changes nothing; `HYPRDORI_REF=<branch>` clones another branch.

**Elsewhere:** clone the repo where it should live and run its `install.sh`, which works the same
way; the commands find the repo through their own links. Any folder will do (`~/hyprdori`,
`~/.hyprdori`) except inside `~/.config`, `~/.local` or `~/.cache`: Hyprdori keeps files of its own
there that `uninstall.sh` deletes (`~/.config/hyprdori`, `~/.local/share/hyprdori`,
`~/.local/state/hyprdori`), and caches get cleared. The clone stays where it was installed from: the
links point into it, so moving or deleting it breaks them. To move it, uninstall first.

**What it expects:** an Arch install with the packages of `[base]` in `packages/system.conf`
(`base`, `sudo`, `linux-firmware`; it checks them first), a user who can use sudo, and the network
up. Whatever boot loader, login screen, file system and drives the install has, encrypted or not,
stay as they are unless Hyprdori's are chosen in their place:

<!-- prettier-ignore -->
| Part | What Hyprdori's is | Default | Packages (`system.conf`) |
|---|---|---|---|
| Boot menu | Limine on the ESP (at `/efi`, `/boot` or `/boot/efi`), in the theme's colors | yes where no other boot loader is found; no with GRUB (its `grub.cfg` in `/boot/grub`, or on the ESP: `/efi/grub`, `/boot/efi/grub`), systemd-boot, rEFInd or a Limine with its own menu (chosen, its menu is set aside for `uninstall.sh` to put back); not offered without an ESP at one of those, or with too little room on it | `limine`, `efibootmgr` |
| Boot splash | Plymouth in the theme's colors, the password field for encrypted drives | yes where the initramfs is mkinitcpio's (systemd or busybox hooks) | `plymouth` |
| Login screen | SDDM in the theme's colors, autologin if chosen | yes; with another login screen enabled, that one is kept by default (chosen, SDDM takes its place and the other is turned off) | `sddm` |

Without Hyprdori's menu, the splash's kernel options (`quiet splash ...`) are printed at the end to
add to the boot loader's own: `install.sh` doesn't edit another boot loader's settings. Without a
login screen, Hyprland is started from the console (`Hyprland` after logging in); that way is
untested so far. Parts set up once aren't asked again: `uninstall.sh` removes them.
`hyprdori-installed` says which a machine has.

**Dual-booting with Windows isn't tested yet.** Hyprdori's boot menu can list Windows
(`sudo limine/install.sh --scan` prints its entry for `/etc/hyprdori/limine-entries.conf`;
`hyprdori-archinstall` adds the ones it finds), but no install beside Windows has been tried.

Run it again any time: it skips what's done. When a package fails to install (an AUR one that
doesn't build), it goes on and names it at the end.

**A fresh install or an existing one:** Hyprdori is made for a fresh Arch install, from
[hyprdori-archinstall](arch-install.md) or any other way. It also works on an Arch install that's
already in use, but it takes over: its links replace the config of every app it covers (Hyprland,
kitty, zsh, Neovim and the rest of the folders in [structure.md](structure.md)), what's in the way
moving to `~/.hyprdori-backup/<date>/` (an app's folder whole, Neovim's with its plugins and cache;
`uninstall.sh` puts them back), and it says so in a warning before anything else; it adds its
packages and services; and the boot menu, splash and login screen it sets up when chosen replace
what's there. Back up first: the home folder's configs, and with the boot parts the ESP and `/etc`.
`install.sh --dry-run` shows what it would change, and `uninstall.sh` takes it out again.

## Packages

Every package is in one of two files, under a section named after what installs it:

- `packages/apps.conf`: the optional ones. `[browsers]`, `[email]`, `[music]`, `[git-tools]`,
  `[office]`, `[image-editor]`, `[sharing]` and `[extras]` are lists to pick from; `[cuda]` (with an
  NVIDIA GPU), `[gaming]`, `[vm]` (virtual machines and Docker) and `[vm+nvidia]` are a question
  each, all or nothing. A section named after an app (`[spotify-launcher]`, `[unimatrix-git]`) is
  what goes with it.
- `packages/system.conf`: `[base]` (what the Arch install must have already), `[core]` (what the
  config needs on every machine), the hardware's sections (`[nvidia]`, `[intel]`, `[amd]`,
  `[hybrid]`, `[guest]`, `[laptop]`, `[desktop]`) and the boot parts' (`[menu]`, `[splash]`,
  `[login]`, `[snapshots]`, `[menu+snapshots]`).

One package per line; a comment after `#` says why it's there, and `# AUR` marks AUR packages (paru
installs both). A name with two dots or more is a Flathub app ID, installed with flatpak: list
`flatpak` in its section too, as `[gaming]` does.

**Picking:** each list shows its names (without `-bin`, `-git` or `-fresh`), what goes with each
(`+ spicetify-cli`) and which are installed. Type the numbers wanted (`1 3`), `a` for all or `n` for
none. Enter picks what's installed already or, where nothing of the list is, Chromium and every app
of the other lists. The first browser typed is the default one (`hyprdori-browser set` changes it
later). With none, the browser key says so, and web apps need a Chromium-based one.

**Adding:** more packages go in the list they belong to (a new list needs its heading in
`install.sh`'s `choose` calls and `pick_lists`), from the repos, the AUR or Flathub. `install.sh`
installs them with the rest; on a machine already installed, install them by hand (`paru -S NAME`,
`flatpak install flathub ID`) or run `install.sh` again. An app installed by hand gets what goes
with it (its section, such as `[spotify-launcher]`) at the next `hyprdori-update`, or at once from
`install.sh` run again.

**Removing:** anything in `apps.conf` is safe to take out: Hyprdori works without all of it. In
`system.conf`, `[core]` is what the config uses: a package taken out there leaves a part without
what it runs (the comment beside it says which), and the install stops while one of `[core]`, the
hardware's sections or a chosen boot part's isn't installed. Taking a name out of a file doesn't
uninstall it; `uninstall.sh` offers to remove what `install.sh` added.

## Uninstall

```sh
~/.src/hyprdori/uninstall.sh            # or: curl -fsSL https://raw.githubusercontent.com/kuvk/hyprdori/main/uninstall.sh | bash
~/.src/hyprdori/uninstall.sh --dry-run  # what it would do; nothing changed, no password
```

An ESP mounted for root only (archinstall's) is read through sudo: the dry run sees the boot loaders
on it (GRUB, systemd-boot) only when sudo has the password already (`sudo -v` first), and says so
otherwise.

It asks everything first, in `install.sh`'s blocks (what each is about, notes, the answer), then
shows a summary: what is removed, what is kept, the login shell, the boot loader (with the kernels
back where it reads them and the initramfs built again), the files it leaves as they are
(pacman.conf, the mirrors, mkinitcpio.conf: the originals in `.bak`), and every file that comes
back, the system's included. Nothing changes before the last "Continue?"; then it runs without
asking. The dry run ends with the summary and writes the changes it would make to a file it names.

It removes what `install.sh` changed, read back from its record (`/etc/hyprdori/install.log`), and
Hyprdori's own files where they're known by name, on a machine installed before the record too:

1. **Boot menu:** Limine stays, with a plain menu (the same entries, Limine's own look), which
   nothing of Hyprdori's writes again. With another boot loader there, it asks whether to remove
   Limine instead: the kernels go back to `/boot`, its boot entry and files leave the ESP.
2. **Boot splash:** the `plymouth` and `luks-poweroff` hooks, the theme, the drop-in and the
   splash's kernel options; the initramfs is built again.
3. **Login screen:** Hyprdori's theme and settings; the settings files it set aside come back, and
   the login screen it replaced is turned on again (otherwise SDDM stays, in its own look).
4. **System files:** logind's lock delay, the Wi-Fi's power saving, the DNS through systemd-resolved
   (NetworkManager writes `/etc/resolv.conf` again; resolved off where Hyprdori turned it on), the
   browsers' color policy, the services masked for an ASUS laptop (power-profiles-daemon) unmasked,
   `/var/lib/hyprdori`, `/etc/hyprdori`, and the drop-in folders it made once empty
   (`/etc/sddm.conf.d`, `logind.conf.d`, `resolved.conf.d`); it asks whether to keep the snapshots.
5. **Home folder:** the update check's timer and systemd's record of its last run, the NumberPad's
   service, the theme files rendered outside the repo (while they're still what the theme made),
   Firefox's, Zen's and Thunderbird's theme links and `user.js` block (`hyprdori-mozilla-theme
   --remove`), Obsidian's Hyprdori theme in its vaults (`hyprdori-obsidian-theme --remove`), the
   links; the files moved out of their way go back, the login shell goes back;
   `~/.local/share/hyprdori` goes (each theme's background, live wallpapers' converted copies, which
   a new install makes again, and the copies of pictures set from elsewhere, whose originals stay;
   the folders in `backgrounds.json` are yours and never touched); it asks whether to delete
   Hyprdori's settings and state (the Settings choices, the wallpaper choice, the machine's own
   Hyprland settings in `~/.config/hypr/user` (in the clone when `~/.config/hypr` was a link to it),
   `~/.config/hyprdori`, `~/.local/state/hyprdori` with the install logs), kept by default for a new
   install; deleting them stops the shell first, which would write its settings back. Then zsh's
   cache (`~/.cache/zsh`, Hyprdori's zsh config's), herdr's plugins (unless a herdr config of one's
   own came back), and the folders the links and theme files went into, once nothing is left in them
   (never `~/.config`, `~/.local` and the like themselves).
6. **Packages:** asked once, kept by default: the ones `install.sh` added, still installed, and the
   NumberPad's driver (`hyprdori-asus-numberpad`, Hyprdori's own package, however it was installed)
   go to `pacman -Rnsu`, which keeps what other packages still need; `limine` only when Limine
   itself was removed, as it boots the machine otherwise. Cardwire, when among them, goes back to
   Hybrid and its service is turned off first; once it's gone, its settings (`/etc/cardwire`,
   `/var/lib/cardwire`) go, and `[ogc]` where `install.sh` added it. Then the Flathub apps it added,
   asked.
   SDDM removed with them while it was the login screen takes its `display-manager.service` link
   along: the console is the way in. Without a record (installed before it existed) nothing is
   offered.
7. **The repo:** asked, kept by default.

Left as they are: pacman.conf's repos and the mirrors (their `.bak` files are the originals), the
general services (network, bluetooth, ...), the GPU drivers in the initramfs, apps' own plugins
(Neovim, yazi) and GNOME settings (fonts, cursor, icons). Then reboot.

## The installers

`install.sh` asks for your password once at the start and keeps sudo's hold on it until it ends
(`hyprdori-sudo-hold`), however long the downloads take. On a laptop running on battery it first
asks whether to go on, and while it runs the machine doesn't lock or sleep on idle
(`hyprdori-awake`). `install.sh --dry-run` changes nothing and needs no password: it asks the same
questions (taking their defaults when not run in a terminal) and ends with the summary, which names
the configs that would move aside and the system files it would change, with where each original is
kept; the hardware found, the packages not installed yet, the services and what the boot step would
find go to a file in `/tmp` it names (on a console the screen can't scroll back).
`install.sh --help` prints what it does, and any other option is refused before anything runs.

After the questions nothing asks again until it's done: paru takes what Enter would pick (the first
of several providers, yes to proceed) and builds AUR packages without showing their build files.
Everything it prints, the questions and answers too, also goes to
`~/.local/state/hyprdori/logs/install-<date>.log` (`less -R` reads it; a console has no scrollback),
and the build files of every AUR package it built (the `PKGBUILD` and the rest paru's review would
show) to `install-<date>-pkgbuilds/<package>/` beside it (`hyprdori-maintenance` keeps the newest
3): to read later, or to choose another
provider with paru. `uninstall.sh` leaves them, unless Hyprdori's state is deleted too. Ctrl+C stops
it; while pacman runs (through sudo, which keeps Ctrl+C to pacman) it stops pacman, and install.sh
then asks whether to go on (Ctrl+C or n stops; no answer in 30 s goes on). Run again, it goes on
from where it stopped.

It runs these steps, in order:

1. **Hardware:** the GPUs (NVIDIA, Intel, AMD, and which one boots), a laptop or desktop, an ASUS
   laptop, a virtual machine. These pick the package sections and the default answers.
2. **Questions:** first a warning that the configs it covers move aside, then each as a block: a
   title, its packages, notes marked `*`, and after the answer what was chosen (`->`). Core and the
   hardware's packages (one question: no ends the install), CUDA with an NVIDIA GPU (`[cuda]`), ASUS
   laptop (`[laptop]` in `packages/system.conf`, and with an NVIDIA card next to another GPU its
   power settings), and with it the NumberPad's driver where the touchpad has the one it's set up
   for (`hyprdori-hw numberpad`), graphics modes on a laptop with two GPUs (`[graphics-modes]`:
   Cardwire, from `[ogc]`; `hyprdori-hw dual-gpu`), fan and RGB control (`[desktop]`), the lists to pick from
   ([above](#packages)), games (`[gaming]`: packages and Flathub's Heroic together), virtual
   machines and Docker (`[vm]`), the login screen, the boot splash and the boot menu
   ([above](#install)), snapshots on a btrfs root (`[snapshots]`), autologin with Hyprdori's login
   screen (yes by default with encrypted drives). Then a summary and a last "Continue?": the groups
   chosen; the apps picked with the boot parts' packages; the boot loader and what `uninstall.sh`
   puts back in Limine's place; the user files moved aside; the system files changed, each with
   where its original is kept; another login screen turned off; the login shell. The questions are
   together in `install.sh` under "Questions", their wording in the calls to `offer`, `choose` and
   `ask`.
3. **pacman.conf:** multilib, colors, Pac-Man as the progress bar (`ILoveCandy`), parallel
   downloads. The ASUS-Linux project's own repo, `[ogc]`, is added last only with the graphics
   modes, for Cardwire (`hyprdori-ogc add`, recorded); without them `hyprdori-ogc add` adds it later
   ([commands.md](commands.md#hyprdori-ogc)). When it can't be added, Cardwire is left out and the
   install goes on.
4. **Mirrors:** reflector ranks them now and weekly (`reflector.timer`).
5. **Links:** every folder except `docs`, `limine`, `migrations`, `packages`, `plymouth` and `sddm`
   is stowed into your home folder; what's in the way moves to `~/.hyprdori-backup/<date>/`: an
   app's config whole (its folder in `~/.config`, or a file such as `~/.tmux.conf`), Neovim's with
   `~/.local/share/nvim` and `~/.cache/nvim` (its undo history in `~/.local/state/nvim` stays), the
   folders listed in `<date>.whole` for `uninstall.sh` to put back whole; in `~/.local` and a folder
   an earlier install linked into, only the files Hyprdori brings. Folders others write into
   (`~/.local/bin`, `~/.local/lib`, `~/.local/share/applications`, `~/.local/share/systemd/user`,
   `~/.config/herdr`) are made first, so stow links the files in them and the commands and files of
   your own or of other apps stay out of the repo. `~/.config/hypr/user/hyprdori-default.lua` and
   `hyprdori-game.lua`, the machine's own Hyprland settings in Default and in Game mode, are made
   from `~/.config/hypr/user-templates/` with every setting commented out, unless they exist. Every
   migration so far counts as done (`hyprdori-migrate --mark-done`).
6. **Packages:** paru (built from the AUR if missing), then `[core]`, the chosen boot parts'
   sections and the chosen and detected ones (`[nvidia]`, `[intel]`, `[amd]`, `[hybrid]`, `[guest]`
   in a VM, `[vm+nvidia]` with NVIDIA and Docker), repo and AUR packages in one go; then the Flathub
   apps of the chosen sections. Go's and cargo's folders are `~/.local/share/go` and
   `~/.local/share/cargo` for the AUR builds, as in the session. While a package of `[core]`, of a
   chosen boot part or of the hardware's own sections isn't installed, whatever the reason, the
   install stops here and names it: nothing after the packages is set up, and running `install.sh`
   again goes on from there. A failed package of the other sections is only named. Then the home
   folder's own folders (Documents, Downloads, Pictures, ...: `xdg-user-dirs-update`).
7. **Services:** NetworkManager, bluetooth, power-profiles-daemon (masked on an ASUS laptop instead,
   as the ASUS-Linux guide says: asusd sets the power mode there, and the two would fight),
   fstrim.timer; sddm with Hyprdori's login screen (another one it replaces turned off); NVIDIA's
   suspend services (and nvidia-powerd on laptops); cardwired with the graphics modes, started at
   once in Hybrid (with an NVIDIA card, its device files hidden in Eco too:
   `experimental-nvidia-block`); coolercontrold on a desktop; qemu-guest-agent
   and spice-vdagentd in a VM; libvirtd and Docker's socket with VMs (and you in the `libvirt`
   group, its NAT network on at boot); your weekly update check (`hyprdori-update-check.timer`).
   logind gets 15 s to wait for the lock before a suspend. A laptop's Intel Wi-Fi saves power
   between packets (`options iwlwifi power_save=1`, from the next boot). On an ASUS laptop with an
   NVIDIA card next to another GPU, the card's power settings are built and installed
   (`hyprdori-nvidia-power install`: asus-linux's `nvidia-laptop-power-cfg`, a package built from
   `packages/`). The NumberPad's driver, when chosen, is built and installed
   (`hyprdori-numberpad install`): a package of Hyprdori's own with a user service. DNS goes through
   systemd-resolved (`hyprdori-resolved on`): `/etc/resolv.conf` links to its stub, and
   NetworkManager hands it each connection's servers. It tries DNS over TLS with every server and
   falls back to plain where a server has none (most routers); a connection set to a provider in the
   network dropdown requires TLS, the certificate checked. With no DNS from any connection it asks
   Quad9 or Cloudflare. When names don't resolve after the switch, it's put back as it was.
8. **Shell:** zsh as your login shell (its plugins are packages of `[core]`), yazi's plugins
   (`ya pkg install` from `yazi/.config/yazi/package.toml`), herdr's navigation plugin, Neovim's
   plugins at `lazy-lock.json`'s versions (the lock file unchanged; `init.lua` checks out lazy.nvim
   at its locked commit).
9. **Snapshots** (a btrfs root, if chosen): snapper's `root` config on the `@snapshots` subvolume
   (`/.snapshots`, `/` only: `/home` is your work, never rolled back) keeping only update snapshots
   (one before every `hyprdori-update`, the newest 5, cleaned up at once; no hourly timeline),
   copy-on-write off for VM disks and Docker, and with Limine the boot menu's Snapshots
   (limine-snapper-sync: `/etc/default/limine`, its service; `/etc/mkinitcpio.conf.d/snapshots.conf`
   boots a snapshot read-only with a throwaway layer, `systemd.volatile=overlay`).
10. **Theme:** the login screen if chosen (`sudo sddm/install.sh`, with autologin if chosen), tmux's
    theme plugin, what opens what where no such choices exist yet (`packages/mimeapps.list` copied
    to `~/.config/mimeapps.list`: the web in the browser picked first, folders in yazi (in kitty),
    images in swayimg, PDFs, e-books (EPUB, MOBI, FictionBook), XPS, PostScript, DjVu and comic
    books in zathura, video and sound in mpv, Office and OpenDocument files in LibreOffice when it's
    installed), the browsers' color helper (`hyprdori-browser-theme-setup`), the theme
    (`hyprdori-theme-set`), the first wallpaper (`hyprdori-wallpaper default`).
11. **Boot**, for the chosen parts: with the splash or the login screen, the boot GPU's driver and
    NVIDIA's go into the initramfs; with the splash, the `plymouth` hook (after `systemd`, or after
    busybox's `udev`) and the splash (`sudo plymouth/install.sh --theme`); with the menu, kernels
    and images move to the ESP's `arch/` folder (the presets; with the ESP at `/boot` they're on it
    already and stay, except a preset that builds a unified kernel image instead, archinstall's
    choice: it builds a kernel and its image in `/boot`, and the old unified image is removed once
    the menu is written; `uninstall.sh` puts the preset back, builds it again and removes the image
    Hyprdori's preset left in `/boot`), the kernel options go in `/etc/kernel/cmdline`,
    `/etc/hyprdori/limine-entries.conf` is made for other systems' entries (only comments) and the
    menu is written (`sudo limine/install.sh --theme`). The kernel options: a quiet boot; with the
    splash `splash`, the disk unlock limits with the systemd initramfs (90 s or three tries, then
    power off) and two against boot hangs under it (`initramfs_async=0`: the disk password could be
    asked in plain text; `systemd.tty.term.console=dumb`: a black screen at "Starting Switch Root"
    until a key), and `plymouth.ignore-serial-consoles` (with a serial console, which systemd-stub
    adds for the firmware's, as in a VM with a serial port, Plymouth shows only text). Without the
    menu they're printed, for the boot loader's own, with the one place they go: the end of
    `/etc/kernel/cmdline` and `mkinitcpio -P` where the presets build unified kernel images, else
    GRUB's or systemd-boot's entries. A Plymouth set up before (archinstall can) keeps its hook
    where it is, and its settings are kept as `/etc/plymouth/plymouthd.conf.bak`: `uninstall.sh`
    puts its theme back and leaves its hook.

Everything this changes outside the home folder, and every package and Flathub app it adds, is a
line in `/etc/hyprdori/install.log`, for `uninstall.sh`. Then reboot. The login screen gets your
monitor layout by itself: `hyprdori-monitors` writes it (`/var/lib/hyprdori/monitors.conf`) at every
login, monitor change and Apply in Displays. Hyprland's own windows (its update news, donation and welcome
windows) never show there: its config turns the first two off and closes any of them that opens.

The other installers run on their own too, all as root through sudo:

<!-- prettier-ignore -->
| Installer | Does | Options |
|---|---|---|
| `sddm/install.sh` | the login screen: its theme into `/usr/share/sddm/themes/hyprdori`, its own Hyprland config and startup cursor into `/usr/share/sddm/hypr/`, its settings in `/etc/sddm.conf.d/hyprdori.conf`, `/etc/sddm.conf` for your own (read last, so they win; options to uncomment, written once and then left alone), other settings files moved out of SDDM's way to `/etc/sddm.hyprdori-backup/<date>/`, your `~/.face`, the shared folder `/var/lib/hyprdori` (yours to write) | `--autologin`, `--no-autologin` |
| `plymouth/install.sh` | the boot splash in the current theme: the logo above the password field, the text logo at the bottom, the progress bar (filling in the time this machine's boot takes, measured from the journal), the farewell; with Hyprdori's login screen, the splash kept until it or the desktop shows (a `plymouth-quit` drop-in, `--retain-splash`); with an encrypted drive, the `luks-poweroff` hook (power off after failing to unlock: after `sd-encrypt`, or before busybox's `encrypt`, where it asks for the password itself, three tries and 90 s, and leaves a keyfile or `cryptdevice=` options to `encrypt`); rebuilds every initramfs | `--theme` (stop without a theme), `--radius PX` (the field's corners), `--preview FILE`, `--preview-progress FILE`, `--preview-farewell FILE` (no root, nothing installed) |
| `limine/install.sh` | the boot menu: Limine on the ESP and its UEFI boot entry, `limine.conf` at the top of the ESP with every kernel on it (`/boot`, or the ESP's `arch/`) (and a Snapshots folder that limine-snapper-sync fills, with snapshots set up), then this machine's other systems from `/etc/hyprdori/limine-entries.conf` (Windows, another distro, the UEFI shell; the file is written whole each time, so entries go there, not in `limine.conf`), a wallpaper with the logo just above the tree and the text logo near the bottom, the theme's colors | `--theme`, `--plain` (Limine's own look, no longer Hyprdori's: `uninstall.sh`), `--resolution WxH`, `--print` (the config only), `--preview FILE`, `--scan` (entries for the other systems on the internal drives, printed only) |

The splash waits for the graphics driver before it shows (Plymouth's `DeviceTimeout`, 8 s by
default). Where it shows late, a shorter wait in `/etc/plymouth/plymouthd.conf` helps, set by hand
per machine, then `sudo mkinitcpio -P`: `[Daemon]` `DeviceTimeout=2` in a VM, `5` on a hybrid NVIDIA
laptop. Too short and the splash falls back to text.

After a theme change, `hyprdori-theme-boot` (or the theme notification's **Update**) runs the splash
and menu installers again, for the ones this machine has, and copies the login screen's theme; the
login screen's colors follow on their own (`/var/lib/hyprdori/theme.conf`).

## What the installers change outside your home folder

<!-- prettier-ignore -->
| Path | What | By |
|---|---|---|
| `/etc/pacman.conf` (`.bak`), `/etc/pacman.d/mirrorlist` (`.bak`), `/etc/xdg/reflector/reflector.conf` | repos, mirrors | `install.sh` |
| `/etc/systemd/logind.conf.d/20-inhibit-delay.conf` | 15 s for the lock before a suspend | `install.sh` |
| `/etc/modprobe.d/hyprdori-iwlwifi.conf` | a laptop's Intel Wi-Fi saves power | `install.sh` |
| `/etc/systemd/resolved.conf.d/hyprdori-dns.conf`, `/etc/resolv.conf` (a link to resolved's stub; the old one as `/etc/resolv.conf.hyprdori-dns-bak`), `systemd-resolved.service` | DNS through systemd-resolved, over TLS where the server has it | `install.sh` (`hyprdori-resolved`) |
| `/etc/mkinitcpio.conf` (`.bak`), `/etc/mkinitcpio.conf.d/nvidia.conf`, `/etc/mkinitcpio.d/*.preset` (`.bak`) | GPU modules, the plymouth hook, images to the ESP's `arch/` (with the ESP at `/boot`, only a preset that built a unified kernel image: a kernel and image in `/boot`) | `install.sh` |
| `/etc/snapper/configs/root`, `/etc/default/limine`, `/etc/mkinitcpio.conf.d/snapshots.conf`, snapper's cleanup timer and `limine-snapper-sync.service`, `chattr +C` on `/var/lib/libvirt/images` and `/var/lib/docker` | snapshots (a btrfs root) | `install.sh` |
| `/etc/kernel/cmdline` | kernel options | `install.sh` |
| `ESP/arch/` (the ESP at `/efi` or `/boot/efi`) | kernels and initramfs images | mkinitcpio (the presets) |
| `ESP/limine.conf`, `ESP/EFI/limine/` (`BOOTX64.EFI`, the wallpaper), `ESP/EFI/BOOT/BOOTX64.EFI` (Limine's fallback copy, the file firmware starts without boot entries; not where another loader is), a UEFI boot entry | the boot menu (its snapshot entries and their kernels: limine-snapper-sync) | `limine/install.sh` |
| `/etc/hyprdori/menu` | the boot menu is Hyprdori's (for `hyprdori-installed` where the ESP is mounted for root only) | `limine/install.sh` (`--plain` removes it) |
| A Limine's own menu, `ESP/…/limine.conf.hyprdori-bak` and `/etc/default/limine.hyprdori-bak`, and the tools that wrote it (`limine-mkinitcpio-hook`, `limine-entry-tool`) removed | when Hyprdori's menu takes its place; `uninstall.sh` offers it all back, and then removes Hyprdori's `ESP/EFI/limine/` and its boot entry where they were added and don't read the own menu (archinstall's Limine in `EFI/BOOT/`, say: Hyprdori's, first in the boot order, would find no menu) | `install.sh` |
| `/etc/hyprdori/limine-entries.conf` | other systems' boot menu entries, added below Arch Linux, and above them up to four menu options (timeout, quiet, remember_last_entry, default_entry) (`hyprdori-archinstall` writes the ones it finds: [arch-install.md](arch-install.md)); otherwise made with only comments and examples from `limine/limine-entries.conf` | `hyprdori-archinstall` or `install.sh` once, then you; read by `limine/install.sh` |
| `/etc/hyprdori/install.log` | what `install.sh` changed outside the home folder and the packages and Flathub apps it added, a line each (`backup`, `file`, `enable`, `disable`, `mask`, `hook`, `kernel-option`, `shell`, `home-backup`, `package`, `flatpak`, `removed`, `repo`: `[ogc]` added, `limine-efi`: whether `ESP/EFI/limine/` and its boot entry were there before the menu's first install) | `install.sh`; read by `uninstall.sh` |
| `/etc/hyprdori/boot-theme` | what the boot splash and menu were last built from (a checksum) | `hyprdori-theme-boot` |
| `/usr/share/plymouth/themes/hyprdori/`, `/etc/plymouth/plymouthd.conf` (`.bak` when another theme was set), `/etc/initcpio/install/luks-poweroff` and `/etc/initcpio/hooks/luks-poweroff` (and the hook in `HOOKS`), `/etc/systemd/system/plymouth-quit.service.d/hyprdori.conf` (the splash kept until the login screen or desktop shows) | the boot splash | `plymouth/install.sh` |
| `/etc/sddm.conf.d/hyprdori.conf`, `/etc/sddm.conf.d/autologin.conf`, `/etc/sddm.conf` (yours), `/etc/sddm.hyprdori-backup/` (settings files set aside), `/usr/share/sddm/themes/hyprdori/`, `/usr/share/sddm/hypr/`, `/usr/share/sddm/faces/<you>.face.icon` | the login screen | `sddm/install.sh`, `hyprdori-theme-boot` |
| `/var/lib/hyprdori/` | what the login screen reads (see [commands.md](commands.md#files-outside-the-repo)) | the commands, as you |
| `/usr/local/bin/browser-theme-policy`, `/etc/sudoers.d/zz-hyprdori-browser-theme`, `/etc/{chromium,brave,opt/chrome}/policies/managed/color.json` | the browsers' color | `hyprdori-browser-theme-setup`, `hyprdori-theme-set` |
| `[ogc]` at the end of `/etc/pacman.conf` (its key trusted in pacman's keyring), the package `cardwire` and what its service writes: `/etc/cardwire/`, `/var/lib/cardwire/` | the graphics modes, on a laptop with two GPUs | `install.sh` (`hyprdori-ogc add`), Cardwire |
| The package `nvidia-laptop-power-cfg`: `/etc/modprobe.d/nvidia.conf`, `/usr/lib/udev/rules.d/80-nvidia-pm.rules` | the NVIDIA card's power management on ASUS laptops | `hyprdori-nvidia-power` (from `install.sh` too) |
| The package `hyprdori-asus-numberpad`: `/usr/share/hyprdori-asus-numberpad/`, `/usr/lib/systemd/user/hyprdori-asus-numberpad.service`, `/usr/lib/udev/rules.d/70-hyprdori-asus-numberpad.rules`, `/usr/lib/modules-load.d/hyprdori-asus-numberpad.conf`; the leftovers of upstream's own installer removed (its user service, udev rules, module files, `/usr/share/asus-numberpad-driver`, the `numberpad` group) | the ASUS NumberPad's driver | `hyprdori-numberpad` (from `install.sh` too) |

The files Hyprdori keeps in your home folder, `/tmp` and `/run/user/<uid>`:
[commands.md](commands.md#files-outside-the-repo).
