-- This machine's own Hyprland settings in Default mode: ~/.config/hypr/user/hyprdori-default.lua.
-- Loaded after Hyprdori's config, so it wins over it, and only in Default; Game mode has
-- hyprdori-game.lua next to it. It isn't part of the repo, so an update leaves it alone.
--
-- Everything below is commented out: remove the "--" in front of a block to use it. Saving
-- reloads Hyprland. A mistake is said in a notification, and the rest of the file isn't loaded.
-- Device names: hyprctl devices. Started from ~/.config/hypr/user-templates/.

-- Keyboard layouts and options for every keyboard. Hyprdori's are plain US and no options;
-- ALT + Space switches between the layouts. man xkeyboard-config lists them all, among them
-- ctrl:nocaps (Caps Lock is Ctrl), altwin:swap_alt_win (Alt and Super swapped), lv3:ralt_switch
-- (Right Alt types the third level) and compose:ralt (Right Alt is Compose).
-- hl.config({
--   input = {
--     kb_layout = "us,hr",
--     kb_options = "ctrl:nocaps",
--   },
-- })

-- One keyboard's own options, over the ones above (here: the laptop's, with Alt and Super
-- swapped)
-- hl.device({
--   name = "asustek-computer-inc.-n-key-device",
--   kb_options = "ctrl:nocaps,altwin:swap_alt_win",
-- })

-- One mouse's speed (-1 to 1) and acceleration ("adaptive" or "flat"). A mouse that shows up
-- under another name over Bluetooth or its receiver needs each name.
-- for _, name in ipairs({ "my-mouse", "my-mouse-bluetooth" }) do
--   hl.device({
--     name = name,
--     sensitivity = -0.5,
--     accel_profile = "adaptive",
--   })
-- end

-- A binding of its own (not listed in the Keybindings window, which reads Hyprdori's)
-- hl.bind("SUPER + B", hl.dsp.exec_cmd("firefox"))
