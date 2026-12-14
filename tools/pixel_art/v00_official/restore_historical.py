"""Officializes Sapinho V00-B identity assets and restores the historical legacy GIF.

Produces:
- `art_source/mascot/v00_official/design/` (canonical V00-B .ase, 1x/4x/8x, V00-E ref, anatomy grid)
- `art_source/mascot/v00_official/palettes/` (13-color official core + 30-color extended .gpl/.json)
- `art_source/mascot/v00_official/historical_restored/` (all 8 unique frames & 15 timed frames of saposapinho.gif)
- `docs/art/v00_official/identity/v00_b_model_sheet.png`
- `docs/art/v00_official/identity/v00_b_vs_legacy_gif.png`
"""

from __future__ import annotations

import hashlib
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
from v00_core import (  # noqa: E402
    ANCHOR_X,
    ANCHOR_Y,
    CANVAS_H,
    CANVAS_W,
    C_BELLY_HI,
    C_BLACK,
    C_GROUND_SH,
    C_SKIN_BASE,
    C_TRANS,
    C_WHITE,
    GROUND_Y,
    LEGACY_DIR,
    OFFICIAL_DOCS_ROOT,
    OFFICIAL_SRC_ROOT,
    V00_A_SOURCE_PNG,
    V00_CORE_PALETTE_ENTRIES,
    V00_E_SOURCE_PNG,
    V00_EXTENDED_PALETTE_ENTRIES,
    _load_bold_font,
    _load_font,
    load_v00_b,
    save_crisp_gif,
)

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from ase_builder import (  # noqa: E402
    AseDocument,
    FrameTag,
    export_gpl_palette,
    export_json_palette,
)

# Exact 3 legacy compression-noise colors removed in V00-B technical restoration
NOISE_COLOR_MAP = {
    (7, 7, 7, 255): C_BLACK,
    (128, 175, 107, 255): C_SKIN_BASE,
    (199, 232, 182, 255): C_BELLY_HI,
}


def restore_legacy_frame_to_v00b(raw_rgba: Image.Image, fix_left_arm: bool = True) -> Image.Image:
    """Apply exact V00-B technical restoration criteria to any historical 64x64 Sapinho frame."""
    im = raw_rgba.convert("RGBA").copy()
    px = im.load()

    # 1. Consolidate known compression noise colors
    for y in range(CANVAS_H):
        for x in range(CANVAS_W):
            c = px[x, y]
            if c in NOISE_COLOR_MAP:
                px[x, y] = NOISE_COLOR_MAP[c]
            elif c[3] > 0 and c[3] < 255:
                # Normalize translucent shadow alpha to canonical 101
                px[x, y] = C_GROUND_SH

    if fix_left_arm:
        # 2. Mirror clean right arm (x=43..54, y=30..49) onto corrupted left arm (x=9..20, y=30..49)
        for y in range(30, 50):
            for x in range(9, 21):
                mx = 63 - x
                # Preserve torso interior if right side is transparent on inner edge
                px[x, y] = px[mx, y]
        # Clear any stray pixels left at x=9 (original 45px width glitch tip)
        for y in range(38, 50):
            if px[9, y] != C_TRANS:
                px[9, y] = C_TRANS
    else:
        # Belly-scratch frames (U6/U7): preserve the authentic curled left arm, ONLY fix trapped white pixel(s)!
        for y in range(35, 50):
            for x in range(10, 24):
                if px[x, y] == C_WHITE:
                    px[x, y] = C_TRANS
        # Smooth 1px hanging black speck if isolated
        for y in range(44, 50):
            for x in range(9, 13):
                if px[x, y] == C_BLACK:
                    neighbors = sum(
                        1
                        for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1))
                        if 0 <= nx < CANVAS_W and 0 <= ny < CANVAS_H and px[nx, ny][3] > 0
                    )
                    if neighbors <= 1:
                        px[x, y] = C_TRANS

    return im


def build_anatomy_grid(v00b: Image.Image) -> Image.Image:
    """Create an annotated 6x technical blueprint of V00-B with guides, safe circle, and measurements."""
    scale = 6
    fw, fh = CANVAS_W * scale, CANVAS_H * scale
    W, H = fw + 400, fh + 96
    canvas = Image.new("RGBA", (W, H), (15, 20, 29, 255))
    draw = ImageDraw.Draw(canvas)
    f_title = _load_bold_font(18)
    f_sub = _load_font(13)
    f_bold = _load_bold_font(13)
    f_small = _load_font(12)

    draw.text((20, 14), "V00-B OFICIAL — ANATOMIA, PROPORCOES E ZONA SEGURA", font=f_title, fill=(228, 248, 220, 255))
    draw.text((20, 38), "Canvas 64x64 · Area ocupada 44x51 (L/A=0,863) · Ancora (32,58) · 13 cores oficiais", font=f_sub, fill=(148, 178, 160, 255))

    ox, oy = 24, 70
    # Pixel checkerboard + subtle 8px grid
    grid = Image.new("RGBA", (fw, fh), (24, 30, 42, 255))
    gdraw = ImageDraw.Draw(grid)
    for y in range(0, fh, 8 * scale):
        for x in range(0, fw, 8 * scale):
            if ((x // (8 * scale)) + (y // (8 * scale))) % 2 == 0:
                gdraw.rectangle([x, y, x + 8 * scale - 1, y + 8 * scale - 1], fill=(30, 38, 52, 255))

    # Dashboard safe circular crop preview (radius ~29.4 px centered at 32,32)
    r_px = int(29.4 * scale)
    cx, cy = 32 * scale, 32 * scale
    gdraw.ellipse([cx - r_px, cy - r_px, cx + r_px, cy + r_px], outline=(86, 162, 232, 160), width=2)

    # Paste crisp 6x V00-B
    big = v00b.resize((fw, fh), Image.Resampling.NEAREST)
    grid.alpha_composite(big)

    # Symmetry axis x=31.5
    sx = int(31.5 * scale)
    for y in range(0, fh, 12):
        gdraw.line([(sx, y), (sx, min(fh, y + 6))], fill=(248, 206, 72, 170), width=1)

    # Ground line y=58
    gy = GROUND_Y * scale
    gdraw.line([(0, gy), (fw, gy)], fill=(127, 230, 140, 220), width=2)

    # Bounding box (x=10..53, y=9..59)
    gdraw.rectangle([10 * scale, 9 * scale, 54 * scale - 1, 60 * scale - 1], outline=(244, 142, 162, 180), width=1)

    # Anchor cross (32, 58)
    ax, ay = ANCHOR_X * scale, ANCHOR_Y * scale
    gdraw.line([(ax - 8, ay), (ax + 8, ay)], fill=(255, 80, 96, 255), width=2)
    gdraw.line([(ax, ay - 8), (ax, ay + 8)], fill=(255, 80, 96, 255), width=2)

    canvas.paste(grid, (ox, oy), grid)
    draw.rectangle([ox, oy, ox + fw - 1, oy + fh - 1], outline=(68, 86, 110, 255))

    # Right-side callouts & anatomy specifications
    rx = ox + fw + 22
    specs = [
        ("REFERENCIAS DE LINHA", [
            ("Verde (y=58)", "Linha de chao fixa (base dos pes)"),
            ("Vermelho (32,58)", "Ponto de ancoragem central"),
            ("Amarelo (x=31.5)", "Eixo de simetria bilateral"),
            ("Azul (r=29.4px)", "Zona segura do circulo 128px"),
            ("Rosa (44x51)", "Bounding box ocupada oficial"),
        ]),
        ("PROPORCOES ANATOMICAS", [
            ("Olhos (y=9..17)", "Cupulas redondas + pupila 3x4"),
            ("Cabeca (y=9..29)", "36px larg x 21px alt (41% alt)"),
            ("Boca (y=22..24)", "Sorriso 'v' com labio #AEE993"),
            ("Bracos (y=30..47)", "11px larg, 3 dedos redondos"),
            ("Barriga (y=31..50)", "26px larg + umbigo em (33,43)"),
            ("Pes (y=49..56)", "12px larg x 8px alt, 3 dedos"),
        ]),
        ("LIMITES DE DEFORMACAO", [
            ("Squash max", "-3px altura / +2px largura"),
            ("Stretch max", "+2px altura (apice de salto)"),
            ("Salto seguro", "Ate 7px acima de y=58"),
            ("Contorno", "Sempre 1px #000000 continuo"),
        ]),
    ]
    ty = oy + 2
    for sec_title, items in specs:
        draw.text((rx, ty), sec_title, font=f_bold, fill=(174, 233, 147, 255))
        ty += 20
        for k, v in items:
            draw.text((rx, ty), f"{k}:", font=f_bold, fill=(230, 238, 248, 255))
            draw.text((rx + 124, ty), v, font=f_small, fill=(168, 184, 200, 255))
            ty += 17
        ty += 12

    return canvas


def build_official_model_sheet(v00b: Image.Image, v00e: Image.Image, anatomy: Image.Image) -> Image.Image:
    """Assemble the official V00-B model sheet (1x/2x/4x + V00-E sparkle ref + 13-color palette + anatomy)."""
    W = max(anatomy.width + 48, 1120)
    H = anatomy.height + 345
    sheet = Image.new("RGBA", (W, H), (14, 18, 26, 255))
    draw = ImageDraw.Draw(sheet)
    f_h1 = _load_bold_font(20)
    f_h2 = _load_bold_font(14)
    f_body = _load_font(12)
    f_tiny = _load_font(11)

    draw.text((24, 18), "SAPINHO OFICIAL V00-B — MODEL SHEET DEFINITIVO (TASKTASKER)", font=f_h1, fill=(230, 250, 224, 255))
    draw.text(
        (24, 44),
        "Design oficial: V00-B (13 cores) | Referencia complementar de brilho nos olhos: V00-E | Controle historico preservado: V00-A",
        font=f_body,
        fill=(154, 182, 166, 255),
    )

    # Top row: 1x (64px), 2x (128px Dashboard), + V00-E eye zoom (5x)
    y_top = 74
    draw.text((24, y_top), "ESCALAS REAIS (1x · 2x Dashboard)", font=f_h2, fill=(174, 233, 147, 255))
    for idx, (sc, lbl) in enumerate([(1, "1x (64px)"), (2, "2x (128px)")]):
        bx = 24 + (0 if idx == 0 else 104)
        by = y_top + 26
        dim = 64 * sc
        box = Image.new("RGBA", (dim, dim), (26, 32, 44, 255))
        box.alpha_composite(v00b.resize((dim, dim), Image.Resampling.NEAREST))
        sheet.paste(box, (bx, by), box)
        draw.rectangle([bx, by, bx + dim - 1, by + dim - 1], outline=(62, 78, 100, 255))
        draw.text((bx, by + dim + 6), lbl, font=f_tiny, fill=(180, 198, 212, 255))

    # Card V00-E Eye Sparkle Reference (5x face crop)
    ex = 320
    draw.text((ex, y_top), "COMPLEMENTO V00-E (BRILHO EMOCIONAL)", font=f_h2, fill=(248, 206, 72, 255))
    face_b = v00b.crop((14, 9, 50, 27)).resize((36 * 5, 18 * 5), Image.Resampling.NEAREST)
    face_e = v00e.crop((14, 9, 50, 27)).resize((36 * 5, 18 * 5), Image.Resampling.NEAREST)
    sheet.paste(face_b, (ex, y_top + 26), face_b)
    draw.rectangle([ex, y_top + 26, ex + 179, y_top + 26 + 89], outline=(62, 78, 100, 255))
    draw.text((ex, y_top + 122), "V00-B Neutro (repouso oficial)", font=f_tiny, fill=(174, 233, 147, 255))

    ex2 = ex + 206
    sheet.paste(face_e, (ex2, y_top + 26), face_e)
    draw.rectangle([ex2, y_top + 26, ex2 + 179, y_top + 26 + 89], outline=(248, 206, 72, 180))
    draw.text((ex2, y_top + 122), "V00-E Sparkle (emocoes positivas)", font=f_tiny, fill=(248, 206, 72, 255))

    # Official 13-color palette strip
    py = y_top + 188
    draw.text((24, py), "PALETA OFICIAL V00-B (13 CORES — COMPATIVEL ESP32-S3 RGB565)", font=f_h2, fill=(174, 233, 147, 255))
    sw = 74
    sh = 34
    for i, entry in enumerate(V00_CORE_PALETTE_ENTRIES):
        sx = 24 + i * (sw + 6)
        sy = py + 24
        col = entry.rgba if entry.rgba[3] == 255 else (110, 118, 128, 255)
        draw.rectangle([sx, sy, sx + sw - 1, sy + sh - 1], fill=col, outline=(120, 134, 152, 255))
        code = entry.hex_rgb if entry.rgba[3] == 255 else "a=101"
        draw.text((sx + 2, sy + sh + 4), code, font=f_tiny, fill=(210, 224, 236, 255))
        draw.text((sx + 2, sy + sh + 18), entry.rgb565_hex, font=f_tiny, fill=(134, 156, 174, 255))

    # Paste annotated anatomy grid below
    sheet.paste(anatomy, (20, py + 94), anatomy)
    return sheet


def restore_historical_gif() -> dict:
    """Extract all 15 frames (8 unique) from legacy `saposapinho.gif` and restore to V00-B quality."""
    gif_path = LEGACY_DIR / "saposapinho.gif"
    gif = Image.open(gif_path)

    out_dir = OFFICIAL_SRC_ROOT / "historical_restored"
    frames_dir = out_dir / "frames"
    frames_dir.mkdir(parents=True, exist_ok=True)
    docs_id_dir = OFFICIAL_DOCS_ROOT / "identity"
    docs_id_dir.mkdir(parents=True, exist_ok=True)
    previews_dir = OFFICIAL_DOCS_ROOT / "previews"
    previews_dir.mkdir(parents=True, exist_ok=True)

    orig_frames: list[Image.Image] = []
    restored_frames: list[Image.Image] = []
    durations: list[int] = []
    unique_map: dict[str, str] = {}
    unique_orig: dict[str, Image.Image] = {}
    unique_rest: dict[str, Image.Image] = {}
    sequence_meta: list[dict] = []

    for i in range(getattr(gif, "n_frames", 1)):
        gif.seek(i)
        rgba = gif.convert("RGBA")
        dur = int(gif.info.get("duration", 100))
        h = hashlib.md5(rgba.tobytes()).hexdigest()[:8]
        if h not in unique_map:
            uid = f"U{len(unique_map) + 1}"
            unique_map[h] = uid
            unique_orig[uid] = rgba.copy()
            # U6 and U7 have bbox x0=11 (curled left arm belly scratch!)
            bb = rgba.getbbox()
            is_curled_arm = bb is not None and bb[0] >= 11
            rest = restore_legacy_frame_to_v00b(rgba, fix_left_arm=not is_curled_arm)
            unique_rest[uid] = rest
            rest.save(frames_dir / f"{uid.lower()}_restored_1x.png")
            rgba.save(frames_dir / f"{uid.lower()}_original_1x.png")

        uid = unique_map[h]
        orig_frames.append(rgba.copy())
        restored_frames.append(unique_rest[uid].copy())
        durations.append(dur)
        sequence_meta.append({"frameIndex": i, "uniqueId": uid, "durationMs": dur})

    # Save editable .ase of the 15-frame restored historical animation
    doc = AseDocument(
        width=CANVAS_W,
        height=CANVAS_H,
        layer_names=["RestoredV00B"],
        palette=V00_EXTENDED_PALETTE_ENTRIES,
        tags=[FrameTag("legacy_gif_restored", 0, len(restored_frames) - 1, (127, 182, 102), True)],
    )
    for fr, dur in zip(restored_frames, durations):
        doc.add_frame(dur, [fr])
    doc.save(out_dir / "legacy_gif_restored.ase")

    # Save horizontal strip
    strip = Image.new("RGBA", (CANVAS_W * len(restored_frames), CANVAS_H), C_TRANS)
    for i, fr in enumerate(restored_frames):
        strip.paste(fr, (i * CANVAS_W, 0))
    strip.save(out_dir / "legacy_gif_restored_sheet.png")

    # Save animated GIFs (original 4x + restored 1x & 4x) at exact authentic durations!
    save_crisp_gif(orig_frames, durations, out_dir / "legacy_gif_original_4x.gif", scale=4)
    save_crisp_gif(restored_frames, durations, out_dir / "legacy_gif_restored_1x.gif", scale=1)
    save_crisp_gif(restored_frames, durations, out_dir / "legacy_gif_restored_4x.gif", scale=4)
    save_crisp_gif(orig_frames, durations, previews_dir / "h00_legacy_original_4x.gif", scale=4)
    save_crisp_gif(restored_frames, durations, previews_dir / "h01_legacy_restored_4x.gif", scale=4)

    # Render side-by-side comparison contact sheet of all 8 unique frames (Original vs Restored!)
    scale = 2
    fw, fh = CANVAS_W * scale, CANVAS_H * scale
    cols = len(unique_orig)
    pad = 18
    W = pad * 2 + cols * (fw + 12)
    H = 92 + fh * 2 + 95
    comp = Image.new("RGBA", (W, H), (15, 19, 28, 255))
    draw = ImageDraw.Draw(comp)
    f_h1 = _load_bold_font(17)
    f_sub = _load_font(12)
    f_tiny = _load_font(11)

    draw.text((pad, 14), "RECUPERACAO HISTORICA — 8 QUADROS UNICOS DE saposapinho.gif (ORIGINAL vs RESTAURADO V00-B)", font=f_h1, fill=(230, 248, 224, 255))
    draw.text((pad, 38), f"Sequencia original preservada: 15 quadros · {sum(durations)}ms total · Duraçoes: {durations}", font=f_sub, fill=(154, 182, 166, 255))

    labels = {
        "U1": "Repouso",
        "U2": "Meia piscada",
        "U3": "Olhos fechados",
        "U4": "Boca feliz",
        "U5": "Agachamento 1",
        "U6": "Cocar barriga 1",
        "U7": "Cocar barriga 2",
        "U8": "Agachamento 2",
    }
    draw.text((pad, 68), "ORIGINAL LEGADO (saposapinho.gif — mao esq. corrompida / pixel branco preso)", font=f_sub, fill=(244, 142, 162, 255))
    draw.text((pad, 68 + fh + 42), "RESTAURADO V00-B (mao esq. simetrica + paleta limpa + timing original 100% preservado)", font=f_sub, fill=(174, 233, 147, 255))

    for idx, uid in enumerate(sorted(unique_orig.keys())):
        x0 = pad + idx * (fw + 12)
        y1 = 88
        y2 = 88 + fh + 42
        for yrow, img in ((y1, unique_orig[uid]), (y2, unique_rest[uid])):
            box = Image.new("RGBA", (fw, fh), (26, 32, 44, 255))
            box.alpha_composite(img.resize((fw, fh), Image.Resampling.NEAREST))
            comp.paste(box, (x0, yrow), box)
            draw.rectangle([x0, yrow, x0 + fw - 1, yrow + fh - 1], outline=(58, 74, 96, 255))
        draw.text((x0 + 4, y2 + fh + 6), f"{uid} — {labels.get(uid, '')}", font=f_tiny, fill=(224, 242, 224, 255))

    comp.save(docs_id_dir / "v00_b_vs_legacy_gif.png")

    meta = {
        "sourceGif": "art_source/mascot/legacy/saposapinho.gif",
        "frameCount": len(durations),
        "uniqueFramesCount": len(unique_orig),
        "totalDurationMs": sum(durations),
        "durationsMs": durations,
        "sequence": sequence_meta,
    }
    (out_dir / "legacy_gif_restored_meta.json").write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")
    return meta


def main() -> None:
    design_dir = OFFICIAL_SRC_ROOT / "design"
    palettes_dir = OFFICIAL_SRC_ROOT / "palettes"
    docs_id_dir = OFFICIAL_DOCS_ROOT / "identity"
    design_dir.mkdir(parents=True, exist_ok=True)
    palettes_dir.mkdir(parents=True, exist_ok=True)
    docs_id_dir.mkdir(parents=True, exist_ok=True)

    v00b = load_v00_b()
    v00e = Image.open(V00_E_SOURCE_PNG).convert("RGBA")
    v00a = Image.open(V00_A_SOURCE_PNG).convert("RGBA")

    # 1. Save canonical V00-B design files + V00-E/V00-A references
    v00b.save(design_dir / "v00_b_canonical_1x.png")
    v00b.resize((256, 256), Image.Resampling.NEAREST).save(design_dir / "v00_b_canonical_4x.png")
    v00b.resize((512, 512), Image.Resampling.NEAREST).save(design_dir / "v00_b_canonical_8x.png")
    v00e.save(design_dir / "v00_e_catchlight_ref_1x.png")
    v00a.save(design_dir / "v00_a_historical_ref_1x.png")

    # Canonical editable .ase
    doc = AseDocument(
        width=CANVAS_W,
        height=CANVAS_H,
        layer_names=["CanonicalV00B"],
        palette=V00_CORE_PALETTE_ENTRIES,
        tags=[FrameTag("v00_b_canonical", 0, 0, (127, 182, 102), True)],
    )
    doc.add_frame(1000, [v00b])
    doc.save(design_dir / "v00_b_canonical.ase")

    # 2. Export official palettes (.gpl + .json with RGB565)
    export_gpl_palette(V00_CORE_PALETTE_ENTRIES, "TaskTasker Sapinho V00-B Official (13 colors)", palettes_dir / "v00_b_official.gpl")
    export_json_palette(V00_CORE_PALETTE_ENTRIES, "TaskTasker Sapinho V00-B Official (13 colors)", palettes_dir / "v00_b_official.json")
    export_gpl_palette(V00_EXTENDED_PALETTE_ENTRIES, "TaskTasker Sapinho V00-B Extended (30 colors)", palettes_dir / "v00_b_extended.gpl")
    export_json_palette(V00_EXTENDED_PALETTE_ENTRIES, "TaskTasker Sapinho V00-B Extended (30 colors)", palettes_dir / "v00_b_extended.json")

    # 3. Build anatomy grid & official model sheet
    anatomy = build_anatomy_grid(v00b)
    anatomy.save(design_dir / "v00_b_anatomy_grid.png")
    model_sheet = build_official_model_sheet(v00b, v00e, anatomy)
    model_sheet.save(docs_id_dir / "v00_b_model_sheet.png")

    # 4. Restore complete historical legacy GIF
    hist_meta = restore_historical_gif()
    print(json.dumps({"officialDesign": "V00-B", "historicalRestored": hist_meta}, indent=2))


if __name__ == "__main__":
    main()
