# Hardware and cost

Read this before writing code for one kind of hardware (ASUS, NVIDIA, hybrid graphics, laptops,
batteries, backlights, VMs), and before adding anything that polls, spawns processes, keeps a timer
or decodes images.

## Hardware

- Ask `hyprdori-hw CHECK...` (its exit status; `hyprdori-hw -h` lists the checks), never `/sys`, DMI
  or `lspci` directly in a command. A new kind of check goes into `hyprdori-hw`.
- ASUS code (asusd, asusctl, ROG Control Center, `asus::kbd_backlight`, platform profiles,
  `hyprdori-ogc`, `hyprdori-nvidia-power`) is tested only on a ROG Strix G16 G615LR (2025). Say so
  in the reply, and make it do nothing, without errors or notifications, where the device or file
  isn't there.
- The machines: that laptop (an Intel iGPU drives the internal screen at scale 2, an RTX 5070 Ti the
  HDMI port; backlight via `nvidia_wmi_ec_backlight`), an NVIDIA-only desktop, and the test VM. Code
  that only one of them can exercise says which in the reply, with how the user can test it.
- On hybrid laptops nothing wakes the NVIDIA card without need: the `btop` wrapper exists because
  btop's NVIDIA support kept the card on. What wakes it: Vulkan listing the GPUs through NVIDIA's
  driver (`vulkaninfo`, the Chromium browsers, satty), OpenCL through NVIDIA's (LibreOffice at
  start), NVML, and reading its PCI config space (`lspci`); EGL and an open `/dev/nvidia0` don't,
  with fine-grained power management (mpv is set to OpenGL and VA-API for it: `mpv.conf`).
  A short wake (about 20 s) when such an app starts or quits
  is accepted: hiding NVIDIA's Vulkan driver from apps was tried and dropped, since it is
  per-app or else takes games off the card. To find what wakes it, wait until
  `/sys/bus/pci/devices/<card>/power/runtime_status` says `suspended` (reading it doesn't wake
  the card), run the one thing, and read it again.

## Cost

Long-running parts (the shell, `hyprdori-sleep-monitor`, the watchers) react to events: D-Bus
signals, `inotify`/file watchers, `hyprctl` events, Quickshell's own models. Polling is the last
resort, for state with no change signal (keyboard-light writes by software send no kernel event, so
the OSD reads sysfs every 0.3 s while it shows). In the shell, the order to choose in is
`.agents/shell.md`, "Keeping state current without polling".

Whenever a change polls, spawns, keeps a timer or decodes images, state the cost plainly in the
reply ("3 sysfs reads every 0.3 s while the OSD shows", "one `systemd-inhibit --list` when the lock
comes due, then one a minute while held") and what it would take to make it event-driven. The shell
idles at about 0.2 % CPU; keep it there. A timer in the shell runs only while its window or panel is
shown, where it can.

A log line is a cost too: one per event, never one per poll or timer tick (`.agents/commands.md`,
"Logging"). Quickshell's detailed log kept a debug line for every sysfs read, about 10 MB a day in
memory, until the shell ran without it (`--no-detailed-logs` in `hyprdori-shell`).
