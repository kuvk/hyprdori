"""Obsidian's colors: each vault Obsidian knows (its obsidian.json) gets current/obsidian.css as
the theme "Hyprdori", in .obsidian/themes/Hyprdori/. A copy, not a link, so a vault synced to
another machine keeps the theme. hyprdori-theme-set runs it every time (also at login), so a
vault opened later is set up at the next run; hyprdori-obsidian-theme runs it by hand or takes
it out again. Choosing the theme is Obsidian's: Settings > Appearance > Themes > Hyprdori.
"""

import json
import os
import shutil
from pathlib import Path

from theme_colors import CURRENT_DIR, HOME

STYLESHEET = CURRENT_DIR / "obsidian.css"
CONFIG = (
    Path(os.environ.get("XDG_CONFIG_HOME", HOME / ".config")) / "obsidian/obsidian.json"
)
NAME = "Hyprdori"
MANIFEST = {
    "name": NAME,
    "version": "1.0.0",
    "minAppVersion": "1.0.0",
    "author": "Hyprdori",
    "description": "The colors and fonts of Hyprdori's theme (hyprdori-theme-set writes it)",
}


def vaults() -> list[Path]:
    """The vaults Obsidian has opened that are still there."""
    try:
        data = json.loads(CONFIG.read_text())
    except (OSError, ValueError):
        return []
    found = []
    for vault in (data.get("vaults") or {}).values():
        path = Path(vault.get("path", "")) if isinstance(vault, dict) else None
        if path and (path / ".obsidian").is_dir() and path not in found:
            found.append(path)
    return found


def write_if_changed(path: Path, content: str) -> bool:
    try:
        if path.read_text() == content:
            return False
    except OSError:
        pass
    path.write_text(content)
    return True


def ours(folder: Path) -> bool:
    """The theme folder holds no theme yet, or Hyprdori's."""
    try:
        manifest = json.loads((folder / "manifest.json").read_text())
    except FileNotFoundError:
        return not (folder / "theme.css").exists()
    except (OSError, ValueError):
        return False
    return isinstance(manifest, dict) and manifest.get("author") == "Hyprdori"


def install(vault: Path) -> list[str]:
    """Sets up one vault; what it did, and what it left alone, as lines to show."""
    if not STYLESHEET.is_file():
        return []
    folder = vault / ".obsidian/themes" / NAME
    # a theme of the same name that Hyprdori didn't write stays
    if not ours(folder):
        return [f"{folder}: left as it is (not Hyprdori's)"]
    folder.mkdir(parents=True, exist_ok=True)
    said = []
    if write_if_changed(
        folder / "manifest.json", json.dumps(MANIFEST, indent=2) + "\n"
    ):
        said.append(f"{folder / 'manifest.json'}: written")
    if write_if_changed(folder / "theme.css", STYLESHEET.read_text()):
        said.append(f"{folder / 'theme.css'}: written")
    return said


def remove(vault: Path) -> list[str]:
    folder = vault / ".obsidian/themes" / NAME
    if not folder.is_dir():
        return []
    if not ours(folder):
        return [f"{folder}: left as it is (not Hyprdori's)"]
    shutil.rmtree(folder)
    return [f"{folder}: removed (Obsidian falls back to its default theme)"]


def install_vaults() -> list[str]:
    said = []
    for vault in vaults():
        said += install(vault)
    return said


def remove_vaults() -> list[str]:
    said = []
    for vault in vaults():
        said += remove(vault)
    return said
