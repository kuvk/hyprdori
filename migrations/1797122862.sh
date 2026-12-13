#!/usr/bin/env bash
# DNS now goes through systemd-resolved, encrypted (DNS over TLS) where the server has it and
# required for a connection set to a provider in the network dropdown, as install.sh now sets up
# (hyprdori-resolved -h). Put back as it was when names don't resolve after it, and tried again at
# the next update; the changes go in install.sh's record, so uninstall.sh undoes them.
resolved=$HOME/.local/bin/hyprdori-resolved
"$resolved" status &>/dev/null && exit 0
sudo -v || exit 1
enabled=false
systemctl is-enabled -q systemd-resolved 2>/dev/null && enabled=true
"$resolved" on || exit 1
if [[ -f /etc/hyprdori/install.log ]]; then
    {
        echo "file /etc/systemd/resolved.conf.d/hyprdori-dns.conf"
        $enabled || echo "enable systemd-resolved.service"
        [[ -e /etc/resolv.conf.hyprdori-dns-bak ]] && echo "backup /etc/resolv.conf /etc/resolv.conf.hyprdori-dns-bak"
    } | sed "s|^|$(date +%F) |" | sudo tee -a /etc/hyprdori/install.log >/dev/null
fi
echo "DNS goes through systemd-resolved, encrypted where the server has it"
