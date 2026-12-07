# Writing and committing

Read this before writing comments, help text, docstrings, Markdown or commit messages, and before
any commit.

## Comments and help text

- Neutral subjects: "the user", "the session", "a per-user setting", or just the action ("Run
  without root").
- Messages printed at runtime to whoever runs a script ("It needs your password (sudo)") and hints
  in Settings may address the user.
- Describe behavior plainly, not by comparison with another project: "a hairline border", not "like
  X's".

## Markdown

- `.prettierrc` wraps `*.md` prose at 100 columns (`proseWrap: always`). Run `prettier --write FILE`
  after editing; it writes emphasis as `_text_`.
- `<!-- prettier-ignore -->` on the line above every table, so prettier leaves it as written.
- Commands a user types are shown by bare name (`hyprdori-update`): `~/.local/bin` is first on PATH
  in zsh and in everything Hyprland starts. Full paths where PATH doesn't have it: steps before
  `install.sh` has stowed `local` (`~/.src/hyprdori/install.sh`), a bash console before the login
  shell is zsh, and anything behind `sudo`. Scripts, units and timers always use full paths.
- Documents (`README.md`, `docs/`, `AGENTS.md`, these guides) are committed with the change they
  describe. Notes about one machine stay out of the repo, in `~/machine-mds/`.
- The repo is public: no e-mail addresses, IPs, network names, serial numbers or paths into the
  personal folders in any committed file.

## Commits

Only when told to commit. Then:

1. `git status` and `git diff`: what is part of the task, and what is the user's own work in
   progress. Their uncommitted edits go in only when the request covers them; say that they went in.
2. Stage files by name (`git add path...`), never `git add -A` or `.`. Unrelated changes in one file
   are split with `git apply --cached` of the chosen hunks.
3. `git diff --cached --name-only`: nothing generated, nothing personal.
4. One commit per unrelated change. The message: a short subject, a blank line, then a body that
   says what changed and how it works now. A fix for a bug in the config has the subject
   `Fix - ...`.
5. The pre-commit hook runs `hyprdori-check`; a failure is fixed, never skipped with `--no-verify`.
6. Then stop and report the commits. Pushing, PRs, merges and renames on GitHub are the user's.
