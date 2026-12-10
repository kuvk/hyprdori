# Working on Hyprdori

Rules for anyone, or any coding agent, changing this repo. This file holds the standing decisions
and says where to read next: `.agents/` says how to do each kind of work, `docs/` says how each part
works.

## What this is

A daily-driver Arch + Hyprland (Lua) + Quickshell config, stowed live: `~/.config/<app>` and
`~/.local/bin/hyprdori-*` are links into this repo, so saving a file changes the running system.
Quickshell reloads on save, and so does Hyprland.

## Task guides

Read the matching guide before starting; a change often needs more than one. Every change ends with
`.agents/verification.md`.

<!-- prettier-ignore -->
| Before | Read |
|---|---|
| adding or changing a command in `local/`, or the Python in `local/.local/lib/hyprdori/` | `.agents/commands.md` |
| changing the shell: anything under `quickshell/` | `.agents/shell.md` |
| changing the colors, fonts or corners apps get: a template, a theme, `hyprdori-theme-set`, a Settings choice other apps follow | `.agents/theming.md` |
| finishing any change: proving what changed and nothing else did | `.agents/verification.md` |
| `install.sh`, `sddm/`, `plymouth/`, `limine/`, anything that starts or ends a session | `.agents/boot-install.md` |
| a one-time fix for machines installed earlier (`migrations/`) | `.agents/migrations.md` |
| adding, moving or dropping a package (`packages/`) | `.agents/packages.md` |
| code for one kind of hardware, or anything that polls, spawns processes or keeps a timer | `.agents/hardware-and-cost.md` |
| comments, help text, Markdown, commit messages, committing | `.agents/writing.md` |

## Documentation

Three kinds, kept apart so each fact has one home:

- **`README.md`**: the first look: what Hyprdori is, how to install and remove it, credits.
- **`docs/`**: how each part works and what it does, one document per part. `docs/README.md` lists
  them; `docs/structure.md` maps every folder to where it lands and which document covers it. Read
  the part's document before changing it, and update it with the change.
- **`.agents/`**: procedure, "do this when doing X": the steps, the checks, the traps. Guides point
  to `docs/` and to the code for how things work, rather than repeating it.

`hyprdori` lists every command with a line on what it does; `hyprdori NAME -h` prints its help.

What is learned while working (a trap, a check that works, a missing step) goes into the guide it
belongs to, so the next agent finds it. A new kind of work gets a new guide and a row above.

## Before and after a change

Marked **(checked)**: `hyprdori-check` fails the change otherwise. The rest is for whoever makes it.

- Run `hyprdori-check` (about a second; also the pre-commit hook). It must say "All well."
- A change must not alter another feature: everything here is wired together, and the user can't
  recheck the whole config after each change. Grep for every consumer before renaming a property, an
  IPC target or function, a window title, a layer namespace, a command or a flag. (Checked: a path
  to a command that doesn't exist, a shell window title that differs between its places.)
- Output must look exactly as before unless a different look was asked for. Compare before and
  after, as `.agents/verification.md` says.
- After every change, list what else it affects and what now behaves differently.
- Update the part's document in `docs/`, `docs/design.md` for a new standard, and the guide for a
  new procedure.
- Don't disturb the live session without asking: it's the user's working desktop. No shell restarts,
  theme switches or session exits as tests. State what could not be tested.

## Never

- Never `git push`, and nothing else on GitHub (renames, PRs, merges): GitHub is the user's to
  manage.
- Never commit unless told to. Then stage files by name, one commit per unrelated change; documents
  go in the commit of the change they describe.
- Never edit generated files: they are rewritten on the next theme switch or settings change, and
  the edit is lost. Edit the template or base file. They are `theme/.config/theme/current/`,
  `hypr/.config/hypr/configs/generated/`, `starship.toml`, fastfetch's `config.jsonc`, yazi's
  `theme.toml`, and the rest of what `.gitignore` lists as generated.
- Never read or write the personal folders in the home directory (Pictures, Downloads, Documents,
  Videos, Music, Desktop, Projects, VirtualMachines, LocalSend, `.ssh`, `.android`) or external
  drives under `/run/media`: they are no concern of the config. Only `~/Pictures/Wallpapers` and
  `~/Pictures/WallpapersLive` are used. Searches cover the repo, `~/.config`, `~/.local`, `~/.cache`
  and `/run/user`, never all of `~` and never through a link into those folders; a path into them in
  a config is data, not opened.
- Never touch uncommitted edits that aren't part of the task: they are the user's work in progress.

## Plan first

Boot, login and installer changes (`install.sh`, `sddm/`, `plymouth/`, `limine/`, anything that ends
or starts a session): say how and what it may affect, then wait for a go-ahead. A mistake there can
leave a machine that doesn't boot or log in. They are tested in VMs first, then on the laptop
(`.agents/boot-install.md`).

## How things are written

- A file's opening comment, and a script's help, say what it is for. Other comments say why, where
  the code doesn't say it itself; never what each line does, and no commented-out code. No "you" or
  "your", nothing about the conversation that produced them. Prompts printed to whoever runs a
  script may address them.
- Scripts start with `#!/usr/bin/env bash`, `#!/usr/bin/env python3` or `#!/bin/sh` **(checked)**,
  open with a comment that is also their `--help`, and call other commands by full path
  (`~/.local/bin/hyprdori-*`).

`.agents/writing.md` has the rest: Markdown, commit messages, staging.

## Where things go

- A new command: `local/.local/bin/hyprdori-NAME`. Shared Python lives in
  `local/.local/lib/hyprdori/`.
- Colors and style reach apps only through `hyprdori-theme-set`, so a theme switch reaches every app
  at once (every theme renders every template: **checked**).
- In the shell, `Theme` tokens, never raw values, and one shared component per look
  (`docs/design.md`, "Building blocks"), so Game mode, the Settings and a change of look apply
  everywhere. Glyphs go in `config/Icons.qml` by code point. IPC commands go in `Ipc.qml`.
- Short feedback for a key press: `hyprdori-osd`. Something to keep or act on: `hyprdori-notify`
  with a sender name.
- A value kept in two places gets a comparison in `hyprdori-check`: two copies drift.
- One machine's own settings stay out of git: Hyprland's in `~/.config/hypr/user/`
  (`hyprdori-default.lua`, its keyboard among them, and `hyprdori-game.lua` for Game mode), the
  rest in `~/.config/hyprdori/` (`backgrounds.json`). Packages to install go in `packages/*.conf`,
  mostly `[apps]` in `apps.conf`.
- A one-time fix for machines installed earlier: `migrations/<epoch>.sh`.
- A change `install.sh` makes outside the home folder: a `record` line, and its undoing in
  `uninstall.sh` (`.agents/boot-install.md`). Code for the boot menu, splash or login screen asks
  `hyprdori-installed` first.

## Hardware and cost

- ASUS code is tested only on a ROG Strix G16; say so, and make it do nothing quietly elsewhere.
- Keep resource use low: the shell runs all day, often on battery. State the cost of anything that
  polls, spawns processes or keeps a timer, and prefer events.
