"""Export editable .ase pixel-art sources into Flutter runtime assets and visual previews.

Uses LibreSprite CLI (`LIBRESPRITE_BIN` or `libresprite` on PATH) when available to validate
and export spritesheets, with a deterministic pure-Python `.ase` compositor fallback so builds
and exports work reproducibly on any machine without hardcoded paths.
"""

from __future__ import annotations

import json
import os
import shutil
import subprocess
import sys
import tempfile
from collections import Counter
from pathlib import Path
from PIL import Image, ImageDraw

REPO_ROOT = Path(__file__).resolve().parents[3]
if str(REPO_ROOT / "tools" / "pixel_art") not in sys.path:
    sys.path.insert(0, str(REPO_ROOT / "tools" / "pixel_art"))

from ase_builder import FrameTag, read_ase_composited  # noqa: E402

# State metadata enriched with priorities, cooldowns, and fallback transitions for Flutter
STATE_POLICIES: dict[str, dict[str, object]] = {
    "idle": {"loop": True, "priority": 0, "cooldownMs": 0, "nextState": "idle"},
    "blink": {"loop": False, "priority": 1, "cooldownMs": 2200, "nextState": "idle"},
    "curious_look": {"loop": False, "priority": 2, "cooldownMs": 4500, "nextState": "idle"},
    "curious_scratch": {"loop": False, "priority": 2, "cooldownMs": 6000, "nextState": "idle"},
    "sleep": {"loop": True, "priority": 3, "cooldownMs": 0, "nextState": "sleep"},
    "wake": {"loop": False, "priority": 4, "cooldownMs": 1000, "nextState": "idle"},
    "focus": {"loop": True, "priority": 5, "cooldownMs": 0, "nextState": "focus"},
    "task_complete": {"loop": False, "priority": 6, "cooldownMs": 500, "nextState": "idle"},
    "pet": {"loop": False, "priority": 7, "cooldownMs": 400, "nextState": "idle"},
    "celebrate": {"loop": False, "priority": 8, "cooldownMs": 800, "nextState": "idle", "defaultCycles": 2},
}

# Exact 12 AppThemeData palettes from lib/core/theme/theme_config.dart
APP_THEMES_12: list[tuple[str, tuple[int, int, int], tuple[int, int, int], tuple[int, int, int]]] = [
    ("1. Cyberpunk Dark", (7, 11, 20), (17, 17, 30), (32, 138, 240)),
    ("2. Neon Synthwave", (18, 3, 36), (36, 6, 60), (254, 0, 246)),
    ("3. Matrix Terminal", (0, 0, 0), (8, 16, 8), (0, 255, 0)),
    ("4. Minimal Light", (246, 246, 249), (255, 255, 255), (0, 102, 204)),
    ("5. Solarized Ochre", (253, 246, 227), (238, 232, 213), (181, 137, 0)),
    ("6. Aero Glass", (3, 13, 46), (26, 36, 72), (0, 255, 204)),
    ("7. Dracula Classic", (40, 42, 54), (30, 31, 41), (189, 147, 249)),
    ("8. Slate Monochrome", (0, 0, 0), (18, 18, 18), (255, 255, 255)),
    ("9. Steampunk Brass", (17, 13, 10), (31, 24, 19), (212, 175, 55)),
    ("10. Sakura Dream", (23, 19, 36), (35, 27, 54), (255, 183, 197)),
    ("11. Ocean Breeze", (5, 25, 35), (10, 48, 66), (0, 168, 232)),
    ("12. Garden Zen", (11, 27, 16), (22, 50, 32), (78, 159, 61)),
]


def find_libresprite_bin() -> str | None:
    candidate = os.environ.get("LIBRESPRITE_BIN")
    if candidate and Path(candidate).exists():
        return candidate
    return shutil.which("libresprite") or shutil.which("libresprite.exe")


def load_frames_from_ase(
    ase_path: Path, ls_bin: str | None
) -> tuple[int, int, list[tuple[int, Image.Image]], list[FrameTag], list[str], str]:
    """Load composited frames using LibreSprite CLI when available, else pure-Python reader."""
    w, h, py_frames, tags, layers = read_ase_composited(ase_path)
    if not ls_bin:
        return w, h, py_frames, tags, layers, "python-ase-fallback"

    env = os.environ.copy()
    with tempfile.TemporaryDirectory(prefix="ls_export_") as tmp:
        tmp_dir = Path(tmp)
        appdata = env.get("LIBRESPRITE_APPDATA") or str(tmp_dir / ".ls_appdata")
        env.setdefault("APPDATA", appdata)
        env.setdefault("LOCALAPPDATA", appdata)
        sheet_png = tmp_dir / "cli_sheet.png"
        sheet_json = tmp_dir / "cli_sheet.json"
        subprocess.run(
            [
                ls_bin,
                "-b",
                str(ase_path),
                "--sheet",
                str(sheet_png),
                "--sheet-type",
                "horizontal",
                "--data",
                str(sheet_json),
                "--format",
                "json-array",
                "--list-layers",
                "--list-tags",
            ],
            capture_output=True,
            text=True,
            env=env,
            check=True,
        )
        cli_meta = json.loads(sheet_json.read_text(encoding="utf-8"))
        strip = Image.open(sheet_png).convert("RGBA")
        cli_frames: list[tuple[int, Image.Image]] = []
        for f_info in cli_meta["frames"]:
            rect = f_info["frame"]
            dur = int(f_info["duration"])
            sub = strip.crop((rect["x"], rect["y"], rect["x"] + rect["w"], rect["y"] + rect["h"]))
            cli_frames.append((dur, sub.copy()))
        strip.close()
        return w, h, cli_frames, tags, layers, "libresprite-cli-v1.3"


def pack_grid_sheet(frames: list[Image.Image], cols: int) -> tuple[Image.Image, int]:
    if not frames:
        raise ValueError("Cannot pack empty frame list")
    fw, fh = frames[0].size
    rows = (len(frames) + cols - 1) // cols
    sheet = Image.new("RGBA", (cols * fw, rows * fh), (0, 0, 0, 0))
    for idx, im in enumerate(frames):
        r = idx // cols
        c = idx % cols
        sheet.paste(im, (c * fw, r * fh))
    return sheet, rows


def find_legacy_frame(filename: str) -> Path | None:
    for folder in (
        REPO_ROOT / "art_source" / "mascot" / "legacy",
        REPO_ROOT / "assets" / "images",
    ):
        p = folder / filename
        if p.exists():
            return p
    return None


def draw_checker(draw: ImageDraw.ImageDraw, x0: int, y0: int, w: int, h: int, step: int = 8) -> None:
    for yy in range(0, h, step):
        for xx in range(0, w, step):
            c = (44, 50, 62, 255) if ((xx // step + yy // step) % 2 == 0) else (34, 38, 48, 255)
            draw.rectangle(
                [x0 + xx, y0 + yy, min(x0 + xx + step - 1, x0 + w - 1), min(y0 + yy + step - 1, y0 + h - 1)],
                fill=c,
            )


def save_animated_gif(
    frames: list[tuple[int, Image.Image]],
    out_path: Path,
    scale: int = 3,
    bg_rgb: tuple[int, int, int] = (20, 24, 34),
) -> None:
    """Export crisp nearest-neighbor animated GIF preview on a clean dark slate matte."""
    pil_frames: list[Image.Image] = []
    durations: list[int] = []
    for dur, im in frames:
        w, h = im.size
        matte = Image.new("RGBA", (w, h), (*bg_rgb, 255))
        matte.alpha_composite(im)
        up = matte.resize((w * scale, h * scale), Image.Resampling.NEAREST)
        pil_frames.append(up.convert("P", palette=Image.Palette.ADAPTIVE, colors=64))
        durations.append(max(20, dur))
    out_path.parent.mkdir(parents=True, exist_ok=True)
    pil_frames[0].save(
        out_path,
        save_all=True,
        append_images=pil_frames[1:],
        duration=durations,
        loop=0,
        optimize=False,
    )


def generate_visual_documentation(
    mascot_frames: list[tuple[int, Image.Image]],
    mascot_tags: list[FrameTag],
    effect_bundles: dict[str, list[tuple[int, Image.Image]]],
    palette_json: dict,
    previews_dir: Path,
) -> None:
    previews_dir.mkdir(parents=True, exist_ok=True)

    # 1. BEFORE x AFTER comparison at 1x native (64x64) and 5x nearest-neighbor (320x320)!
    leg_neutral = find_legacy_frame("sapo_frame_2.png")
    leg_happy = find_legacy_frame("sapo_frame_3.png")
    leg_scratch = find_legacy_frame("sapo_frame_5.png")

    pairs = [
        ("Repouso (Idle)", leg_neutral, mascot_frames[0][1]),
        ("Cocar Barriga / Curioso", leg_scratch, mascot_frames[11][1]),
        ("Interacao Feliz (Tap/Pet)", leg_happy, mascot_frames[22][1]),
    ]
    zoom = 4  # 256x256
    ba_w, ba_h = 1160, 920
    ba = Image.new("RGBA", (ba_w, ba_h), (18, 21, 30, 255))
    draw = ImageDraw.Draw(ba)
    draw.text(
        (24, 16),
        "TASKTASKER SAPO MASCOT - ANTES (ORIGINAL) x DEPOIS (ITERACAO 2) [1x NATIVO 64x64 E 4x NEAREST-NEIGHBOR]",
        fill=(235, 245, 255, 255),
    )

    for idx, (label, old_path, new_im) in enumerate(pairs):
        col_x = 24 + idx * 376
        draw.text((col_x, 52), label, fill=(150, 235, 175, 255))

        # BEFORE row
        old_im = Image.open(old_path).convert("RGBA") if old_path else Image.new("RGBA", (64, 64), (0, 0, 0, 0))
        draw.text((col_x, 78), "ANTES (Original 64x64 -> 4x + 1x)", fill=(255, 165, 155, 255))
        draw_checker(draw, col_x, 98, 256, 256, step=16)
        ba.alpha_composite(old_im.resize((256, 256), Image.Resampling.NEAREST), (col_x, 98))
        draw_checker(draw, col_x + 268, 98, 64, 64, step=8)
        ba.alpha_composite(old_im, (col_x + 268, 98))
        draw.text((col_x + 268, 170), "1x (64px)", fill=(180, 190, 210, 255))

        # AFTER row
        draw.text((col_x, 382), "DEPOIS (Aprimorado 64x64 -> 4x + 1x)", fill=(130, 245, 170, 255))
        draw_checker(draw, col_x, 402, 256, 256, step=16)
        ba.alpha_composite(new_im.resize((256, 256), Image.Resampling.NEAREST), (col_x, 402))
        draw_checker(draw, col_x + 268, 402, 64, 64, step=8)
        ba.alpha_composite(new_im, (col_x + 268, 402))
        draw.text((col_x + 268, 474), "1x (64px)", fill=(180, 190, 210, 255))

    # 8x pixel detail zoom inset comparing eyes + hands!
    draw.text(
        (24, 686),
        "ZOOM 8x NEAREST-NEIGHBOR (DETALHE DE OLHOS, CONTORNO SELETIVO E MAO SEM ARTEFATO BRANCO):",
        fill=(255, 225, 140, 255),
    )
    if leg_scratch:
        old_s = Image.open(leg_scratch).convert("RGBA")
        old_eye_crop = old_s.crop((16, 9, 48, 29)).resize((256, 160), Image.Resampling.NEAREST)
        old_hand_crop = old_s.crop((9, 32, 33, 52)).resize((192, 160), Image.Resampling.NEAREST)
        draw_checker(draw, 24, 712, 256, 160, step=16)
        ba.alpha_composite(old_eye_crop, (24, 712))
        draw.text((24, 878), "Antes 8x: Olhos sem brilho + #000000", fill=(255, 155, 155, 255))
        draw_checker(draw, 300, 712, 192, 160, step=16)
        ba.alpha_composite(old_hand_crop, (300, 712))
        draw.text((300, 878), "Antes 8x: Pixel branco preso!", fill=(255, 155, 155, 255))

    new_eye_crop = mascot_frames[0][1].crop((16, 9, 48, 29)).resize((256, 160), Image.Resampling.NEAREST)
    new_hand_crop = mascot_frames[11][1].crop((9, 32, 33, 52)).resize((192, 160), Image.Resampling.NEAREST)
    draw_checker(draw, 540, 712, 256, 160, step=16)
    ba.alpha_composite(new_eye_crop, (540, 712))
    draw.text((540, 878), "Depois 8x: Catchlight + Selout + Hue-Shift", fill=(130, 245, 170, 255))
    draw_checker(draw, 816, 712, 192, 160, step=16)
    ba.alpha_composite(new_hand_crop, (816, 712))
    draw.text((816, 878), "Depois 8x: Mao limpa na barriga!", fill=(130, 245, 170, 255))

    ba.save(previews_dir / "before_vs_after_1x_8x.png")

    # 2. Expressions & States Showcase (4x nearest-neighbor)
    expr_items = [
        ("Idle (Respiracao)", 1),
        ("Blink (Meia-palpebra)", 4),
        ("Curioso (Olhar Esq.)", 8),
        ("Curioso (Olhar Dir.)", 10),
        ("Cocar Barriga", 11),
        ("Sono (Sleep)", 16),
        ("Despertar (Wake)", 19),
        ("Toque Feliz (Pet)", 22),
        ("Tarefa Concluida", 28),
        ("Celebracao / Level-Up", 32),
        ("Modo Foco (Hachimaki)", 37),
        ("Pouso Squash", 35),
    ]
    ecols, erows = 4, 3
    ecw, ech = 280, 290
    expr = Image.new("RGBA", (ecols * ecw + 24, erows * ech + 54), (18, 21, 30, 255))
    edraw = ImageDraw.Draw(expr)
    edraw.text((20, 14), "CATALOGO DE EXPRESSOES E POSES-CHAVE (4x NEAREST-NEIGHBOR = 256x256)", fill=(235, 245, 255, 255))
    for i, (title, f_idx) in enumerate(expr_items):
        r, c = divmod(i, ecols)
        x0 = 16 + c * ecw
        y0 = 48 + r * ech
        edraw.text((x0, y0), f"#{f_idx:02d} {title}", fill=(165, 235, 185, 255))
        draw_checker(edraw, x0, y0 + 20, 256, 256, step=16)
        expr.alpha_composite(
            mascot_frames[f_idx][1].resize((256, 256), Image.Resampling.NEAREST),
            (x0, y0 + 20),
        )
    expr.save(previews_dir / "expressions_comparison.png")

    # 3. Complete 40-frame Contact Sheet (2x = 128x128, 8x5 grid)
    cs_cols, cs_rows = 8, 5
    ccw, cch = 144, 158
    cs = Image.new("RGBA", (cs_cols * ccw + 16, cs_rows * cch + 48), (18, 21, 30, 255))
    cdraw = ImageDraw.Draw(cs)
    cdraw.text((16, 14), "FOLHA DE CONTATO COMPLETA - 40 QUADROS (2x = 128x128) COM DURACAO INDIVIDUAL (ms)", fill=(235, 245, 255, 255))
    frame_to_tag: dict[int, str] = {}
    for t in mascot_tags:
        for fi in range(t.from_frame, t.to_frame + 1):
            frame_to_tag[fi] = t.name
    for fi, (dur, fim) in enumerate(mascot_frames):
        r, c = divmod(fi, cs_cols)
        x0 = 12 + c * ccw
        y0 = 44 + r * cch
        tname = frame_to_tag.get(fi, "")
        cdraw.text((x0, y0), f"#{fi:02d} {tname} ({dur}ms)", fill=(195, 220, 255, 255))
        draw_checker(cdraw, x0, y0 + 18, 128, 128, step=16)
        cs.alpha_composite(fim.resize((128, 128), Image.Resampling.NEAREST), (x0, y0 + 18))
    cs.save(previews_dir / "contact_sheet_all_frames.png")

    # 4. 12 AppThemeData Legibility Matrix (IDLE 2x + CELEBRATE 1x + FOCUS 1x)!
    tcols, trows = 4, 3
    tcw, tch = 264, 228
    th_im = Image.new("RGBA", (tcols * tcw, trows * tch + 44), (16, 18, 24, 255))
    tdraw = ImageDraw.Draw(th_im)
    tdraw.text((16, 12), "LEGIBILIDADE NOS 12 TEMAS AppThemeData (IDLE 2x + CELEBRATE 1x + FOCUS 1x)", fill=(235, 245, 255, 255))
    idle_2x = mascot_frames[0][1].resize((128, 128), Image.Resampling.NEAREST)
    cel_1x = mascot_frames[32][1]
    focus_1x = mascot_frames[36][1]
    for idx, (tname, bg_rgb, surf_rgb, prim_rgb) in enumerate(APP_THEMES_12):
        r, c = divmod(idx, tcols)
        x0 = c * tcw
        y0 = 44 + r * tch
        tdraw.rectangle([x0 + 4, y0 + 4, x0 + tcw - 5, y0 + tch - 5], fill=(*bg_rgb, 255), outline=(*prim_rgb, 255), width=2)
        text_col = (30, 35, 45, 255) if sum(bg_rgb) > 450 else (240, 245, 250, 255)
        tdraw.text((x0 + 14, y0 + 12), tname, fill=text_col)
        cx0, cy0 = x0 + 16, y0 + 44
        tdraw.ellipse([cx0, cy0, cx0 + 140, cy0 + 140], fill=(*surf_rgb, 255), outline=(*prim_rgb, 255), width=3)
        th_im.alpha_composite(idle_2x, (cx0 + 6, cy0 + 6))
        th_im.alpha_composite(cel_1x, (x0 + 178, y0 + 42))
        th_im.alpha_composite(focus_1x, (x0 + 178, y0 + 122))
    th_im.save(previews_dir / "themes_12_legibility.png")

    # 5. Palette Comparison Chart (Original vs Curated Hue-Shifted + RGB565)
    pal_im = Image.new("RGBA", (980, 520), (18, 21, 30, 255))
    pdraw = ImageDraw.Draw(pal_im)
    pdraw.text((20, 14), "COMPARACAO DE PALETA: ORIGINAL (21 CORES S/ RAMPA) vs NOVA PALETA HUE-SHIFTED (RGB565 READY)", fill=(235, 245, 255, 255))
    if leg_happy:
        orig_im = Image.open(leg_happy).convert("RGBA")
        orig_cols = [col for col, _ in Counter(px for px in orig_im.tobytes() if True).most_common(1)]  # placeholder
        raw_px = [orig_im.getpixel((x, y)) for y in range(64) for x in range(64) if orig_im.getpixel((x, y))[3] > 0]
        uniq_orig = [c for c, _ in Counter(raw_px).most_common()]
        pdraw.text((20, 48), f"Paleta Original (sapo_frame_3.png - {len(uniq_orig)} cores incluindo #000000 puro):", fill=(255, 175, 165, 255))
        for i, oc in enumerate(uniq_orig):
            sx = 20 + (i % 11) * 84
            sy = 72 + (i // 11) * 46
            pdraw.rectangle([sx, sy, sx + 32, sy + 28], fill=oc, outline=(90, 100, 120, 255))
            pdraw.text((sx + 36, sy + 6), f"#{oc[0]:02X}{oc[1]:02X}{oc[2]:02X}", fill=(190, 200, 215, 255))

    pdraw.text((20, 180), "Nova Paleta Organizada por Funcao (Contorno Seletivo, Pele, Barriga, Expressao, Efeitos, RGB565):", fill=(140, 245, 180, 255))
    visible_entries = [c for c in palette_json["colors"] if c["rgba"][3] > 0]
    for i, entry in enumerate(visible_entries):
        r_i, c_i = divmod(i, 4)
        sx = 20 + c_i * 238
        sy = 208 + r_i * 42
        rgba = tuple(entry["rgba"])
        pdraw.rectangle([sx, sy, sx + 30, sy + 28], fill=rgba, outline=(100, 115, 135, 255))
        pdraw.text(
            (sx + 36, sy + 2),
            f"{entry['name'][:16]}",
            fill=(230, 238, 248, 255),
        )
        pdraw.text(
            (sx + 36, sy + 16),
            f"{entry['hex']} | {entry['rgb565']}",
            fill=(155, 175, 200, 255),
        )
    pal_im.save(previews_dir / "palette_comparison.png")

    # 6. UI Pixel-Art Micro-Effects Showcase (1x 16x16 and 6x 96x96)
    fx_im = Image.new("RGBA", (880, 480), (18, 21, 30, 255))
    fdraw = ImageDraw.Draw(fx_im)
    fdraw.text((20, 14), "ELEMENTOS DE PIXEL ART COMPLEMENTARES (1x NATIVO 16x16 E 6x NEAREST-NEIGHBOR 96x96)", fill=(235, 245, 255, 255))
    for row_i, (ename, eframes) in enumerate(effect_bundles.items()):
        y0 = 50 + row_i * 104
        fdraw.text((20, y0 + 36), f"{ename} ({len(eframes)}f)", fill=(165, 235, 185, 255))
        for fi, (dur, eim) in enumerate(eframes):
            x0 = 190 + fi * 165
            draw_checker(fdraw, x0, y0, 96, 96, step=12)
            fx_im.alpha_composite(eim.resize((96, 96), Image.Resampling.NEAREST), (x0, y0))
            draw_checker(fdraw, x0 + 104, y0 + 40, 16, 16, step=4)
            fx_im.alpha_composite(eim, (x0 + 104, y0 + 40))
            fdraw.text((x0 + 104, y0 + 62), f"{dur}ms", fill=(180, 195, 215, 255))
    fx_im.save(previews_dir / "effects_showcase.png")

    # 7. Animated GIF previews!
    idle_seq = (
        mascot_frames[0:4]
        + mascot_frames[4:7]
        + mascot_frames[0:2]
        + mascot_frames[7:11]
        + mascot_frames[0:2]
        + mascot_frames[11:15]
    )
    save_animated_gif(idle_seq, previews_dir / "sapo_idle_curious.gif", scale=3)
    save_animated_gif(mascot_frames[21:26] + mascot_frames[0:2], previews_dir / "sapo_pet_happy.gif", scale=3)
    save_animated_gif(mascot_frames[30:36] * 2 + mascot_frames[26:30], previews_dir / "sapo_celebrate.gif", scale=3)
    save_animated_gif(mascot_frames[36:40], previews_dir / "sapo_focus.gif", scale=3)
    save_animated_gif(mascot_frames[15:18] * 2 + mascot_frames[18:21], previews_dir / "sapo_sleep_wake.gif", scale=3)


def main() -> None:
    ls_bin = find_libresprite_bin()
    art_src = REPO_ROOT / "art_source"
    runtime_root = REPO_ROOT / "assets" / "pixel_art"
    previews_dir = REPO_ROOT / "docs" / "art" / "previews"

    # 1. Export Mascot Spritesheet + Atlas JSON + Palette JSON
    mascot_ase = art_src / "mascot" / "sapo_mascot.ase"
    fw, fh, m_frames, m_tags, m_layers, backend = load_frames_from_ase(mascot_ase, ls_bin)
    cols = 8
    sheet_im, rows = pack_grid_sheet([im for _, im in m_frames], cols=cols)

    sheet_out = runtime_root / "mascot" / "spritesheets" / "sapo_mascot_sheet.png"
    atlas_out = runtime_root / "mascot" / "animations" / "mascot_atlas.json"
    pal_out = runtime_root / "mascot" / "palettes" / "sapo_palette.json"
    sheet_out.parent.mkdir(parents=True, exist_ok=True)
    atlas_out.parent.mkdir(parents=True, exist_ok=True)
    pal_out.parent.mkdir(parents=True, exist_ok=True)

    sheet_im.save(sheet_out, format="PNG", optimize=True)
    pal_data = json.loads((art_src / "palettes" / "sapo_mascot.json").read_text(encoding="utf-8"))
    pal_out.write_text(json.dumps(pal_data, indent=2) + "\n", encoding="utf-8")

    states_dict: dict[str, object] = {}
    for tag in m_tags:
        policy = STATE_POLICIES.get(
            tag.name,
            {"loop": tag.loop, "priority": 1, "cooldownMs": 0, "nextState": "idle"},
        )
        tag_frames = []
        for fi in range(tag.from_frame, tag.to_frame + 1):
            dur, _ = m_frames[fi]
            r, c = divmod(fi, cols)
            tag_frames.append(
                {
                    "index": fi,
                    "x": c * fw,
                    "y": r * fh,
                    "w": fw,
                    "h": fh,
                    "durationMs": dur,
                }
            )
        states_dict[tag.name] = {
            "fromFrame": tag.from_frame,
            "toFrame": tag.to_frame,
            "loop": bool(policy["loop"]),
            "priority": int(policy["priority"]),
            "cooldownMs": int(policy["cooldownMs"]),
            "nextState": str(policy["nextState"]),
            "defaultCycles": int(policy.get("defaultCycles", 1)),
            "totalDurationMs": sum(f["durationMs"] for f in tag_frames),
            "frames": tag_frames,
        }

    atlas_payload = {
        "schemaVersion": 1,
        "characterId": "sapo_mascot",
        "spritesheet": "assets/pixel_art/mascot/spritesheets/sapo_mascot_sheet.png",
        "sheetWidth": sheet_im.width,
        "sheetHeight": sheet_im.height,
        "frameWidth": fw,
        "frameHeight": fh,
        "columns": cols,
        "rows": rows,
        "totalFrames": len(m_frames),
        "anchor": {"x": 32, "y": 55},
        "layers": m_layers,
        "exportBackend": backend,
        "esp32Compatibility": {
            "targetDisplay": "240x320",
            "colorFormat": "RGB565_ALPHA",
            "nativeSpriteSize": [fw, fh],
            "paletteColors": pal_data["colorCount"],
        },
        "states": states_dict,
    }
    atlas_out.write_text(json.dumps(atlas_payload, indent=2) + "\n", encoding="utf-8")

    # 2. Export 4 Pixel-Art Effect Spritesheets + effects_atlas.json
    effects_dir = runtime_root / "effects"
    effects_dir.mkdir(parents=True, exist_ok=True)
    effects_meta: dict[str, object] = {}
    effect_bundles: dict[str, list[tuple[int, Image.Image]]] = {}

    for ef_name in ("pixel_heart", "pixel_star", "pixel_zzz", "pixel_flame"):
        ef_ase = art_src / "effects" / f"{ef_name}.ase"
        ew, eh, e_frames, _etags, elayers, _ = load_frames_from_ase(ef_ase, ls_bin)
        effect_bundles[ef_name] = e_frames
        ef_sheet, _ = pack_grid_sheet([im for _, im in e_frames], cols=len(e_frames))
        ef_out = effects_dir / f"{ef_name}_sheet.png"
        ef_sheet.save(ef_out, format="PNG", optimize=True)
        effects_meta[ef_name] = {
            "spritesheet": f"assets/pixel_art/effects/{ef_name}_sheet.png",
            "sheetWidth": ef_sheet.width,
            "sheetHeight": ef_sheet.height,
            "frameWidth": ew,
            "frameHeight": eh,
            "columns": len(e_frames),
            "rows": 1,
            "totalFrames": len(e_frames),
            "layers": elayers,
            "frames": [
                {
                    "index": idx,
                    "x": idx * ew,
                    "y": 0,
                    "w": ew,
                    "h": eh,
                    "durationMs": dur,
                }
                for idx, (dur, _) in enumerate(e_frames)
            ],
        }

    (effects_dir / "effects_atlas.json").write_text(
        json.dumps({"schemaVersion": 1, "effects": effects_meta}, indent=2) + "\n",
        encoding="utf-8",
    )

    # 3. Generate Visual Documentation & Previews
    generate_visual_documentation(m_frames, m_tags, effect_bundles, pal_data, previews_dir)

    print(
        f"Exported mascot spritesheet ({sheet_im.size}, {sheet_out.stat().st_size} B) via {backend}, "
        f"4 effect sheets, and 11 visual previews in {previews_dir.relative_to(REPO_ROOT)}"
    )


if __name__ == "__main__":
    main()
