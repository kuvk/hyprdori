#!/usr/bin/env bash
# On ASUS laptops asusd now sets the power mode on its own, as the ASUS-Linux guide says, and the
# shell's power modes go through asusctl there: power-profiles-daemon, which would fight asusd over
# the platform profile and the CPU's energy preference, is masked, as install.sh now does. Only
# where asusctl is installed; one masked already (by hand) is left as it is. The mask goes in
# install.sh's record, so uninstall.sh lifts it.
command -v asusctl >/dev/null || exit 0
[[ $(systemctl is-enabled power-profiles-daemon 2>/dev/null) == masked ]] && exit 0
sudo -v || exit 1
sudo systemctl disable --now power-profiles-daemon.service &>/dev/null
sudo systemctl mask power-profiles-daemon.service &>/dev/null || exit 1
if [[ -f /etc/hyprdori/install.log ]]; then
    printf '%s mask power-profiles-daemon.service\n' "$(date +%F)" | sudo tee -a /etc/hyprdori/install.log >/dev/null
fi
echo "Masked power-profiles-daemon: asusd sets the power mode (the bar's power modes use asusctl)"
