# Installing Arch with hyprdori-archinstall

`hyprdori-archinstall` installs Arch Linux from the Arch ISO, set up the way Hyprdori expects it:
Limine on the ESP, LVM, optional LUKS2 encryption, btrfs with room for snapshots. After the first
boot, Hyprdori's own install ([install.md](install.md)) takes over. It's optional: `install.sh`
works on any Arch install.

**It erases drives.** Nothing changes until the last confirmation, and a drive with another system
on it is erased whole only once its name is typed, but read the summary before confirming. Back up
whatever matters first.

## Before

- A UEFI machine with Secure Boot off (Limine isn't signed).
- The Arch ISO on a USB stick ([archlinux.org/download](https://archlinux.org/download/)), booted.
- The network: wired works at once; for Wi-Fi, `iwctl station wlan0 connect "NAME"`
  (`iwctl device list` names the device).

## Run

As root, from the ISO's console:

```sh
curl -fsSL https://raw.githubusercontent.com/kuvk/hyprdori/main/hyprdori-archinstall -o hyprdori-archinstall
bash hyprdori-archinstall --dry-run   # the same questions, then every command printed, none run
bash hyprdori-archinstall
```

It also runs piped (`curl ... | bash`), reading the answers from the terminal. Ctrl+C stops it;
running it again starts the drives over.

## The questions

It asks everything first, in Hyprdori's `install.sh` blocks (`==>` a title, `*` notes, the questions
with their defaults in brackets, `->` the answer), then shows a summary: the drives and what goes on
each, encryption, the file system, swap, the kernels, the packages pacstrap installs, the names, and
the boot menu. It asks once more, ERASE or INSTALL typed, before changing anything.

<!-- prettier-ignore -->
| Question | Default | Notes |
|---|---|---|
| Keyboard layout | `us` | `localectl list-keymaps` lists them |
| Locales | `en_US.UTF-8` | space-separated; the first is the system's |
| Time zone | `UTC` | `Region/City`, as `timedatectl list-timezones` lists them |
| Hostname | `arch` (`archvm` in a VM) | |
| User name and password | | in `wheel`, with sudo |
| root's password | empty | empty: root can't log in, sudo is the way in |
| Drives | the only one, if there's one | each listed with what's on it (Windows, Linux) and its free space. An empty drive is used whole; one with partitions gives its largest free space, what's on it staying as it is, or is erased whole when chosen. Several drives are joined into one volume group |
| Space left free at the end | 0 GiB | for another system later |
| Encryption | yes | LUKS2 on every part, one password at every boot; asked whether it's the user's password too (no by default) |
| File system | btrfs | btrfs: subvolumes `@`, `@home`, `@log`, `@pkg`, `@snapshots` (zstd, noatime), which Hyprdori's snapshots use. ext4: a root of a size asked (300 GiB, 20 in a VM), home gets the rest |
| Swap | zram | zram (compressed in memory, up to half of it), disk (a volume to hibernate to: memory + 4 GiB by default, at most what fits beside the root) or none |
| Second kernel (linux-lts) | no | a second kernel to boot when a new one misbehaves; also later: install it, then the update window's "Boot menu and splash" |

With Windows on a drive that stays, the summary also notes what to do first: BitLocker's recovery
key, Fast Startup off, and Windows keeping the clock in UTC. Dual-booting with Windows isn't tested
yet.

## What it does

1. **Partitions** (sgdisk): the ESP (2 GiB, 1 in a VM) on the smallest drive used whole, or in the
   free space of the first one picked; then one part per drive, encrypted when chosen.
2. **Volumes:** LVM over every part, `vg0` (`vg1` when a drive that stays has a `vg0`): root, and
   home with ext4, swap with disk swap.
3. **The base** (pacstrap): `base`, `base-devel`, `mkinitcpio`, `linux-firmware`, `sof-firmware`,
   `lvm2`, `networkmanager`, `limine`, `efibootmgr`, `sudo`, `git`, `neovim`; the CPU's microcode on
   real hardware (`intel-ucode` or `amd-ucode`), `cryptsetup` when encrypted, `btrfs-progs` with
   btrfs, `zram-generator` with zram. GPU drivers come later, with Hyprdori's `install.sh`.
4. **Configuration:** locale, keyboard, time zone, hostname, the user in `wheel` (sudo for the
   group), builds on every core (`MAKEFLAGS`), the systemd initramfs (`sd-encrypt` when encrypted,
   `lvm2`), the kernel options in `/etc/kernel/cmdline`, zram's settings (the Arch wiki's; its
   larger reserve of free memory, `vm.watermark_scale_factor = 125`, only under 16 GiB, since
   above it holds back gigabytes for nothing).
5. **Kernels:** `linux` (and `linux-lts`) with headers, their images built straight onto the ESP in
   `/efi/arch` by mkinitcpio's presets.
6. **Boot menu:** a first-boot Limine menu, with the other systems it finds on the internal drives'
   ESPs (Windows, another distro) below Arch Linux, also kept in
   `/etc/hyprdori/limine-entries.conf`. Hyprdori's `install.sh` replaces the menu with its own and
   keeps those entries.
7. **Services:** NetworkManager and systemd-timesyncd.

What it printed is kept in `/var/log/hyprdori-archinstall.log` on the new system.

## After

Take out the USB stick and reboot. Enter the disk password if encrypted, then log in as the user on
the console. For Wi-Fi, `nmcli device wifi connect "NAME" --ask`. Then install Hyprdori:

```sh
curl -fsSL https://raw.githubusercontent.com/kuvk/hyprdori/main/boot.sh | bash
```
