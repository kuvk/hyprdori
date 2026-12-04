#!/usr/bin/env bash
# Settings > Fonts' "Monospace everywhere" became "Monospace only": the monospace font in the
# shell, Hyprland and the login screen, never in apps, which always get the display font
# (browsers too, so their own choice, hyprdori-browser-theme-setup --follow-font, is gone). The
# saved switch takes its new name, the browsers' flag file goes, and the fonts are applied again.
lib=$HOME/.local/lib/hyprdori
changed=false
for settings in "$HOME"/.local/state/quickshell/by-shell/*/settings.json; do
    [[ -f $settings ]] || continue
    python3 - "$settings" <<'PY' && changed=true
import json, sys
path = sys.argv[1]
saved = json.load(open(path))
if "monoEverywhere" not in saved:
    sys.exit(1)
saved["monoOnly"] = bool(saved.pop("monoEverywhere"))
with open(path, "w") as f:
    json.dump(saved, f, indent=4)
PY
done
flag=${XDG_CONFIG_HOME:-$HOME/.config}/hyprdori/browser-display-font
[[ -e $flag ]] && rm -f "$flag" && changed=true
$changed || exit 0
mapfile -t fonts < <(python3 -c '
import sys
sys.path.insert(0, sys.argv[1])
from theme_colors import shell_settings
s = shell_settings()
print(s["font"], s["displayFont"], "on" if s["monoOnly"] else "off", s["fontHinting"], s["fontAntialiasing"], sep="\n")
' "$lib" 2>/dev/null)
((${#fonts[@]} == 5)) && "$HOME/.local/bin/hyprdori-theme-set" --fonts "${fonts[@]}"
echo "Monospace only (Settings > Fonts) now covers the shell, Hyprland and the login screen; apps keep the display font"
