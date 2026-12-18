"""Deterministic validator for TaskTasker pixel-art sources, runtime spritesheets, and metadata.

Designed to run both locally and in Linux CI (GitHub Actions) WITHOUT requiring LibreSprite
to be installed in the CI runner. Exits with code 0 on success or 1 on any integrity error.
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path
from PIL import Image

REPO_ROOT = Path(__file__).resolve().parents[3]
if str(REPO_ROOT / "tools" / "pixel_art") not in sys.path:
    sys.path.insert(0, str(REPO_ROOT / "tools" / "pixel_art"))

from ase_builder import read_ase_composited  # noqa: E402

REQUIRED_MASCOT_STATES = {
    "idle",
    "blink",
    "curious_look",
    "curious_scratch",
    "sleep",
    "wake",
    "pet",
    "task_complete",
    "celebrate",
    "focus",
}

REQUIRED_EFFECTS = {"pixel_heart", "pixel_star", "pixel_zzz", "pixel_flame"}

FORBIDDEN_PERSONAL_PATH_RE = re.compile(
    r"(?i)(c:\\\\users\\\\|c:/users/|/home/joel|/users/joel)"
)


def fail(errors: list[str], msg: str) -> None:
    errors.append(msg)


def validate_pubspec_assets(errors: list[str]) -> None:
    pubspec = REPO_ROOT / "pubspec.yaml"
    if not pubspec.exists():
        fail(errors, "pubspec.yaml not found")
        return
    in_assets = False
    asset_entries: list[str] = []
    for raw_line in pubspec.read_text(encoding="utf-8").splitlines():
        stripped = raw_line.strip()
        if stripped == "assets:":
            in_assets = True
            continue
        if in_assets:
            if stripped.startswith("- "):
                asset_entries.append(stripped[2:].strip().strip("'\""))
            elif stripped and not stripped.startswith("#"):
                in_assets = False

    if not asset_entries:
        fail(errors, "No asset entries found in pubspec.yaml")
        return

    for entry in asset_entries:
        p = REPO_ROOT / entry
        if not p.exists():
            fail(errors, f"pubspec.yaml asset path missing: {entry}")
        elif p.is_dir() and not any(p.iterdir()):
            fail(errors, f"pubspec.yaml asset directory is empty: {entry}")


def validate_mascot_runtime_and_source(errors: list[str]) -> None:
    atlas_path = REPO_ROOT / "assets" / "pixel_art" / "mascot" / "animations" / "mascot_atlas.json"
    pal_path = REPO_ROOT / "assets" / "pixel_art" / "mascot" / "palettes" / "sapo_palette.json"
    ase_path = REPO_ROOT / "art_source" / "mascot" / "sapo_mascot.ase"

    for p in (atlas_path, pal_path, ase_path):
        if not p.exists():
            fail(errors, f"Missing required mascot file: {p.relative_to(REPO_ROOT)}")
            return

    atlas = json.loads(atlas_path.read_text(encoding="utf-8"))
    sheet_rel = atlas.get("spritesheet", "")
    sheet_path = REPO_ROOT / sheet_rel
    if not sheet_path.exists():
        fail(errors, f"Mascot spritesheet missing: {sheet_rel}")
        return

    with Image.open(sheet_path) as im_verify:
        im_verify.verify()

    with Image.open(sheet_path) as sheet:
        if sheet.mode != "RGBA":
            fail(errors, f"Mascot spritesheet must be RGBA, got {sheet.mode}")
        fw = int(atlas["frameWidth"])
        fh = int(atlas["frameHeight"])
        cols = int(atlas["columns"])
        rows = int(atlas["rows"])
        total = int(atlas["totalFrames"])

        if (fw, fh) != (64, 64):
            fail(errors, f"Expected 64x64 mascot frames, got {fw}x{fh}")
        if sheet.size != (atlas["sheetWidth"], atlas["sheetHeight"]) or sheet.size != (cols * fw, rows * fh):
            fail(errors, f"Spritesheet size {sheet.size} mismatches atlas grid {cols}x{rows} of {fw}x{fh}")

        states = atlas.get("states", {})
        aliases = atlas.get("aliases", {})
        schema_version = int(atlas.get("schemaVersion", 1))

        # Check all 10 required canonical/legacy states resolve cleanly (directly or via aliases)
        for req in REQUIRED_MASCOT_STATES:
            target = req if req in states else aliases.get(req)
            if not target or target not in states:
                fail(errors, f"Missing required mascot state or alias: '{req}'")

        if schema_version >= 2:
            if len(states) < 51:
                fail(errors, f"Expected >=51 official V00-B states in schemaVersion 2, got {len(states)}")
            transitions = atlas.get("transitions", {})
            for t_key, t_slug in transitions.items():
                if t_slug not in states:
                    fail(errors, f"Transition '{t_key}' points to missing state '{t_slug}'")

        seen_durations: set[int] = set()
        checked_tiles: set[tuple[int, int, int, int]] = set()
        for s_name, s_data in states.items():
            category = s_data.get("category", "")
            if category in ("temporary", "transition") and bool(s_data.get("loop", False)):
                fail(errors, f"Non-persistent state '{s_name}' (category={category}) must have loop=false")
            next_st = s_data.get("nextState")
            if next_st not in states:
                fail(errors, f"State '{s_name}' references invalid nextState '{next_st}'")
            frames = s_data.get("frames", [])
            if not frames:
                fail(errors, f"State '{s_name}' has 0 frames")
            for f in frames:
                x, y, w, h = f["x"], f["y"], f["w"], f["h"]
                dur = f["durationMs"]
                seen_durations.add(dur)
                if not (20 <= dur <= 5000):
                    fail(errors, f"State '{s_name}' frame {f['index']} has out-of-range durationMs={dur}")
                if x < 0 or y < 0 or x + w > sheet.width or y + h > sheet.height or (w, h) != (fw, fh):
                    fail(errors, f"State '{s_name}' frame {f['index']} has invalid rect ({x},{y},{w},{h})")
                rect_key = (x, y, w, h)
                if rect_key not in checked_tiles:
                    checked_tiles.add(rect_key)
                    crop = sheet.crop((x, y, x + w, y + h))
                    for cx, cy in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)):
                        if crop.getpixel((cx, cy))[3] != 0:
                            fail(errors, f"Frame {f['index']} corner ({cx},{cy}) is not transparent")
                    if crop.getbbox() is None:
                        fail(errors, f"Frame {f['index']} in state '{s_name}' is completely empty")

        if len(seen_durations) < 5:
            fail(errors, f"Expected variable per-frame durations, found only {sorted(seen_durations)}")

        # Cross-check .ase master file parity
        aw, ah, ase_frames, ase_tags, ase_layers = read_ase_composited(ase_path)
        if (aw, ah) != (fw, fh) or len(ase_frames) != total:
            fail(errors, f".ase master mismatch: size=({aw},{ah}) frames={len(ase_frames)} vs atlas {total}")
        if len(ase_layers) < 4:
            fail(errors, f"Expected multi-layer .ase master (>=4 layers), found {ase_layers}")
        if schema_version == 1 and {t.name for t in ase_tags} != set(states.keys()):
            fail(errors, f".ase tags {[t.name for t in ase_tags]} mismatch atlas states {list(states.keys())}")


def validate_effects(errors: list[str]) -> None:
    ef_atlas_path = REPO_ROOT / "assets" / "pixel_art" / "effects" / "effects_atlas.json"
    if not ef_atlas_path.exists():
        fail(errors, "Missing effects_atlas.json")
        return
    data = json.loads(ef_atlas_path.read_text(encoding="utf-8"))
    effects = data.get("effects", {})
    missing = REQUIRED_EFFECTS - set(effects.keys())
    if missing:
        fail(errors, f"Missing required effect sprites: {sorted(missing)}")

    for name, meta in effects.items():
        sh_path = REPO_ROOT / meta["spritesheet"]
        ase_path = REPO_ROOT / "art_source" / "effects" / f"{name}.ase"
        if not sh_path.exists() or not ase_path.exists():
            fail(errors, f"Effect '{name}' missing spritesheet or .ase source")
            continue
        with Image.open(sh_path) as im_v:
            im_v.verify()
        with Image.open(sh_path) as sh:
            if sh.mode != "RGBA":
                fail(errors, f"Effect '{name}' must be RGBA, got {sh.mode}")
            ew, eh = meta["frameWidth"], meta["frameHeight"]
            if (ew, eh) != (16, 16):
                fail(errors, f"Effect '{name}' expected 16x16, got {ew}x{eh}")
            for f in meta["frames"]:
                crop = sh.crop((f["x"], f["y"], f["x"] + f["w"], f["y"] + f["h"]))
                if crop.getbbox() is None:
                    fail(errors, f"Effect '{name}' frame {f['index']} is empty")
                if crop.getpixel((0, 0))[3] != 0:
                    fail(errors, f"Effect '{name}' frame {f['index']} lacks corner transparency")


def validate_no_personal_paths(errors: list[str]) -> None:
    scan_roots = [
        REPO_ROOT / "tools" / "pixel_art",
        REPO_ROOT / "assets" / "pixel_art",
        REPO_ROOT / "art_source" / "palettes",
        REPO_ROOT / "docs" / "art",
        REPO_ROOT / ".agents",
    ]
    self_path = Path(__file__).resolve()
    for root in scan_roots:
        if not root.exists():
            continue
        for p in root.rglob("*"):
            if p.resolve() == self_path:
                continue
            if p.is_file() and p.suffix.lower() in {".py", ".json", ".md", ".gpl", ".yaml", ".yml"}:
                text = p.read_text(encoding="utf-8", errors="ignore")
                m = FORBIDDEN_PERSONAL_PATH_RE.search(text)
                if m:
                    fail(errors, f"Personal absolute path '{m.group(0)}' leaked in {p.relative_to(REPO_ROOT)}")


def main() -> int:
    errors: list[str] = []
    validate_pubspec_assets(errors)
    validate_mascot_runtime_and_source(errors)
    validate_effects(errors)
    validate_no_personal_paths(errors)

    if errors:
        print("PIXEL-ART ASSET VALIDATION FAILED:")
        for err in errors:
            print(f"  - {err}")
        return 1

    print("PIXEL-ART ASSET VALIDATION PASSED: all .ase sources, spritesheets, atlases, palettes, and pubspec entries are valid.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
