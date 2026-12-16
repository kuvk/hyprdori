-- A Hyprdori command as Hyprland starts it: its output goes to the journal under its name
-- (journalctl -t hyprdori-NAME), stdout as information, stderr as a warning. Hyprland
-- sends what it starts to /dev/null, where a command's error would be lost. systemd-cat takes the
-- command's place once it has connected it, so nothing more keeps running.
return function(cmd)
  local name = cmd:match("hyprdori%-[%w-]+")
  return "systemd-cat -t " .. name .. " --stderr-priority=warning " .. cmd
end
