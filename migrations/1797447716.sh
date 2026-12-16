#!/usr/bin/env bash
# install.sh now adds ILoveCandy under Color in /etc/pacman.conf: pacman's progress bar as Pac-Man
# eating dots. Adds it on a machine installed before, where Color is on and ILoveCandy isn't there
# (commented out counts as a choice and is left alone).
conf=/etc/pacman.conf
grep -q '^Color$' "$conf" 2>/dev/null || exit 0
grep -qE '^#?\s*ILoveCandy' "$conf" && exit 0
sudo -v || exit 1
sudo sed -i 's/^Color$/Color\nILoveCandy/' "$conf" || exit 1
echo "pacman's progress bar is Pac-Man again (ILoveCandy in $conf)"
