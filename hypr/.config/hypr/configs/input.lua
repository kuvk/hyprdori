-- Input and Cursor configuration
hl.config({
  input = {
    -- Plain US. A user's own layouts and options (Caps Lock as Ctrl, Alt and Super swapped,
    -- ...) go in user/hyprdori-default.lua and hyprdori-game.lua; ALT + Space switches layout
    -- (bindings.lua)
    kb_layout = "us",
    kb_variant = "",
    kb_model = "",
    kb_options = "",
    kb_rules = "",
    numlock_by_default = true,
    follow_mouse = 1,
    sensitivity = 0,

    touchpad = {
      disable_while_typing = true,
      natural_scroll = false,
      scroll_factor = 0.2,
      tap_and_drag = true,
      clickfinger_behavior = true,
      tap_to_click = true,
    },
  },
  gestures = {
    workspace_swipe_forever = false,
  },
  cursor = {
    -- no_hardware_cursors = 1,
    -- XCursor themes only: otherwise Hyprland starts with the first hyprcursor theme it
    -- finds, as Adwaita isn't one, until autostart sets the cursor
    -- enable_hyprcursor = false,
    hide_on_key_press = true,
    warp_on_change_workspace = 1,
  },
})

-- Specific Gesture binding
hl.gesture({
  fingers = 3,
  direction = "horizontal",
  action = "workspace",
})

