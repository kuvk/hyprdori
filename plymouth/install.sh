#!/usr/bin/env bash
# Installs Hyprdori's boot splash: the logo above a password field for the encrypted
# drives, a progress bar after it and the text logo at the bottom. Plymouth reads it from the
# initramfs, so this rebuilds the initramfs; run it again to change colors.
#
#   sudo plymouth/install.sh               the current theme's colors, accents included
#                                          (hyprdori-theme-set; Catppuccin Mocha before it has run)
#   sudo plymouth/install.sh --theme       the same, but stop if there's no theme yet
#   plymouth/install.sh --preview FILE     draw the password step to an image, without installing
#   plymouth/install.sh --preview-progress FILE   the same for the progress bar (at 60%)
#   plymouth/install.sh --preview-farewell FILE   the same for the farewell before powering off
#   --radius PX                            with any of these: the password field's and progress
#                                          bar's corners (0 square) instead of Settings > Style's
#   --monospace                            with any of these: the lines under the field in the
#                                          system's monospace font (Settings > Fonts) instead of
#                                          JetBrains Mono; hyprdori-theme-boot always passes it
#   --size WxH                             with a preview: the screen it's drawn for (1920x1080)
#
# Everything is sized with the screen as the lock and login screens are: given for 1920x1080,
# multiplied by the larger of width / 1920 and height / 1200, so every screen of a shape shows the
# same picture (2560x1600 and 2560x1440 alike: a field 450 px wide, the logos in 24 px rows). The
# password field, its dots and the lines under it are the lock screen's.
#
# The progress bar fills in the time this boot took from the drives unlocking (or the splash
# starting, without encryption) to its end, read from the journal (3 to 20 s; 8 s without one),
# so it matches each machine; run it again to measure again. With Hyprdori's login screen
# (sddm/install.sh), the splash then stays on screen until it or the desktop draws over it, with
# no text console in between: a plymouth-quit drop-in
# (/etc/systemd/system/plymouth-quit.service.d/hyprdori.conf) quits it with --retain-splash.
# Should those fail to start, Ctrl+Alt+F2 gives a text login. With another login screen or none,
# the splash quits as Plymouth's own does.
#
# With an encrypted drive, also installs the luks-poweroff mkinitcpio hook: failing to unlock the
# drives powers off. With the systemd initramfs (sd-encrypt) the limits come from the kernel
# options, rd.luks.options=timeout=90s,tries=3 systemd.default_device_timeout_sec=infinity; with
# busybox's (encrypt) the hook asks for the password itself, with the same limits.

set -euo pipefail

here=$(dirname "$(readlink -f "$0")")
mode=install
use_theme=false
preview=
radius=
monospace=false
size=1920x1080
while (($#)); do
    case $1 in
        --theme) use_theme=true ;;
        --preview)
            mode=preview
            preview=${2:?--preview needs a file}; shift
            ;;
        --preview-progress)
            mode=preview-progress
            preview=${2:?--preview-progress needs a file}; shift
            ;;
        --preview-farewell)
            mode=preview-farewell
            preview=${2:?--preview-farewell needs a file}; shift
            ;;
        --radius)
            [[ ${2:-} =~ ^[0-9]+$ ]] || {
                echo "--radius takes pixels, e.g. 0 or 6" >&2; exit 1
            }
            radius=$2
            shift
            ;;
        --monospace) monospace=true ;;
        --size)
            [[ ${2:-} =~ ^[1-9][0-9]*x[1-9][0-9]*$ ]] || {
                echo "--size takes the screen's pixels, e.g. 2560x1600" >&2; exit 1
            }
            size=$2
            shift
            ;;
        *)
            echo "usage: $0 [--theme] [--radius PX] [--monospace] [--preview FILE | --preview-progress FILE | --preview-farewell FILE] [--size WxH]" >&2; exit 1
            ;;
    esac
    shift
done

if [[ $mode == install ]]; then
    if ((EUID != 0)) || [[ -z ${SUDO_USER:-} || $SUDO_USER == root ]]; then
        echo "Run through sudo from your own account: sudo $0" >&2
        exit 1
    fi
    home=$(getent passwd "$SUDO_USER" | cut -d: -f6)
else
    home=$HOME
fi

# The current theme's colors, or Catppuccin's before hyprdori-theme-set has run
background="#1e1e2e" foreground="#cdd6f4" subtext="#a2a8c2" accent="#89b4fa" magenta="#cba6f7"
red="#f38ba8" yellow="#fab387" field="#272738" field_radius=6
colors="$home/.config/theme/current/colors.sh"
if [[ -r $colors ]]; then
    # shellcheck source=/dev/null
    . "$colors"
elif $use_theme; then
    echo "No $colors; run hyprdori-theme-set first" >&2
    exit 1
fi
# Settings > Style > Corner radius (square at 0), or --radius
[[ -n $radius ]] && field_radius=$radius

logo_text="$home/.config/theme/logo/dori-logo"
words_text="$home/.config/theme/logo/dori-text"
# The lines' font: JetBrains Mono, or with --monospace what fontconfig gives the user for
# monospace (Settings > Fonts, through the theme's fontconfig.conf), asked as the user: root's
# fontconfig doesn't read their settings
font=
if $monospace; then
    if ((EUID == 0)) && [[ -n ${SUDO_USER:-} && $SUDO_USER != root ]]; then
        font=$(runuser -u "$SUDO_USER" -- env HOME="$home" XDG_CONFIG_HOME="$home/.config" \
            XDG_CACHE_HOME="$home/.cache" fc-match -f '%{file}' 'monospace:style=Regular' 2>/dev/null) || font=
    else
        font=$(fc-match -f '%{file}' 'monospace:style=Regular' 2>/dev/null) || font=
    fi
fi
[[ -r $font ]] || font=$(fc-match -f '%{file}' "JetBrainsMono Nerd Font")
[[ -r $logo_text ]] || {
    echo "No logo at $logo_text" >&2; exit 1
}

# "#rrggbb" as Plymouth's "r, g, b" from 0 to 1
rgb() { awk -v r=$((16#${1:1:2})) -v g=$((16#${1:3:2})) -v b=$((16#${1:5:2})) 'BEGIN { printf "%.3f, %.3f, %.3f", r/255, g/255, b/255 }'; }

build=$(mktemp -d)
trap 'rm -rf "$build"' EXIT

# Images, in the lock and login screens' look: the logo and the text logo in magenta; the
# password field (the background with 5% of the text color) with an accent outline, dots in the
# text color; the hint under the field in the secondary text color (yellow, then red after wrong
# passwords); the progress bar in the accent on a faint track; the farewell line in red,
# large, alone on the screen
# The logos drawn like kitty draws them (local/.local/bin/hyprdori-logo-render), in 18 px rows on
# 1920x1080: drawn in the rows common screens need, so they show as drawn there, not scaled
# (hyprdori.script's cells: 24 on 2560x1440 and 2560x1600, 27 on 2880x1800, 36 on 3840x2160); no
# text logo, an empty image
cells=(18 24 27 36)
for cell in "${cells[@]}"; do
    "$here/../local/.local/bin/hyprdori-logo-render" --logo "$logo_text" --color "$magenta" --cell-height "$cell" --out "$build/logo-$cell.png"
    if [[ -r $words_text ]]; then
        "$here/../local/.local/bin/hyprdori-logo-render" --logo "$words_text" --color "$magenta" --cell-height "$cell" --out "$build/text-$cell.png"
    else
        magick -size 1x1 xc:none "$build/text-$cell.png"
    fi
done
# The field, its dots, the lines under it and the progress bar, drawn at twice their size on a
# 1920x1080 screen; the script scales them to the screen (hyprdori.script, screen_scale), so they
# stay sharp. The field is the lock screen's: 338 by 38 with a 2 px outline and the windows'
# corners (Settings > Style > Corner radius); the lines 16 pt, the farewell 60.
ew=$((2 * 338)) eh=$((2 * 38)) er=$((2 * field_radius))
if ((field_radius > 0)); then
    field_shape="roundrectangle 2,2 $((ew - 3)),$((eh - 3)) $er,$er"
else
    field_shape="rectangle 2,2 $((ew - 3)),$((eh - 3))"
fi
magick -size "${ew}x$eh" xc:none -fill "$field" -stroke "$accent" -strokewidth 4 \
    -draw "$field_shape" "$build/entry.png"
magick -background none -fill "$subtext" -font "$font" -pointsize 32 label:"Speak, friend, and enter!" "$build/hint.png"
magick -background none -fill "$yellow" -font "$font" -pointsize 32 label:"Tell me, friend, when did you abandon reason for madness?" "$build/wrong1.png"
magick -background none -fill "$red" -font "$font" -pointsize 32 label:"You shall not pass!" "$build/wrong2.png"
magick -background none -fill "$magenta" -font "$font" -pointsize 120 label:"Go back to the Shadow!" "$build/farewell.png"
# The dots: the font's ● (the lines' font, or JetBrains Mono where it has none), drawn large and
# made ready at every size from 4 to 24 px (bullet-N.png), as Plymouth shrinks an image by
# sampling it, which leaves a small dot square; the script picks the one for the screen
# (bullets.script, its @BULLETS@). bullet.png, larger, is shrunk or grown for any other size. With
# no font that has one, a drawn circle
has_char() {
    local range c=$((16#$2))
    for range in $(fc-query -f '%{charset}\n' "$1" 2>/dev/null); do
        ((c >= 16#${range%-*} && c <= 16#${range#*-})) && return 0
    done
    return 1
}
dot_font=$font
has_char "$dot_font" 25cf || dot_font=$(fc-match -f '%{file}' "JetBrainsMono Nerd Font")
if has_char "$dot_font" 25cf; then
    magick -background none -fill "$foreground" -font "$dot_font" -pointsize 400 label:"●" -trim +repage "$build/dot.png"
else
    magick -size 400x400 xc:none -fill "$foreground" -draw "circle 200,200 200,8" -trim +repage "$build/dot.png"
fi
magick "$build/dot.png" -resize 48x48 -background none -gravity center -extent 48x48 "$build/bullet.png"
: >"$build/bullets.script"
for px in {4..24}; do
    magick "$build/dot.png" -resize "${px}x$px" -background none -gravity center -extent "${px}x$px" "$build/bullet-$px.png"
    echo "bullet.sized[$px] = Image(\"bullet-$px.png\");" >>"$build/bullets.script"
done
rm "$build/dot.png"
# The progress bar 14 px high, rounded (fully) or square as the field: its track, and the bar in
# three parts, its ends and a middle the script stretches, so the ends keep their shape
ph=$((2 * 14)) pr=14
if ((field_radius > 0)); then
    track_shape="roundrectangle 0,0 $((ew - 1)),$((ph - 1)) $pr,$pr" end_shape="circle $pr,$pr $pr,0"
else
    track_shape="rectangle 0,0 $((ew - 1)),$((ph - 1))" end_shape="rectangle 0,0 $((2 * pr - 1)),$((ph - 1))"
fi
magick -size "${ew}x$ph" xc:none -fill "${foreground}2e" -draw "$track_shape" "$build/progress_box.png"
magick -size "$((2 * pr))x$ph" xc:none -fill "$accent" -draw "$end_shape" "$build/end.png"
magick "$build/end.png" -crop "${pr}x$ph+0+0" +repage "$build/progress_left.png"
magick "$build/end.png" -crop "${pr}x$ph+$pr+0" +repage "$build/progress_right.png"
magick -size "1x$ph" "xc:$accent" "$build/progress_middle.png"
rm "$build/end.png"
# Encrypted drives get the password field first; without them the progress bar shows from the start
encrypted=0
grep -qE '^HOOKS=.*\b(sd-)?encrypt\b' /etc/mkinitcpio.conf && encrypted=1
# The bar's duration: from the first drive unlocked (or the splash started) to the splash
# ending, in this boot's journal; 3 to 20 s, 8 s when the journal has neither (a first install)
boot_seconds=8.0
if [[ $mode == install ]]; then
    boot_seconds=$(journalctl -b 0 -o short-monotonic _PID=1 2>/dev/null | awk -v enc="$encrypted" '
        { line = $0; sub(/^\[ */, "", line); t = line + 0 }
        !start && enc == 1 && /Finished Cryptography Setup for / { start = t }
        !start && enc == 0 && /Started Show Plymouth Boot Screen/ { start = t }
        start && /Starting Terminate Plymouth Boot Screen/ { end = t }
        END {
            d = (start && end > start) ? end - start : 8
            if (d < 3) d = 3
            if (d > 20) d = 20
            printf "%.1f", d
        }')
fi
sed -e "s/@BG_RGB@/$(rgb "$background")/" -e "s/@TEXT_RGB@/$(rgb "$subtext")/" -e "s/@ENCRYPTED@/$encrypted/" \
    -e "s/@BOOT_SECONDS@/$boot_seconds/" "$here/hyprdori.script" |
    awk -v bullets="$build/bullets.script" '/^@BULLETS@$/ { while ((getline line < bullets) > 0) print line; next } 1' \
        >"$build/hyprdori.script"
rm "$build/bullets.script"
sed -e "s/@BG@/${background#\#}/" "$here/hyprdori.plymouth" >"$build/hyprdori.plymouth"

if [[ $mode == preview* ]]; then
    # Laid out as hyprdori.script does it, on a screen of --size: everything scaled by the larger
    # of width / 1920 and height / 1200, the field centered, the logo 40 px above it, the line
    # 16 px under it, the text logo 45 px from the bottom (all scaled); either logo smaller where it
    # doesn't fit
    sw=${size%x*} sh=${size#*x}
    f=$(awk -v w="$sw" -v h="$sh" 'BEGIN { s = w / 1920; if (h / 1200 > s) s = h / 1200; print s }')
    shown="$build/shown"
    mkdir "$shown"
    # each image drawn at twice the size, at this screen's: as the script's scaled()
    for name in entry hint farewell bullet progress_box progress_left progress_right progress_middle; do
        dims=$(magick identify -format '%w %h' "$build/$name.png" |
            awk -v f="$f" '{ w = int($1 * f / 2 + 0.5); h = int($2 * f / 2 + 0.5); printf "%dx%d", (w < 1 ? 1 : w), (h < 1 ? 1 : h) }')
        magick "$build/$name.png" -resize "$dims!" "$shown/$name.png"
    done
    width() { magick identify -format %w "$1"; }
    height() { magick identify -format %h "$1"; }
    scaled() { awk -v v="$1" -v f="$f" 'BEGIN { printf "%d", v * f + 0.5 }'; }
    # A logo at most MAX_W by MAX_H, the same shape (the script's fit_image): its new size WxH
    fit() {
        magick identify -format '%w %h' "$1" | awk -v mw="$2" -v mh="$3" '{
            r = 1; if ($1 > mw) r = mw / $1; if ($2 * r > mh) r = mh / $2; if (r <= 0) r = 0.01
            printf "%dx%d", int($1 * r), int($2 * r) }'
    }
    if [[ $mode == preview-farewell ]]; then
        magick -size "${sw}x$sh" "xc:$background" "$shown/farewell.png" -gravity center -composite "$preview"
        echo "Preview: $preview"
        exit 0
    fi
    ew=$(width "$shown/entry.png") eh=$(height "$shown/entry.png")
    ex=$(((sw - ew) / 2)) ey=$(((sh - eh) / 2))
    above=$(scaled 40) below=$(scaled 16) bottom=$(scaled 45) spare=$(scaled 30) hh=$(height "$shown/hint.png")
    # the logos in rows of 18 px scaled: as drawn, or the next larger drawing scaled (the script's at_cell)
    cell=$(scaled 18) from=${cells[-1]}
    for ((i = ${#cells[@]} - 1; i >= 0; i--)); do
        ((cells[i] >= cell)) && from=${cells[i]}
    done
    for name in logo text; do
        dims=$(magick identify -format '%w %h' "$build/$name-$from.png" |
            awk -v r="$cell / $from" 'BEGIN { split(r, p, " / "); r = p[1] / p[2] } { printf "%dx%d", int($1 * r + 0.5), int($2 * r + 0.5) }')
        magick "$build/$name-$from.png" -resize "$dims!" "$shown/$name.png"
    done
    magick "$shown/logo.png" -resize "$(fit "$shown/logo.png" $((sw * 8 / 10)) $((ey - above - spare)))!" "$shown/logo.png"
    magick "$shown/text.png" -resize "$(fit "$shown/text.png" $((sw * 8 / 10)) $((sh - bottom - (ey + eh + below + hh + spare))))!" "$shown/text.png"
    lw=$(width "$shown/logo.png") lh=$(height "$shown/logo.png")
    tw=$(width "$shown/text.png") th=$(height "$shown/text.png")
    logos=("$shown/logo.png" -geometry +$(((sw - lw) / 2))+$((ey - above - lh)) -composite
        "$shown/text.png" -geometry +$(((sw - tw) / 2))+$((sh - bottom - th)) -composite)
    if [[ $mode == preview-progress ]]; then
        bh=$(height "$shown/progress_box.png") lw=$(width "$shown/progress_left.png") rw=$(width "$shown/progress_right.png")
        py=$((ey + eh / 2 - bh / 2)) bw=$((ew * 6 / 10))
        magick -size "${sw}x$sh" "xc:$background" "${logos[@]}" \
            "$shown/progress_box.png" -geometry +$ex+$py -composite \
            "$shown/progress_left.png" -geometry +$ex+$py -composite \
            \( "$shown/progress_middle.png" -resize "$((bw - lw - rw))x$bh!" \) -geometry +$((ex + lw))+$py -composite \
            "$shown/progress_right.png" -geometry +$((ex + bw - rw))+$py -composite \
            "$preview"
        echo "Preview: $preview"
        exit 0
    fi
    # three dots, 9 px with 4 px gaps (scaled), centered in the field
    dot=$(scaled 9) gap=$(scaled 4)
    dx=$((ex + ew / 2 - (3 * (dot + gap) - gap) / 2)) dy=$((ey + eh / 2 - dot / 2))
    dots=()
    for i in 0 1 2; do
        if [[ -e $build/bullet-$dot.png ]]; then
            dots+=(\( "$build/bullet-$dot.png" \) -geometry +$((dx + i * (dot + gap)))+$dy -composite)
        else
            dots+=(\( "$build/bullet.png" -resize "${dot}x$dot!" \) -geometry +$((dx + i * (dot + gap)))+$dy -composite)
        fi
    done
    magick -size "${sw}x$sh" "xc:$background" "${logos[@]}" \
        "$shown/entry.png" -geometry +$ex+$ey -composite "${dots[@]}" \
        "$shown/hint.png" -geometry +$(((sw - $(width "$shown/hint.png")) / 2))+$((ey + eh + below)) -composite \
        "$preview"
    echo "Preview: $preview"
    exit 0
fi

theme=/usr/share/plymouth/themes/hyprdori
install -d -m 0755 "$theme"
install -m 0644 "$build"/* "$theme"/
install -D -m 0644 "$here/luks-poweroff" /etc/initcpio/install/luks-poweroff
install -D -m 0644 "$here/luks-poweroff.hook" /etc/initcpio/hooks/luks-poweroff
# after sd-encrypt (its units' failure), or before busybox's encrypt (it asks first)
if ! grep -q '^HOOKS=.*\bluks-poweroff\b' /etc/mkinitcpio.conf; then
    if grep -qE '^HOOKS=.*\bsd-encrypt\b' /etc/mkinitcpio.conf; then
        sed -i '/^HOOKS=/s/\bsd-encrypt\b/sd-encrypt luks-poweroff/' /etc/mkinitcpio.conf
    else
        sed -i -E '/^HOOKS=/s/([( ])encrypt\b/\1luks-poweroff encrypt/' /etc/mkinitcpio.conf
    fi
fi
# With Hyprdori's login screen, the splash kept on screen until it or the desktop replaces it
# (sddm.service starts after plymouth-quit.service), so no text console shows in between. Not
# with another login screen or none: a console login would be left behind the last frame
dropin=/etc/systemd/system/plymouth-quit.service.d/hyprdori.conf
if [[ -f /etc/sddm.conf.d/hyprdori.conf ]]; then
    install -D -m 0644 /dev/stdin "$dropin" <<'EOF'
# Written by plymouth/install.sh in Hyprdori: the splash stays on screen until the login
# screen or the desktop draws over it, with no text console in between
[Service]
ExecStart=
ExecStart=-/usr/bin/plymouth quit --retain-splash
EOF
else
    rm -f "$dropin"
    rmdir "${dropin%/*}" 2>/dev/null || true
fi
systemctl daemon-reload
plymouth-set-default-theme -R hyprdori
echo "Installed (the progress bar fills in ${boot_seconds} s). The boot splash shows at the next boot."
