#!/usr/bin/env bash
# zsh's plugins come from packages, which hyprdori-update keeps current, instead of clones nothing
# updated (hyprdori-zsh-plugins, gone with them). hyprdori-update doesn't install newly listed
# packages, so the missing ones are installed here and go in install.sh's record. Then the clones in
# ~/.local/share/zsh-plugins go, once all the packages are there: only those five, from where
# Hyprdori cloned them, with nothing changed, added, stashed or committed in them. A clone with
# work of the user's stays, and so does anything else in the folder.
pkgs=(zsh-syntax-highlighting zsh-autosuggestions zsh-completions zsh-history-substring-search zsh-vi-mode)
missing=()
for pkg in "${pkgs[@]}"; do pacman -Q "$pkg" &>/dev/null || missing+=("$pkg"); done
if ((${#missing[@]})); then
    command -v paru >/dev/null || {
        echo "paru isn't installed: zsh-vi-mode is in the AUR" >&2; exit 1
    }
    sudo -v || exit 1
    paru -S --needed --noconfirm --skipreview "${missing[@]}" || exit 1
    for pkg in "${missing[@]}"; do pacman -Q "$pkg" &>/dev/null || exit 1; done
    if [[ -f /etc/hyprdori/install.log ]]; then
        for pkg in "${missing[@]}"; do
            printf '%s package %s\n' "$(date +%F)" "$pkg" | sudo tee -a /etc/hyprdori/install.log >/dev/null
        done
    fi
    echo "Installed zsh's plugins: ${missing[*]}"
fi

# the removed command's link
link=$HOME/.local/bin/hyprdori-zsh-plugins
[[ -L $link && ! -e $link ]] && rm -f "$link"

# untouched DIR: a clone as it was made, but for the compiled copies .zshrc wrote beside the plugins.
# A git command that fails counts as touched
untouched() {
    local changes commits stashes
    changes=$(git -C "$1" status --porcelain --ignored) || return 1
    commits=$(git -C "$1" log --format=%h --branches HEAD --not --remotes) || return 1
    stashes=$(git -C "$1" stash list) || return 1
    ! grep -qv '\.zwc$' < <(printf '%s' "$changes") && [[ -z $commits && -z $stashes ]]
}
base=$HOME/.local/share/zsh-plugins
removed=()
for repo in zsh-users/zsh-syntax-highlighting zsh-users/zsh-autosuggestions zsh-users/zsh-completions \
    zsh-users/zsh-history-substring-search jeffreytse/zsh-vi-mode; do
    dir=$base/${repo#*/}
    [[ -d $dir/.git && ! -L $dir ]] || continue
    if [[ $(git -C "$dir" remote get-url origin 2>/dev/null) == "https://github.com/$repo.git" ]] && untouched "$dir"; then
        rm -rf "$dir" && removed+=("${repo#*/}")
    else
        echo "Kept $dir: it has changes of its own. Nothing loads it anymore"
    fi
done
if ((${#removed[@]})); then
    rmdir "$base" 2>/dev/null
    # it lists completions from the removed clone; the next shell makes it again
    rm -f "${XDG_CACHE_HOME:-$HOME/.cache}"/zsh/zcompdump-*
    echo "Removed zsh's plugin clones (${removed[*]}); open terminals take the packages when reopened"
fi
exit 0
