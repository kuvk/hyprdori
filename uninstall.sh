#!/usr/bin/env bash
# Removes Hyprdori from this machine: what install.sh changed, read back from its record
# (/etc/hyprdori/install.log), and Hyprdori's own files where they're known by name. The boot
# menu stays bootable: Limine keeps a plain menu, or goes when another boot loader is there and
# removing it is chosen. The packages install.sh added are offered for removal, never removed
# without asking, and so is the NumberPad's driver (hyprdori-asus-numberpad, Hyprdori's own
# package) however it was installed. Left as they are: pacman.conf's repos and the mirrors
# (their .bak files are the originals), the general services (network, bluetooth, ...), the GPU
# drivers in the initramfs, apps' own plugins (Neovim's, unless install.sh moved the user's own
# config aside: then the user's come back), yazi's, and GNOME settings (fonts, cursor, icons).
#
#   ~/.src/hyprdori/uninstall.sh
#   curl -fsSL https://raw.githubusercontent.com/kuvk/hyprdori/main/uninstall.sh | bash
#   uninstall.sh --dry-run     what it would do; nothing changed, no password

# -h, --help: the comment above, then nothing else runs
case ${1:-} in -h | --help)
    awk 'NR > 1 && /^#/ { sub(/^# ?/, ""); print; next } NR > 1 { exit }' "$0"; exit 0
    ;;
esac
set -uo pipefail
# Ctrl+C stops it here. paru and pacman catch it and exit with an error, which bash would
# otherwise take for a failed step and go on to the next one
stopped() {
    printf '\n\e[33m%s\e[0m\n' "Stopped (Ctrl+C): the steps after this one didn't run. Running uninstall.sh again goes on with what is left."
    exit 130
}
trap stopped INT

main() {
    # Through a pipe (curl ... | bash): the clone's own copy runs, with the terminal for questions
    if [[ ! -f ${BASH_SOURCE[0]:-} ]]; then
        local clone
        clone=$(readlink -f "$HOME/.local/bin/hyprdori" 2>/dev/null) && clone=${clone%/local/.local/bin/hyprdori}
        [[ -x ${clone:-}/uninstall.sh ]] || clone=$HOME/.src/hyprdori
        [[ -x $clone/uninstall.sh ]] || {
            echo "hyprdori: no clone of Hyprdori found (~/.src/hyprdori)" >&2; exit 1
        }
        if { : </dev/tty; } 2>/dev/null; then exec "$clone/uninstall.sh" "$@" </dev/tty; fi
        exec "$clone/uninstall.sh" "$@" </dev/null
    fi
    uninstall "$@"
}

uninstall() {
    local dry=false
    [[ ${1:-} == --dry-run ]] && dry=true
    hyprdori=$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")
    # the repo's commands by their own path: the links in ~/.local/bin go during this
    bin=$hyprdori/local/.local/bin
    ledger=/etc/hyprdori/install.log
    ((EUID != 0)) || {
        echo "Run this as yourself, not root: it asks for sudo when needed." >&2; exit 1
    }

    step() { printf '\n\e[1;34m==> %s\e[0m\n' "$1"; }
    note() { printf '\e[33m%s\e[0m\n' "$1"; }
    ask() {
        local answer hint="[y/N]"
        [[ $2 == y ]] && hint="[Y/n]"
        if ! { : </dev/tty; } 2>/dev/null; then
            echo "$1 $hint $2"
            [[ $2 == y ]]
            return
        fi
        read -r -p "$1 $hint " answer </dev/tty
        [[ ${answer:-$2} =~ ^[yY] ]]
    }
    # A change: printed in a dry run, made otherwise
    run() {
        if $dry; then
            printf '  would: %s\n' "$*"
        else
            "$@"
        fi
    }
    # Waits until the terminal has kept its size for 2 s (at most 10 s). Unlinking the home folder's
    # configs makes the terminal, Hyprland and the bar reload, which resizes this window a moment
    # later; a resize reaching pacman mid-transaction can leave it spinning forever at the first
    # package with a removal script (seen in a VM: pacman at 100% CPU after copying zsh's). Without
    # a terminal it doesn't wait.
    settle_terminal() {
        local size last waited=0 still=0
        last=$(stty size </dev/tty 2>/dev/null) || return 0
        while ((still < 10 && waited < 50)); do
            sleep 0.2
            size=$(stty size </dev/tty 2>/dev/null) || return 0
            if [[ $size == "$last" ]]; then
                ((still++))
            else
                still=0 last=$size
            fi
            ((waited++))
        done
    }
    # The record's lines of one kind, newest first, without the date: "backup PATH BACKUP" gives
    # "PATH BACKUP"
    logged() { [[ -r $ledger ]] && tac "$ledger" | awk -v kind="$1" '$2 == kind { $1 = ""; $2 = ""; sub(/^ +/, ""); print }'; }
    installed() { "$bin/hyprdori-installed" "$1"; }
    have_record=false
    [[ -r $ledger ]] && have_record=true

    # --- What's here ----------------------------------------------------------------------------
    local menu=false splash=false login=false others=()
    # the ESP and the menu's kernels (/boot when the ESP is there: never removed, else ESP/arch)
    local esp kernels
    esp=$("$bin/hyprdori-installed" --esp) || esp=
    kernels=$("$bin/hyprdori-installed" --kernels) || kernels=
    # Limine's own menu, set aside when Hyprdori's took its place (install.sh): the files, and
    # the menu tools removed then
    local -a set_aside=() tools=()
    mapfile -t set_aside < <(logged backup | awk '$2 ~ /\.hyprdori-bak$/')
    mapfile -t tools < <(logged removed | sort -u)
    installed menu && menu=true
    installed splash && splash=true
    installed login && login=true
    # Boot loaders other than Limine, which could boot the machine without it. Looked for once
    # sudo has the password: an ESP mounted for root only (archinstall's) is read through it
    find_others() {
        local file dir
        on_disk() { { [[ -e $1 ]] || sudo -n test -e "$1"; } 2>/dev/null; }
        # GRUB by its menu: in /boot, or on the ESP where archinstall can put it (/boot/efi/grub)
        for file in /boot/grub/grub.cfg /efi/grub/grub.cfg /boot/efi/grub/grub.cfg; do
            on_disk "$file" && {
                others+=(GRUB); break
            }
        done
        for dir in /efi /boot /boot/efi; do
            mountpoint -q "$dir" || continue
            on_disk "$dir/EFI/systemd/systemd-bootx64.efi" && others+=(systemd-boot)
            on_disk "$dir/EFI/refind/refind_x64.efi" && others+=(rEFInd)
        done
        mapfile -t others < <(printf '%s\n' "${others[@]}" | sed '/^$/d' | sort -u)
    }

    # The questions' look, as install.sh's: "==> TITLE", what it's about in rows, notes ("* NOTE"),
    # then what was answered ("->"). Every question is asked here, before anything is changed
    local wrap=$(($(tput cols 2>/dev/null || echo 100) - 8))
    ((wrap > 88)) && wrap=88
    rows() {
        fold -s -w "$wrap" <<<"$2" |
            awk -v first="$1" '{ sub(/ +$/, "") } NR == 1 { print first $0; gsub(/./, " ", first); next } { print first $0 }'
    }
    block() {
        local title=$1 shown=$2 line
        shift 2
        step "$title"
        if [[ -n $shown ]]; then
            echo
            rows "    " "$shown"
        fi
        [[ -n $shown ]] || (($#)) && echo
        for line; do rows "* " "$line"; done
        return 0
    }
    # A home folder path as ~/...
    tilde() { printf '%s\n' "${1/#"$HOME"/"~"}"; }

    printf '\n\e[1;33m%s\e[0m\n' "WARNING"
    echo "This removes Hyprdori from this machine. Your configs moved aside at install come
back; packages are removed only if you choose so below."
    if $dry; then
        echo "(A dry run: nothing is changed; without a terminal the questions take their defaults.)"
    else
        ask "Continue?" n || {
            echo "Nothing changed."; exit 0
        }
        "$bin/hyprdori-awake" $$ "the removal" || {
            echo "Nothing changed."; exit 0
        }
        "$bin/hyprdori-sudo-hold" $$ || {
            echo "No password, nothing changed." >&2; exit 1
        }
    fi
    find_others
    if $dry && [[ -n $esp && ! -x $esp ]] && ! sudo -n true 2>/dev/null; then
        note "The ESP ($esp) is root's: a dry run without sudo's password doesn't see boot loaders on it (sudo -v first, then the dry run)."
    fi
    # What the summary lists: removed, kept, and the files that come back
    local -a gone=() kept=() restored=()

    # --- Links ----------------------------------------------------------------------------------
    local not_stowed=(docs limine migrations packages plymouth sddm) packages=() dir name
    for dir in "$hyprdori"/*/; do
        name=$(basename "$dir")
        [[ " ${not_stowed[*]} " == *" $name "* ]] || packages+=("$name")
    done
    # What install.sh moved out of the links' way: the folders it moved whole (BACKUP.whole), and
    # every other file
    local backups=() back rel whole=() folder inside moved_aside=()
    for back in "$HOME"/.hyprdori-backup/*/; do [[ -d $back ]] && backups+=("${back%/}"); done
    for back in "${backups[@]}"; do
        whole=()
        [[ -f $back.whole ]] && mapfile -t whole <"$back.whole"
        for rel in "${whole[@]}"; do [[ -e $back/$rel ]] && moved_aside+=("$(tilde "$HOME/$rel")"); done
        while IFS= read -r -d '' rel; do
            inside=false
            for folder in "${whole[@]}"; do [[ $rel == "$folder"/* ]] && inside=true; done
            $inside || moved_aside+=("$(tilde "$HOME/$rel")")
        done < <(cd "$back" && find . \( -type f -o -type l \) -printf '%P\0')
    done
    mapfile -t moved_aside < <(printf '%s\n' "${moved_aside[@]}" | sed '/^$/d' | sort -u)
    local put_back=false
    if ((${#moved_aside[@]})); then
        printf -v name '%s, ' "${moved_aside[@]}"
        block Links "${packages[*]}" "Hyprdori's links in your home folder are removed." "Moved aside at install: ${name%, }"
        if ask "Put them back?" y; then
            put_back=true
            rows "-> " "Putting back ${name%, }."
            restored+=("${moved_aside[@]}")
        else
            echo "-> Kept in ~/.hyprdori-backup."
            kept+=('~'/.hyprdori-backup)
        fi
    else
        block Links "${packages[*]}" "Hyprdori's links in your home folder are removed."
    fi
    gone+=(links)

    # --- Boot menu ------------------------------------------------------------------------------
    local remove_limine=false own_menu=false boot_menu=
    if $menu; then
        if ((${#set_aside[@]})); then
            local menu_notes=("Limine had its own menu before Hyprdori ($(printf '%s ' "${set_aside[@]%% *}" | xargs))."
                "No: a plain menu of Hyprdori's entries.")
            ((${#tools[@]})) && menu_notes+=("Its menu tools come back: ${tools[*]}.")
            block "Boot Menu" limine "${menu_notes[@]}"
            if ask "Put it back?" y; then
                own_menu=true
                echo "-> Putting back Limine's own menu."
                local line
                for line in "${set_aside[@]}"; do restored+=("${line%% *}"); done
            else
                echo "-> A plain menu of Hyprdori's entries."
            fi
        fi
        if ! $own_menu && ((${#others[@]})); then
            ((${#set_aside[@]})) || block "Boot Menu" limine "${others[*]} also boots this machine." "No: Limine stays, with a plain menu of Hyprdori's entries."
            if ask "Remove Limine? ${others[*]} then boots this machine." n; then
                remove_limine=true
                echo "-> Removing Limine; ${others[*]} boots this machine."
            else
                echo "-> Limine stays, with a plain menu."
            fi
        fi
        local preset
        if $own_menu || $remove_limine; then
            for preset in /etc/mkinitcpio.d/*.preset.bak; do [[ -e $preset ]] && restored+=("${preset%.bak}"); done
        fi
        # the presets put back build unified kernel images again, or kernels and images in /boot
        local ukis=false
        grep -qsE '^[[:space:]]*[a-z]+_uki=' /etc/mkinitcpio.d/*.preset.bak && ukis=true
        if $own_menu; then
            boot_menu="Limine's own menu (its presets back, the initramfs built again)"
            ((${#tools[@]})) && restored+=("${tools[@]/%/ (installed again)}")
        elif $remove_limine && $ukis; then
            boot_menu="${others[*]} (Limine removed; the unified kernel images built again)"
            gone+=(Limine)
        elif $remove_limine; then
            boot_menu="${others[*]} (Limine removed; the kernels back in /boot, the initramfs built again)"
            gone+=(Limine)
        else
            boot_menu="Limine, a plain menu of Hyprdori's entries"
        fi
    fi

    # --- Boot splash, login screen, system files: no question -------------------------------------
    local -a shown_titles=() shown_notes=() system=(logind\'s\ lock\ delay)
    if $splash; then
        shown_titles+=("Boot Splash")
        shown_notes+=("Plymouth's hook and theme removed, the initramfs built again.")
        gone+=("boot splash")
        [[ -f /etc/plymouth/plymouthd.conf.bak ]] && restored+=(/etc/plymouth/plymouthd.conf)
    fi
    if $login; then
        shown_titles+=("Login Screen")
        local unit
        read -r unit < <(logged disable | head -1) || unit=
        if [[ -n $unit ]]; then
            shown_notes+=("SDDM's own look and settings come back; ${unit%.service} is the login screen again.")
            restored+=("$unit (enabled again)")
        else
            shown_notes+=("SDDM's own look and settings come back; it stays the login screen.")
        fi
        gone+=("login screen")
        [[ -f /usr/share/sddm/hypr/hyprland.lua.bak ]] && restored+=(/usr/share/sddm/hypr/hyprland.lua)
        local set_aside_dir file
        for set_aside_dir in /etc/sddm.hyprdori-backup/*/; do
            [[ -d $set_aside_dir ]] || continue
            for file in "$set_aside_dir"* "$set_aside_dir".[!.]*; do
                [[ -e $file ]] || continue
                if [[ ${file##*/} == sddm.conf ]]; then
                    [[ -e /etc/sddm.conf ]] || restored+=(/etc/sddm.conf)
                else
                    [[ -e /etc/sddm.conf.d/${file##*/} ]] || restored+=("/etc/sddm.conf.d/${file##*/}")
                fi
            done
        done
    fi
    [[ -e /etc/modprobe.d/hyprdori-iwlwifi.conf ]] && system+=("Wi-Fi power saving")
    if [[ -e /etc/systemd/resolved.conf.d/hyprdori-dns.conf || -e /etc/resolv.conf.hyprdori-dns-bak ]]; then
        system+=("DNS through systemd-resolved")
        [[ -e /etc/resolv.conf.hyprdori-dns-bak ]] && restored+=(/etc/resolv.conf)
    fi
    local masked
    while read -r masked; do
        [[ -n $masked && $(systemctl is-enabled "$masked" 2>/dev/null) == masked ]] && system+=("${masked%.service} unmasked")
    done < <(logged mask | sort -u)
    [[ -e /usr/local/bin/browser-theme-policy ]] && system+=("the browsers' color policy")
    system+=(/etc/hyprdori)
    printf -v name '%s, ' "${system[@]}"
    shown_titles+=("System Files")
    shown_notes+=("${name%, }.")
    gone+=("system files")
    printf -v name '%s, ' "${shown_titles[@]}"
    block "${name%, }" "" "${shown_notes[@]}"

    # --- Snapshots --------------------------------------------------------------------------------
    local delete_snapshots=false
    if grep -q '^root ' < <(sudo -n snapper list-configs 2>/dev/null); then
        block Snapshots "" "Snapshots of / taken before and after updates."
        if ask "Keep them?" y; then
            echo "-> Kept."
            kept+=(snapshots)
        else
            delete_snapshots=true
            echo "-> Deleting them."
            gone+=(snapshots)
        fi
    fi

    # --- Login shell: the one from before (install.sh's record), or bash when asked -------------
    local shell now_shell
    shell=$(logged shell | tail -1)
    now_shell=$(getent passwd "$USER" | cut -d: -f7)
    if [[ -n $shell ]]; then
        block "Login Shell" "" "${now_shell##*/} is your login shell now; ${shell##*/} was before."
        echo "-> ${shell##*/}."
    elif [[ $now_shell == */zsh ]]; then
        block "Login Shell" "" "zsh is your login shell now."
        if ask "Back to bash?" y; then
            shell=/bin/bash
            echo "-> bash."
        else
            echo "-> zsh."
        fi
    fi

    # --- Settings and state -----------------------------------------------------------------------
    local state=() delete_state=false
    for rel in .config/hyprdori .config/hypr/user .local/state/hyprdori .local/state/quickshell .local/state/wallpaper; do
        [[ -e $HOME/$rel ]] && state+=("$(tilde "$HOME/$rel")")
    done
    if ((${#state[@]})); then
        block "Settings & State" "${state[*]}" "Settings choices, the wallpaper, this machine's Hyprland settings, install logs." \
            "Kept, a new install starts where this one left off."
        if ask "Delete?" n; then
            delete_state=true
            echo "-> Deleting them."
            gone+=("settings & state")
        else
            echo "-> Kept."
            kept+=("settings & state")
        fi
    fi

    # --- Packages ---------------------------------------------------------------------------------
    # The NumberPad's driver is Hyprdori's own package, from install.sh or hyprdori-numberpad;
    # Limine stays where it still boots this machine (a plain menu, or its own back)
    local pkgs=() apps=() pkg numberpad=false remove_pkgs=false remove_apps=false
    pacman -Q hyprdori-asus-numberpad &>/dev/null && numberpad=true
    if $have_record; then
        while read -r pkg; do
            [[ $pkg == limine ]] && ! $remove_limine && continue
            [[ $pkg == hyprdori-asus-numberpad ]] && continue
            pacman -Q "$pkg" &>/dev/null && pkgs+=("$pkg")
        done < <(logged package | sort -u)
        while read -r pkg; do flatpak info "$pkg" &>/dev/null && apps+=("$pkg"); done < <(logged flatpak | sort -u)
    fi
    if ((${#pkgs[@]})) || $numberpad; then
        local listed=()
        ((${#pkgs[@]})) && listed+=("${#pkgs[@]} packages install.sh added: ${pkgs[*]}")
        $numberpad && listed+=(hyprdori-asus-numberpad)
        step Packages
        echo
        for name in "${listed[@]}"; do rows "    " "$name"; done
        echo
        echo "* Packages other apps still need stay installed."
        if [[ " ${pkgs[*]} " == *" cardwire "* ]]; then
            if grep -qx ogc < <(logged repo); then
                echo "* Cardwire goes back to Hybrid first; its settings, and the [ogc] repo, go with it."
            else
                echo "* Cardwire goes back to Hybrid first; its settings go with it."
            fi
        fi
        if ask "Remove?" n; then
            remove_pkgs=true
            local count=${#pkgs[@]}
            $numberpad && count=$((count + 1))
            echo "-> Removing $count packages."
            gone+=("$count packages")
        else
            echo "-> Kept."
            kept+=(packages)
        fi
    elif ! $have_record; then
        block Packages "" "No record of what install.sh added (it was installed before the record was kept): packages/*.conf lists what it installs."
    fi
    if ((${#apps[@]})); then
        block "Flathub Apps" "${apps[*]}"
        if ask "Remove?" n; then
            remove_apps=true
            echo "-> Removing them."
            gone+=("Flathub apps")
        else
            echo "-> Kept."
            kept+=("Flathub apps")
        fi
    fi

    # --- The repo ---------------------------------------------------------------------------------
    local delete_repo=false
    block "Hyprdori Repo" "$(tilde "$hyprdori")" "Kept, install.sh there installs Hyprdori again."
    if ask "Delete?" n; then
        delete_repo=true
        echo "-> Deleting it."
        gone+=("the Hyprdori repo")
    else
        echo "-> Kept."
        kept+=("the Hyprdori repo")
    fi

    # --- Summary ----------------------------------------------------------------------------------
    block Summary ""
    echo
    printf -v name '%s, ' "${gone[@]}"
    rows "    Removed: " "${name%, }"
    if ((${#kept[@]})); then
        echo
        printf -v name '%s, ' "${kept[@]}"
        rows "    Kept: " "${name%, }"
    fi
    if [[ -n $shell ]]; then
        echo
        echo "    Login shell: ${shell##*/}"
    fi
    if [[ -n $boot_menu ]]; then
        echo
        rows "    Bootloader: " "$boot_menu"
    fi
    echo
    # changed by install.sh and left so: their originals stay in .bak (pacman.conf's repos, as
    # multilib, still serve packages installed from them)
    local left=() file
    for file in /etc/pacman.conf /etc/pacman.d/mirrorlist /etc/mkinitcpio.conf; do
        [[ -e $file.bak ]] && left+=("$file")
    done
    if ((${#left[@]})); then
        echo "    Left as they are:"
        echo
        printf -v name '    %s,\n' "${left[@]}"
        printf '%s\n' "${name%,$'\n'}"
        echo
        echo "    * the originals in .bak"
        echo
    fi
    if ((${#restored[@]})); then
        echo "    User files restored:"
        echo
        printf -v name '    %s,\n' "${restored[@]}"
        printf '%s\n' "${name%,$'\n'}"
    else
        echo "    User files restored: none"
    fi
    echo
    # A dry run's details (every change it would make) go to a file: on a console the screen
    # can't scroll back to the summary
    local report=
    if $dry; then
        report=$(mktemp /tmp/hyprdori-uninstall-dry-run-XXXXXX.txt)
        exec 3>&1 >"$report" 2>&1
    elif ! ask "Continue?" y; then
        echo "Nothing changed."; exit 0
    fi
    local rebuild=false
    local -a removed_options=()

    # A preset put back from its .bak. The image Hyprdori's preset built goes when the old preset
    # builds none (a unified kernel image instead, as archinstall can set up): left in /boot, it
    # would go stale at the next kernel update
    put_back_preset() {
        local image old_builds_image=false
        image=$(sed -n -E 's/^default_image="?([^"]*)"?$/\1/p' "$1" 2>/dev/null)
        grep -qsE '^[[:space:]]*default_image=' "$1.bak" && old_builds_image=true
        run sudo mv "$1.bak" "$1"
        [[ -n $image ]] && ! $old_builds_image && run sudo rm -f "$image"
    }

    # --- Splash -----------------------------------------------------------------------------------
    local splash_options=(splash initramfs_async=0 systemd.tty.term.console=dumb plymouth.ignore-serial-consoles rd.luks.options=timeout=90s,tries=3 systemd.default_device_timeout_sec=infinity)
    if $splash; then
        step "Boot splash"
        # Plymouth's hook only when install.sh added it (its record): one that was there before,
        # with another splash, stays
        if ! $have_record || grep -qx plymouth < <(logged hook); then
            run sudo sed -i -E '/^HOOKS=/s/ plymouth\b//' /etc/mkinitcpio.conf
        fi
        run sudo sed -i -E '/^HOOKS=/s/ luks-poweroff\b//' /etc/mkinitcpio.conf
        run sudo rm -f /etc/initcpio/install/luks-poweroff /etc/initcpio/hooks/luks-poweroff
        run sudo rm -rf /usr/share/plymouth/themes/hyprdori /etc/systemd/system/plymouth-quit.service.d/hyprdori.conf
        # Plymouth's settings as they were (the other splash's theme), else without Hyprdori's theme
        if [[ -f /etc/plymouth/plymouthd.conf.bak ]]; then
            run sudo mv /etc/plymouth/plymouthd.conf.bak /etc/plymouth/plymouthd.conf
        elif [[ -f /etc/plymouth/plymouthd.conf ]]; then
            run sudo sed -i '/^Theme=hyprdori$/d' /etc/plymouth/plymouthd.conf
        fi
        rebuild=true
        if ! $menu; then
            note "Remove the splash's kernel options from the boot loader's own, where they were added: ${splash_options[*]}"
        fi
    fi
    # The kernel options install.sh added to Limine's (its record), or without a record the
    # splash's, which mean nothing without it
    if $menu && [[ -s /etc/kernel/cmdline ]]; then
        local cmdline option
        cmdline=" $(cat /etc/kernel/cmdline) "
        if $have_record; then
            mapfile -t removed_options < <(logged kernel-option)
        elif $splash; then
            removed_options=("${splash_options[@]}")
        fi
        for option in "${removed_options[@]}"; do cmdline=${cmdline// "$option" / }; done
        cmdline=$(echo "$cmdline" | xargs)
        if [[ $cmdline != "$(cat /etc/kernel/cmdline)" ]]; then
            echo "Kernel options: $cmdline"
            run sudo sh -c 'printf "%s\n" "$1" >/etc/kernel/cmdline' _ "$cmdline"
        fi
    fi

    # --- Login screen -----------------------------------------------------------------------------
    if $login; then
        step "Login screen"
        run sudo rm -f /etc/sddm.conf.d/hyprdori.conf /etc/sddm.conf.d/autologin.conf "/usr/share/sddm/faces/$USER.face.icon"
        run sudo rm -rf /usr/share/sddm/themes/hyprdori /usr/share/sddm/hypr/cursors/hyprdori-startup
        if [[ -f /usr/share/sddm/hypr/hyprland.lua.bak ]]; then
            run sudo mv /usr/share/sddm/hypr/hyprland.lua.bak /usr/share/sddm/hypr/hyprland.lua
        else
            run sudo rm -f /usr/share/sddm/hypr/hyprland.lua
        fi
        grep -qsE '^# Local SDDM settings' /etc/sddm.conf && run sudo rm -f /etc/sddm.conf
        # the settings files sddm/install.sh set aside, oldest first, where their place is free
        local set_aside file
        for set_aside in /etc/sddm.hyprdori-backup/*/; do
            [[ -d $set_aside ]] || continue
            for file in "$set_aside"* "$set_aside".[!.]*; do
                [[ -e $file ]] || continue
                if [[ ${file##*/} == sddm.conf ]]; then
                    [[ -e /etc/sddm.conf ]] || run sudo mv "$file" /etc/sddm.conf
                else
                    [[ -e /etc/sddm.conf.d/${file##*/} ]] || run sudo mv "$file" /etc/sddm.conf.d/
                fi
            done
        done
        [[ -d /etc/sddm.hyprdori-backup ]] && run sudo rm -rf /etc/sddm.hyprdori-backup
        # the login screen SDDM took the place of comes back
        local unit
        while read -r unit; do
            [[ -n $unit ]] || continue
            run sudo systemctl disable sddm.service
            run sudo systemctl enable "$unit"
            echo "$unit is the login screen again"
        done < <(logged disable | head -1)
        grep -q . < <(logged disable) || note "SDDM stays the login screen, in its own look (removing the sddm package, offered below, leaves the console)."
    fi

    # --- Hyprdori's other system files ------------------------------------------------------------
    step "System files"
    grep -qs '^InhibitDelayMaxSec=15$' /etc/systemd/logind.conf.d/20-inhibit-delay.conf &&
        run sudo rm -f /etc/systemd/logind.conf.d/20-inhibit-delay.conf
    [[ -e /etc/modprobe.d/hyprdori-iwlwifi.conf ]] && run sudo rm -f /etc/modprobe.d/hyprdori-iwlwifi.conf
    # DNS: NetworkManager writes /etc/resolv.conf again; systemd-resolved off where Hyprdori turned
    # it on
    if [[ -e /etc/systemd/resolved.conf.d/hyprdori-dns.conf || -e /etc/resolv.conf.hyprdori-dns-bak ]]; then
        if grep -qx systemd-resolved.service < <(logged enable); then
            run "$bin/hyprdori-resolved" off --disable
        else
            run "$bin/hyprdori-resolved" off
        fi
    fi
    # the services masked for the hardware's own (power-profiles-daemon, for asusd), back as they were
    local masked
    while read -r masked; do
        [[ -n $masked && $(systemctl is-enabled "$masked" 2>/dev/null) == masked ]] && run sudo systemctl unmask "$masked"
    done < <(logged mask | sort -u)
    if [[ -e /usr/local/bin/browser-theme-policy ]]; then
        run sudo "$bin/hyprdori-browser-theme-setup" --remove
    fi
    # The drop-in folders install.sh made (no package owns them), where nothing else is in them
    local dropins
    for dropins in /etc/sddm.conf.d /etc/systemd/logind.conf.d /etc/systemd/resolved.conf.d; do
        [[ -d $dropins && -z $(ls -A "$dropins" 2>/dev/null) ]] && run sudo rmdir "$dropins"
    done
    # The boot menu: plain, or gone with the kernels back in /boot
    if $menu && $remove_limine; then
        local preset base modules
        for preset in /etc/mkinitcpio.d/*.preset.bak; do
            [[ -e $preset ]] && put_back_preset "${preset%.bak}"
        done
        for modules in /usr/lib/modules/*/pkgbase; do
            base=$(<"$modules")
            run sudo install -m 0644 "${modules%/pkgbase}/vmlinuz" "/boot/vmlinuz-$base"
        done
        local entry
        entry=$(efibootmgr 2>/dev/null | sed -n -E 's/^Boot([0-9A-Fa-f]{4})\*? .*\\EFI\\limine\\BOOTX64\.EFI.*/\1/Ip' | head -1)
        [[ -n $entry ]] && run sudo efibootmgr -q -b "$entry" -B
        run sudo rm -rf "$esp/EFI/limine" "$esp/limine.conf"
        sudo -n grep -qsa Limine "$esp/EFI/BOOT/BOOTX64.EFI" && run sudo rm -f "$esp/EFI/BOOT/BOOTX64.EFI"
        run sudo rm -f /etc/default/limine /etc/mkinitcpio.conf.d/snapshots.conf
        systemctl is-enabled -q limine-snapper-sync.service 2>/dev/null && run sudo systemctl disable limine-snapper-sync.service
        rebuild=true
    fi
    # Limine's own menu back: its presets (each kernel where the preset reads it), its menu
    # files over Hyprdori's, its settings, and the tools that write it
    if $menu && $own_menu; then
        local preset kver modules line orig back
        for preset in /etc/mkinitcpio.d/*.preset.bak; do
            [[ -e $preset ]] || continue
            put_back_preset "${preset%.bak}"
            kver=$(sed -n -E 's/^ALL_kver="?([^"]*)"?$/\1/p' "${preset%.bak}" 2>/dev/null)
            for modules in /usr/lib/modules/*/pkgbase; do
                [[ -n $kver && $(<"$modules") == "$(basename "$preset" .preset.bak)" ]] &&
                    run sudo install -D -m 0644 "${modules%/pkgbase}/vmlinuz" "$kver"
            done
        done
        run sudo rm -f "$esp/limine.conf" "$esp/EFI/limine/wallpaper.png" /etc/default/limine
        local reads_own=false
        for line in "${set_aside[@]}"; do
            read -r orig back <<<"$line"
            { $dry || sudo -n test -e "$back"; } && run sudo mv "$back" "$orig"
            # a menu the Limine in EFI/limine reads: next to it, or at the ESP's top
            case $orig in "$esp/EFI/limine/limine.conf" | "$esp/limine.conf" | "$esp/limine/limine.conf") reads_own=true ;; esac
        done
        # Hyprdori's Limine beside the own one (archinstall's in EFI/BOOT, say): first in the boot
        # order, it would find no menu. Its folder and boot entry go, as far as they're Hyprdori's
        # (the record; machines installed before it: both, when it doesn't read the own menu)
        if ! $reads_own; then
            local efi_folder=added efi_entry=added entry recorded
            recorded=$(logged limine-efi | tail -1)
            [[ -n $recorded ]] && read -r efi_folder efi_entry <<<"$recorded"
            [[ $efi_folder == added ]] && run sudo rm -rf "$esp/EFI/limine"
            if [[ $efi_entry == added ]]; then
                entry=$(efibootmgr 2>/dev/null | sed -n -E 's/^Boot([0-9A-Fa-f]{4})\*? .*\\EFI\\limine\\BOOTX64\.EFI.*/\1/Ip' | head -1)
                [[ -n $entry ]] && run sudo efibootmgr -q -b "$entry" -B
            fi
        fi
        if ((${#tools[@]})); then
            run paru -S --needed --noconfirm --skipreview "${tools[@]}" || note "Not installed again: ${tools[*]} (paru -S)"
        fi
        rebuild=true
    fi
    if $rebuild; then
        echo "Building the initramfs again"
        run sudo mkinitcpio -P
    fi
    if $menu && { $remove_limine || $own_menu; } && [[ -n $kernels && $kernels != /boot ]]; then
        run sudo rm -rf "$kernels"
    fi
    if $menu && $own_menu; then
        note "Limine's own menu is back: check it lists the kernels before rebooting."
    elif $menu && $remove_limine; then
        note "Limine is gone: check that ${others[*]}'s menu lists the kernels in /boot before rebooting."
    elif $menu; then
        run sudo "$hyprdori/limine/install.sh" --plain
    fi
    $delete_snapshots && run sudo snapper -c root delete-config
    run sudo rm -rf /var/lib/hyprdori

    # --- The home folder --------------------------------------------------------------------------
    step "Home folder"
    run systemctl --user disable --now hyprdori-update-check.timer
    # systemd's record of its last run goes with it
    local stamps=${XDG_DATA_HOME:-$HOME/.local/share}/systemd/timers
    run rm -f "$stamps/stamp-hyprdori-update-check.timer"
    if pacman -Q hyprdori-asus-numberpad &>/dev/null; then
        run systemctl --user disable --now hyprdori-asus-numberpad.service
    fi
    # Theme files rendered outside the repo, where they're still what the theme made
    local rendered rendered_dirs=()
    while IFS= read -r rendered; do
        run rm -f "$rendered"
        rendered_dirs+=("${rendered%/*}")
    done < <(PYTHONDONTWRITEBYTECODE=1 python3 -I - "$hyprdori" <<'PY'
import sys
from pathlib import Path
repo = Path(sys.argv[1]).resolve()
sys.path.insert(0, str(repo / "local/.local/lib/hyprdori"))
try:
    import theme_render
except Exception:
    sys.exit()
current = Path.home() / ".config/theme/current"
for name, dests in theme_render.EXTRA_DESTINATIONS.items():
    for dest in dests if isinstance(dests, list) else [dests]:
        real = dest.resolve()
        if str(dest).startswith("/var/lib/") or real.is_relative_to(repo) or not real.is_file():
            continue
        made = current / name
        if made.is_file() and made.read_bytes() == real.read_bytes():
            print(dest)
starship = Path.home() / ".config/starship.toml"
if starship.is_file() and (Path.home() / ".config/starship/base.toml").resolve().is_relative_to(repo):
    print(starship)
PY
    )
    # Firefox's and Thunderbird's profiles: the links to the theme's stylesheet and Hyprdori's
    # block in user.js (hyprdori-mozilla-theme); a profile's own files stay
    run "$bin/hyprdori-mozilla-theme" --remove
    # Obsidian's vaults: the Hyprdori theme Hyprdori wrote (hyprdori-obsidian-theme)
    run "$bin/hyprdori-obsidian-theme" --remove
    # The links
    run stow -D -d "$hyprdori" -t "$HOME" "${packages[@]}"
    echo "Unlinked: ${packages[*]}"
    # What was in the way of the links, back where it was (oldest first: from before Hyprdori),
    # where nothing is in its place. A folder install.sh moved whole (listed in BACKUP.whole)
    # comes back whole, or stays in the backup when something is in its place; Neovim's plugins
    # and cache made for Hyprdori's config give way to the user's own
    if $put_back; then
        for back in "${backups[@]}"; do
            whole=()
            [[ -f $back.whole ]] && mapfile -t whole <"$back.whole"
            for rel in "${whole[@]}"; do
                [[ -e $back/$rel ]] || continue
                if [[ -e $HOME/$rel || -L $HOME/$rel ]]; then
                    case $rel in
                        .local/share/nvim | .cache/nvim) run rm -rf "$HOME/$rel" ;;
                        *) continue ;;
                    esac
                fi
                run mkdir -p "$(dirname "$HOME/$rel")"
                run mv "$back/$rel" "$HOME/$rel"
            done
            while IFS= read -r -d '' rel; do
                [[ -e $HOME/$rel || -L $HOME/$rel ]] && continue
                inside=false
                for folder in "${whole[@]}"; do [[ $rel == "$folder"/* ]] && inside=true; done
                $inside && continue
                run mkdir -p "$(dirname "$HOME/$rel")"
                run mv "$back/$rel" "$HOME/$rel"
            done < <(cd "$back" && find . \( -type f -o -type l \) -printf '%P\0')
            [[ -f $back.whole ]] && run rm -f "$back.whole"
        done
        run find "$HOME/.hyprdori-backup" -depth -type d -empty -delete
    fi
    # What opens what, when install.sh made the file and it's still as it was: the repo's, with the
    # browser picked at install in place of chromium.desktop, or without its lines for none
    local browser='' change='s/^//'
    read -r browser < <(logged browser) || true
    case $browser in
        '') ;;
        none) change='/=chromium\.desktop$/d' ;;
        *) change="s/=chromium\.desktop$/=$browser/" ;;
    esac
    if grep -qx "$HOME/.config/mimeapps.list" < <(logged file) &&
        cmp -s "$HOME/.config/mimeapps.list" <(sed "$change" "$hyprdori/packages/mimeapps.list"); then
        run rm -f "$HOME/.config/mimeapps.list"
    fi
    # The login shell from before
    [[ -n $shell ]] && run sudo chsh -s "$shell" "$USER"
    # Hyprdori's backgrounds: each theme's own and live wallpapers' converted copies, made again by
    # a new install, and the copies of pictures set from elsewhere (added/, whose originals stay;
    # the folders in backgrounds.json are the user's, never touched)
    run rm -rf "${XDG_DATA_HOME:-$HOME/.local/share}/hyprdori"
    # The machine's own Hyprland settings (~/.config/hypr/user) are in the clone when
    # ~/.config/hypr was a link to it, which went with the links above
    if $delete_state; then
        # The shell first (its restarter, then itself): still running, it writes its settings back
        # after they're deleted. The bar's config is already unlinked.
        run pkill -u "$USER" -f 'bin/hyprdori-shell' || true
        run pkill -u "$USER" -x qs || true
        if ! $dry; then
            for _ in {1..30}; do
                pgrep -u "$USER" -x qs >/dev/null || break
                sleep 0.1
            done
        fi
        run rm -rf "$HOME/.config/hyprdori" "$HOME/.local/state/hyprdori" "$HOME/.local/state/quickshell" "$HOME/.local/state/wallpaper" \
            "$HOME/.config/hypr/user" "$hyprdori/hypr/.config/hypr/user"
    fi
    # zsh's cache, Hyprdori's zsh config's own: its tools' init scripts, links to the plugins
    run rm -rf "${XDG_CACHE_HOME:-$HOME/.cache}/zsh"
    # herdr's plugins, installed for Hyprdori's herdr config; kept where a config of one's own came
    # back
    if [[ ! -e $HOME/.config/herdr/config.toml ]]; then
        run rm -rf "$HOME/.config/herdr/plugins" "$HOME/.config/herdr/plugins.json" "$HOME/.config/herdr/.plugins.lock"
    fi
    # The folders the links and theme files went into, where nothing is left in them, and their
    # parents up to ~/.config, ~/.local/share and the like, which always stay
    local -a made=("${rendered_dirs[@]}" "$HOME/.config/systemd/user/timers.target.wants" "$stamps")
    local package rel dir
    for package in "${packages[@]}"; do
        while IFS= read -r -d '' rel; do
            made+=("$HOME/$rel")
        done < <(cd "$hyprdori/$package" && find . -mindepth 1 -type d -printf '%P\0')
    done
    while IFS= read -r dir; do
        # from the nearest one still there (systemctl removes an emptied .wants folder itself)
        while [[ $dir == "$HOME"/?* && ! -e $dir && ! -L $dir ]]; do
            dir=${dir%/*}
        done
        while [[ $dir == "$HOME"/?* && -d $dir && ! -L $dir && -z $(ls -A "$dir" 2>/dev/null) ]]; do
            case $dir in
                "$HOME"/.config | "$HOME"/.local | "$HOME"/.local/share | "$HOME"/.local/state | "$HOME"/.cache | "$HOME"/.src) break ;;
            esac
            run rmdir "$dir"
            $dry && break
            dir=${dir%/*}
        done
    done < <(printf '%s\n' "${made[@]}" | awk '{ print gsub("/", "/") "\t" $0 }' | sort -rn | cut -f2- | uniq)

    # --- Packages ---------------------------------------------------------------------------------
    step "Packages"
    # pacman leaves out what other packages still need ("removing ... from target list")
    # Cardwire: back to Hybrid and stopped first, so no GPU stays hidden and the service leaves no
    # link behind
    local cardwire=false
    $remove_pkgs && [[ " ${pkgs[*]} " == *" cardwire "* ]] && cardwire=true
    if $cardwire; then
        run cardwire set hybrid
        run sudo systemctl disable --now cardwired.service
    fi
    if $remove_pkgs; then
        $dry || settle_terminal
        $numberpad && { run sudo pacman -Rns --noconfirm hyprdori-asus-numberpad || note "Kept the NumberPad's driver."; }
        ((${#pkgs[@]})) && { run sudo pacman -Rnsu --noconfirm "${pkgs[@]}" || note "Kept the packages."; }
    fi
    # What Cardwire wrote (its settings and state), and the repo it came from, once it's gone
    if $cardwire && { $dry || ! pacman -Q cardwire &>/dev/null; }; then
        run sudo rm -rf /etc/cardwire /var/lib/cardwire
        grep -qx ogc < <(logged repo) && run "$bin/hyprdori-ogc" remove
    fi
    # SDDM removed with them while still the login screen: its link goes too, so the boot reaches
    # the console without a failed unit
    local dm_link=/etc/systemd/system/display-manager.service
    if ! $dry && [[ -L $dm_link && ! -e $dm_link ]]; then
        run sudo rm -f "$dm_link"
        echo "No login screen: log in on the console"
    fi
    $remove_apps && run sudo flatpak uninstall -y "${apps[@]}"
    run sudo rm -rf /etc/hyprdori

    # --- The repo ---------------------------------------------------------------------------------
    step "Done"
    $delete_repo && run rm -rf "$hyprdori"
    if $dry; then
        exec >&3 2>&3
        echo "Nothing was changed. The details (every change it would make): less -R $report"
    else
        echo "Reboot to finish."
    fi
}

main "$@"
