#!/usr/bin/env bash
# ~/.local/bin wasn't among the folders install.sh makes before stowing, so on a fresh install stow
# linked the whole folder into the repo, and commands saved there later landed in the repo. Each of
# the folders others write into that is still such a link becomes a real folder again: what git
# doesn't track moves out of the repo into it, and the package is stowed again to link Hyprdori's
# files back in.
for dir in .config/herdr .local/bin .local/lib .local/share/applications .local/share/systemd/user; do
    link=$HOME/$dir
    [[ -L $link ]] || continue
    target=$(readlink -f "$link")
    [[ $target == "$HYPRDORI_PATH"/* && -d $target ]] || continue
    rm "$link"
    mkdir -p "$link"
    # an entry with anything tracked in it is Hyprdori's (its own ignored files stay with it)
    while IFS= read -r -d '' entry; do
        [[ -n $(git -C "$HYPRDORI_PATH" ls-files -- "$entry") ]] && continue
        mv -n "$entry" "$link/"
        echo "Moved ~/$dir/$(basename "$entry") out of the repo"
    done < <(find "$target" -mindepth 1 -maxdepth 1 -print0)
    package=${target#"$HYPRDORI_PATH"/}
    stow -d "$HYPRDORI_PATH" -t "$HOME" --restow "${package%%/*}" || exit 1
    echo "Made ~/$dir a folder of its own again, not a link into the repo"
done
exit 0
