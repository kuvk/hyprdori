-- This machine's own Hyprland settings in Game mode: ~/.config/hypr/user/hyprdori-game.lua.
-- Loaded only while Game mode is on (SUPER+G), after Hyprdori's config and Game's look (no
-- animations, blur or rounding), so it wins over both. Default mode's hyprdori-default.lua next
-- to it isn't loaded in Game: a setting wanted in both modes (a mouse's speed, the keyboard
-- layouts) goes in both files. It isn't part of the repo, so an update leaves it alone.
-- Game's gaps and border width are Settings > Style: the shell sets them after every reload, over
-- anything set here.
--
-- Everything below is commented out: remove the "--" in front of a block to use it. Saving in
-- Game reloads Hyprland. A mistake is said in a notification, and the rest of the file isn't
-- loaded. Device names: hyprctl devices. Started from ~/.config/hypr/user-templates/.

-- Keyboard layouts and options in Game. Without this block it's Hyprdori's plain US with no
-- options: the keys where they're printed (no Alt and Super swap, no Caps Lock as Ctrl).
-- hl.config({
--   input = {
--     kb_layout = "us",
--     kb_options = "ctrl:nocaps",
--   },
-- })

-- One mouse for aiming: no pointer acceleration, so a hand movement is always the same distance.
-- A mouse that shows up under another name over Bluetooth or its receiver needs each name.
-- hl.device({ name = "my-mouse", accel_profile = "flat", sensitivity = 0 })

-- Tearing (no vsync: lower input latency) for every fullscreen window. Hyprdori's own rule
-- (rules.lua) lets Steam games and gamescope tear always.
-- hl.window_rule({
--   name = "game-fullscreen-tearing",
--   match = { fullscreen = true },
--   immediate = true,
-- })

-- Direct scanout: a lone fullscreen window goes to the screen without compositing, for less
-- latency (some games flicker with it). 1 for every fullscreen window, 2 for those that say
-- they're games.
-- hl.config({ render = { direct_scanout = 2 } })
