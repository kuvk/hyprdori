#!/usr/bin/env bash
# Go's and cargo's folders moved under ~/.local/share: CARGO_HOME is set now too (environment.lua,
# .zshenv), and install.sh sets both before its AUR builds, which used to leave ~/go and ~/.cargo.
# Each old folder moves to its new place when nothing is there yet; with both there, the old one
# stays and is named.
data=${XDG_DATA_HOME:-$HOME/.local/share}
for pair in "go:$data/go" ".cargo:$data/cargo"; do
    old=$HOME/${pair%%:*} new=${pair#*:}
    [[ -d $old && ! -L $old ]] || continue
    if [[ -e $new ]]; then
        echo "Both ~/${pair%%:*} and ${new/#$HOME/\~} are there: ${new/#$HOME/\~} is used now, ~/${pair%%:*} can go once nothing in it is needed"
    else
        mkdir -p "$data"
        mv "$old" "$new"
        echo "Moved ~/${pair%%:*} to ${new/#$HOME/\~}"
    fi
done
