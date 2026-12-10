#!/usr/bin/env bash
# Hyprdori's keyboard became plain US with no options, and its settings for the ROG Keris mouse
# went. A machine's own Hyprland settings are now one file per mode in ~/.config/hypr/user/:
# hyprdori-default.lua (loaded only in Default) and hyprdori-game.lua (only in Game), started
# from ~/.config/hypr/user-templates/. A hand-made ~/.config/hyprdori/hypr.lua, loaded always
# before, moves to hyprdori-default.lua. Without one, hyprdori-default.lua is made with the
# keyboard and mouse as Hyprdori had them, so nothing changes in Default; ALT + Space, which
# switched layout through grp:alt_space_toggle, is a binding now. An existing file stays.
dir=$HOME/.config/hypr/user
templates=$HYPRDORI_PATH/hypr/.config/hypr/user-templates
old=${XDG_CONFIG_HOME:-$HOME/.config}/hyprdori/hypr.lua
[[ -e $templates/hyprdori-default.lua && -e $templates/hyprdori-game.lua ]] || exit 0
mkdir -p "$dir"

if [[ ! -e $dir/hyprdori-default.lua ]]; then
    if [[ -e $old ]]; then
        mv "$old" "$dir/hyprdori-default.lua"
        echo "Moved ~/.config/hyprdori/hypr.lua to ~/.config/hypr/user/hyprdori-default.lua: loaded in Default only now (Game mode has hyprdori-game.lua)"
    else
        {
            cat "$templates/hyprdori-default.lua"
            cat <<'EOF'

-- Hyprdori's keyboard and mouse settings until they moved here
hl.config({
  input = {
    kb_layout = "us,hr",
    kb_options = "ctrl:nocaps,altwin:swap_alt_win",
  },
})

-- ROG Keris: one name over its receiver and the cable, another over Bluetooth
for _, name in ipairs({ "asustek-rog-keris-wireless-aimpoint", "rog-keris-w-mouse" }) do
  hl.device({
    name = name,
    sensitivity = -0.8,
    accel_profile = "adaptive",
  })
end
EOF
        } >"$dir/hyprdori-default.lua"
        echo "Made ~/.config/hypr/user/hyprdori-default.lua with the keyboard and mouse settings Hyprdori had"
    fi
fi

if [[ ! -e $dir/hyprdori-game.lua ]]; then
    cp "$templates/hyprdori-game.lua" "$dir/hyprdori-game.lua"
    echo "Made ~/.config/hypr/user/hyprdori-game.lua: Game mode's own settings, all commented out"
fi
