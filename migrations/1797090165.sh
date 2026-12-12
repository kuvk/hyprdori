#!/usr/bin/env bash
# A laptop's Intel Wi-Fi now saves power between packets (options iwlwifi power_save=1, the
# ASUS-Linux guide's advice; the driver's default is off), as install.sh now sets up in
# /etc/modprobe.d/hyprdori-iwlwifi.conf. Only on a laptop with an Intel Wi-Fi card; the file goes in
# install.sh's record, so uninstall.sh removes it. The driver reads it from the next boot.
hw=$HOME/.local/bin/hyprdori-hw
"$hw" laptop intel-wifi || exit 0
[[ -e /etc/modprobe.d/hyprdori-iwlwifi.conf ]] && exit 0
sudo -v || exit 1
echo 'options iwlwifi power_save=1' | sudo install -Dm644 /dev/stdin /etc/modprobe.d/hyprdori-iwlwifi.conf || exit 1
if [[ -f /etc/hyprdori/install.log ]]; then
    printf '%s file /etc/modprobe.d/hyprdori-iwlwifi.conf\n' "$(date +%F)" | sudo tee -a /etc/hyprdori/install.log >/dev/null
fi
echo "The Intel Wi-Fi saves power from the next boot (/etc/modprobe.d/hyprdori-iwlwifi.conf)"
