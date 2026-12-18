#!/usr/bin/env bash
# Video and sound open in mpv instead of VLC, and zathura opens PostScript, DjVu and comic books,
# which were set to open in it without its plugins for them. hyprdori-update doesn't install newly
# listed packages, so the missing ones are installed here and go in install.sh's record, and mpv,
# until now only mpvpaper's dependency, is marked as installed on purpose. What still opens in VLC
# in ~/.config/mimeapps.list opens in mpv, and mpv's part of the theme is rendered. VLC itself
# stays: removing it is the user's.
pkgs=(mpv mpv-mpris zathura-ps zathura-djvu zathura-cb)
missing=()
for pkg in "${pkgs[@]}"; do pacman -Q "$pkg" &>/dev/null || missing+=("$pkg"); done
if ((${#missing[@]})); then
    sudo -v || exit 1
    sudo pacman -S --needed --noconfirm "${missing[@]}" || exit 1
    if [[ -f /etc/hyprdori/install.log ]]; then
        for pkg in "${missing[@]}"; do
            printf '%s package %s\n' "$(date +%F)" "$pkg" | sudo tee -a /etc/hyprdori/install.log >/dev/null
        done
    fi
    echo "Installed: ${missing[*]}"
fi
if ! pacman -Qqe mpv &>/dev/null; then
    sudo -v || exit 1
    sudo pacman -D --asexplicit mpv >/dev/null || exit 1
    echo "Marked mpv as installed on purpose, not only as a dependency"
fi
[[ -e $HOME/.config/theme/current/mpv.conf ]] || "$HOME/.local/bin/hyprdori-theme-set" || exit 1
mimeapps=${XDG_CONFIG_HOME:-$HOME/.config}/mimeapps.list
if grep -q '=vlc\.desktop;\?$' "$mimeapps" 2>/dev/null; then
    sed -i -E 's/=vlc\.desktop(;?)$/=mpv.desktop\1/' "$mimeapps" || exit 1
    echo "Video and sound open in mpv; VLC can go if nothing else needs it: sudo pacman -Rns vlc vlc-plugins-all"
fi
