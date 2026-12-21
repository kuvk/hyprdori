# Boot, login and installers

Read this before changing `install.sh`, `sddm/`, `plymouth/`, `limine/`, `hyprdori-theme-boot`,
`hyprdori-kernel-preset`, or anything that starts or ends a session (`hyprdori-session`, the lock,
autostart, `hyprdori-sleep-*`, `hyprdori-lid-close`). A mistake here can leave a machine that
doesn't boot or log in. `docs/install.md` covers the installers and every system file they write
("What the installers change outside your home folder"); `docs/arch-install.md` covers
`hyprdori-archinstall`, the optional Arch install before it. The maintainer's test notes (the VMs,
the kinds of Arch install they cover, what has been tested) are kept outside the repo.

## Plan, then wait

Before editing, say:

- how the change works, file by file;
- what it may affect: the boot chain (Limine → kernel → initramfs with Plymouth → SDDM or autologin
  → Hyprland), the system files, the password prompts (a new one, or one fewer), machines already
  installed;
- how it will be tested.

Then wait for a go-ahead.

## What an agent can check

None of these needs root or changes anything:

<!-- prettier-ignore -->
| Check | Shows |
|---|---|
| `bash -n FILE`, `hyprdori-check` | syntax, shellcheck, and the values kept in two places (below) |
| `./install.sh --dry-run` | the questions and the summary (the configs in the way of the links, the system files changed); in the file it names, the hardware found, packages missing, services, the boot parts chosen and what's there (ESP, boot loaders, login screen) |
| `./uninstall.sh --dry-run` | the questions and the summary; in the file it names, every change it would make |
| `boot.sh` piped with `--dry-run` | every change it would make, printed |
| a copy of the repo with a stub `hyprdori-installed` (exit 1) | `install.sh --dry-run`'s questions as on a machine without Hyprdori's parts |
| `plymouth/install.sh --preview FILE` (`--preview-progress`, `--preview-farewell`) | the splash's screens as images |
| `limine/install.sh --print`, `--preview FILE` | the boot menu's config, its wallpaper |
| `hyprdori-theme-boot --check` | whether the boot screens are out of date |

Never run an installer for real, `mkinitcpio`, `limine` or anything with `sudo` as a test, and never
log out, reboot or restart SDDM.

## The parts and the record

- The boot menu (Limine), the splash (Plymouth) and the login screen (SDDM) are each chosen at
  install; their packages are their sections in `packages/system.conf`. Code that acts on one asks
  `hyprdori-installed PART` first and leaves the machine's own boot loader or login screen alone. A
  new part, or a new mark of one, goes into `hyprdori-installed`.
- Nothing is assumed about the machine beyond `[base]` in `packages/system.conf`: any file system,
  any number of drives, encrypted or not, the ESP at `/efi`, `/boot` or `/boot/efi`. Where the ESP
  and the menu's kernels are is `hyprdori-installed --esp` and `--kernels`, never a path written in;
  an ESP may be mounted for root only (archinstall's), so read it through sudo where there is one.
- Another boot loader's or login screen's settings are never edited: what they need is printed for
  the user to add (the splash's kernel options).
- Every change `install.sh` makes outside the home folder, and every package it adds, gets a
  `record` line in `/etc/hyprdori/install.log` (`backup`, `file`, `enable`, `disable`, `hook`,
  `kernel-option`, `shell`, `home-backup`, `browser`, `package`, `flatpak`, `mask`, `repo`), and
  `uninstall.sh` learns to undo it, keeping the machine bootable. Machines installed before the
  record are undone by known names: a new file of Hyprdori's has a name that says so.

## Kept in more than one place

- `not_stowed` (the folders that aren't linked into the home folder): `install.sh`,
  `hyprdori-update`'s Links step and `uninstall.sh`; `hyprdori-check` compares them. The sandbox in
  `.agents/verification.md` has a copy too.
- `real_dirs` (the folders made real before stowing, so others' files saved there stay out of the
  repo): `install.sh` and `hyprdori-update`'s Links step; `hyprdori-check` compares them. The
  sandbox in `.agents/verification.md` makes the same folders.
- The mkinitcpio preset: `install.sh`, `hyprdori-kernel-preset` and `hyprdori-archinstall`.
  `hyprdori-check` compares them.
- The install log's folder and name: `install.sh` and `boot.sh` (which starts it when it installs
  git). `hyprdori-check` compares them.
- What `hyprdori-archinstall` sets up (`docs/arch-install.md`) and what `install.sh` expects and
  replaces (the first-boot Limine menu, `/etc/hyprdori/limine-entries.conf`): kept in line by hand.
- What the login screen reads, `/var/lib/hyprdori/` (`theme.conf`, `cursor.conf`, `wallpaper`,
  `monitors.conf`): SDDM can't read the home folder, so the commands copy there. A new value the
  login screen needs goes the same way.

## The installers

- Each is safe to run again: a step skips what is already done.
- Root comes from one password per run: `hyprdori-awake` and `hyprdori-sudo-hold` in `install.sh`;
  the others are run with `sudo` by the user or by `hyprdori-theme-boot` (sudo in a terminal, pkexec
  from the desktop). makepkg drops sudo's timestamp for its own installs (`sudo -k`), which is why
  `install.sh` builds paru without `-s`/`-i`.
- sudo keeps the password for one terminal only, and `script` (the install's log) makes a new one: a
  `sudo` before `script` starts doesn't count inside it. So `boot.sh`, when it must install git,
  does that in the log's session too. Test which terminal each `sudo` runs on with a stand-in `sudo`
  that prints `ps -o tty= -p $PPID`, in a pseudo-terminal from Python (`pty.fork`).
- A pacman run with `--noconfirm` must not start while the terminal is still being resized: a
  resize mid-transaction has left pacman spinning forever at 100% CPU right after copying a
  package's removal script (`uninstall.sh` in a VM, at zsh). Unlinking the home folder's configs
  reloads kitty, Hyprland and the bar, which resizes the window a moment later, so `uninstall.sh`
  waits for the size to hold (`settle_terminal`) before its pacman runs. A stuck pacman shows state
  `R`, rising CPU time, and its read position at the end of the file it copied (`/proc/PID/fdinfo`).
- A system file another program owns is changed with a drop-in where one exists
  (`/etc/sddm.conf.d/`, `/etc/systemd/logind.conf.d/`,
  `/etc/systemd/system/plymouth-quit.service.d/`), and a file replaced whole is kept as `.bak`
  first.
- Per-machine tuning stays manual and documented, not scripted (Plymouth's `DeviceTimeout`:
  `docs/install.md`).
- A fix for machines installed earlier is a migration (`.agents/migrations.md`); `install.sh` marks
  every existing migration done on a fresh install.

## Testing

The user tests in VMs (a clean state, then `boot.sh`; the maintainer's test notes), then on the
laptop. A change to the boot parts goes through the installs there it touches, each followed by
`uninstall.sh` and a reboot; the notes' Coverage table is updated with what was run. Give the exact
commands to run and what to look for.

Dual-booting with Windows isn't tested yet. A change to other systems' boot entries
(`limine/install.sh --scan`, `limine-entries.conf`, `hyprdori-archinstall`'s other systems and its
Windows notes) says so in its report, and the docs keep saying it until it's tested.

A mkinitcpio hook can be checked before that, without root: build images into the scratchpad with a
config and hook folders of its own (`MKINITCPIO_CONF`, `MKINITCPIO_INSTALL`, `MKINITCPIO_HOOKS`,
`COMPRESSION=cat`, `mkinitcpio -k VERSION -g FILE`), the old hook and the new, then compare
`lsinitcpio` lists, the extracted files and the image's `config` (the order its hooks run in). A
run-time hook runs in the image's own busybox (`ash -n` for its syntax; stand-ins for `plymouth`,
`cryptsetup` and `poweroff` on the PATH for its paths). Build for a kernel in `/lib/modules`: after
an update the running one may be gone.

After the change, list every system file it now writes or stops writing, and update
`docs/install.md`'s table of them.
