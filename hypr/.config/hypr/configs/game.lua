-- Game mode's look: no animations, blur or rounding, every window opaque. Loaded by hyprland.lua
-- while the mode's flag exists (~/.local/bin/hyprdori-mode), before the machine's own
-- user/hyprdori-game.lua. Game's gaps and the border width are the shell's Settings
-- (services/Hypr.qml).
hl.config({
  animations = { enabled = false },
  decoration = {
    rounding = 0,
    active_opacity = 1,
    inactive_opacity = 1,
    blur = { enabled = false },
  },
})
