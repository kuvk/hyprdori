#!/usr/bin/env bash
# Sets up Hyprdori on an Arch install. Run it as the user, not root (it asks for sudo) after the
# first boot, from a console or any session, with the network up; boot.sh clones the repo to
# ~/.src/hyprdori and runs it:
#
#   curl -fsSL https://raw.githubusercontent.com/kuvk/hyprdori/main/boot.sh | bash
#
# Expects only what [base] in packages/system.conf lists, and a user with sudo. Any boot loader,
# login screen, file system and drive layout, encrypted or not: Hyprdori's boot menu (Limine),
# boot splash (Plymouth) and login screen (SDDM) are each asked about, on by default where
# nothing else is in their place. Safe to run again: each step skips what's already done. What it
# changes outside the home folder and what it installs is written to /etc/hyprdori/install.log,
# which uninstall.sh reads.
#
# Steps: pacman.conf (multilib), mirrors (reflector), config links (stow; configs in the way go
# to ~/.hyprdori-backup, an app's folder whole), packages (packages/*.conf by detected hardware and answers), Flatpak,
# services (and on ASUS laptops the NVIDIA card's power settings, and the NumberPad's driver where
# the touchpad has one), zsh, the theme (and the login screen, with autologin if chosen),
# snapshots on a btrfs root (snapper), then boot: the initramfs, the splash, the menu and its
# kernel options.
#
#   install.sh --dry-run   what an install would do on this machine, and nothing done: the same
#                          questions (their defaults, when not run in a terminal) and summary,
#                          with the configs that would move aside; the hardware found, the
#                          packages not installed yet, the services and what the boot step would
#                          find go to a file in /tmp it names. No password.

# -h, --help: the comment above, then nothing else runs
case ${1:-} in -h | --help)
    awk 'NR > 1 && /^#/ { sub(/^# ?/, ""); print; next } NR > 1 { exit }' "$0"; exit 0
    ;;
esac
set -euo pipefail
# Ctrl+C stops it here. paru and pacman catch it and exit with an error, which bash would
# otherwise take for a failed step and go on to the next one
stopped() {
    printf '\n\e[33m%s\e[0m\n' "Stopped (Ctrl+C): the steps after this one didn't run. Running install.sh again goes on from where it stopped."
    exit 130
}
trap stopped INT
dry=false
for arg; do
    case $arg in
        --dry-run) dry=true ;;
        *)
            echo "install.sh: unknown option '$arg'; nothing done" >&2
            echo "usage: $0 [--dry-run | --help]" >&2; exit 1
            ;;
    esac
done

hyprdori=$(dirname "$(readlink -f "$0")")
# Not stowed; hyprdori-update's Links step has the same list (hyprdori-check compares them)
not_stowed=(docs limine migrations packages plymouth sddm)
# Folders others write into, made real before linking, so stow links the files in them rather
# than the whole folder into the repo, where whatever is saved there would land: ~/.local/bin
# holds the user's own commands beside Hyprdori's, systemd keeps its timers' state next to the
# user units, hyprdori-webapp writes web apps' entries, herdr its sessions, plugins and logs, and
# ~/.local/lib is where pip and others put their own (Hyprdori's is lib/hyprdori, the commands'
# shared parts). On a fresh install they don't exist yet; existing ones are left as they are.
# hyprdori-update's Links step has the same list (hyprdori-check compares them)
real_dirs=(.config/herdr .local/bin .local/lib .local/share/applications .local/share/systemd/user)
packages=()
for dir in "$hyprdori"/*/; do
    name=$(basename "$dir")
    [[ " ${not_stowed[*]} " == *" $name "* ]] || packages+=("$name")
done

step() { printf '\n\e[1;34m==> %s\e[0m\n' "$1"; }
note() { printf '\e[33m%s\e[0m\n' "$1"; }
# ask "question" y|n: the default is what Enter picks
ask() {
    local answer hint="[y/N]"
    [[ $2 == y ]] && hint="[Y/n]"
    if $dry && [[ ! -t 0 ]]; then
        echo "$1 $hint $2"
        [[ $2 == y ]]
        return
    fi
    read -r -p "$1 $hint " answer </dev/tty
    [[ ${answer:-$2} =~ ^[yY] ]]
}
# The questions' look: "==> TITLE", the packages in rows, then notes ("* NOTE"; a line break in
# one indents what follows). Every question's wording is in the calls below "Questions"
wrap=$(($(tput cols 2>/dev/null || echo 100) - 8))
((wrap > 88)) && wrap=88
block() {
    local title=$1 pkgs=$2 line
    shift 2
    step "$title"
    if [[ -n $pkgs ]]; then
        echo
        rows "    " "$pkgs"
    fi
    (($#)) && echo
    for line; do printf '%s\n' "$line" | sed '1s/^/* /; 2,$s/^/  /'; done
    return 0
}
# offer TITLE y|n PACKAGES [NOTE...]: one question, all or nothing, and what was answered
offer() {
    local title=$1 default=$2 pkgs=$3
    shift 3
    block "$title" "$pkgs" "$@"
    if ask "Install?" "$default"; then
        rows "-> " "Installing $pkgs."
        return 0
    fi
    echo "-> Skipped."
    return 1
}
# rows PREFIX TEXT: TEXT wrapped as the packages are, the first row after PREFIX, the rest under it
rows() {
    fold -s -w "$wrap" <<<"$2" |
        awk -v first="$1" '{ sub(/ +$/, "") } NR == 1 { print first $0; gsub(/./, " ", first); next } { print first $0 }'
}
# A name as the lists show it, without the packaging's suffix (brave-bin: brave)
shown() { sed -E 's/-(bin|git|fresh)$//' <<<"$1"; }
# choose SECTION TITLE DEFAULT [NOTE...]: the names of a section of apps.conf as a numbered list,
# with what goes with each ("+ ...", the section named after it), and which ones to install. The
# ones typed go to picks, in the order typed. Enter picks the ones installed already, or where
# none is, DEFAULT (a name, all or none)
picks=()
choose() {
    local section=$1 title=$2 default=$3 names=() labels=() preset=() taken=() said=() answer='' name label with i
    shift 3
    while read -r name; do
        names+=("$name")
        label=$(shown "$name")
        with=$(list "$name" | xargs)
        [[ -n $with ]] && label+=" (+ $with)"
        if pacman -Q "$name" &>/dev/null; then
            preset+=("${#names[@]}")
            label+=" (installed)"
        fi
        labels+=("$label")
    done < <(list "$section")
    ((${#names[@]})) || return 0
    if ((${#preset[@]} == 0)); then
        for i in "${!names[@]}"; do
            [[ $default == all || $default == "${names[i]}" ]] && preset+=($((i + 1)))
        done
    fi
    default=${preset[*]:-n}
    ((${#preset[@]} > 1 && ${#preset[@]} == ${#names[@]})) && default=a
    block "$title" ""
    echo
    for i in "${!names[@]}"; do printf '    %d) %s\n' $((i + 1)) "${labels[i]}"; done
    echo
    for label; do printf '%s\n' "$label" | sed '1s/^/* /; 2,$s/^/  /'; done
    echo "Numbers (1 3), a for all, n for none."
    while true; do
        if $dry && [[ ! -t 0 ]]; then
            echo "Install? [$default] $default"
        else
            read -r -p "Install? [$default] " answer </dev/tty
        fi
        answer=${answer:-$default}
        taken=()
        case ${answer,,} in
            a | all) taken=("${names[@]}") ;;
            n | none) ;;
            *)
                for i in ${answer//[!0-9]/ }; do
                    i=$((10#$i))
                    ((i >= 1 && i <= ${#names[@]})) || {
                        taken=()
                        break
                    }
                    [[ " ${taken[*]} " == *" ${names[i - 1]} "* ]] || taken+=("${names[i - 1]}")
                done
                # nothing usable typed: asked again
                ((${#taken[@]})) || {
                    note "Numbers from 1 to ${#names[@]}, a or n."
                    answer=''
                    continue
                }
                ;;
        esac
        break
    done
    picks+=("${taken[@]}")
    for name in "${taken[@]}"; do
        said+=("$(shown "$name")")
        while read -r with; do said+=("$(shown "$with")"); done < <(list "$name")
    done
    rows "-> " "${said[*]:-none}"
}
# The package files: a section is named after what installs it (a list, a boot part, or several
# joined by "+" that must all be chosen), one name a line under it
package_files=("$hyprdori/packages/system.conf" "$hyprdori/packages/apps.conf")
# Every name in them after its section ("section name" a line each); comments and blank lines
# dropped
entries() {
    awk '{ sub(/#.*/, ""); gsub(/[[:space:]]/, "") }
        /^\[.+\]$/ { section = substr($0, 2, length($0) - 2); next }
        $0 != "" && section != "" { print section, $0 }' "${package_files[@]}"
}
# The names of one section
list() { entries | awk -v s="$1" '$1 == s { print $2 }'; }
# A Flathub app ID (com.example.App: two dots or more), as against a package's name
is_flathub() { [[ $1 =~ ^[A-Za-z][A-Za-z0-9_-]*(\.[A-Za-z0-9_-]+){2,}$ ]]; }
# What's in the way of the links, as paths under the home folder, each ended by a NUL. An app's
# config (its folder in ~/.config, or a file of the home folder or ~/.config) goes whole, so
# the user's own moves aside in one piece and comes back so; with Neovim's, its plugins and
# cache (its state, the undo history and marks, stays: it's about files, not the config). In
# ~/.local, the real_dirs and a folder an earlier install linked into, only the files Hyprdori
# brings
whole_data=(.local/share/nvim .cache/nvim)
in_the_way() {
    local name file rel unit target link
    local -A seen=()
    for name in "${packages[@]}"; do
        while IFS= read -r -d '' file; do
            rel=${file#"$hyprdori/$name/"}
            # only an app's folder in ~/.config goes whole; any other path, file by file
            case $rel in
                .config/*/*)
                    unit=${rel#.config/}
                    unit=.config/${unit%%/*}
                    ;;
                *) unit=$rel ;;
            esac
            [[ " ${real_dirs[*]} " == *" $unit "* ]] && unit=$rel
            if [[ $unit != "$rel" && -z ${seen[$unit]:-} ]]; then
                seen[$unit]=files
                target=$HOME/$unit
                if [[ ! -e $target && ! -L $target ]] || [[ $(readlink -f "$target") == "$hyprdori/$name/$unit" ]]; then
                    seen[$unit]=clear
                elif [[ ! -d $target || -L $target ]]; then
                    seen[$unit]=moved
                    printf '%s\0' "$unit"
                else
                    while IFS= read -r -d '' link; do
                        [[ $(readlink -f "$link") == "$hyprdori"/* ]] && break
                    done < <(find "$target" -type l -print0 2>/dev/null)
                    if [[ $(readlink -f "${link:-/}") != "$hyprdori"/* ]]; then
                        seen[$unit]=moved
                        printf '%s\0' "$unit"
                        if [[ $unit == .config/nvim ]]; then
                            for link in "${whole_data[@]}"; do
                                [[ -e $HOME/$link ]] && printf '%s\0' "$link"
                            done
                        fi
                    fi
                    link=
                fi
            fi
            [[ $unit != "$rel" && ${seen[$unit]} != files ]] && continue
            target="$HOME/$rel"
            [[ -e $target || -L $target ]] || continue
            [[ $(readlink -f "$target") == "$file" ]] && continue
            printf '%s\0' "$rel"
        done < <(find "$hyprdori/$name" \( -type f -o -type l \) -print0)
    done
}
# The sections picked from name by name (choose), in the order they're asked
pick_lists=(browsers email music git-tools office image-editor sharing extras)
# The names picked from those, and the names of the sections whose lists, boot parts and picked
# apps ([spotify-launcher]) are all chosen. With "needed", only the sections of needed_lists
chosen_names() {
    local chosen=" ${groups[*]} ${parts[*]} ${picks[*]} " section name part ok need=()
    while read -r section name; do
        if [[ " ${pick_lists[*]} " == *" $section "* ]]; then
            [[ ${1:-} != needed && " ${picks[*]} " == *" $name "* ]] && echo "$name"
            continue
        fi
        [[ ${1:-} == needed && " ${needed_lists[*]} " != *" $section "* ]] && continue
        ok=true
        IFS=+ read -ra need <<<"$section"
        for part in "${need[@]}"; do [[ $chosen == *" $part "* ]] || ok=false; done
        $ok && echo "$name"
    done < <(entries)
    return 0
}
# Every package of the chosen sections, once each. A section may name Flathub apps next to
# packages ([gaming]): those are wanted_flatpaks'
wanted_packages() {
    local name
    chosen_names | while read -r name; do is_flathub "$name" || echo "$name"; done | sort -u
}
# The packages the config can't do without: [core], the lists the hardware picked (the GPU's
# driver, a virtual machine's agent) and the chosen boot parts' own. Without one of them the
# install stops after the packages; what was picked or asked about ([music], [gaming], ...)
# and those of several parts ([menu+snapshots]) only say what failed.
needed_lists=(core guest nvidia intel amd hybrid menu splash login)
needed_packages() {
    local name
    chosen_names needed | while read -r name; do is_flathub "$name" || echo "$name"; done | sort -u
}
# The launcher entry of the first browser picked that installed: the one in its package that opens
# web links (the one Hyprdori's table of browsers names, where a package has several)
first_browser() {
    local name entries=() entry
    for name in "${picks[@]}"; do
        grep -qx "$name" < <(list browsers) || continue
        mapfile -t entries < <(pacman -Qlq "$name" 2>/dev/null | grep '/applications/.*\.desktop$' |
            xargs -r grep -l 'x-scheme-handler/https' | xargs -r -n1 basename)
        ((${#entries[@]})) || continue
        for entry in "${entries[@]}"; do
            grep -qw -- "$entry" "$hyprdori/local/.local/lib/hyprdori/browsers" && {
                echo "$entry"; return
            }
        done
        echo "${entries[0]}"
        return
    done
}
# What this changes outside the home folder, and what it installs, a line each, so uninstall.sh
# undoes exactly that (and offers to remove exactly those packages)
ledger=/etc/hyprdori/install.log
record() {
    $dry && return 0
    printf '%s %s\n' "$(date +%F)" "$*" | sudo tee -a "$ledger" >/dev/null
}
# A file on the ESP or in /boot, which may be readable by root only
on_esp() { [[ -e $1 ]] || { ! $dry && sudo test -e "$1"; } 2>/dev/null; }
# Every Flathub app of the chosen sections ([gaming])
wanted_flatpaks() {
    local name
    chosen_names | while read -r name; do is_flathub "$name" && echo "$name"; done | sort -u
}
# The system services enabled for the chosen lists
services_for() {
    local services=(NetworkManager bluetooth fstrim.timer)
    # On an ASUS laptop asusd sets the power mode, and power-profiles-daemon is masked instead
    [[ " ${groups[*]} " == *" laptop "* ]] || services+=(power-profiles-daemon)
    [[ $login == sddm ]] && services+=(sddm)
    if [[ " ${groups[*]} " == *" nvidia "* ]]; then
        services+=(nvidia-suspend nvidia-hibernate nvidia-resume)
        $laptop && services+=(nvidia-powerd)
    fi
    [[ " ${groups[*]} " == *" desktop "* ]] && services+=(coolercontrold)
    [[ " ${groups[*]} " == *" graphics-modes "* ]] && services+=(cardwired)
    $guest && services+=(qemu-guest-agent spice-vdagentd)
    [[ " ${groups[*]} " == *" vm "* ]] && services+=(libvirtd docker.socket)
    printf '%s\n' "${services[@]}"
}
# --dry-run: what the steps below would find and do, from what was answered; nothing is changed
dry_report() {
    local names=() missing=() rel
    step "Hardware"
    echo "Graphics: ${gpus[*]:-none found}; the boot screen's: ${boot_gpu:-unknown}${boot_driver:+ ($boot_driver)}"
    echo "Laptop: $laptop; ASUS laptop: $asus_laptop; virtual machine: $guest"
    echo "Root: $(findmnt -no FSTYPE /); encrypted drives in the initramfs: $encrypted"
    step "pacman.conf"
    grep -q '^#\[multilib\]$' /etc/pacman.conf && echo "multilib would be turned on" || echo "multilib is on already"
    [[ " ${groups[*]} " == *" graphics-modes "* ]] && ! grep -q '^\[ogc\]' /etc/pacman.conf &&
        echo "[ogc] would be added at the end, with its key, for Cardwire (hyprdori-ogc add)"
    step "Mirrors"
    [[ -f /etc/pacman.d/mirrorlist.bak ]] && echo "Ranked before; left as they are" || echo "Would be ranked with reflector"
    step "Links"
    echo "Would link: ${packages[*]}"
    for own in hyprdori-default.lua hyprdori-game.lua; do
        [[ -e $HOME/.config/hypr/user/$own ]] || echo "Would make ~/.config/hypr/user/$own (from user-templates/, all commented out)"
    done
    while IFS= read -r -d '' rel; do names+=("$rel"); done < <(in_the_way)
    if ((${#names[@]})); then
        echo "${#names[@]} config(s) in the way would move to ~/.hyprdori-backup (folders whole):"
        printf '  ~/%s\n' "${names[@]}"
    else
        echo "Nothing in the way."
    fi
    step "Packages"
    command -v paru >/dev/null || echo "paru would be built from the AUR"
    mapfile -t names < <(wanted_packages)
    mapfile -t missing < <(comm -23 <(printf '%s\n' "${names[@]}") <(pacman -Qq | sort -u))
    echo "${#names[@]} in the chosen lists, ${#missing[@]} not installed${missing:+:}"
    ((${#missing[@]})) && printf '%s\n' "${missing[@]}" | column -c "$(tput cols 2>/dev/null || echo 100)" | sed 's/^/  /'
    mapfile -t missing < <(comm -12 <(printf '%s\n' "${missing[@]}") <(needed_packages))
    ((${#missing[@]})) && echo "Needed (the install stops after the packages while one is missing): ${missing[*]}"
    mapfile -t names < <(wanted_flatpaks)
    if ((${#names[@]})); then
        step "Flatpak"
        echo "Would install from Flathub: ${names[*]}"
    fi
    step "Services"
    mapfile -t names < <(services_for)
    echo "Would enable: ${names[*]}, and the weekly update check"
    [[ " ${groups[*]} " == *" laptop "* && $(systemctl is-enabled power-profiles-daemon 2>/dev/null) != masked ]] &&
        echo "Would mask power-profiles-daemon (asusd sets the power mode)"
    $nvidia_power && echo "Would build and install the NVIDIA card's power settings (hyprdori-nvidia-power install)"
    [[ " ${groups[*]} " == *" graphics-modes "* ]] &&
        echo "Would start cardwired (in Hybrid)$(has_gpu 0x10de && echo ", and hide the NVIDIA card's own device files in Eco too (experimental-nvidia-block)")"
    $laptop && "$hw" intel-wifi && [[ ! -e /etc/modprobe.d/hyprdori-iwlwifi.conf ]] &&
        echo "Would turn on the Intel Wi-Fi's power saving (/etc/modprobe.d/hyprdori-iwlwifi.conf)"
    $numberpad && echo "Would build and install the NumberPad's driver (hyprdori-numberpad install)"
    "$hyprdori/local/.local/bin/hyprdori-resolved" status &>/dev/null ||
        echo "Would send DNS through systemd-resolved, encrypted where the server has it (hyprdori-resolved on)"
    [[ $login == sddm && -n $dm && $dm != sddm ]] && echo "Would turn off $dm (SDDM takes its place)"
    step "Snapshots"
    if $snapshots; then
        echo "snapper for /, the newest 5 update snapshots kept$($menu && echo ", in the boot menu")"
    else
        echo "None."
    fi
    step "Boot"
    echo "ESP: ${esp_at:-none found}; other boot loaders: ${other_loaders[*]:-none found}; login screen: ${dm:-none}"
    echo "Login screen: $(case $login in sddm) echo "Hyprdori's (SDDM)" ;; kept) echo "$dm, as it is" ;; *) echo "none (Hyprland started from the console)" ;; esac)"
    echo "Boot splash: $($splash && echo "Plymouth, its hook in the initramfs" || echo none)"
    if $menu; then
        echo "Boot menu: Limine on the ESP at $esp_at, $([[ $kernels == /boot ]] && echo "the kernels where they are (/boot)" || echo "kernels and images moved to $kernels"), the kernel options in /etc/kernel/cmdline"
        ((${#own_confs[@]})) && echo "Limine's own menu set aside for uninstall.sh: ${own_confs[*]}${hooks:+; removed: ${hooks[*]}}"
        [[ -e /etc/hyprdori/limine-entries.conf ]] ||
            echo "Would make /etc/hyprdori/limine-entries.conf (other systems' boot entries; only comments)"
    else
        echo "Boot menu: left as it is${other_loaders:+ (${other_loaders[*]})}$($splash && echo "; the splash's kernel options are printed, to add to it")"
    fi
}

# --- Checks -------------------------------------------------------------------------------------
((EUID != 0)) || {
    echo "Run this as yourself, not root: it asks for sudo when needed." >&2; exit 1
}
[[ -f /etc/arch-release ]] || {
    echo "This is for Arch Linux." >&2; exit 1
}
missing=()
while read -r pkg; do pacman -Q "$pkg" &>/dev/null || missing+=("$pkg"); done < <(list base)
if ((${#missing[@]})); then
    echo "The Arch install is missing ${missing[*]} ([base] in packages/system.conf): sudo pacman -S ${missing[*]}, then run this again." >&2
    exit 1
fi
curl -fsI --max-time 10 https://archlinux.org >/dev/null || {
    echo "No internet connection." >&2; exit 1
}
# Everything it prints goes to a log too, for after: a console has no scrollback. It runs again
# under script, which keeps the terminal, so pacman still shows its progress (less -R reads it)
logs=${XDG_STATE_HOME:-$HOME/.local/state}/hyprdori/logs
if ! $dry && [[ -z ${HYPRDORI_INSTALL_LOG:-} && -t 0 && -t 1 ]] && command -v script >/dev/null; then
    mkdir -p "$logs"
    HYPRDORI_INSTALL_LOG=$logs/install-$(date +%F_%H-%M-%S).log
    export HYPRDORI_INSTALL_LOG
    # script runs the command with $SHELL: bash for the quoting, the login shell's name kept
    exec env SHELL=/bin/bash script -qefc \
        "SHELL=$(printf %q "${SHELL:-/bin/bash}") exec $(printf '%q ' "$0" "$@")" "$HYPRDORI_INSTALL_LOG"
fi
# The AUR packages' build files (PKGBUILD and the rest paru would show for review) go next to it
pkgbuilds=${HYPRDORI_INSTALL_LOG:-$logs/install-$(date +%F_%H-%M-%S).log}
pkgbuilds=${pkgbuilds%.log}-pkgbuilds
# Over an existing setup the configs move aside: said before anything is asked or changed
if ! $dry; then
    printf '\n\e[1;33m%s\e[0m\n' "WARNING"
    echo "Hyprdori is made for a fresh Arch install. Installed over an existing setup, it moves
your configs for the apps it sets up to ~/.hyprdori-backup (uninstall.sh puts them back),
and things may not work as on a fresh install. Try it in a VM first, and run
install.sh --dry-run to see what would be moved."
    ask "Continue?" y || {
        echo "Nothing installed."; exit 0
    }
fi
# awake while it runs (on battery it asks first), then the password once: sudo keeps it until
# the install ends, however long the downloads take
if ! $dry; then
    "$hyprdori/local/.local/bin/hyprdori-awake" $$ "the install" || {
        echo "Nothing installed."; exit 0
    }
    export HYPRDORI_AWAKE_ASKED=1
    "$hyprdori/local/.local/bin/hyprdori-sudo-hold" $$ || {
        echo "No password, nothing installed." >&2; exit 1
    }
    sudo install -d -m 0755 /etc/hyprdori
fi
# What's installed before, so the record names only what this run adds
before=$(mktemp)
pacman -Qq | sort >"$before"
flatpaks_before=$(mktemp)
command -v flatpak >/dev/null && flatpak list --app --columns=application 2>/dev/null | sort >"$flatpaks_before"
trap 'rm -f "$before" "$flatpaks_before"
[[ -n ${HYPRDORI_INSTALL_LOG:-} ]] && printf "\nAll it printed: %s (less -R)\n" "$HYPRDORI_INSTALL_LOG"' EXIT

# --- Hardware -----------------------------------------------------------------------------------
# hyprdori-hw answers what the machine is (from the repo: nothing is linked yet)
hw=$hyprdori/local/.local/bin/hyprdori-hw
gpus=() boot_gpu= boot_driver=
mapfile -t gpus < <("$hw" gpus)
read -r boot_gpu boot_driver < <("$hw" boot-gpu) || true
has_gpu() { [[ " ${gpus[*]} " == *" $1 "* ]]; }
laptop=false asus_laptop=false
"$hw" laptop && laptop=true
"$hw" asus && asus_laptop=true
# Inside a virtual machine (a test install): its GPU's Vulkan, the guest agent, Spice's clipboard
# daemon (spice-vdagentd, enabled too in case udev doesn't start it), and no for the questions
# about real hardware and running VMs
guest=false
"$hw" vm && guest=true

# --- Questions ----------------------------------------------------------------------------------
# Every question is from here to "Continue?", its wording in the calls to offer (y or n after the
# title is what Enter picks), choose and ask. --dry-run shows them all and changes nothing.
groups=(core)
$guest && groups+=(guest)
has_gpu 0x10de && groups+=(nvidia)
has_gpu 0x8086 && groups+=(intel)
has_gpu 0x1002 && groups+=(amd)
# NVIDIA next to another GPU in a laptop: prime-run
"$hw" hybrid && groups+=(hybrid)
# The titles of what was chosen besides the lists picked from, for the summary
chosen=(Core)
block Core "$(list core | xargs)"
gpu_names=() hw_lists=()
has_gpu 0x10de && gpu_names+=(NVIDIA)
has_gpu 0x8086 && gpu_names+=(Intel)
has_gpu 0x1002 && gpu_names+=(AMD)
for sec in nvidia intel amd hybrid; do [[ " ${groups[*]} " == *" $sec "* ]] && hw_lists+=("$sec"); done
found=()
if ((${#hw_lists[@]})); then
    printf -v names '%s, ' "${gpu_names[@]}"
    block "Graphics (found: ${names%, })" "$(for sec in "${hw_lists[@]}"; do list "$sec"; done | xargs)"
    chosen+=("Graphics (${names%, })")
    found+=(graphics)
fi
if $guest; then
    block "Virtual Machine" "$(list guest | xargs)"
    chosen+=("Virtual Machine")
    found+=("the virtual machine's tools")
fi
echo
((${#found[@]})) && echo "* Picked from the hardware found."
echo "* Must be installed for Hyprdori to work."
ask "Install?" y || {
    echo "-> Nothing installed."; exit 0
}
printf -v names ' and %s' "${found[@]}"
echo "-> Installing Hyprdori core${found:+$names}."
if [[ " ${groups[*]} " == *" nvidia "* ]] &&
    offer CUDA n "$(list cuda | xargs)" "GPU computing: DaVinci Resolve, AI tools. Several GB."; then
    groups+=(cuda)
    chosen+=(CUDA)
fi
# Asked on every machine, as not every laptop or desktop needs them; what the hardware suggests
# is the default. The NVIDIA card's power settings (it powers off while unused): a package of
# Hyprdori's own, asus-linux's nvidia-laptop-power-cfg, on an ASUS laptop with an NVIDIA card next
# to another GPU
nvidia_power=false
if offer "ASUS Laptop" "$($asus_laptop && echo y || echo n)" \
    "$(list laptop | xargs)$("$hw" hybrid && echo " nvidia-laptop-power-cfg")" \
    "Tested on ROG Strix G16 G615LR (2025)."; then
    groups+=(laptop)
    chosen+=("ASUS Laptop")
    "$hw" hybrid && nvidia_power=true
fi
# The NumberPad (number keys on the touchpad) of the one ASUS touchpad its driver is set up for
numberpad=false
if [[ " ${groups[*]} " == *" laptop "* ]] && "$hw" numberpad &&
    offer "ASUS NumberPad Driver" y hyprdori-asus-numberpad \
        "Hyprdori patched asus-numberpad-driver (asus-linux-drivers/asus-numberpad-driver),
working on ROG Strix G16 G615LR (2025) touchpad in Hyprland."; then
    numberpad=true
    chosen+=("ASUS NumberPad Driver")
fi
# Eco and Hybrid without a reboot: Cardwire, on a laptop with two GPUs of any maker. It comes from
# [ogc], added for it at the end of pacman.conf (below)
if "$hw" dual-gpu && ! $guest &&
    offer "Graphics Modes" y "$(list graphics-modes | xargs)" \
        "Eco (apps can't use the graphics card, so it sleeps) or Hybrid, switched from the bar,
the Control Center or Settings, without a reboot." \
        "From the [ogc] repo, added to pacman.conf. Tested on ROG Strix G16 G615LR (2025)."; then
    groups+=(graphics-modes)
    chosen+=("Graphics Modes")
fi
if offer "Fan & RGB Control" "$($laptop || $guest && echo n || echo y)" "$(list desktop | xargs)" \
    "Maintainer uses as part of [desktop] packages. Skip if not using."; then
    groups+=(desktop)
    chosen+=("Fan & RGB Control")
fi
choose browsers Browser chromium "The first number typed is the default browser." \
    "Web apps will not be available if at least one Chromium browser is not installed."
choose email Email all "May add additional email clients in the future."
choose music Music all "Choosing all or spotify-launcher installs spicetify-cli, so Hyprdori can style Spotify."
choose git-tools "Git & GitHub" all
choose office "Office & Notes" all "LibreOffice also gives yazi its previews of office files." \
    "Papers is for annotations and forms; zathura stays the default PDF viewer."
choose image-editor "Graphics Editor" all
choose sharing Sharing all
choose extras Extras all "Matrix rain in a terminal. otf-ipafont gives it its katakana chars."
if offer Gaming "$($guest && echo n || echo y)" "$(list gaming | xargs)" \
    "Heroic comes from Flathub, so this also installs flatpak."; then
    groups+=(gaming)
    chosen+=(Gaming)
fi
vm_packages=$(list vm | xargs)
[[ " ${groups[*]} " == *" nvidia "* ]] && vm_packages+=" $(list vm+nvidia | xargs)"
if offer "Virtual Machines & Docker" "$($guest && echo n || echo y)" "$vm_packages" \
    "Adds you to the libvirt group. Docker is used through sudo."; then
    groups+=(vm)
    chosen+=("Virtual Machines & Docker")
fi
# The boot menu, splash and login screen ([menu], [splash], [login] in packages/system.conf):
# each only when chosen, and kept once set up (uninstall.sh removes them). What's there already
# picks the defaults
installed() { "$hyprdori/local/.local/bin/hyprdori-installed" "$1"; }
# The ESP, by its partition type, at /efi, /boot or /boot/efi, and where the menu's kernels go:
# /boot when the ESP is there, else ESP/arch (Limine reads only FAT)
esp_at=$(installed --esp) || esp_at=
kernels=$(installed --kernels) || kernels=
# other boot loaders, by what they leave on the ESP or in /boot. Two Limine menus are Hyprdori's
# to replace: the first-boot one hyprdori-archinstall writes (docs/arch-install.md) and uninstall.sh's
# plain one, each saying so in its first lines; any other is Limine's own (own_confs, on this
# ESP: Hyprdori's menu may take its place)
other_loaders=() own_limine=false own_confs=()
replaceable='install.sh replaces this menu|limine/install.sh --plain'
for dir in /efi /boot /boot/efi; do
    mountpoint -q "$dir" || continue
    on_esp "$dir/EFI/systemd/systemd-bootx64.efi" && other_loaders+=(systemd-boot)
    on_esp "$dir/EFI/refind/refind_x64.efi" && other_loaders+=(rEFInd)
    if ! installed menu; then
        for file in limine.conf limine/limine.conf EFI/limine/limine.conf EFI/BOOT/limine.conf; do
            on_esp "$dir/$file" || continue
            { grep -qsE "$replaceable" "$dir/$file" || { ! $dry && sudo grep -qsE "$replaceable" "$dir/$file"; }; } &&
                continue
            own_limine=true
            [[ $dir == "$esp_at" ]] && own_confs+=("$dir/$file")
        done
    fi
done
# Tools that write Limine's menu at every kernel update, over Hyprdori's: removed when its menu
# takes the place of theirs (uninstall.sh offers them back)
mapfile -t hooks < <(pacman -Qq 2>/dev/null | grep -xE 'limine-(mkinitcpio-hook|entry-tool|dracut-support)(-git)?')
# Room for the kernels on the ESP: about 200 MB each (the kernel, an image with NVIDIA's
# modules), less what's there already; none needed when they're in /boot on it (an image in
# place of a unified kernel image takes about the room the image took)
esp_room=true
if [[ -n $kernels && $kernels != /boot ]]; then
    need_mb=0
    for preset in /etc/mkinitcpio.d/*.preset; do
        [[ -e $preset ]] || continue
        grep -q "^ALL_kver=\"$kernels/" "$preset" || need_mb=$((need_mb + 200))
    done
    free_mb=$(($(df --output=avail -k "$esp_at" | tail -1) / 1024))
    ((free_mb >= need_mb)) || esp_room=false
fi
# GRUB by its menu: in /boot, or on the ESP where archinstall can put it (/boot/efi/grub)
grub_cfg=
for file in /boot/grub/grub.cfg /efi/grub/grub.cfg /boot/efi/grub/grub.cfg; do
    on_esp "$file" && {
        grub_cfg=$file
        other_loaders+=(GRUB); break
    }
done
$own_limine && other_loaders+=(Limine)
mapfile -t other_loaders < <(printf '%s\n' "${other_loaders[@]}" | sed '/^$/d' | sort -u)
# the login screen systemd starts (display-manager.service names it)
dm=$(readlink /etc/systemd/system/display-manager.service 2>/dev/null) || dm=
dm=${dm##*/}
dm=${dm%.service}

parts=()
login=none
sddm_note="Hyprdori's SDDM login screen, in the theme's colors."
if installed login; then
    login=sddm
elif [[ $dm == sddm ]]; then
    login=kept
    offer "Login Screen" y sddm "$sddm_note" "No: SDDM stays as it is." && login=sddm
elif [[ -n $dm ]]; then
    login=kept
    offer "Login Screen" n sddm "$sddm_note" "No: keeps $dm." && login=sddm
elif offer "Login Screen" y sddm "$sddm_note" "No: Hyprland starts from the console."; then
    login=sddm
fi
[[ $login == sddm ]] && parts+=(login)
splash=false
if installed splash; then
    splash=true
elif [[ ! -f /etc/mkinitcpio.conf ]]; then
    note "Boot splash: the initramfs isn't made by mkinitcpio here; no splash."
elif offer "Boot Splash" y plymouth "Hyprdori's Plymouth in the theme's colors, supports encrypted drives."; then
    splash=true
fi
$splash && parts+=(splash)
menu=false
limine_note="Hyprdori's Limine in the theme's colors."
if installed menu; then
    menu=true
elif [[ -z $esp_at ]]; then
    note "Boot menu: no EFI system partition mounted at /efi, /boot or /boot/efi; the boot loader stays as it is."
elif ! $esp_room; then
    note "Boot menu: the ESP at $esp_at has ${free_mb} MB free, ${need_mb} MB needed for the kernels; the boot loader stays as it is."
elif $own_limine && ((${#own_confs[@]} == 0)); then
    note "Boot menu: Limine is set up here with its own menu, on another ESP; it's left as it is."
elif $own_limine; then
    replaced=("$limine_note" "Replaces Limine's menu (${own_confs[*]}); uninstall.sh puts it back.")
    ((${#hooks[@]})) && replaced+=("Removes ${hooks[*]}: it writes the menu at every kernel update.")
    offer "Boot Menu" n "$(list menu | xargs)" "${replaced[@]}" && menu=true
elif ((${#other_loaders[@]})); then
    offer "Boot Menu" n "$(list menu | xargs)" "$limine_note" \
        "Made first in the boot order; ${other_loaders[*]} stays installed." && menu=true
else
    offer "Boot Menu" y "$(list menu | xargs)" "$limine_note" && menu=true
fi
$menu && parts+=(menu)
# A btrfs root laid out as the install guide's (@ and @snapshots): snapshots, also in the boot
# menu when it's Limine
snapshots=false
if "$hw" btrfs; then
    snap_notes=("Snapshots before and after every update$($menu && echo ", bootable from the boot menu").")
    $menu && snap_notes+=("limine-snapper-sync builds for minutes (a ~300 MB download).")
    snap_packages=$(list snapshots | xargs)
    $menu && snap_packages+=" $(list menu+snapshots | xargs)"
    if offer Snapshots y "$snap_packages" "${snap_notes[@]}"; then
        snapshots=true
        groups+=(snapshots)
        parts+=(snapshots)
    fi
fi
# With encrypted drives the disk password already guards the machine, so autologin is the default
encrypted=n
"$hw" encrypted && encrypted=y
autologin=--no-autologin
if [[ $login == sddm ]]; then
    block Autologin "" "Skips the SDDM login screen."
    if ask "Enable?" "$encrypted"; then
        autologin=--autologin
        echo "-> Enabled."
        echo
        note "The keyring (saved browser and app passwords) isn't unlocked by a login: the first app to
use it asks for a keyring password, then every boot. Left empty, it never asks (the encrypted
disk still protects it). Your account's password still unlocks the lock screen and sudo."
    else
        echo "-> Skipped."
    fi
fi

# The presets Hyprdori writes, a kernel and its image in the menu's kernels folder: every one
# not there yet, or with the ESP at /boot (the stock presets' place) only one that builds a
# unified kernel image instead (archinstall can set that up), as Limine's menu boots a kernel
# and its image
needs_preset() {
    if [[ $kernels == /boot ]]; then
        grep -qE '^[[:space:]]*default_uki=' "$1"
    elif grep -q "^ALL_kver=\"$kernels/" "$1"; then
        return 1
    fi
}
presets=()
if $menu; then
    for preset in /etc/mkinitcpio.d/*.preset; do
        [[ -e $preset ]] && needs_preset "$preset" && presets+=("$preset")
    done
fi

block Summary ""
echo
printf -v names '%s, ' "${chosen[@]}"
rows "    " "${names%, }"
echo
# What was picked, then the packages of the boot parts chosen
said=()
for name in "${picks[@]}"; do said+=("$(shown "$name")"); done
for part in "${parts[@]}"; do mapfile -t -O "${#said[@]}" said < <(list "$part"); done
$menu && $snapshots && mapfile -t -O "${#said[@]}" said < <(list menu+snapshots)
rows "    Picked: " "${said[*]:-none}"
# The boot loader: Hyprdori's Limine, and what uninstall.sh puts back in its place
others=()
for name in "${other_loaders[@]}"; do [[ $name == Limine ]] || others+=("$name"); done
if $menu; then
    back=()
    ((${#others[@]})) && back+=("${others[@]}")
    ((${#own_confs[@]})) && back+=("Limine's own menu")
    printf -v names '%s and ' "${back[@]}"
    echo
    rows "    Bootloader: " "Limine$( ((${#back[@]})) && echo " (uninstall.sh restores ${names% and } and rebuilds initramfs)")"
elif ((${#others[@]})); then
    echo
    rows "    Bootloader: " "${others[*]} (unchanged)"
fi
# The user's own configs the links take the place of
moving=()
while IFS= read -r -d '' rel; do moving+=('~'/"$rel"); done < <(in_the_way)
echo
if ((${#moving[@]})); then
    echo "    User files install.sh will move to ~/.hyprdori-backup:"
    echo
    printf -v names '    %s,\n' "${moving[@]}"
    printf '%s\n' "${names%,$'\n'}"
else
    echo "    User files install.sh will move to ~/.hyprdori-backup: none"
fi
# The system files the steps below change, and where each keeps the original: decided as they
# decide it
system=("/etc/pacman.conf (kept as pacman.conf.bak)")
[[ -f /etc/pacman.d/mirrorlist.bak ]] || system+=("/etc/pacman.d/mirrorlist (kept as mirrorlist.bak)")
[[ -f /etc/mkinitcpio.conf ]] && { $splash || [[ $login == sddm ]]; } &&
    system+=("/etc/mkinitcpio.conf (kept as mkinitcpio.conf.bak)")
for preset in "${presets[@]}"; do system+=("$preset (kept as ${preset##*/}.bak)"); done
if $menu; then
    for file in "${own_confs[@]}"; do system+=("$file (moved to ${file##*/}.hyprdori-bak)"); done
    ((${#own_confs[@]})) && [[ -e /etc/default/limine ]] && system+=("/etc/default/limine (kept as limine.hyprdori-bak)")
fi
plyconf=/etc/plymouth/plymouthd.conf
$splash && [[ -f $plyconf ]] && ! grep -qx 'Theme=hyprdori' "$plyconf" &&
    system+=("$plyconf (kept as plymouthd.conf.bak)")
! "$hyprdori/local/.local/bin/hyprdori-resolved" status &>/dev/null && [[ -e /etc/resolv.conf || -L /etc/resolv.conf ]] &&
    system+=("/etc/resolv.conf (kept as resolv.conf.hyprdori-dns-bak)")
if [[ $login == sddm ]]; then
    [[ -f /usr/share/sddm/hypr/hyprland.lua ]] && system+=("/usr/share/sddm/hypr/hyprland.lua (kept as hyprland.lua.bak)")
    for file in /etc/sddm.conf.d/* /etc/sddm.conf.d/.[!.]*; do
        [[ -e $file ]] || continue
        case ${file##*/} in hyprdori.conf | autologin.conf) ;; *) system+=("$file (moved to /etc/sddm.hyprdori-backup/)") ;; esac
    done
    [[ -f /etc/sddm.conf ]] && ! grep -qE '^# Local SDDM settings' /etc/sddm.conf &&
        ! grep -q '^# /etc/sddm.conf, installed by sddm/install.sh' /etc/sddm.conf &&
        system+=("/etc/sddm.conf (moved to /etc/sddm.hyprdori-backup/)")
fi
echo
echo "    System files install.sh will change, the originals kept:"
echo
printf -v names '    %s,\n' "${system[@]}"
printf '%s\n' "${names%,$'\n'}"
if [[ $login == sddm && -n $dm && $dm != sddm ]]; then
    echo
    echo "    Turned off: $dm (SDDM takes its place)"
fi
if $menu && ((${#own_confs[@]} && ${#hooks[@]})); then
    echo
    rows "    Removed: " "${hooks[*]} (they'd write Limine's menu over Hyprdori's)"
fi
if [[ $(getent passwd "$USER" | cut -d: -f7) != */zsh ]]; then
    echo
    echo "    Login shell: zsh"
fi
echo
echo "    * uninstall.sh puts them back"
echo
# A dry run's details (packages, services, the boot step) go to a file: on a console the
# screen can't scroll back to the summary
if $dry; then
    report=$(mktemp /tmp/hyprdori-dry-run-XXXXXX.txt)
    dry_report >"$report"
    echo "Nothing was changed. The details (hardware, packages, services, boot): less -R $report"
    exit 0
fi
ask "Continue?" y || exit 0

# --- pacman.conf ----------------------------------------------------------------------------------
step "pacman.conf"
conf=/etc/pacman.conf
[[ -e $conf.bak ]] || { sudo cp "$conf" "$conf.bak" && record backup "$conf" "$conf.bak"; }
# multilib (Steam, lib32 drivers), colors, parallel downloads
sudo sed -i -e '/^#\[multilib\]$/,/^#Include/ s/^#//' \
    -e 's/^#Color$/Color/' -e 's/^#ParallelDownloads.*/ParallelDownloads = 5/' "$conf"
# the progress bar as Pac-Man eating dots, under Color
grep -q '^ILoveCandy$' "$conf" || sudo sed -i 's/^Color$/Color\nILoveCandy/' "$conf"
echo "Done (the old one is $conf.bak)."
# [ogc] for Cardwire (Graphics Modes): last, so it gives only what Arch's repos don't have. Without
# it, no Cardwire, and the install goes on
if [[ " ${groups[*]} " == *" graphics-modes "* ]] && ! grep -q '^\[ogc\]' "$conf"; then
    if "$hyprdori/local/.local/bin/hyprdori-ogc" add; then
        record repo ogc
    else
        note "[ogc] wasn't added, so Cardwire isn't installed: hyprdori-ogc add, then sudo pacman -Syu cardwire."
        kept_groups=()
        for group in "${groups[@]}"; do [[ $group == graphics-modes ]] || kept_groups+=("$group"); done
        groups=("${kept_groups[@]}")
    fi
fi

# --- Mirrors ----------------------------------------------------------------------------------------
step "Mirrors"
sudo pacman -Syu --needed --noconfirm reflector
if [[ ! -f /etc/pacman.d/mirrorlist.bak ]]; then
    sudo cp /etc/pacman.d/mirrorlist /etc/pacman.d/mirrorlist.bak
    record backup /etc/pacman.d/mirrorlist /etc/pacman.d/mirrorlist.bak
    sudo tee /etc/xdg/reflector/reflector.conf >/dev/null <<'EOF'
# reflector.timer runs this weekly (installed by install.sh)
--save /etc/pacman.d/mirrorlist
--protocol https
--latest 20
--sort rate
EOF
    echo "Ranking mirrors (about a minute)"
    sudo systemctl start reflector.service || note "reflector failed; keeping the old mirror list."
fi
sudo systemctl enable --now reflector.timer

# --- Links --------------------------------------------------------------------------------------------
step "Links"
sudo pacman -Syu --needed --noconfirm base-devel git stow
backup="$HOME/.hyprdori-backup/$(date +%F_%H-%M-%S)"
# What's in the way of the links moves aside, folders whole: those are listed beside the backup
# (BACKUP.whole), so uninstall.sh puts each back whole
moved=0
while IFS= read -r -d '' rel; do
    [[ -e $HOME/$rel || -L $HOME/$rel ]] || continue
    mkdir -p "$backup/$(dirname "$rel")"
    [[ -d $HOME/$rel && ! -L $HOME/$rel ]] && echo "$rel" >>"$backup.whole"
    mv "$HOME/$rel" "$backup/$rel"
    moved=$((moved + 1))
done < <(in_the_way)
((moved)) && note "Moved $moved config(s) that were in the way to $backup" && record home-backup "$backup"
# Folders others write into made real first (real_dirs, above)
for dir in "${real_dirs[@]}"; do mkdir -p "$HOME/$dir"; done
stow -d "$hyprdori" -t "$HOME" --restow "${packages[@]}"
echo "Linked: ${packages[*]}"
# This machine's own Hyprland settings for each mode, every one commented out (hyprland.lua
# loads the current mode's). Existing ones are left as they are
for own in hyprdori-default.lua hyprdori-game.lua; do
    [[ -e $HOME/.config/hypr/user/$own ]] ||
        install -Dm644 "$hyprdori/hypr/.config/hypr/user-templates/$own" "$HOME/.config/hypr/user/$own"
done
# A fresh install has nothing to migrate: hyprdori-update runs only migrations added later
"$hyprdori/local/.local/bin/hyprdori-migrate" --mark-done

# --- Packages -------------------------------------------------------------------------------------------
step "Packages"
# Go's and cargo's folders where the session and zsh put them (environment.lua, .zshenv), not ~/go
# and ~/.cargo: the AUR builds below use them before either is set
export GOPATH=${GOPATH:-${XDG_DATA_HOME:-$HOME/.local/share}/go}
export CARGO_HOME=${CARGO_HOME:-${XDG_DATA_HOME:-$HOME/.local/share}/cargo}
if ! command -v paru >/dev/null; then
    echo "Building paru from the AUR"
    build=$(mktemp -d)
    git clone --depth 1 https://aur.archlinux.org/paru.git "$build/paru"
    # Its build tools and the package go in through sudo here, which still has the password:
    # makepkg's own installs (-s, -i) run sudo -k, which asks for it again
    mapfile -t deps < <(cd "$build/paru" && makepkg --printsrcinfo |
        sed -n -E 's/^\t(make|check)?depends = //p' | sed -E 's/[<>=].*//' | sort -u)
    ((${#deps[@]})) && sudo pacman -S --needed --noconfirm --asdeps "${deps[@]}"
    (cd "$build/paru" && makepkg --noconfirm)
    # paru's package, not the paru-debug one makepkg also builds
    sudo pacman -U --noconfirm "$build"/paru/paru-[0-9]*.pkg.tar.zst
    mkdir -p "$pkgbuilds/paru"
    (cd "$build/paru" && git ls-files -z | xargs -0r cp --parents -t "$pkgbuilds/paru")
    rm -rf "$build"
fi
mapfile -t wanted < <(wanted_packages)
# paru installs repo and AUR packages alike, with no questions: what Enter would pick (the
# first provider, yes to proceed), and the build files unreviewed (they're kept: see below).
# When that fails (an AUR package that doesn't build, a conflict with what's installed), the
# missing ones go again and the failures are listed: the install goes on.
# The repos' together: a dependency more than one package can fill (jack: pipewire-jack or jack2)
# is then filled by the one in the lists. One at a time with --noconfirm, pacman would take the
# first provider (jack2), which then blocks the listed one; when they must go one at a time, the
# ones that provide something go first, together. The AUR's after them, one at a time.
built=$(mktemp)
if ! paru -Syu --needed --noconfirm --skipreview "${wanted[@]}"; then
    # Ctrl+C while sudo runs pacman reaches only pacman (sudo gives it a terminal of its own),
    # and paru exits as on any failure: Ctrl+C or n here stops; no answer in 30 s goes on
    note "Not everything installed."
    answer=
    read -r -t 30 -p "Try the missing packages again and go on? [Y/n] " answer </dev/tty || echo
    [[ ${answer:-y} =~ ^[yY] ]] || stopped
    note "Trying the missing packages again"
    repo=() providers=() aur=() failed=()
    for pkg in "${wanted[@]}"; do
        pacman -Q "$pkg" &>/dev/null && continue
        if info=$(pacman -Si -- "$pkg" 2>/dev/null); then
            if grep -qE '^Provides +: [^N]' <<<"$info"; then providers+=("$pkg"); else repo+=("$pkg"); fi
        else
            aur+=("$pkg")
        fi
    done
    if ((${#providers[@]} + ${#repo[@]})) && ! sudo pacman -S --needed --noconfirm "${providers[@]}" "${repo[@]}"; then
        ((${#providers[@]})) && sudo pacman -S --needed --noconfirm "${providers[@]}" || true
        for pkg in "${providers[@]}" "${repo[@]}"; do
            pacman -Q "$pkg" &>/dev/null && continue
            sudo pacman -S --needed --noconfirm "$pkg" || failed+=("$pkg")
        done
    fi
    for pkg in "${aur[@]}"; do
        paru -S --needed --noconfirm --skipreview "$pkg" || failed+=("$pkg")
    done
    if ((${#failed[@]})); then
        note "Not installed: ${failed[*]}. Try them later with paru -S."
    fi
fi
# The build files of what paru built just now: its clones touched since the step began
clones=${XDG_CACHE_HOME:-$HOME/.cache}/paru/clone
for dir in "$clones"/*/; do
    [[ $dir -nt $built || $dir.git -nt $built ]] || continue
    name=$(basename "$dir")
    mkdir -p "$pkgbuilds/$name"
    (cd "$dir" && git ls-files -z | xargs -0r cp --parents -t "$pkgbuilds/$name") || true
done
rm -f "$built"
[[ -d $pkgbuilds ]] && echo "The AUR packages' build files: $pkgbuilds"
# Without a needed package the rest would set up what isn't there (a login screen's theme with
# no login screen): stop here, whatever kept it from installing
missing=()
while read -r pkg; do
    pacman -Q "$pkg" &>/dev/null || missing+=("$pkg")
done < <(needed_packages)
if ((${#missing[@]})); then
    printf '\n\e[1;31m%s\e[0m\n' "Needed and not installed: ${missing[*]}"
    echo "Stopped after the packages: no services, theme or boot screens were set up, and nothing
that was there before is changed. Install them (paru -S ${missing[*]}), then run
install.sh again: it skips what's done and goes on from here."
    exit 1
fi

# The home folder's own folders (Documents, Downloads, Pictures, ...), named in the system's
# language; those there already stay
xdg-user-dirs-update && echo "The home folder's folders are there (~/.config/user-dirs.dirs names them)"

# Flathub's apps: the chosen sections' ([gaming], which has flatpak too)
mapfile -t apps < <(wanted_flatpaks)
if ((${#apps[@]})); then
    step "Flatpak"
    sudo flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
    sudo flatpak install -y --noninteractive flathub "${apps[@]}"
fi

# --- Services, shell, theme -------------------------------------------------------------------------------
step "Services"
mapfile -t services < <(services_for)
# Hyprdori's login screen in place of another: that one is turned off first (systemd starts one)
if [[ $login == sddm && -n $dm && $dm != sddm ]]; then
    sudo systemctl disable "$dm.service" &>/dev/null && record disable "$dm.service" && echo "Turned off $dm (SDDM takes its place)"
fi
vm=false
[[ " ${groups[*]} " == *" vm "* ]] && vm=true
for unit in "${services[@]}"; do
    if systemctl is-enabled -q "$unit" 2>/dev/null; then
        echo "Enabled already: $unit"
    elif sudo systemctl enable "$unit" &>/dev/null; then
        echo "Enabled $unit"
        record enable "$unit"
    else
        note "Couldn't enable $unit"
    fi
done
# On an ASUS laptop asusd sets the power mode (the platform profile and the CPU's energy
# preference) on its own; power-profiles-daemon would fight it, so it's masked, as the ASUS-Linux
# guide says. The shell's power modes then go through asusctl
if [[ " ${groups[*]} " == *" laptop "* && $(systemctl is-enabled power-profiles-daemon 2>/dev/null) != masked ]]; then
    sudo systemctl disable --now power-profiles-daemon.service &>/dev/null
    if sudo systemctl mask power-profiles-daemon.service &>/dev/null; then
        echo "Masked power-profiles-daemon (asusd sets the power mode)"
        record mask power-profiles-daemon.service
    else
        note "Couldn't mask power-profiles-daemon"
    fi
fi
# Cardwire started now, as its settings are set through it running. It starts in Hybrid, so
# nothing open changes. With an NVIDIA card, Eco hides its own device files too (/dev/nvidia*):
# Vulkan and nvidia-smi open them, and would wake the card
if [[ " ${groups[*]} " == *" graphics-modes "* ]] && systemctl is-enabled -q cardwired.service 2>/dev/null; then
    if ! sudo systemctl start cardwired.service; then
        note "Couldn't start cardwired: the graphics modes come after a reboot"
    elif has_gpu 0x10de; then
        for _ in {1..20}; do
            cardwire manager status &>/dev/null && break
            sleep 0.5
        done
        if cardwire config experimental-nvidia-block true >/dev/null; then
            echo "Cardwire: Eco hides the NVIDIA card's own device files too"
        else
            note "Cardwire's NVIDIA block isn't on: cardwire config experimental-nvidia-block true"
        fi
    fi
fi
# Per user: the weekly update check (Saturdays; a notification when updates wait), linked from bin
systemctl --user daemon-reload
if systemctl --user enable --now hyprdori-update-check.timer &>/dev/null; then
    echo "Enabled the weekly update check"
else
    note "Couldn't enable the weekly update check (systemctl --user enable --now hyprdori-update-check.timer)"
fi
# The NVIDIA card's power settings and the NumberPad's driver: packages of Hyprdori's own, built
# from packages/nvidia-laptop-power-cfg and packages/asus-numberpad (recorded with the other
# packages at the end)
if $nvidia_power; then
    "$hyprdori/local/.local/bin/hyprdori-nvidia-power" install ||
        note "The NVIDIA card's power settings weren't installed; hyprdori-nvidia-power install tries again."
fi
if $numberpad; then
    "$hyprdori/local/.local/bin/hyprdori-numberpad" install ||
        note "The NumberPad's driver wasn't installed; hyprdori-numberpad install tries again."
fi
# A laptop's Intel Wi-Fi saves power between packets (the ASUS-Linux guide's advice; the driver's
# default is off). The driver reads it when it loads: from the next boot
if $laptop && "$hw" intel-wifi && [[ ! -e /etc/modprobe.d/hyprdori-iwlwifi.conf ]]; then
    record file /etc/modprobe.d/hyprdori-iwlwifi.conf
    echo 'options iwlwifi power_save=1' | sudo install -Dm644 /dev/stdin /etc/modprobe.d/hyprdori-iwlwifi.conf
    echo "The Intel Wi-Fi saves power from the next boot (/etc/modprobe.d/hyprdori-iwlwifi.conf)"
fi
# DNS through systemd-resolved: encrypted where the server has it, and required for a connection
# set to a provider in the network dropdown (hyprdori-resolved -h). Put back as it was when names
# don't resolve after it
if ! "$hyprdori/local/.local/bin/hyprdori-resolved" status &>/dev/null; then
    resolved_enabled=false
    systemctl is-enabled -q systemd-resolved 2>/dev/null && resolved_enabled=true
    if "$hyprdori/local/.local/bin/hyprdori-resolved" on; then
        record file /etc/systemd/resolved.conf.d/hyprdori-dns.conf
        $resolved_enabled || record enable systemd-resolved.service
        [[ -e /etc/resolv.conf.hyprdori-dns-bak ]] && record backup /etc/resolv.conf /etc/resolv.conf.hyprdori-dns-bak
        echo "DNS goes through systemd-resolved, encrypted where the server has it"
    else
        note "DNS stays as it was; hyprdori-resolved on tries again"
    fi
fi
# The lock screen gets up to 15 s, not logind's 5, to come up before a suspend
# (hyprdori-sleep-lock). logind reads it on reload.
[[ -e /etc/systemd/logind.conf.d/20-inhibit-delay.conf ]] || record file /etc/systemd/logind.conf.d/20-inhibit-delay.conf
sudo install -Dm644 /dev/stdin /etc/systemd/logind.conf.d/20-inhibit-delay.conf <<'EOF'
[Login]
InhibitDelayMaxSec=15
EOF
sudo systemctl reload systemd-logind || note "Couldn't reload logind; the longer lock delay applies after a reboot"
if $vm; then
    # VMs without a password prompt, and libvirt's NAT network up on every boot
    sudo usermod -aG libvirt "$USER"
    sudo systemctl start libvirtd
    sudo virsh net-autostart default >/dev/null && echo "libvirt's default network starts on boot" ||
        note "Couldn't set libvirt's default network to start on boot"
fi

step "Shell"
if [[ $(getent passwd "$USER" | cut -d: -f7) != */zsh ]]; then
    record shell "$(getent passwd "$USER" | cut -d: -f7)"
    sudo chsh -s /usr/bin/zsh "$USER"
else
    echo "Already zsh."
fi
# yazi's plugins from its package list (yazi/.config/yazi/package.toml: full-border, at the
# version it names)
command -v ya >/dev/null && { ya pkg install >/dev/null || note "Couldn't install yazi's plugins (ya pkg install)"; }
# herdr's Ctrl+H/J/K/L across its panes and Neovim's splits (herdr/.config/herdr/config.toml)
if command -v herdr >/dev/null && ! grep -q vim-herdr-navigation < <(herdr plugin list 2>/dev/null); then
    herdr plugin install --yes paulbkim-dev/vim-herdr-navigation >/dev/null || note "Couldn't install herdr's navigation plugin"
fi
# Neovim's plugins at lazy-lock.json's versions (the lock file stays as it is), so its first
# start has nothing to download; without them now, Neovim installs them when it first starts
if command -v nvim >/dev/null; then
    echo "Installing Neovim's plugins (lazy-lock.json's versions)"
    nvim --headless "+Lazy! restore" +qa >/dev/null 2>&1 || note "Couldn't install Neovim's plugins now; Neovim installs them when it first starts"
fi

step "Theme"
# The login screen first (when chosen): hyprdori-theme-set writes its colors to the folder this makes
[[ $login == sddm ]] && sudo "$hyprdori/sddm/install.sh" "$autologin" >/dev/null
# tmux's theme plugin (.tmux.conf would clone it on first start), so hyprdori-theme-set can write
# the theme's colors into it now
tmux_theme="$HOME/.tmux/plugins/catppuccin/tmux"
[[ -d $tmux_theme ]] || git clone -q -b v2.3.2 https://github.com/catppuccin/tmux.git "$tmux_theme"
# What opens what, on a machine that has no such choices yet: the web in the browser picked first
# (hyprdori-browser set changes it), images in swayimg, PDFs in zathura, video and sound in mpv.
# The file is the machine's own afterwards: an existing one is left as it is
mimeapps=${XDG_CONFIG_HOME:-$HOME/.config}/mimeapps.list
if [[ ! -e $mimeapps ]]; then
    browser=$(first_browser)
    mkdir -p "$(dirname "$mimeapps")"
    # chromium.desktop stands for the browser in the repo's file; with none, its lines are left out
    if [[ -n $browser ]]; then
        sed "s/=chromium\.desktop$/=$browser/" "$hyprdori/packages/mimeapps.list" >"$mimeapps"
    else
        sed '/=chromium\.desktop$/d' "$hyprdori/packages/mimeapps.list" >"$mimeapps"
    fi
    record file "$mimeapps"
    # which one it was written with, so uninstall.sh can tell whether it's still as it was
    record browser "${browser:-none}"
    echo "The default browser: ${browser:-none}"
fi
# The browsers' color policy helper, so the theme below colors the Chromium-based browsers too
sudo "$HOME/.local/bin/hyprdori-browser-theme-setup" >/dev/null
"$HOME/.local/bin/hyprdori-theme-set"
# Backgrounds: ~/.local/share/hyprdori/backgrounds/default (wallpapers) and /live, and
# ~/.config/hyprdori/backgrounds.json for more folders. The desktop, lock screen and login
# screen get the theme's background, which hyprdori-theme-set just drew (the logo in magenta on
# the theme's background), unless a wallpaper is chosen already. Both follow
# the theme from then on.
wall=$(jq -r '.background // empty' "$HOME/.config/theme/current/quickshell.json" 2>/dev/null) || wall=
"$HOME/.local/bin/hyprdori-wallpaper" default ${wall:+"$wall"}

# The initramfs is built again at the end when a step below changes what goes into it
rebuild=false
# --- Limine's own menu, set aside for Hyprdori's (when chosen) -------------------------------------
# Moved, not copied: Limine would read some of them before the one Hyprdori's goes in. Its
# settings for limine-snapper-sync and the menu tools (/etc/default/limine) are kept too, and
# the tools that write the menu at every kernel update go. uninstall.sh puts it all back
if $menu && ((${#own_confs[@]})); then
    step "Limine's own menu"
    for file in "${own_confs[@]}"; do
        sudo mv "$file" "$file.hyprdori-bak"
        record backup "$file" "$file.hyprdori-bak"
        echo "$file: kept as $file.hyprdori-bak"
    done
    if [[ -e /etc/default/limine && ! -e /etc/default/limine.hyprdori-bak ]]; then
        sudo cp -a /etc/default/limine /etc/default/limine.hyprdori-bak
        record backup /etc/default/limine /etc/default/limine.hyprdori-bak
    fi
    if ((${#hooks[@]})); then
        # their dependencies stay: Limine may be one of them
        sudo pacman -Rn --noconfirm "${hooks[@]}"
        for pkg in "${hooks[@]}"; do record removed "$pkg"; done
        echo "Removed: ${hooks[*]}"
    fi
fi
# --- Snapshots: snapper on @snapshots, limine-snapper-sync, read-only snapshots with an overlay -------------
if $snapshots && command -v snapper >/dev/null; then
    step "Snapshots"
    # snapper's config for /, its snapshots in @snapshots (mounted at /.snapshots by fstab) rather
    # than the subvolume snapper makes itself
    if ! grep -q '^root ' < <(sudo snapper list-configs 2>/dev/null); then
        mountpoint -q /.snapshots && sudo umount /.snapshots
        sudo rmdir /.snapshots 2>/dev/null || true
        sudo snapper -c root create-config /
        # fstab mounts @snapshots there (the install guide): snapper's own subvolume makes way
        if findmnt --fstab /.snapshots >/dev/null; then
            sudo btrfs subvolume delete /.snapshots >/dev/null
            sudo mkdir /.snapshots
            sudo mount -a
            echo "snapper's root config, snapshots in @snapshots"
        else
            echo "snapper's root config, snapshots in its own /.snapshots subvolume"
        fi
    fi
    sudo chmod 750 /.snapshots
    # Only the update snapshots: one before every hyprdori-update, the newest 5 kept, cleaned up
    # at once (no minimum age); no hourly timeline, so the boot menu's Snapshots stay short. Only
    # /: /home holds the user's work, never rolled back
    sudo snapper -c root set-config TIMELINE_CREATE=no NUMBER_LIMIT=5 NUMBER_LIMIT_IMPORTANT=5 NUMBER_MIN_AGE=0
    sudo systemctl enable --now snapper-cleanup.timer
    # The boot menu's snapshots: their entries in the ESP's limine.conf (limine/install.sh adds the
    # place), booted read-only with a throwaway layer on top (systemd.volatile=overlay: the
    # initramfs gets systemd's volatile-root service, which the systemd hook leaves out, and the
    # overlay module), restored with limine-snapper-restore
    if $menu && command -v limine-snapper-sync >/dev/null; then
        record file /etc/default/limine
        record file /etc/mkinitcpio.conf.d/snapshots.conf
        sudo tee /etc/default/limine >/dev/null <<CONF
# limine-snapper-sync, written by Hyprdori's install.sh
ESP_PATH="$esp_at"
TARGET_OS_NAME="Arch Linux"
SNAPPER_CONFIG_NAME="root"
LIMIT_USAGE_PERCENT=85
MAX_SNAPSHOT_ENTRIES=auto
SNAPSHOT_KERNEL_PARAMETERS+=systemd.volatile=overlay
SNAPSHOT_WRITABLE=no
RESTORE_METHOD=replace
SNAPSHOT_FORMAT_CHOICE=2
TERMINAL=kitty
TERMINAL_ARG="-e"
CONF
        sudo install -d /etc/mkinitcpio.conf.d
        sudo tee /etc/mkinitcpio.conf.d/snapshots.conf >/dev/null <<'CONF'
# Booting a read-only snapshot with a throwaway layer (systemd.volatile=overlay, install.sh)
MODULES+=(overlay)
BINARIES+=(/usr/lib/systemd/systemd-volatile-root)
FILES+=(/usr/lib/systemd/system/systemd-volatile-root.service)
CONF
        sudo systemctl enable limine-snapper-sync.service
        rebuild=true
        echo "Snapshots in the boot menu (/etc/default/limine, /etc/mkinitcpio.conf.d/snapshots.conf)"
    elif $menu; then
        note "limine-snapper-sync isn't installed: snapshots are taken, but not in the boot menu."
    fi
    # Copy-on-write off where VM disks and Docker's data go (files made after this)
    sudo install -d /var/lib/libvirt/images /var/lib/docker
    sudo chattr +C /var/lib/libvirt/images /var/lib/docker
fi

# --- Boot: initramfs, splash, menu and its kernel options ------------------------------------------------
step "Boot"
mkinit=/etc/mkinitcpio.conf
# GPU drivers in the initramfs, named rather than the kms hook's (every built-in driver, but not
# NVIDIA's DKMS modules): the boot screen's GPU for the splash, and NVIDIA's on any machine with
# an NVIDIA card, also a hybrid laptop. Loaded later, it can appear after the login screen's
# Hyprland has started, which doesn't survive a new GPU. NVIDIA's firmware makes the images
# about 150 MB each.
if [[ -f $mkinit ]] && { $splash || [[ $login == sddm ]]; }; then
    [[ -e $mkinit.bak ]] || { sudo cp "$mkinit" "$mkinit.bak" && record backup "$mkinit" "$mkinit.bak"; }
    if grep -q '^MODULES=()' "$mkinit"; then
        case $boot_gpu in
            0x8086)
                modules=${boot_driver:-i915}
                [[ $modules == xe ]] || modules=i915
                ;;
            0x1002) modules=amdgpu ;;
            *) modules= ;;
        esac
        [[ -n $modules ]] && sudo sed -i "s/^MODULES=()/MODULES=($modules)/" "$mkinit" && echo "MODULES=($modules)" && rebuild=true
    fi
    if has_gpu 0x10de && [[ ! -f /etc/mkinitcpio.conf.d/nvidia.conf ]]; then
        sudo install -d /etc/mkinitcpio.conf.d
        echo 'MODULES+=(nvidia nvidia_modeset nvidia_uvm nvidia_drm)' | sudo tee /etc/mkinitcpio.conf.d/nvidia.conf >/dev/null
        record file /etc/mkinitcpio.conf.d/nvidia.conf
        echo "NVIDIA in the initramfs (/etc/mkinitcpio.conf.d/nvidia.conf)"
        rebuild=true
    fi
    if grep -qE '^HOOKS=.*\bkms\b' "$mkinit" && { grep -qE '^MODULES=\(.+\)' "$mkinit" || [[ -f /etc/mkinitcpio.conf.d/nvidia.conf ]]; }; then
        sudo sed -i -E '/^HOOKS=/{s/ kms\b//}' "$mkinit"
        rebuild=true
    fi
fi
# The splash's hook, right after the one that starts udev: systemd's, or busybox's udev (the
# disk password then goes through Plymouth with either encrypt hook)
if $splash && ! grep -qE '^HOOKS=.*\bplymouth\b' "$mkinit"; then
    if grep -qE '^HOOKS=\(.*\bsystemd\b' "$mkinit"; then
        sudo sed -i -E '/^HOOKS=/s/\bsystemd\b/systemd plymouth/' "$mkinit"
    elif grep -qE '^HOOKS=\(.*\budev\b' "$mkinit"; then
        sudo sed -i -E '/^HOOKS=/s/\budev\b/udev plymouth/' "$mkinit"
    else
        note "The initramfs has neither the systemd nor the udev hook; no splash."
        splash=false
    fi
    $splash && record hook plymouth
fi

# Kernel options: a quiet boot and shutdown (no kernel or systemd status text, no console
# cursor); with the splash, the splash itself, the unlock limits that luks-poweroff relies on
# (90 seconds or three tries, then power off: systemd's unlock), and two against boot hangs
# under Plymouth: since kernel 7.1 the initramfs is unpacked while /init already runs, which can
# make Plymouth quit (the disk password asked in plain text); since systemd 257 it asks the
# console its size and can wait for a reply that never comes under Plymouth (a black screen at
# "Starting Switch Root" until a key is pressed). And the splash with a serial console too: with
# one (systemd-stub adds console= for the firmware's, as in a VM with a serial port), Plymouth
# shows text only
running=$(sed -E 's/(^| )(BOOT_IMAGE|initrd)=[^ ]*//g; s/^ +//' /proc/cmdline)
extra=(quiet loglevel=3 systemd.show_status=false vt.global_cursor_default=0)
if $splash; then
    extra+=(splash initramfs_async=0 systemd.tty.term.console=dumb plymouth.ignore-serial-consoles)
    if [[ $running == *rd.luks.name=* ]] && grep -qE '^HOOKS=.*\bsd-encrypt\b' "$mkinit"; then
        extra+=(rd.luks.options=timeout=90s,tries=3 systemd.default_device_timeout_sec=infinity)
    fi
fi
has_option() { [[ " $1 " == *" ${2%%=*}="* || " $1 " == *" $2 "* ]]; }

stale_ukis=()

if $menu; then
    # Kernels and images on the ESP, where Limine can read them (it reads only FAT)
    [[ $kernels == /boot ]] || sudo install -d "$kernels"
    for preset in "${presets[@]}"; do
        kernel=$(basename "$preset" .preset)
        [[ -e $preset.bak ]] || { sudo cp "$preset" "$preset.bak" && record backup "$preset" "$preset.bak"; }
        # its unified kernel images, removed once Limine is in place: they'd keep the old kernel
        # from the next update on (uninstall.sh's preset builds them again)
        mapfile -t -O "${#stale_ukis[@]}" stale_ukis < <(sed -n -E 's/^[[:space:]]*[a-z]+_uki="?([^"]*)"?.*/\1/p' "$preset")
        sudo tee "$preset" >/dev/null <<EOF
# mkinitcpio preset for $kernel; the kernel and image go to the ESP (install.sh)
ALL_kver="$kernels/vmlinuz-$kernel"
PRESETS=('default')
default_image="$kernels/initramfs-$kernel.img"
EOF
        # the kernel itself, which mkinitcpio reads its version from (pacman puts it there from
        # the next update on); the copies in /boot stay for the other boot loader until then
        for base in /usr/lib/modules/*/pkgbase; do
            [[ -e $base && $(<"$base") == "$kernel" ]] &&
                sudo install -m 0644 "${base%/pkgbase}/vmlinuz" "$kernels/vmlinuz-$kernel"
        done
        echo "$kernel: kernel and image now go to $kernels"
        rebuild=true
    done
    # Limine's kernel options: the running system's, plus the ones above
    if [[ ! -s /etc/kernel/cmdline ]]; then
        echo "$running" | sudo tee /etc/kernel/cmdline >/dev/null
        record file /etc/kernel/cmdline
    fi
    cmdline=$(cat /etc/kernel/cmdline)
    for option in "${extra[@]}"; do
        has_option "$cmdline" "$option" && continue
        cmdline+=" $option"
        record kernel-option "$option"
    done
    echo "$cmdline" | sudo tee /etc/kernel/cmdline >/dev/null
    echo "Kernel options: $cmdline"
    # Other systems' boot menu entries (Windows, another distro, the UEFI shell) go in this
    # file, kept when the menu is written again; made once, with only comments and an example
    if [[ ! -e /etc/hyprdori/limine-entries.conf ]]; then
        sudo install -D -m 0644 "$hyprdori/limine/limine-entries.conf" /etc/hyprdori/limine-entries.conf
    fi
fi

# The splash builds the initramfs (and with the menu, the kernels on the ESP); without it,
# changes above are built here. Limine then finds the kernels there
if $splash; then
    # Plymouth's settings, with the theme another splash had (archinstall can set one up)
    plyconf=/etc/plymouth/plymouthd.conf
    if [[ -f $plyconf && ! -e $plyconf.bak ]] && ! grep -qx 'Theme=hyprdori' "$plyconf"; then
        sudo cp "$plyconf" "$plyconf.bak" && record backup "$plyconf" "$plyconf.bak"
    fi
    sudo "$hyprdori/plymouth/install.sh" --theme
elif $rebuild; then
    sudo mkinitcpio -P
fi
# On the menu's first install: whether Limine's folder on the ESP and its boot entry were there
# before (a Limine of the machine's own). uninstall.sh removes them, when it puts that Limine's
# own menu back, only where they're Hyprdori's
efi_folder= efi_entry=
if $menu && ! installed menu; then
    efi_folder=there efi_entry=there
    on_esp "$esp_at/EFI/limine/BOOTX64.EFI" || efi_folder=added
    grep -qi '\\EFI\\limine\\BOOTX64\.EFI' < <(efibootmgr 2>/dev/null) || efi_entry=added
fi
if $menu && sudo "$hyprdori/limine/install.sh" --theme; then
    [[ -n $efi_folder ]] && record limine-efi "$efi_folder" "$efi_entry"
    if ((${#stale_ukis[@]})); then
        sudo rm -f "${stale_ukis[@]}"
        echo "Removed the unified kernel images the presets built before: ${stale_ukis[*]}"
    fi
fi
# Another boot loader keeps its own kernel options: the splash's, printed to add there
add=()
if $splash && ! $menu; then
    for option in "${extra[@]}"; do has_option "$running" "$option" || add+=("$option"); done
fi
if ! $splash && ! $menu && ! $rebuild; then
    echo "No boot splash or menu chosen: the boot is left as it is."
fi

step "Done"
# Everything this run installed, explicitly (dependencies go with them on removal)
while read -r pkg; do record package "$pkg"; done < <(comm -13 "$before" <(pacman -Qqe | sort))
if command -v flatpak >/dev/null; then
    while read -r app; do record flatpak "$app"; done < <(comm -13 "$flatpaks_before" <(flatpak list --app --columns=application 2>/dev/null | sort))
fi
if ((${#add[@]})); then
    # where they go: a unified kernel image carries them in it, whatever boots it
    if grep -qsE '^[[:space:]]*default_uki=' /etc/mkinitcpio.d/*.preset; then
        where="Unified kernel images (the presets build them): at the end of the line in /etc/kernel/cmdline, then sudo mkinitcpio -P."
    elif [[ " ${other_loaders[*]} " == *" GRUB "* ]]; then
        where="GRUB: GRUB_CMDLINE_LINUX_DEFAULT in /etc/default/grub, then sudo grub-mkconfig -o $grub_cfg."
    elif [[ " ${other_loaders[*]} " == *" systemd-boot "* ]]; then
        where="systemd-boot: the options line of each entry in /boot/loader/entries/."
    else
        where="The boot loader's options for the kernel."
    fi
    note "The boot splash needs these kernel options, added to the boot loader's own (${other_loaders[*]:-the boot loader}):
  ${add[*]}
$where"
fi
[[ $login == none ]] && note "No login screen: log in on the console and run Hyprland to start the desktop."
cat <<MSG
Reboot.$([[ $login == sddm ]] && echo " The login screen gets your monitor layout by itself, at every login and monitor change.")
$(command -v spotify-launcher >/dev/null && printf '\n%s\n' "Spotify follows the theme once you've opened it and logged in: at the next login after that
it's styled by itself (hyprdori-spicetify; or run that with Spotify closed).")

What this changed outside the home folder, and what it installed: $ledger (uninstall.sh undoes it).
MSG
