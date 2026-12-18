"""Firefox's, Zen's and Thunderbird's colors: each profile in use gets current/mozilla.css as its
userChrome.css and userContent.css, and a block in its user.js with the two prefs they need.
hyprdori-theme-set runs it every time (also at login), so a profile made later is set up at
the next run; hyprdori-mozilla-theme runs it by hand or takes it out again."""

import configparser
import os
from pathlib import Path

from theme_colors import CURRENT_DIR, HOME

STYLESHEET = CURRENT_DIR / "mozilla.css"
SHEETS = ("userChrome.css", "userContent.css")
CONFIG = Path(os.environ.get("XDG_CONFIG_HOME", HOME / ".config"))
# Where each app keeps profiles.ini: Firefox's newer place and its older one, Zen's newer and
# older ones, Thunderbird's
ROOTS = (
    CONFIG / "mozilla/firefox",
    HOME / ".mozilla/firefox",
    CONFIG / "zen",
    HOME / ".zen",
    HOME / ".thunderbird",
)

BEGIN = "// Hyprdori: begin (hyprdori-theme-set writes this; hyprdori-mozilla-theme --remove takes it out)"
END = "// Hyprdori: end"
PREFS = (
    # userChrome.css and userContent.css are read only with this
    'user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);',
    # With an adw-gtk3 theme the apps use a built-in copy of Adwaita's colors instead of
    # GTK's, so gtk.css wouldn't reach their window frame
    'user_pref("widget.gtk.libadwaita-colors.enabled", false);',
)
BLOCK = "\n".join((BEGIN, *PREFS, END)) + "\n"


def profiles_in_use() -> list[Path]:
    """Each app's profile in use: the one each install names, else the one marked default."""
    found = []
    for root in ROOTS:
        ini = configparser.ConfigParser(interpolation=None)
        try:
            ini.read(root / "profiles.ini")
        except configparser.Error:
            continue
        sections = [ini[name] for name in ini.sections()]
        paths = [
            s["Default"]
            for s in sections
            if s.name.startswith("Install") and s.get("Default")
        ]
        if not paths:
            paths = [
                s["Path"]
                for s in sections
                if s.name.startswith("Profile")
                and s.get("Default") == "1"
                and s.get("Path")
            ]
        for path in paths:
            # a relative path (the usual) is under the root; Path drops the root for an absolute one
            profile = root / path
            if profile.is_dir() and profile not in found:
                found.append(profile)
    return found


def without_block(text: str) -> str:
    lines, kept, inside = text.splitlines(keepends=True), [], False
    for line in lines:
        if line.rstrip("\n") == BEGIN:
            inside = True
        elif inside and line.rstrip("\n") == END:
            inside = False
        elif not inside:
            kept.append(line)
    return "".join(kept)


def ours(sheet: Path) -> bool:
    """A link to Hyprdori's stylesheet, also one made under another home folder."""
    return (
        sheet.is_symlink()
        and Path(os.readlink(sheet)).parts[-3:] == STYLESHEET.parts[-3:]
    )


def link(profile: Path) -> list[str]:
    """Sets up one profile; what it did, and what it left alone, as lines to show."""
    said = []
    chrome = profile / "chrome"
    for name in SHEETS:
        sheet = chrome / name
        if ours(sheet):
            if Path(os.readlink(sheet)) == STYLESHEET:
                continue
            sheet.unlink()
        # a file of the user's own stays, and wins: the profile then has its own look
        elif sheet.exists() or sheet.is_symlink():
            said.append(f"{sheet}: left as it is (not Hyprdori's)")
            continue
        chrome.mkdir(exist_ok=True)
        sheet.symlink_to(STYLESHEET)
        said.append(f"{sheet}: linked")
    user_js = profile / "user.js"
    try:
        text = user_js.read_text()
    except FileNotFoundError:
        text = ""
    rest = without_block(text)
    wanted = rest + ("" if not rest or rest.endswith("\n") else "\n") + BLOCK
    if text != wanted:
        user_js.write_text(wanted)
        said.append(f"{user_js}: prefs written (read at the app's next start)")
    return said


def unlink(profile: Path) -> list[str]:
    said = []
    for name in SHEETS:
        sheet = profile / "chrome" / name
        if ours(sheet):
            sheet.unlink()
            said.append(f"{sheet}: removed")
    user_js = profile / "user.js"
    try:
        text = user_js.read_text()
    except FileNotFoundError:
        return said
    rest = without_block(text)
    if rest != text:
        if rest.strip():
            user_js.write_text(rest)
        else:
            user_js.unlink()
        said.append(f"{user_js}: Hyprdori's prefs taken out")
    return said


def link_profiles() -> list[str]:
    said = []
    for profile in profiles_in_use():
        said += link(profile)
    return said


def unlink_profiles() -> list[str]:
    said = []
    for profile in profiles_in_use():
        said += unlink(profile)
    return said
