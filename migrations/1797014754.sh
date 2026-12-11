#!/usr/bin/env bash
# Screenshots and screen recording became Hyprdori's own (hyprdori-screenshot, hyprdori-record), so
# their packages joined the core list: grim, slurp and hyprpicker (Hyprshot's dependencies until
# then), jq, satty, gpu-screen-recorder and wf-recorder. hyprdori-update doesn't install newly
# listed packages, so the missing ones are installed here, and the ones that were only Hyprshot's
# dependencies are marked as installed on purpose, so removing Hyprshot doesn't take them too. What
# this adds goes in install.sh's record, as if install.sh had installed it.
pkgs=(grim slurp hyprpicker jq satty gpu-screen-recorder wf-recorder)
missing=()
for pkg in "${pkgs[@]}"; do pacman -Q "$pkg" &>/dev/null || missing+=("$pkg"); done
deps=()
for pkg in "${pkgs[@]}"; do
    pacman -Q "$pkg" &>/dev/null && ! pacman -Qqe "$pkg" &>/dev/null && deps+=("$pkg")
done
((${#missing[@]} + ${#deps[@]})) || exit 0
sudo -v || exit 1
if ((${#missing[@]})); then
    sudo pacman -S --needed --noconfirm "${missing[@]}" || exit 1
    if [[ -f /etc/hyprdori/install.log ]]; then
        for pkg in "${missing[@]}"; do
            printf '%s package %s\n' "$(date +%F)" "$pkg" | sudo tee -a /etc/hyprdori/install.log >/dev/null
        done
    fi
    echo "Installed for screenshots and recording: ${missing[*]}"
fi
if ((${#deps[@]})); then
    sudo pacman -D --asexplicit "${deps[@]}" >/dev/null || exit 1
    echo "Marked as installed on purpose, not only as dependencies: ${deps[*]}"
fi
