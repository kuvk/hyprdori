#!/usr/bin/env bash
# hyprdori-maintenance keeps its logs with install.sh's, in ~/.local/state/hyprdori/logs, instead of
# ~/.local/var/log. Moves the ones there and removes the folders left empty.
shopt -s nullglob
old=$HOME/.local/var/log
logs=("$old"/sysmaintenance-*.log "$old"/spring-clean-*.log)
((${#logs[@]})) || exit 0
new=${XDG_STATE_HOME:-$HOME/.local/state}/hyprdori/logs
mkdir -p "$new" && mv -n "${logs[@]}" "$new"/ || exit 1
rmdir "$old" "$HOME/.local/var" 2>/dev/null
echo "Moved hyprdori-maintenance's logs to $new"
