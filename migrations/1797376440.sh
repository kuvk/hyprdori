#!/usr/bin/env bash
# hyprdori-logo-wallpaper draws its pictures at 8 bits a color now: ImageMagick's 16 add nothing to
# a few flat colors and can double what loading them takes (hyprpaper). Converts the 16-bit ones
# already made in each theme's folder to 8 bits, keeping their date (the newest is a theme's
# default).
shopt -s nullglob
command -v magick >/dev/null || exit 0
converted=0
for f in "${XDG_DATA_HOME:-$HOME/.local/share}"/hyprdori/backgrounds/default/*/dori*.png; do
    [[ $(magick identify -format '%z' "$f" 2>/dev/null) == 16 ]] || continue
    tmp=$(mktemp "${f%.png}.XXXXXX.png") || exit 1
    if magick "$f" -depth 8 "$tmp" && touch -r "$f" "$tmp" && mv -f "$tmp" "$f"; then
        ((++converted))
    else
        rm -f "$tmp"
        exit 1
    fi
done
((converted)) && echo "Converted $converted Hyprdori backgrounds to 8 bits a color"
exit 0
