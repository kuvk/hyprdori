# Migrations

Read this before adding or changing a file in `migrations/`. A migration is a one-time change for
machines installed before an update: a dead link removed after a rename, a file moved, a system file
written again with a new option. `docs/commands.md` (`hyprdori-migrate`) covers the runner.

## How they run

`hyprdori-update` restows the repo (its Links step) and then runs `hyprdori-migrate`, which runs
each `migrations/<epoch>.sh` not yet done on this machine, oldest first, with `bash`, as the user,
with `HYPRDORI_PATH` set to the repo. A migration that exits 0 is marked done in
`~/.local/state/hyprdori/migrations/`; one that fails stops the run and runs again next time. A
fresh install marks every existing one done (`hyprdori-migrate --mark-done` in `install.sh`), so a
migration only ever meets machines installed before it.

## Writing one

1. The name is the current Unix time: `migrations/$(date +%s).sh`.
2. `#!/usr/bin/env bash`, then a comment saying what changed in Hyprdori and what the migration does
   about it (it is the only record of why it exists).
3. Check before changing: when the machine doesn't have what it fixes, `exit 0` without a word. It
   must be safe to run on any machine installed before it, in any state.
4. Say what it changed with one `echo` line; say nothing when it changed nothing.
5. Needing root: `sudo -v || exit 1` first, then `sudo` per command, by full path
   (`sudo "$HYPRDORI_PATH/limine/install.sh"`).
6. Use the repo through `$HYPRDORI_PATH`, never a fixed path to the clone. Call Hyprdori's commands
   as `~/.local/bin/hyprdori-*` (`"$HOME/.local/bin/..."`, also behind `sudo`), not by their path in
   the repo: the update's Links step restows before migrations run, so that path holds whatever the
   repo's folders are called.
7. A file moved out of the way goes to `~/.hyprdori-backup/<date>/`, as `install.sh` does; nothing
   the user made is deleted. A file kept because it holds the user's own content says where its
   content belongs now.

`migrations/1795290205.sh` (a file removed when it held only notes, kept and explained otherwise)
and `migrations/1794762881.sh` (a dead link removed) are short examples.

## Checking one

- `hyprdori-check` (syntax, shellcheck). Old names and paths are allowed in `migrations/`; the check
  skips them there.
- Read it against each state a machine could be in: never had the thing, has it, already fixed by
  hand, the migration already ran.
- Running it changes the live machine, so it isn't run as a test without asking. Where it touches
  only the home folder, run it with `HOME` pointing at a copy in the scratch directory:
  `HOME="$scratch/home" HYPRDORI_PATH=$PWD bash migrations/<epoch>.sh`.
- Logic worth testing on its own belongs in a command the migration calls, not in the migration.

A migration is frozen once it is committed: a mistake is fixed by a new one. The one exception is a
renamed folder or stow package that a migration names: it is updated with the rename, since a
migration that fails stops every one after it (`bin` became `local` this way).
