# Commands

Read this before adding or changing a command in `local/.local/bin/`, or the Python parts in
`local/.local/lib/hyprdori/`. `docs/commands.md` documents every command, its callers and its files;
this is how one is written.

## A new command

1. `local/.local/bin/hyprdori-NAME`, executable. The first line is `#!/usr/bin/env bash`,
   `#!/usr/bin/env python3` or `#!/bin/sh`; `hyprdori-check` fails any other.
2. Then the comment (a docstring in Python) that is also the `--help`: what it does, then the usage
   lines. Its first sentence is the command's line in `hyprdori`'s list (cut at the first ". ", or
   at a line ending in ":"), so it is short. A bash command prints it with the line every command
   has, right after the comment:

   ```bash
   # -h, --help: the comment above, then nothing else runs
   case ${1:-} in -h | --help) awk 'NR > 1 && /^#/ { sub(/^# ?/, ""); print; next } NR > 1 { exit }' "$0"; exit 0 ;; esac
   ```

   A Python command prints `__doc__.strip()` for `-h` and `--help`.

3. Other commands are called by full path: `~/.local/bin/hyprdori-*` in config, `$HOME/.local/bin/`
   or the command's own folder in scripts. `hyprdori-check` fails a path to a command that doesn't
   exist. A command that needs the repo finds it through its own link:
   `hyprdori=$(cd "$(dirname "$(readlink -f "$0")")/../../.." && pwd)`.
4. Linked with stow, from the repo root: `stow -n -v -d . -t ~ local` shows what it would do, then
   the same without `-n`.
5. A section in `docs/commands.md` under its group: what it does, its arguments, what calls it, and
   every file it reads or writes outside the repo (also a row in "Files outside the repo" for a new
   place).

## Helpers to use

<!-- prettier-ignore -->
| Need | Use |
|---|---|
| what the machine is (`hyprdori-hw -h` lists the checks) | `hyprdori-hw CHECK...` (exit status); never `/sys` or DMI read in a command (`.agents/hardware-and-cost.md`) |
| root for a long job | `hyprdori-awake $$ "the job"` (an idle lock while it runs; asks first on battery), then `hyprdori-sudo-hold $$` (one password, kept until the script ends), as `hyprdori-maintenance` does |
| root for a short step | `sudo -v \|\| exit 1`, then `sudo` by full path; nothing is run with `sudo` in front from outside (sudo's PATH has no `~/.local/bin`) |
| a window that explains, asks, then runs | `hyprdori-present window ...` and its parts (`header`, `box`, `confirm`, `spin`, `done`); `docs/design.md`, "Script windows" |
| feedback for a key press | `hyprdori-osd ICON TEXT [MS]` |
| something to keep or act on | `hyprdori-notify SENDER TITLE [BODY]`; a new sender is added in `hyprdori-notify` and `services/Notifs.qml` |

## Logging

`docs/commands.md`, "Logs", says where logs go. For a command:

- A line for each event worth knowing later (what was asked, decided, done, or failed), never one
  per poll or loop turn: the journal keeps it, and a log that grows on its own is a cost.
- In bash, information on stdout and problems on stderr, with `echo` (no process): started from
  Hyprland or the shell, they reach the journal under the command's name. A command that runs in the
  background from anywhere else, or in Python, writes to the journal itself: `syslog.openlog(
  "hyprdori-NAME")`, then `syslog.syslog(priority, line)` (`hyprdori-bluetooth`).
- Started from Hyprland, through `journal("~/.local/bin/hyprdori-NAME ...")`
  (`configs/journal.lua`); from the shell, `System.launch([...])` for one left to run.
  `Quickshell.execDetached` or a bare `exec_cmd` loses its output.
- Nothing personal or secret: no codes, passwords, or a file's contents. A name from outside (a
  device's, a network's) is logged with `repr` or quotes, so it stays one line.

## Changing a command

- Grep every caller first: `git grep -n hyprdori-NAME`. Callers are Hyprland's keys
  (`hypr/.config/hypr/configs/bindings.lua`), the shell's QML, other commands, `install.sh`, the
  desktop entries (`local/.local/share/applications/`), the systemd units
  (`local/.local/share/systemd/user/`). `docs/commands.md` lists them for each command.
- Arguments and output another program reads (the shell parses JSON from many commands) keep their
  shape, or every reader changes with them.
- A renamed or removed command leaves a dead link in `~/.local/bin` on machines installed earlier: a
  migration removes it (`.agents/migrations.md`), and the update's Links step restows.

## Python parts

- Code shared by commands, or a large command's parts, lives in `local/.local/lib/hyprdori/`
  (`theme_*.py` for `hyprdori-theme-set`, `monitors_*.py` for `hyprdori-monitors`). A command finds
  them with `Path(__file__).resolve().parent.parent / "lib/hyprdori"`. Their `__pycache__` is
  expected there and gitignored.
- Moving code between files: prove each function unchanged with the `ast.dump` comparison in
  `.agents/verification.md`.
- Testing a command by importing it: `python3 -B` (`.agents/verification.md`, "Running things").

## Shell scripts

- `hyprdori-check` runs shellcheck on every script; `.shellcheckrc` lists the codes left alone. Fix
  what it finds rather than adding a code.
- A function never takes the name of a command (`install`, `test`, `mount`, ...): bash calls the
  function wherever the script means the command. `hyprdori-archinstall` once named its main step
  `install`, and its `install -m` copy started the whole install over. Check with
  `bash -c 'type -P NAME'` for each function name.
- A script that runs steps one after another (an update, an installer) has `trap stopped INT`, as
  `hyprdori-update` does: paru and pacman catch Ctrl+C and exit with an error, and bash takes that
  for a failed step and goes on to the next. The trap isn't enough where sudo runs the step: sudo
  gives the command a terminal of its own and puts the user's in raw mode, so Ctrl+C reaches only
  pacman, never the script, and paru then exits 1 as on any failure. So a failed step that went
  through sudo asks before going on (`go_on` in `hyprdori-update`): Ctrl+C at that question
  arrives. Test in a pseudo-terminal from Python (`pty.fork`, then write `\x03`), with
  `script -qec CMD /dev/null` standing in for sudo; a job started with `&` in a script ignores
  Ctrl+C, so it proves nothing.
- A script with a window (`hyprdori-present`) is laid out as `hyprdori-update` is, and
  `hyprdori-theme-boot` follows it:
  - **The explanation:** an `explain=( ... )` array, one entry per line, already wrapped, each line
    at most 90 characters: the box's border, padding and margin take the rest of the window's 100
    columns. A longer line wraps in the terminal and breaks the box apart. Short, as
    `docs/design.md`'s "Script windows" says.
  - **The height:** `rows=$("$present" rows "${#explain[@]}")`, counted from the array, not from the
    text after wrapping; with a list to choose from, its length after (`"${#choices[@]}"`, as
    `hyprdori-update`).
  - **Two flags:** `--window` execs
    `"$present" window hyprdori-window TITLE --rows "$rows" "$self" ... --in-window`, and
    `--in-window` draws `header`, `box "${explain[@]}"`, `confirm` (or `choose`), a `step` heading
    before each part that runs, then `"$present" done "$status"; exit "$status"`. The shell starts
    it with `--window`.
  - **Space between:** a question asked again after a step's output (a menu shown again, "Install
    another?") has an empty line above it, as `step` puts one above its heading
    (`hyprdori-webapp`).
  - **The same text in a terminal:** a script that also asks in a terminal prints the same array
    there (`printf '%s\n' "${explain[@]}"`), so there is one text to keep.
  - **Checking the look:** render the box with gum
    (`gum style --border rounded --padding "1 2" --margin "0 2" "${explain[@]}"`) and measure its
    widest row: 100 columns at most. Opening the window itself may start what it asks about.
- A shell variable never runs straight into a command's name (`"$bin-name"`): `hyprdori-check` fails
  it.
- A wrapper named after the program it runs (`local/.local/bin/btop`) gets that program's signals
  too (`pkill -x NAME`): one that waits for the program instead of `exec`ing it ignores the ones
  the program handles itself (`trap '' USR2`), or it dies and leaves the program on a closed
  terminal. A program with capabilities (btop) hides its `/proc/PID/exe`: tell it apart by
  `/proc/PID/cmdline`.
