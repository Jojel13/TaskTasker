"""Exports the official V00-B deduplicated runtime spritesheet, atlas JSON, and palette
into `assets/pixel_art/mascot/` for Flutter production consumption.

Key engineering optimizations:
- Exact SHA-256 pixel-level frame deduplication across all 51 animations (445 logical
  frame slots packed into only unique 64x64 tiles -> ~35-50% less decoded RGBA RAM!).
- Excludes historical H00/H01 and rejected Phase 1 concepts from APK assets.
- Preserves 100% backward compatibility with the 10 legacy state names via explicit
  `aliases` + state resolution in `MascotAtlas`.
- Archives the previous v1.1 `art_source/mascot/sapo_mascot.ase` to `legacy/` before
  updating the master reference.
"""

from __future__ import annotations

import hashlib
import json
import math
import shutil
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_lab_and_master import load_all_manifests  # noqa: E402
from v00_core import (  # noqa: E402
    ANCHOR_X,
    ANCHOR_Y,
    CANVAS_H,
    CANVAS_W,
    C_TRANS,
    GROUND_Y,
    LEGACY_DIR,
    OFFICIAL_SRC_ROOT,
    REPO_ROOT,
    V00_EXTENDED_PALETTE_ENTRIES,
)

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from ase_builder import (  # noqa: E402
    AseDocument,
    FrameTag,
    export_gpl_palette,
    export_json_palette,
)

# Canonical legacy alias mapping (keeps existing Flutter widgets & tests 100% compatible)
LEGACY_ALIASES: dict[str, str] = {
    "idle": "a01_idle_breathe",
    "blink": "a02_blink_single",
    "curious_look": "a04_look_around",
    "curious_scratch": "a05_scratch_belly",
    "sleep": "d03_sleep_seated",
    "wake": "d06_wake_up",
    "pet": "f01_pet_affection",
    "task_complete": "f04_task_complete",
    "celebrate": "f06_level_up",
    "focus": "e07_focus_hachimaki",
}

# Cooldowns (ms) per state tuned for natural Tamagotchi pacing without spam
COOLDOWN_MS_BY_SLUG: dict[str, int] = {
    "a02_blink_single": 1500,
    "a03_blink_double": 3500,
    "a04_look_around": 5000,
    "a05_scratch_belly": 14000,
    "a06_yawn": 22000,
    "a07_stretch_arms": 26000,
    "b01_crouch": 4000,
    "b02_jump_small": 1200,
    "b03_jump_high": 4000,
    "c01_happy": 1200,
    "c02_excited": 3000,
    "c03_surprised": 1200,
    "c04_curious": 4000,
    "c05_confused": 5000,
    "c06_worried": 180000,  # 3 min anti-anxiety cooldown
    "c07_shy": 6000,
    "c08_determined": 5000,
    "d01_sleepy": 12000,
    "f01_pet_affection": 900,
    "f02_wave": 1500,
    "f03_tap_react": 500,
    "f04_task_complete": 800,
    "f05_dance": 2000,
    "f06_level_up": 0,
}

# Semantic nextState when a non-looping animation completes
NEXT_STATE_BY_SLUG: dict[str, str] = {
    "b06_sit_down": "d03_sleep_seated",
    "d02_falling_asleep": "d03_sleep_seated",
    "t01_stand_to_sit": "d03_sleep_seated",
    "t03_idle_to_focus": "e07_focus_hachimaki",
    "t05_idle_to_sleep": "d03_sleep_seated",
    "t07_idle_to_jump": "b02_jump_small",
    "t09_idle_to_interact": "f01_pet_affection",
}

TRANSITION_GRAPH: dict[str, str] = {
    "idle->seated": "t01_stand_to_sit",
    "seated->idle": "t02_sit_to_stand",
    "idle->focus": "t03_idle_to_focus",
    "focus->idle": "t04_focus_to_idle",
    "idle->sleep": "t05_idle_to_sleep",
    "sleep->wake": "t06_sleep_to_wake",
    "idle->jump": "t07_idle_to_jump",
    "land->idle": "t08_land_to_idle",
    "idle->interact": "t09_idle_to_interact",
    "celebrate->idle": "t10_celebrate_to_idle",
}


def main() -> None:
    manifests = load_all_manifests()
    anim_root = OFFICIAL_SRC_ROOT / "animations"

    # 1. Preserve previous v1.1 sapo_mascot.ase in legacy/ if not already archived
    prod_ase = REPO_ROOT / "art_source" / "mascot" / "sapo_mascot.ase"
    v11_archive = LEGACY_DIR / "sapo_mascot_v1_1_archive.ase"
    if prod_ase.exists() and not v11_archive.exists():
        shutil.copy2(prod_ase, v11_archive)

    # 2. Exact pixel-level SHA-256 deduplication across all 51 official animations!
    unique_tiles: list[Image.Image] = []
    hash_to_tile_idx: dict[str, int] = {}
    logical_slots = 0
    states_tile_refs: dict[str, list[tuple[int, int, str]]] = {}

    for m in manifests:
        slug = m["slug"]
        strip = Image.open(anim_root / slug / f"{slug}_sheet.png").convert("RGBA")
        refs: list[tuple[int, int, str]] = []
        for i in range(m["frameCount"]):
            fr = strip.crop((i * CANVAS_W, 0, (i + 1) * CANVAS_W, CANVAS_H))
            h = hashlib.sha256(fr.tobytes()).hexdigest()
            if h not in hash_to_tile_idx:
                hash_to_tile_idx[h] = len(unique_tiles)
                unique_tiles.append(fr)
            tile_idx = hash_to_tile_idx[h]
            f_meta = m["frames"][i]
            refs.append((tile_idx, int(f_meta["durationMs"]), str(f_meta.get("keyPose", ""))))
            logical_slots += 1
        states_tile_refs[slug] = refs

    # 3. Pack unique tiles into compact power-of-two-friendly grid (cols=16)
    cols = 16
    rows = math.ceil(len(unique_tiles) / cols)
    sheet_w = cols * CANVAS_W
    sheet_h = rows * CANVAS_H
    runtime_sheet = Image.new("RGBA", (sheet_w, sheet_h), C_TRANS)
    for idx, tile in enumerate(unique_tiles):
        tx = (idx % cols) * CANVAS_W
        ty = (idx // cols) * CANVAS_H
        runtime_sheet.paste(tile, (tx, ty))

    runtime_sheet_rel = "assets/pixel_art/mascot/spritesheets/sapo_mascot_sheet.png"
    runtime_sheet_path = REPO_ROOT / runtime_sheet_rel
    runtime_sheet_path.parent.mkdir(parents=True, exist_ok=True)
    runtime_sheet.save(runtime_sheet_path, optimize=True)

    # 4. Build runtime atlas JSON (`schemaVersion: 2`)
    states_json: dict[str, dict] = {}
    for m in manifests:
        slug = m["slug"]
        refs = states_tile_refs[slug]
        frame_specs = []
        for step_idx, (tile_idx, dur_ms, kp) in enumerate(refs):
            frame_specs.append({
                "index": tile_idx,
                "step": step_idx,
                "x": (tile_idx % cols) * CANVAS_W,
                "y": (tile_idx // cols) * CANVAS_H,
                "w": CANVAS_W,
                "h": CANVAS_H,
                "durationMs": dur_ms,
                "keyPose": kp,
            })
        category = str(m["category"])
        effective_loop = bool(m["loop"]) if category == "persistent" else False
        next_state = slug if effective_loop else NEXT_STATE_BY_SLUG.get(slug, "a01_idle_breathe")
        states_json[slug] = {
            "id": m["id"],
            "group": m["group"],
            "batch": m["batch"],
            "title": m["title"],
            "category": category,
            "fromFrame": refs[0][0],
            "toFrame": refs[-1][0],
            "loop": effective_loop,
            "priority": int(m["priority"]),
            "cooldownMs": int(COOLDOWN_MS_BY_SLUG.get(slug, 0)),
            "nextState": next_state,
            "defaultCycles": 1,
            "totalDurationMs": sum(r[1] for r in refs),
            "usesV00eSparkle": bool(m.get("usesV00eSparkle", False)),
            "accessories": m.get("accessories", []),
            "effects": m.get("effects", []),
            "maxRadiusFromCenterPx": m.get("maxRadiusFromCenterPx", 0),
            "dashboardCircleSafe": bool(m.get("dashboardCircleSafe", True)),
            "frames": frame_specs,
        }

    all_safe = all(s["dashboardCircleSafe"] for s in states_json.values())
    max_r = max((s["maxRadiusFromCenterPx"] for s in states_json.values()), default=0)
    raw_bytes_unopt = 1024 * (math.ceil(logical_slots / 16) * 64) * 4
    raw_bytes_opt = sheet_w * sheet_h * 4
    png_bytes = runtime_sheet_path.stat().st_size

    atlas = {
        "schemaVersion": 2,
        "characterId": "sapinho_v00_b_official",
        "designVersion": "V00-B",
        "filterQuality": "none",
        "spritesheet": runtime_sheet_rel,
        "sheetWidth": sheet_w,
        "sheetHeight": sheet_h,
        "frameWidth": CANVAS_W,
        "frameHeight": CANVAS_H,
        "columns": cols,
        "rows": rows,
        "totalFrames": len(unique_tiles),
        "logicalFrameSlots": logical_slots,
        "deduplicatedSavedFrames": logical_slots - len(unique_tiles),
        "decodedRgbaBytes": raw_bytes_opt,
        "pngFileBytes": png_bytes,
        "dashboardSafeRadiusPx": 29.44,
        "maxGlobalRadiusPx": max_r,
        "allDashboardCircleSafe": all_safe,
        "anchor": {"x": ANCHOR_X, "y": ANCHOR_Y},
        "groundY": GROUND_Y,
        "aliases": LEGACY_ALIASES,
        "transitions": TRANSITION_GRAPH,
        "states": states_json,
    }

    atlas_path = REPO_ROOT / "assets" / "pixel_art" / "mascot" / "animations" / "mascot_atlas.json"
    atlas_path.parent.mkdir(parents=True, exist_ok=True)
    atlas_path.write_text(json.dumps(atlas, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

    # 5. Export official palette into runtime & art_source/palettes
    pal_runtime = REPO_ROOT / "assets" / "pixel_art" / "mascot" / "palettes" / "sapo_palette.json"
    export_json_palette(V00_EXTENDED_PALETTE_ENTRIES, "TaskTasker Sapinho V00-B Official", pal_runtime)
    export_json_palette(
        V00_EXTENDED_PALETTE_ENTRIES,
        "TaskTasker Sapinho V00-B Official",
        REPO_ROOT / "art_source" / "palettes" / "sapo_palette.json",
    )
    export_gpl_palette(
        V00_EXTENDED_PALETTE_ENTRIES,
        "TaskTasker Sapinho V00-B Official",
        REPO_ROOT / "art_source" / "palettes" / "sapo_palette.gpl",
    )

    # 6. Export consolidated editable master `.ase` representing the deduplicated unique tile bank
    master_doc = AseDocument(
        width=CANVAS_W,
        height=CANVAS_H,
        layer_names=["GroundShadow", "Body", "Face", "Accessory", "Effect"],
        palette=V00_EXTENDED_PALETTE_ENTRIES,
        tags=[FrameTag("v00_b_unique_tile_bank", 0, len(unique_tiles) - 1, (127, 182, 102), True)],
    )
    empty_layer = Image.new("RGBA", (CANVAS_W, CANVAS_H), C_TRANS)
    for tile in unique_tiles:
        master_doc.add_frame(140, [empty_layer, tile, empty_layer, empty_layer, empty_layer])
    master_doc.save(prod_ase)

    report = {
        "totalStates": len(states_json),
        "legacyAliases": len(LEGACY_ALIASES),
        "transitions": len(TRANSITION_GRAPH),
        "logicalFrameSlots": logical_slots,
        "uniquePhysicalTiles": len(unique_tiles),
        "deduplicationSavedPct": round((1 - len(unique_tiles) / logical_slots) * 100, 1),
        "sheetSize": [sheet_w, sheet_h],
        "decodedRgbaMiB_before": round(raw_bytes_unopt / (1024 * 1024), 2),
        "decodedRgbaMiB_after": round(raw_bytes_opt / (1024 * 1024), 2),
        "pngSizeKiB": round(png_bytes / 1024, 1),
        "maxGlobalRadiusPx": max_r,
        "allDashboardCircleSafe": all_safe,
    }
    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()
