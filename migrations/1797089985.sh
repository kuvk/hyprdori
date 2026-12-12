#!/usr/bin/env bash
# The g14 repo (arch.asus-linux.org) is no longer added on ASUS laptops: the ASUS-Linux project
# moved on, and the repo stopped being updated. asusctl and ROG Control Center come from Arch's own
# repos, and the NVIDIA card's power settings (nvidia-laptop-power-cfg, whose old udev rule left the
# card powered when its driver loads in the initramfs) are built from packages/ by
# hyprdori-nvidia-power, which hyprdori-update runs right after the migrations. This takes [g14]
# out of /etc/pacman.conf; its key stays in pacman's keyring, and the optional [ogc] repo that
# replaces it is hyprdori-ogc add.
conf=/etc/pacman.conf
grep -q '^\[g14\]' "$conf" || exit 0
new=$(mktemp) || exit 1
trap 'rm -f "$new"' EXIT
# [g14] up to the next section, and the blank lines before it
awk '$0 == "[g14]" { skip = 1; blank = ""; next }
    skip && /^[[:space:]]*\[/ { skip = 0 }
    /^[[:space:]]*$/ { blank = blank $0 "\n"; next }
    skip { blank = ""; next }
    { printf "%s", blank; blank = ""; print }' "$conf" >"$new"
pacman-conf --config "$new" >/dev/null 2>&1 || exit 1
sudo -v || exit 1
sudo install -m 0644 "$new" "$conf" || exit 1
echo "Took the g14 repo out of $conf (asusctl and ROG Control Center come from Arch's repos)"
