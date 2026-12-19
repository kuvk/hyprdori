#!/usr/bin/env bash
# The login screen's Hyprland (sddm/hyprland.lua, installed as /usr/share/sddm/hypr/hyprland.lua)
# keeps Hyprland's own windows (update news, donation, welcome) off the login screen. Installs the
# repo's copy where Hyprdori's login screen is set up and its copy differs.
installed=/usr/share/sddm/hypr/hyprland.lua
"$HOME/.local/bin/hyprdori-installed" login || exit 0
[[ -f $installed ]] || exit 0
cmp -s "$HYPRDORI_PATH/sddm/hyprland.lua" "$installed" && exit 0
sudo -v || exit 1
sudo install -m 0644 "$HYPRDORI_PATH/sddm/hyprland.lua" "$installed" || exit 1
echo "The login screen updated: no Hyprland windows on it ($installed)"
