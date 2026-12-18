#!/usr/bin/env bash
# zathura reads PDFs with the mupdf plugin, faster than the poppler one and also opening EPUB,
# MOBI, FictionBook and XPS; the two conflict, so installing it removes the poppler plugin
# (pacman's --ask=4: yes to removing a conflicting package). hyprdori-update doesn't install newly
# listed packages, so it's installed here and goes in install.sh's record. Then
# ~/.config/mimeapps.list gets what packages/mimeapps.list gained with it: e-books and XPS open in
# zathura; tracker music, older sound formats, m3u and pls playlists and stream links in mpv. Only
# types the file doesn't set already: a choice of the user's stays.
if ! pacman -Q zathura-pdf-mupdf &>/dev/null; then
    sudo -v || exit 1
    sudo pacman -S --needed --noconfirm --ask=4 zathura-pdf-mupdf || exit 1
    pacman -Q zathura-pdf-mupdf &>/dev/null || exit 1
    if [[ -f /etc/hyprdori/install.log ]]; then
        printf '%s package zathura-pdf-mupdf\n' "$(date +%F)" | sudo tee -a /etc/hyprdori/install.log >/dev/null
    fi
    echo "zathura reads PDFs with the mupdf plugin (zathura-pdf-poppler removed)"
fi

zathura=(application/epub+zip application/x-mobipocket-ebook application/x-fictionbook+xml application/oxps)
mpv=(
    video/matroska video/vnd.avi application/vnd.ms-asf video/x-flic audio/vnd.wave
    audio/matroska audio/x-it audio/x-mod audio/x-s3m audio/x-xm audio/basic audio/AMR
    audio/AMR-WB audio/x-gsm audio/x-speex audio/x-speex+ogg audio/x-aiff audio/x-aifc
    audio/vnd.rn-realaudio audio/x-ape audio/x-musepack audio/x-wavpack audio/x-tta audio/ac3
    audio/vnd.dts audio/x-mpegurl audio/x-scpls x-scheme-handler/rtsp x-scheme-handler/rtmp
    x-scheme-handler/mms x-scheme-handler/mmsh
)
mimeapps=${XDG_CONFIG_HOME:-$HOME/.config}/mimeapps.list
[[ -f $mimeapps ]] || exit 0
# in_file TYPE: the file names an app for it already (in any section, as text, not a pattern)
in_file() { awk -F= -v type="$1" '$1 == type { found = 1 } END { exit !found }' "$mimeapps"; }
added=()
for type in "${zathura[@]}"; do in_file "$type" || added+=("$type=org.pwmt.zathura.desktop"); done
for type in "${mpv[@]}"; do in_file "$type" || added+=("$type=mpv.desktop"); done
((${#added[@]})) || exit 0
if grep -q '^\[Default Applications\]' "$mimeapps"; then
    tmp=$(mktemp) || exit 1
    awk -v lines="$(printf '%s\n' "${added[@]}")" '
        { print }
        /^\[Default Applications\]/ && !done { printf "%s\n", lines; done = 1 }
    ' "$mimeapps" >"$tmp" && cat "$tmp" >"$mimeapps"
    rm -f "$tmp"
else
    printf '\n[Default Applications]\n%s\n' "$(printf '%s\n' "${added[@]}")" >>"$mimeapps"
fi
echo "Open with zathura and mpv: ${#added[@]} more file types (~/.config/mimeapps.list)"
