-- Monitors (written by ~/.local/bin/hyprdori-monitors; missing on a fresh install)
if not pcall(require, "configs.generated.monitors") then
  hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto", supports_hdr = -1 })
end

-- Input
require("configs.input")

-- Environment and autostart
require("configs.environment")
-- No cursor until the shell is up (a cold start only)
require("configs.startup-cursor")
require("configs.autostart")

-- Configuration
require("configs.general")
require("configs.decoration")
require("configs.animations")
require("configs.rules")

-- Single window (SUPER+SHIFT+S, ~/.local/bin/hyprdori-single-window): on while the flag exists
local single = io.open(os.getenv("HOME") .. "/.local/state/hyprdori/single-window")
if single then
  single:close()
  require("configs.single-window")
end
require("configs.bindings")

-- This machine's own settings for the current mode, last so they win over everything above:
-- ~/.config/hypr/user/hyprdori-default.lua in Default, hyprdori-game.lua in Game mode (after
-- Game's look). Not part of the repo; install.sh starts them from user-templates/, every setting
-- commented out. Loaded with require, so saving the current mode's file reloads Hyprland. A
-- mistake in one is said in a notification, and the rest of that file isn't loaded. Bindings in
-- them aren't listed in the Keybindings window (it reads bindings.lua).
local function own(name)
  local file = io.open(os.getenv("HOME") .. "/.config/hypr/user/" .. name .. ".lua")
  if not file then
    return
  end
  file:close()
  local ok, problem = pcall(require, "user." .. name)
  if not ok then
    -- in single quotes for the shell
    local text = tostring(problem):gsub("'", "'\\''")
    hl.exec_cmd("~/.local/bin/hyprdori-notify hyprland '" .. name .. ".lua was not loaded' '" .. text .. "'")
  end
end

-- Game mode (SUPER+G, ~/.local/bin/hyprdori-mode): on while the flag exists, so a reload keeps it
local game = io.open((os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/hyprdori-mode")
if game then
  game:close()
  require("configs.game")
  own("hyprdori-game")
else
  own("hyprdori-default")
end
