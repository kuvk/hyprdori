# Verification

Read this before calling any change done. A change is done when `hyprdori-check` says "All well.",
its output is shown to be as before (or as asked), and the reply lists what else it affects and what
could not be tested.

## What to compare

<!-- prettier-ignore -->
| Change | Proof |
|---|---|
| anything | `hyprdori-check` says "All well." |
| a window, a panel, the bar, a script window | a screenshot before and after (below) |
| `hyprdori-theme-set`, a template, a theme, `theme_*.py` | the sandboxed run before and after, `diff -r` (below) |
| Python moved or split, meant to stay the same | each function's `ast.dump` before and after (below) |
| a shell (QML) file | the reload in `qs log` (`.agents/shell.md`), then a screenshot |
| a command's output | its output before and after, in a terminal: some tools drop colors when they don't write to one |
| boot, login, installers | the VMs, then the laptop, by the user (`.agents/boot-install.md`) |

Temporary files (screenshots, sandboxes, copies) go in the agent's scratch directory, never in the
repo and never in `~/Pictures`.

## Screenshots

`grim` captures one monitor without touching the session: `hyprctl monitors -j` names them (`eDP-1`
is the laptop's screen).

```bash
grim -o eDP-1 "$scratch/before.png"
# ... the change, the reload ...
grim -o eDP-1 "$scratch/after.png"
```

Opening a shell window to capture it (`qs ipc call settings toggle`, the IPC table in
`docs/shell.md`) puts it in front of the user: say so, and close it again with the same call. Look
at both images for clipping, overlap, spacing, colors and a stale state, not just that the window
shows. Take one in the default mode and, when corners or opacity are involved, one in Game mode (the
user switches; the mode isn't changed as a test).

## hyprdori-theme-set in a sandbox

The command renders every app's theme, so a change to it, a template or a part is checked by running
it from a copy of the repo inside a sandbox, before and after, and comparing what it wrote. The
sandbox sees its folder at `/home/sandbox` whatever it really is, so paths match between runs. The
session (Wayland, Hyprland, D-Bus), the real home and the real `/var/lib/hyprdori` are out of its
reach, and sudo can't raise privileges in it. A run takes about 30 s: every theme, then
`--shape square`, `--shape rounded`, `--hypr`, `--login`, keeping every file written so far after
each step. Images (each theme's background) are kept as their pixels' checksum, since a PNG holds
the time it was made.

The sandbox has its own writable `/tmp`: without one Python's `tempfile` falls back to the working
directory, and the backgrounds are drawn only where that happens to be writable. Its `not_stowed`
list and the folders it makes real before stowing are `install.sh`'s (`real_dirs`, made just before
`stow`): a change there goes here too.

Save as `$scratch/theme-sandbox.sh`:

```bash
#!/usr/bin/env bash
# theme-sandbox.sh SRC OUT: hyprdori-theme-set run from SRC (the repo's files) in a sandbox in
# OUT (a new directory); after each step every file written so far is kept in OUT/results/<step>,
# images as their pixels' checksum (IMAGE.png.pixels): PNGs hold the time they were made
set -euo pipefail
src=$(readlink -f "$1") out=$(readlink -f "$2")
mkdir -p "$out"/{home,run,varlib,results,pixels}
cp -a "$src" "$out/repo"
not_stowed=(docs limine migrations packages plymouth sddm)
packages=()
for dir in "$out"/repo/*/; do
    name=$(basename "$dir")
    [[ " ${not_stowed[*]} " == *" $name "* ]] || packages+=("$name")
done
# the folders install.sh makes real before stowing
mkdir -p "$out"/home/{.config/herdr,.local/bin,.local/lib,.local/share/applications,.local/share/systemd/user}
stow -d "$out/repo" -t "$out/home" "${packages[@]}"
# everything newer than this was written by hyprdori-theme-set
touch "$out/marker"

step() {
    local dest=$out/results/$1 png
    shift
    touch "$out/step"
    timeout 120 bwrap --ro-bind / / --tmpfs /home --tmpfs /run/user --tmpfs /tmp --dev /dev \
        --proc /proc --bind "$out" /home/sandbox --bind "$out/varlib" /var/lib/hyprdori \
        --chdir /home/sandbox/home --unshare-all --die-with-parent --clearenv \
        --setenv HOME /home/sandbox/home --setenv XDG_RUNTIME_DIR /home/sandbox/run \
        --setenv PATH /home/sandbox/home/.local/bin:/usr/bin --setenv LANG "${LANG:-C.UTF-8}" \
        --setenv PYTHONDONTWRITEBYTECODE 1 \
        -- bash -c '"$@"; while pgrep -x python3 >/dev/null; do sleep 0.1; done' _ \
        /home/sandbox/home/.local/bin/hyprdori-theme-set "$@" >"$out/log" 2>&1 || true
    mkdir -p "$dest"
    (cd "$out" && find home repo varlib -newer marker \( -type f -o -type l \) \
        -exec cp -a --parents -t "$dest" {} +)
    # bat's cache notes when it was built
    rm -f "$dest/home/.cache/bat/metadata.yaml"
    # each image's checksum, taken once when it's made
    while IFS= read -r -d '' png; do
        if [[ ! -e $out/pixels/$png.pixels || $out/$png -nt $out/step ]]; then
            mkdir -p "$(dirname "$out/pixels/$png")"
            magick identify -format '%#\n' "$out/$png" >"$out/pixels/$png.pixels"
        fi
        cp "$out/pixels/$png.pixels" "$dest/$png.pixels"
        rm "$dest/$png"
    done < <(cd "$dest" && find . -name '*.png' -printf '%P\0')
    mv "$out/log" "$dest/log"
}

for dir in "$out"/repo/theme/.config/theme/themes/*/; do
    theme=$(basename "$dir")
    step "$theme" "$theme"
done
step shape-square --shape square
step shape-rounded --shape rounded
step hypr --hypr
step login --login
```

Then, from the repo root, the last commit against the working tree:

```bash
mkdir -p "$scratch"/{src-before,src-after}
git archive HEAD | tar -x -C "$scratch/src-before"
git ls-files -z --cached --others --exclude-standard |
    xargs -0 sh -c 'for f; do [ -e "$f" ] && printf "%s\0" "$f"; done' _ |
    tar --null -T - -c | tar -x -C "$scratch/src-after"
bash "$scratch/theme-sandbox.sh" "$scratch/src-before" "$scratch/before"
bash "$scratch/theme-sandbox.sh" "$scratch/src-after" "$scratch/after"
diff -r --no-dereference "$scratch/before/results" "$scratch/after/results"
```

No output means nothing changed. Two runs of the same files give no output, and a line added to one
template shows in that app's file at every step and nowhere else, so any other difference is the
change's. Each step's `log` holds what the command printed (an unknown theme, a traceback).

The comparison covers the files written; the live reloads (Hyprland's borders, the shell, kitty)
aren't run in the sandbox. A change to `theme_apply.py`'s reloads is checked by reading it, and by
the user's next theme switch: say so.

## The shell's startup and memory

A change meant to make the shell lighter or faster is kept only when it measures better. Measuring
restarts the shell, which an agent may not do on its own: write the script to the scratch directory
and ask the user to run it at the prompt (`! bash $scratch/measure-shell.sh LABEL`), a few times
before and a few after. `hyprdori-shell` starts `qs` again after it is stopped with `SIGTERM` (a
clean exit would end it). Each run prints the seconds from the process's start to "Configuration
Loaded", and its memory 30 s later; runs differ by about 20 MB, so a difference smaller than that is
noise.

```bash
#!/usr/bin/env bash
# measure-shell.sh LABEL: restarts the shell's qs (hyprdori-shell starts it again), then prints
# seconds from process start to "Configuration Loaded", and RSS/PSS (MB) 30 s after that
set -u
loop=$(pgrep -f "^bash $HOME/.local/bin/hyprdori-shell$" | head -1)
old=$(pgrep -P "$loop" -x qs)
kill -TERM "$old"
new=
for _ in $(seq 1 100); do
    new=$(pgrep -P "$loop" -x qs)
    [[ -n $new && $new != "$old" ]] && break
    sleep 0.05
done
[[ -n $new && $new != "$old" ]] || { echo "no new qs"; exit 1; }
hz=$(getconf CLK_TCK)
start=$(awk -v hz="$hz" '{print $22 / hz}' "/proc/$new/stat")
loaded=
for _ in $(seq 1 400); do
    if qs log --pid "$new" 2>/dev/null | grep -q 'Configuration Loaded'; then
        loaded=$(awk '{print $1}' /proc/uptime); break
    fi
    sleep 0.05
done
sleep 30
rss=$(awk '/^Rss:/{print $2/1024}' "/proc/$new/smaps_rollup")
pss=$(awk '/^Pss:/{print $2/1024}' "/proc/$new/smaps_rollup")
awk -v l="$1" -v p="$new" -v a="$loaded" -v b="$start" -v r="$rss" -v s="$pss" \
    'BEGIN { printf "%s pid=%s load=%.2fs rss=%.0fMB pss=%.0fMB\n", l, p, a - b, r, s }'
```

Measured on 2026-11-23: about 0.3 s from start to loaded, 590–600 MB RSS and 360 MB PSS after it; a
bar without any of its eight dropdowns started as fast and saved 10–15 MB, so dropdowns are built at
startup and that stays (building their content on first open was looked at and left alone).

## Moved Python

Moving code between files (out of a command into `local/.local/lib/hyprdori/`, or splitting a part)
is shown to change nothing by comparing each function's and class's `ast.dump`, which ignores
comments, blank lines and where the code sits. Save as `$scratch/astdiff.py`:

```python
import ast, sys
from pathlib import Path

def defs(paths):
    found = {}
    def walk(body, prefix):
        for node in body:
            if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)):
                name = prefix + node.name
                found[name] = ast.dump(node)
                walk(node.body, name + ".")
    for path in paths:
        walk(ast.parse(Path(path).read_text()).body, "")
    return found

split = sys.argv.index("--")
old, new = defs(sys.argv[1:split]), defs(sys.argv[split + 1:])
for name in sorted(old.keys() | new.keys()):
    if name not in new:
        print("gone:", name)
    elif name not in old:
        print("new:", name)
    elif old[name] != new[name]:
        print("changed:", name)
```

The old files come from git (`git show HEAD:path > "$scratch/old/name.py"`), then:

```bash
python3 -I -B "$scratch/astdiff.py" "$scratch"/old/*.py -- local/.local/lib/hyprdori/theme_*.py
```

No output means every function is the same. A function that has to change (an import, a path) shows
as `changed:`: say which and why. Code at the top level of a file (constants, imports) isn't
compared; read it.

## Running things

- The agent's shell may be zsh: a variable holding several words isn't split there, and a glob that
  matches nothing is an error. Run loops and multi-word command lists through `bash -c`.
- Importing a command from `local/.local/bin` to test it writes `__pycache__` beside it, which stow
  would link into `~/.local/bin`. Use `python3 -B` (or `PYTHONDONTWRITEBYTECODE=1`) and remove any
  `__pycache__` there, and its link, afterwards.
- Lint Python as the user's editor does: ruff with `--ignore F403,F405,E402`, and Pyright. Both are
  in `~/.local/share/nvim/mason/bin/`. Pyright's command line skips every path with a hidden folder
  in it ("No source files found", then "0 errors"), so all of `local/.local/` is never checked in
  place: copy `local/.local/lib/hyprdori` (and the command) to the scratchpad, under `local/x/lib`
  beside a `browsers/` folder and a copy of `pyrightconfig.json` with its paths changed to match,
  and check there; `--outputjson` shows `filesAnalyzed`. The config gives the library its own root:
  without it, `import browsers` resolves to the repo's `browsers/` stow package in the editor.
- `gum` writes no colors when its output isn't a terminal: capturing `gum style` in `$(...)` (to
  count its lines) drops the colors. Compare script windows as the user sees them, in the window.
- Nothing that restarts the shell, switches the theme or the mode, reloads Hyprland or ends the
  session is run as a test without asking. A shell file's own reload on save is fine.

## What to report

- What was checked and how (the commands, the screenshots looked at).
- What else the change affects: other windows, scripts, commands, a new password prompt, a file that
  moved.
- What behaves differently now, even when asked for.
- What could not be tested here (hardware, the VM, a session restart, a theme switch) and how the
  user can check it.
