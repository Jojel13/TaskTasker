"""Core pixel-authentic engine for TaskTasker's official Sapinho V00-B mascot.

Strict artistic rules enforced:
1. Canonical source is directly `art_source/mascot/concepts/phase2_v00/v00_b/neutral_1x.png`
   (the user-approved V00-B technical restoration of the original `sapo_frame_2.png`).
2. Never redraws the frog with generic ellipses/circles and never uses bilinear scaling.
3. All body pixels strictly obey V00-B's official 13-color palette.
4. V00-E eye catchlights `(26, 14)` and `(37, 14)` are used strictly as an optional
   complementary highlight on positive/expressive emotions (`sparkle` eye mode), never
   altering the neutral `V00-B` idle face.
5. Every animation exports a 5-layer editable `.ase` (`GroundShadow`, `Body`, `Face`,
   `Accessory`, `Effect`), crisp nearest-neighbor `1x` and `4x` animated GIFs with exact
   per-frame durations (`disposal=2`, zero ghosting), experimental horizontal spritesheet,
   individual frame PNGs, labeled contact sheet, and timing metadata JSON.
"""

from __future__ import annotations

import json
import math
import sys
from dataclasses import dataclass, field
from pathlib import Path
from typing import Sequence

from PIL import Image, ImageDraw, ImageFont

REPO_ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(REPO_ROOT / "tools" / "pixel_art"))

from ase_builder import (  # noqa: E402
    AseDocument,
    FrameTag,
    PaletteEntry,
    export_gpl_palette,
    export_json_palette,
)

# ---------------------------------------------------------------------------
# Paths (strictly experimental — zero production paths touched!)
# ---------------------------------------------------------------------------
LEGACY_DIR = REPO_ROOT / "art_source" / "mascot" / "legacy"
V00_B_SOURCE_PNG = REPO_ROOT / "art_source" / "mascot" / "concepts" / "phase2_v00" / "v00_b" / "neutral_1x.png"
V00_E_SOURCE_PNG = REPO_ROOT / "art_source" / "mascot" / "concepts" / "phase2_v00" / "v00_e" / "neutral_1x.png"
V00_A_SOURCE_PNG = REPO_ROOT / "art_source" / "mascot" / "concepts" / "phase2_v00" / "v00_a" / "neutral_1x.png"

OFFICIAL_SRC_ROOT = REPO_ROOT / "art_source" / "mascot" / "v00_official"
OFFICIAL_DOCS_ROOT = REPO_ROOT / "docs" / "art" / "v00_official"

CANVAS_W = 64
CANVAS_H = 64
GROUND_Y = 58
ANCHOR_X = 32
ANCHOR_Y = 58
SYMMETRY_AXIS = 31.5

# ---------------------------------------------------------------------------
# Official V00-B 13-Color Core Palette (exact RGBA from approved V00-B)
# ---------------------------------------------------------------------------
C_TRANS      = (0, 0, 0, 0)
C_BLACK      = (0, 0, 0, 255)          # #000000 — Contorno oficial & pupilas
C_NAVEL      = (17, 44, 5, 255)        # #112C05 — Umbigo & detalhe profundo
C_SHADE_DEEP = (63, 98, 48, 255)       # #3F6230 — Sombra profunda (pescoço/pés)
C_SHADE_MID  = (67, 106, 49, 255)      # #436A31 — Sombra dobra de braço
C_SHADE_SOFT = (74, 118, 54, 255)      # #4A7636 — Sombra suave dedos/borda
C_SHADOW_LOW = (88, 129, 69, 255)      # #588145 — Sombra inferior barriga
C_SKIN_DARK  = (95, 141, 74, 255)      # #5F8D4A — Sombra pele / pés
C_SKIN_BASE  = (127, 182, 102, 255)    # #7FB666 — Verde pistache principal
C_BELLY_BASE = (174, 233, 147, 255)    # #AEE993 — Barriga / lábio inferior
C_SKIN_HI    = (191, 239, 168, 255)    # #BFEFA8 — Brilho de pele (pálpebras/ombro)
C_BELLY_HI   = (196, 246, 174, 255)    # #C4F6AE — Brilho central barriga
C_WHITE      = (255, 255, 255, 255)    # #FFFFFF — Esclera / brilho V00-E
C_GROUND_SH  = (0, 0, 0, 101)          # #00000065 — Sombra translúcida no chão

# Complementary expression colors (used ONLY on emotional expressions, never idle)
C_MOUTH_DARK = (128, 24, 42, 255)      # #80182A — Interior boca aberta
C_MOUTH_PINK = (242, 92, 118, 255)     # #F25C76 — Língua (inspirada no frame_3 legado)
C_BLUSH      = (244, 142, 162, 255)    # #F48EA2 — Bochecha rosada situacional
C_EYE_SHADE  = (214, 236, 214, 255)    # #D6ECD6 — Sombra sutil pálpebra V00-E

# Accessory & Effect curated harmony palette (total extended palette <= 32 colors!)
C_ACC_RED    = (224, 58, 72, 255)      # #E03A48 — Hachimaki / coração / capa
C_ACC_RED_DK = (152, 32, 46, 255)      # #98202E — Sombra vermelho
C_ACC_GOLD   = (248, 206, 72, 255)     # #F8CE48 — Estrela / lápis / lâmpada
C_ACC_GOLD_D = (196, 144, 36, 255)     # #C49024 — Sombra dourada
C_ACC_BLUE   = (86, 162, 232, 255)     # #56A2E8 — Livro / tela / gotinha / Zzz
C_ACC_BLUE_D = (44, 96, 158, 255)      # #2C609E — Sombra azul
C_ACC_CREAM  = (248, 242, 222, 255)    # #F8F2DE — Papel / páginas / faixa branca
C_ACC_WOOD   = (166, 112, 68, 255)     # #A67044 — Prancheta / madeira
C_ACC_WOOD_D = (114, 72, 40, 255)      # #724828 — Sombra madeira
C_ACC_SLATE  = (146, 162, 178, 255)    # #92A2B2 — Computador corpo claro
C_ACC_SLATED = (82, 96, 112, 255)      # #526070 — Computador corpo escuro
C_ACC_SCREEN = (132, 234, 198, 255)    # #84EAC6 — Tela acesa do notebook
C_ACC_PURPLE = (176, 122, 236, 255)    # #B07AEC — Confete / sonho

V00_CORE_PALETTE_ENTRIES: list[PaletteEntry] = [
    PaletteEntry("OutlineBlack",      C_BLACK,      "Contorno oficial 1px e pupilas"),
    PaletteEntry("NavelDeepGreen",    C_NAVEL,      "Umbigo 1px e detalhe profundo"),
    PaletteEntry("ShadeDeep",         C_SHADE_DEEP, "Sombra de oclusão (pescoço/pés)"),
    PaletteEntry("ShadeMid",          C_SHADE_MID,  "Sombra interna do braço"),
    PaletteEntry("ShadeSoft",         C_SHADE_SOFT, "Sombra suave nos dedos"),
    PaletteEntry("BellyShadow",       C_SHADOW_LOW, "Sombra inferior da barriga"),
    PaletteEntry("SkinDark",          C_SKIN_DARK,  "Sombra média da pele e pés"),
    PaletteEntry("SkinBasePistachio", C_SKIN_BASE,  "Verde pistache principal V00"),
    PaletteEntry("BellyPistachio",    C_BELLY_BASE, "Barriga e lábio inferior"),
    PaletteEntry("SkinHighlight",     C_SKIN_HI,    "Brilho superior pálpebras e ombros"),
    PaletteEntry("BellyHighlight",    C_BELLY_HI,   "Brilho central da barriga"),
    PaletteEntry("ScleraWhite",       C_WHITE,      "Esclera dos olhos e brilho V00-E"),
    PaletteEntry("GroundShadow",      C_GROUND_SH,  "Sombra translúcida no chão (alpha=101)"),
]

V00_EXTENDED_PALETTE_ENTRIES: list[PaletteEntry] = V00_CORE_PALETTE_ENTRIES + [
    PaletteEntry("MouthInterior",  C_MOUTH_DARK, "Interior boca aberta"),
    PaletteEntry("TonguePink",     C_MOUTH_PINK, "Língua (legado frame_3)"),
    PaletteEntry("CheekBlush",     C_BLUSH,      "Blush situacional"),
    PaletteEntry("EyelidShade",    C_EYE_SHADE,  "Sombra pálpebra V00-E"),
    PaletteEntry("AccentRed",      C_ACC_RED,    "Hachimaki / coração / capa"),
    PaletteEntry("AccentRedDark",  C_ACC_RED_DK, "Sombra vermelho"),
    PaletteEntry("AccentGold",     C_ACC_GOLD,   "Estrela / lápis / ideia"),
    PaletteEntry("AccentGoldDark", C_ACC_GOLD_D, "Sombra dourada"),
    PaletteEntry("AccentBlue",     C_ACC_BLUE,   "Livro / gotinha / Zzz"),
    PaletteEntry("AccentBlueDark", C_ACC_BLUE_D, "Sombra azul"),
    PaletteEntry("PaperCream",     C_ACC_CREAM,  "Papel / páginas / Hachimaki"),
    PaletteEntry("WoodBase",       C_ACC_WOOD,   "Prancheta / madeira"),
    PaletteEntry("WoodDark",       C_ACC_WOOD_D, "Sombra madeira"),
    PaletteEntry("LaptopLight",    C_ACC_SLATE,  "Computador claro"),
    PaletteEntry("LaptopDark",     C_ACC_SLATED, "Computador escuro"),
    PaletteEntry("LaptopScreen",   C_ACC_SCREEN, "Tela acesa do computador"),
    PaletteEntry("AccentPurple",   C_ACC_PURPLE, "Confete / sonho"),
]

LAYER_NAMES = ["GroundShadow", "Body", "Face", "Accessory", "Effect"]


# ---------------------------------------------------------------------------
# Canonical V00-B Loader & Anatomical Part Extractor
# ---------------------------------------------------------------------------
_CACHED_V00_B: Image.Image | None = None
_CACHED_PARTS: dict[str, Image.Image] | None = None


def load_v00_b() -> Image.Image:
    global _CACHED_V00_B
    if _CACHED_V00_B is None:
        _CACHED_V00_B = Image.open(V00_B_SOURCE_PNG).convert("RGBA")
    return _CACHED_V00_B.copy()


def _extract_parts() -> dict[str, Image.Image]:
    """Extract real V00-B anatomical sub-images directly from canonical V00-B pixels."""
    global _CACHED_PARTS
    if _CACHED_PARTS is not None:
        return {k: v.copy() for k, v in _CACHED_PARTS.items()}

    src = load_v00_b()
    spx = src.load()

    shadow = Image.new("RGBA", (CANVAS_W, CANVAS_H), C_TRANS)
    head = Image.new("RGBA", (CANVAS_W, CANVAS_H), C_TRANS)
    torso = Image.new("RGBA", (CANVAS_W, CANVAS_H), C_TRANS)
    left_arm = Image.new("RGBA", (CANVAS_W, CANVAS_H), C_TRANS)
    right_arm = Image.new("RGBA", (CANVAS_W, CANVAS_H), C_TRANS)
    left_foot = Image.new("RGBA", (CANVAS_W, CANVAS_H), C_TRANS)
    right_foot = Image.new("RGBA", (CANVAS_W, CANVAS_H), C_TRANS)

    sh_px = shadow.load()
    hd_px = head.load()
    tr_px = torso.load()
    la_px = left_arm.load()
    ra_px = right_arm.load()
    lf_px = left_foot.load()
    rf_px = right_foot.load()

    for y in range(CANVAS_H):
        for x in range(CANVAS_W):
            c = spx[x, y]
            if c[3] == 0:
                continue
            if c == C_GROUND_SH:
                sh_px[x, y] = c
                continue

            # Head: y=9..29 (including neck crease top), plus cheek bounds
            if y <= 29:
                hd_px[x, y] = c
                continue

            # Feet: y >= 49
            if y >= 49:
                if x <= 31:
                    lf_px[x, y] = c
                else:
                    rf_px[x, y] = c
                # Keep bottom belly center edge at y=49..50 on torso too
                if y <= 50 and 22 <= x <= 41:
                    tr_px[x, y] = c
                continue

            # Middle region y=30..48: separate arms vs torso using V00-B's exact inner arm seam!
            # On V00-B, the black vertical inner seam sits at:
            # y=30..32: shoulder meets torso around x=19 / x=44
            # y=33..37: inner seam at x=18 / x=45
            # y=38..42: inner seam at x=17..19 / x=44..46
            # y=43..47: hand separates from belly at x=19..21 / x=42..44
            if y <= 32:
                left_split, right_split = 20, 43
            elif y <= 37:
                left_split, right_split = 19, 44
            elif y <= 41:
                left_split, right_split = 19, 44
            elif y <= 44:
                left_split, right_split = 20, 43
            else:
                left_split, right_split = 21, 42

            if x < left_split:
                la_px[x, y] = c
            elif x > right_split:
                ra_px[x, y] = c
            else:
                tr_px[x, y] = c

    # Ensure torso has clean 1px closed side outline when arms are raised/moved!
    # Trace torso edges from y=31..48: if outermost opaque pixel on row is not black, add black border outside
    for y in range(31, 49):
        xs = [x for x in range(18, 46) if tr_px[x, y][3] > 0]
        if xs:
            lx, rx = xs[0], xs[-1]
            if tr_px[lx, y] != C_BLACK:
                tr_px[lx - 1, y] = C_BLACK
            if tr_px[rx, y] != C_BLACK:
                tr_px[rx + 1, y] = C_BLACK
    # Seal top shoulders & extend neck bridge 2 rows upward (y=28..30) so head_dy=-1/-2 NEVER creates a neck slit!
    for y in (28, 29, 30):
        lx, rx = (22, 41) if y == 28 else (21, 42)
        if tr_px[lx - 1, y][3] == 0:
            tr_px[lx - 1, y] = C_BLACK
        if tr_px[rx + 1, y][3] == 0:
            tr_px[rx + 1, y] = C_BLACK
        for x in range(lx, rx + 1):
            if tr_px[x, y][3] == 0:
                tr_px[x, y] = C_SHADE_DEEP if y >= 29 else C_SKIN_BASE

    _CACHED_PARTS = {
        "shadow": shadow,
        "head": head,
        "torso": torso,
        "left_arm": left_arm,
        "right_arm": right_arm,
        "left_foot": left_foot,
        "right_foot": right_foot,
    }
    return {k: v.copy() for k, v in _CACHED_PARTS.items()}


# ---------------------------------------------------------------------------
# Pixel Drawing Primitives (strictly crisp 1px pixel art, never anti-aliased)
# ---------------------------------------------------------------------------
def shift_img(im: Image.Image, dx: int, dy: int) -> Image.Image:
    if dx == 0 and dy == 0:
        return im.copy()
    out = Image.new("RGBA", im.size, C_TRANS)
    out.alpha_composite(im, dest=(dx, dy))
    return out


def mirror_h(im: Image.Image) -> Image.Image:
    return im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)


def draw_ground_shadow(width_scale: float = 1.0, dx: int = 0, dy: int = 0) -> Image.Image:
    """Build crisp translucent ground shadow anchored on baseline y=58."""
    im = Image.new("RGBA", (CANVAS_W, CANVAS_H), C_TRANS)
    px = im.load()
    rx = max(5.0, 13.5 * width_scale)
    ry = max(1.6, 3.2 * width_scale)
    cx = 31.5 + dx
    cy = 56.5 + dy
    for y in range(52, 62):
        for x in range(10, 54):
            nx = (x - cx) / rx
            ny = (y - cy) / ry
            if nx * nx + ny * ny <= 1.0:
                if 0 <= x < CANVAS_W and 0 <= y < CANVAS_H:
                    px[x, y] = C_GROUND_SH
    return im


def _paint_outlined_capsule(
    im: Image.Image,
    pts: list[tuple[int, int]],
    radius: float,
    fill_color: tuple[int, int, int, int] = C_SKIN_BASE,
    hi_color: tuple[int, int, int, int] = C_SKIN_HI,
    shade_color: tuple[int, int, int, int] = C_SKIN_DARK,
    outline: tuple[int, int, int, int] = C_BLACK,
    paw_tip: bool = False,
    open_shoulder: bool = False,
) -> None:
    """Draw a pixel-art chubby limb following a polyline with crisp 1px black outline.

    When `paw_tip=True`, adds subtle 3-lobe rounded frog fingers at the tip matching
    canonical V00-B's charming hands. When `open_shoulder=True`, leaves the inner
    shoulder seam open so `arms_in_front` blends smoothly into the torso!
    """
    mask: set[tuple[int, int]] = set()
    for i in range(len(pts) - 1):
        x0, y0 = pts[i]
        x1, y1 = pts[i + 1]
        steps = max(abs(x1 - x0), abs(y1 - y0), 1) * 2
        for s in range(steps + 1):
            t = s / steps
            cx = x0 + (x1 - x0) * t
            cy = y0 + (y1 - y0) * t
            r_int = int(math.ceil(radius)) + 1
            for py in range(int(cy) - r_int, int(cy) + r_int + 1):
                for px_i in range(int(cx) - r_int, int(cx) + r_int + 1):
                    if (px_i - cx) ** 2 + (py - cy) ** 2 <= radius * radius:
                        if 1 <= px_i < CANVAS_W - 1 and 1 <= py < CANVAS_H - 1:
                            mask.add((px_i, py))
    if paw_tip and len(pts) >= 2:
        tx, ty = pts[-1]
        dx = tx - pts[-2][0]
        dy = ty - pts[-2][1]
        mag = max(1.0, math.hypot(dx, dy))
        ux, uy = dx / mag, dy / mag
        px_u, py_u = -uy, ux
        # 3 cute tiny rounded frog finger tips extending 1-2px beyond wrist
        for side_off in (-1.6, 0.0, 1.6):
            fx = int(round(tx + ux * 2.0 + px_u * side_off))
            fy = int(round(ty + uy * 2.0 + py_u * side_off))
            if 2 <= fx < CANVAS_W - 2 and 2 <= fy < CANVAS_H - 2:
                mask.add((fx, fy))
    if not mask:
        return
    px = im.load()
    sx0, sy0 = pts[0]
    border: set[tuple[int, int]] = set()
    for x, y in mask:
        for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
            if (nx, ny) not in mask and 0 <= nx < CANVAS_W and 0 <= ny < CANVAS_H:
                # Blend shoulder seam softly when arm overlaps front of torso
                if open_shoulder and nx <= sx0 and abs(ny - sy0) <= 3:
                    continue
                border.add((nx, ny))
    for x, y in border:
        px[x, y] = outline
    for x, y in mask:
        if (x, y - 1) not in mask and (x - 1, y) not in mask:
            px[x, y] = hi_color
        elif (x, y + 1) not in mask:
            px[x, y] = shade_color
        else:
            px[x, y] = fill_color


def draw_articulated_arm(
    side: str,  # "left" or "right"
    pose: str,
    shoulder_dx: int = 0,
    shoulder_dy: int = 0,
) -> Image.Image:
    """Return an articulated chubby V00-B arm layer (pixel-authentic colors & 1px outline)."""
    parts = _extract_parts()
    if pose == "rest":
        base = parts["left_arm"] if side == "left" else parts["right_arm"]
        return shift_img(base, shoulder_dx, shoulder_dy)

    im = Image.new("RGBA", (CANVAS_W, CANVAS_H), C_TRANS)
    sx, sy = 44, 34

    if pose == "down_out":
        _paint_outlined_capsule(im, [(sx, sy), (48, 39), (50, 44)], 2.6, paw_tip=True)
    elif pose == "out_wide":
        _paint_outlined_capsule(im, [(sx, sy), (49, 36), (52, 37)], 2.5, paw_tip=True)
    elif pose == "up_mid":
        _paint_outlined_capsule(im, [(sx, sy), (48, 31), (51, 27)], 2.5, paw_tip=True)
    elif pose == "up_high":
        _paint_outlined_capsule(im, [(sx, sy - 1), (48, 28), (50, 22)], 2.5, paw_tip=True)
    elif pose == "wave_1":
        _paint_outlined_capsule(im, [(sx, sy - 1), (49, 29), (51, 23)], 2.5, paw_tip=True)
    elif pose == "wave_2":
        _paint_outlined_capsule(im, [(sx, sy - 1), (48, 28), (49, 20)], 2.5, paw_tip=True)
    elif pose == "stretch_up":
        _paint_outlined_capsule(im, [(sx, sy - 1), (49, 25), (48, 16)], 2.4, paw_tip=True)
    elif pose == "tie_band":
        _paint_outlined_capsule(im, [(sx, sy - 1), (49, 25), (46, 13)], 2.4, paw_tip=True)
    elif pose == "celebrate_1":
        _paint_outlined_capsule(im, [(sx, sy - 1), (49, 29), (51, 22)], 2.5, paw_tip=True)
    elif pose == "celebrate_2":
        _paint_outlined_capsule(im, [(sx, sy - 2), (48, 26), (49, 19)], 2.5, paw_tip=True)
    elif pose == "belly_low":
        _paint_outlined_capsule(im, [(sx, sy), (47, 40), (39, 43)], 2.5, open_shoulder=True)
    elif pose == "belly_high":
        _paint_outlined_capsule(im, [(sx, sy), (47, 38), (38, 39)], 2.5, open_shoulder=True)
    elif pose == "chin_think":
        _paint_outlined_capsule(im, [(sx, sy), (48, 34), (40, 27)], 2.4, open_shoulder=True)
    elif pose == "cheek_hug":
        _paint_outlined_capsule(im, [(sx, sy), (49, 32), (45, 24)], 2.4, open_shoulder=True)
    elif pose == "forward_hold":
        _paint_outlined_capsule(im, [(sx, sy), (46, 39), (41, 41)], 2.5, open_shoulder=True)
    elif pose == "typing_1":
        _paint_outlined_capsule(im, [(sx, sy + 1), (47, 41), (41, 44)], 2.4, open_shoulder=True)
    elif pose == "typing_2":
        _paint_outlined_capsule(im, [(sx, sy + 1), (47, 40), (41, 42)], 2.4, open_shoulder=True)
    elif pose == "writing_1":
        _paint_outlined_capsule(im, [(sx, sy + 1), (46, 40), (39, 43)], 2.4, open_shoulder=True)
    elif pose == "writing_2":
        _paint_outlined_capsule(im, [(sx, sy + 1), (46, 40), (42, 42)], 2.4, open_shoulder=True)
    elif pose == "seated_front":
        # Rests neatly on lap/thighs at y=46..47 with clean gap above splayed feet!
        _paint_outlined_capsule(im, [(sx - 1, sy + 2), (45, 42), (39, 46)], 2.4, open_shoulder=True)
    elif pose == "sleep_tuck":
        _paint_outlined_capsule(im, [(sx - 1, sy + 2), (45, 41), (39, 44)], 2.5, open_shoulder=True)
    elif pose == "walk_fwd":
        _paint_outlined_capsule(im, [(sx - 1, sy), (46, 39), (44, 45)], 2.6, paw_tip=True)
    elif pose == "walk_back":
        _paint_outlined_capsule(im, [(sx + 1, sy), (49, 38), (51, 43)], 2.5, paw_tip=True)
    elif pose == "hug_self":
        _paint_outlined_capsule(im, [(sx, sy), (46, 39), (35, 40)], 2.5, open_shoulder=True)
    else:
        base = parts["left_arm"] if side == "left" else parts["right_arm"]
        return shift_img(base, shoulder_dx, shoulder_dy)

    if side == "left":
        im = mirror_h(im)
    return shift_img(im, shoulder_dx, shoulder_dy)


def draw_articulated_feet(
    pose: str = "stand",
    dx: int = 0,
    dy: int = 0,
) -> Image.Image:
    """Build pixel-authentic V00-B feet for standing, walking, jumping, seated, dancing."""
    parts = _extract_parts()
    lf = parts["left_foot"]
    rf = parts["right_foot"]
    out = Image.new("RGBA", (CANVAS_W, CANVAS_H), C_TRANS)

    if pose == "stand":
        out.alpha_composite(lf)
        out.alpha_composite(rf)
    elif pose == "squash":
        out.alpha_composite(shift_img(lf, -1, 0))
        out.alpha_composite(shift_img(rf, 1, 0))
    elif pose == "tiptoe":
        out.alpha_composite(shift_img(lf, 1, 0))
        out.alpha_composite(shift_img(rf, -1, 0))
    elif pose == "air_tuck":
        out.alpha_composite(shift_img(lf, 1, -2))
        out.alpha_composite(shift_img(rf, -1, -2))
    elif pose == "air_spread":
        out.alpha_composite(shift_img(lf, -2, -1))
        out.alpha_composite(shift_img(rf, 2, -1))
    elif pose == "walk_l_fwd":
        # Left foot lifted/forward, right foot planted pushing back
        out.alpha_composite(shift_img(lf, -2, -2))
        out.alpha_composite(shift_img(rf, 2, 0))
    elif pose == "walk_r_fwd":
        out.alpha_composite(shift_img(lf, -2, 0))
        out.alpha_composite(shift_img(rf, 2, -2))
    elif pose == "walk_pass_l":
        out.alpha_composite(shift_img(lf, 0, -1))
        out.alpha_composite(shift_img(rf, 0, 0))
    elif pose == "walk_pass_r":
        out.alpha_composite(shift_img(lf, 0, 0))
        out.alpha_composite(shift_img(rf, 0, -1))
    elif pose == "seated_splay":
        # Cute splayed out feet on the ground!
        out.alpha_composite(shift_img(lf, -4, 0))
        out.alpha_composite(shift_img(rf, 4, 0))
    elif pose == "dance_l":
        out.alpha_composite(shift_img(lf, -3, -2))
        out.alpha_composite(shift_img(rf, 0, 0))
    elif pose == "dance_r":
        out.alpha_composite(shift_img(lf, 0, 0))
        out.alpha_composite(shift_img(rf, 3, -2))
    else:
        out.alpha_composite(lf)
        out.alpha_composite(rf)

    return shift_img(out, dx, dy)


# ---------------------------------------------------------------------------
# Face Layer Renderer (operates directly on V00-B head coordinates!)
# ---------------------------------------------------------------------------
def apply_face_expression(
    head_im: Image.Image,
    eyes: str = "open",
    mouth: str = "v_neutral",
    blush: str = "none",
    sweat_brow: bool = False,
) -> tuple[Image.Image, Image.Image]:
    """Split V00-B head into `(head_base_clean, face_features)` for separate `.ase` layers!

    Returns `(head_skin_without_eyes_mouth, face_layer)` so the `.ase` `Face` layer holds
    cleanly editable eye/mouth/blush pixels while `Body` holds the silhouette & skin!
    """
    h = head_im.copy()
    hpx = h.load()
    face = Image.new("RGBA", (CANVAS_W, CANVAS_H), C_TRANS)
    fpx = face.load()

    # Clear V00-B's default eyes (y=11..17) ONLY when replacing with a different eye shape
    # CRITICAL P0-1 FIX: preserve V00-B's exact canonical eyes for BOTH "open" AND "sparkle"!
    if eyes not in ("open", "sparkle"):
        # Fill inside eye sockets with V00-B pistachio green while keeping upper domes intact
        for y in range(11, 18):
            for x in range(21, 29):
                if hpx[x, y] in (C_WHITE, C_BLACK, C_EYE_SHADE):
                    if y == 11 and x in (22, 23, 24, 25, 26, 27):
                        hpx[x, y] = C_SKIN_BASE
                    elif y >= 12:
                        hpx[x, y] = C_SKIN_BASE
            for x in range(35, 43):
                if hpx[x, y] in (C_WHITE, C_BLACK, C_EYE_SHADE):
                    if y == 11 and x in (36, 37, 38, 39, 40, 41):
                        hpx[x, y] = C_SKIN_BASE
                    elif y >= 12:
                        hpx[x, y] = C_SKIN_BASE
        # Ensure clean socket borders
        for y in range(12, 18):
            for x in (22, 23, 24, 25, 26, 27, 36, 37, 38, 39, 40, 41):
                hpx[x, y] = C_SKIN_BASE

    if mouth != "v_neutral":
        for y in range(21, 27):
            for x in range(26, 38):
                if hpx[x, y] in (C_BLACK, C_NAVEL, C_SHADE_DEEP, C_MOUTH_DARK, C_MOUTH_PINK):
                    hpx[x, y] = C_BELLY_BASE if y >= 24 else C_SKIN_BASE

    # --- Render Eyes into `face` layer ---
    def _draw_open_socket(eye_side: str, pupil_dx: int = 0, pupil_dy: int = 0, sparkle: bool = False,
                          wide: bool = False, lid_drop: int = 0, brow_slant: int = 0) -> None:
        # Left socket x=22..27, right socket x=36..41, y=12..17
        x0 = 22 if eye_side == "left" else 36
        # Top black lid arc
        top_y = 11 + lid_drop
        for x in range(x0 + 1, x0 + 5):
            fpx[x, top_y] = C_BLACK
        # White sclera
        for y in range(top_y + 1, 18):
            for x in range(x0, x0 + 6):
                if y == 17 and x in (x0, x0 + 5):
                    continue
                if y == top_y + 1 and x in (x0, x0 + 5) and not wide:
                    fpx[x, y] = C_BLACK
                else:
                    fpx[x, y] = C_WHITE
        # Subtle V00-E upper shade when sparkle
        if sparkle:
            for x in range(x0 + 1, x0 + 5):
                if fpx[x, top_y + 1] == C_WHITE:
                    fpx[x, top_y + 1] = C_EYE_SHADE

        # Pupil (3x4 naturally inside socket, inner-biased like V00-B!)
        base_px = (x0 + 3) if eye_side == "left" else x0
        px0 = max(x0, min(x0 + 3, base_px + pupil_dx))
        py0 = max(top_y + 1, min(14, 13 + pupil_dy))
        pw = 2 if wide else 3
        ph = 3 if wide else 4
        if wide:
            # Clean rounded 3x3 black pupil with centered 1x1 white catchlight (NEVER L-shaped!)
            px0 = x0 + 1 + max(-1, min(1, pupil_dx))
            py0 = 13 + max(-1, min(1, pupil_dy))
            pw, ph = 3, 3
        for y in range(py0, min(17, py0 + ph)):
            for x in range(px0, min(x0 + 6, px0 + pw)):
                fpx[x, y] = C_BLACK
        if sparkle and pw >= 3 and py0 + 1 < 17:
            # Strict centered 1x1 catchlight surrounded on all 4 sides by black!
            fpx[px0 + 1, py0 + 1] = C_WHITE

        # Optional expressive eyebrow slant
        if brow_slant != 0:
            # +1 = determined inward down, -1 = worried/curious outward down
            for i, x in enumerate(range(x0, x0 + 6)):
                if eye_side == "left":
                    by = top_y + (1 if (brow_slant > 0 and i >= 4) or (brow_slant < 0 and i <= 1) else 0)
                else:
                    by = top_y + (1 if (brow_slant > 0 and i <= 1) or (brow_slant < 0 and i >= 4) else 0)
                fpx[x, by] = C_BLACK

    if eyes == "open":
        pass  # keep V00-B's exact original eyes untouched!
    elif eyes == "sparkle":
        # Copy V00-B's exact eyes + V00-E's verified centered catchlights (26,14) & (37,14)!
        for x in (23, 24, 25, 26, 37, 38, 39, 40):
            if hpx[x, 12] == C_WHITE:
                fpx[x, 12] = C_EYE_SHADE
        fpx[26, 14] = C_WHITE
        fpx[37, 14] = C_WHITE
    elif eyes == "half_blink":
        # Authentic V00 legacy U2 half-blink!
        _draw_open_socket("left", lid_drop=2)
        _draw_open_socket("right", lid_drop=2)
        for x in range(22, 28):
            fpx[x, 12] = C_SKIN_HI
        for x in range(36, 42):
            fpx[x, 12] = C_SKIN_HI
    elif eyes == "closed":
        # Authentic V00 legacy U3 / frame_1 closed eyes (gentle curved dark lines)
        for x, y in [(22, 15), (23, 16), (24, 16), (25, 16), (26, 16), (27, 15)]:
            fpx[x, y] = C_BLACK
        for x, y in [(36, 15), (37, 16), (38, 16), (39, 16), (40, 16), (41, 15)]:
            fpx[x, y] = C_BLACK
        for x in (23, 24, 25, 26, 37, 38, 39, 40):
            fpx[x, 14] = C_SKIN_HI
    elif eyes == "happy_arc":
        # Joyful ^ ^ curved smile eyes!
        for x, y in [(22, 15), (23, 14), (24, 13), (25, 13), (26, 14), (27, 15)]:
            fpx[x, y] = C_BLACK
        for x, y in [(36, 15), (37, 14), (38, 13), (39, 13), (40, 14), (41, 15)]:
            fpx[x, y] = C_BLACK
        for x in (24, 25, 38, 39):
            fpx[x, 12] = C_SKIN_HI
    elif eyes == "look_left":
        _draw_open_socket("left", pupil_dx=-3, sparkle=False)
        _draw_open_socket("right", pupil_dx=-1, sparkle=False)
    elif eyes == "look_right":
        _draw_open_socket("left", pupil_dx=1, sparkle=False)
        _draw_open_socket("right", pupil_dx=3, sparkle=False)
    elif eyes == "look_up":
        _draw_open_socket("left", pupil_dy=-1, sparkle=True)
        _draw_open_socket("right", pupil_dy=-1, sparkle=True)
    elif eyes == "look_down":
        _draw_open_socket("left", pupil_dy=1, lid_drop=1)
        _draw_open_socket("right", pupil_dy=1, lid_drop=1)
    elif eyes == "wide" or eyes == "surprised":
        _draw_open_socket("left", wide=True, sparkle=True)
        _draw_open_socket("right", wide=True, sparkle=True)
    elif eyes == "curious":
        _draw_open_socket("left", pupil_dx=0, sparkle=True)
        _draw_open_socket("right", pupil_dx=0, lid_drop=1, sparkle=True)
    elif eyes == "confused":
        # Coherent gaze toward right '?' with cute asymmetric brow (never wall-eyed!)
        _draw_open_socket("left", pupil_dx=0, lid_drop=1)
        _draw_open_socket("right", pupil_dx=1, wide=True, sparkle=True)
    elif eyes == "worried":
        _draw_open_socket("left", pupil_dy=1, brow_slant=-1)
        _draw_open_socket("right", pupil_dy=1, brow_slant=-1)
    elif eyes == "focused":
        # Cute determined eyes: gentle 1px upper lid + clear white sclera + V00-E sparkle!
        _draw_open_socket("left", lid_drop=1, brow_slant=1, sparkle=True)
        _draw_open_socket("right", lid_drop=1, brow_slant=1, sparkle=True)
    elif eyes == "sleepy":
        _draw_open_socket("left", lid_drop=3)
        _draw_open_socket("right", lid_drop=3)
    elif eyes == "shy":
        # Bashful downcast look + gentle arc
        _draw_open_socket("left", pupil_dx=0, pupil_dy=1, lid_drop=1, sparkle=True)
        _draw_open_socket("right", pupil_dx=0, pupil_dy=1, lid_drop=1, sparkle=True)
    elif eyes == "starry":
        # Sparkly celebratory wide eyes with bright 2-pixel star glint!
        _draw_open_socket("left", sparkle=True)
        _draw_open_socket("right", sparkle=True)
        fpx[26, 13] = C_ACC_GOLD
        fpx[37, 13] = C_ACC_GOLD

    # --- Render Mouth into `face` layer ---
    if mouth == "v_neutral":
        pass  # Keep V00-B's exact signature 'v' smile!
    elif mouth == "happy_open":
        # Inspired directly by legacy sapo_frame_3.png open pink smile!
        for x in range(28, 36):
            fpx[x, 22] = C_BLACK
        for x in range(29, 35):
            fpx[x, 23] = C_MOUTH_DARK
        for x in range(30, 34):
            fpx[x, 24] = C_MOUTH_PINK
        fpx[28, 23] = C_BLACK
        fpx[35, 23] = C_BLACK
        fpx[29, 24] = C_BLACK
        fpx[34, 24] = C_BLACK
        for x in range(30, 34):
            fpx[x, 25] = C_BLACK
    elif mouth == "big_smile":
        for x in range(27, 37):
            fpx[x, 22] = C_BLACK
        for x in range(28, 36):
            fpx[x, 23] = C_MOUTH_DARK
        for x in range(29, 35):
            fpx[x, 24] = C_MOUTH_PINK
        for x in range(30, 34):
            fpx[x, 25] = C_MOUTH_PINK
        for x, y in [(27, 23), (36, 23), (28, 24), (35, 24), (29, 25), (34, 25),
                     (30, 26), (31, 26), (32, 26), (33, 26)]:
            fpx[x, y] = C_BLACK
    elif mouth == "small_o":
        for x, y in [(31, 22), (32, 22), (30, 23), (33, 23), (30, 24), (33, 24), (31, 25), (32, 25)]:
            fpx[x, y] = C_BLACK
        fpx[31, 23] = C_MOUTH_DARK
        fpx[32, 23] = C_MOUTH_DARK
        fpx[31, 24] = C_MOUTH_PINK
        fpx[32, 24] = C_MOUTH_PINK
    elif mouth == "yawn_open":
        for x in range(29, 35):
            fpx[x, 21] = C_BLACK
            fpx[x, 26] = C_BLACK
        for y in range(22, 26):
            fpx[28, y] = C_BLACK
            fpx[35, y] = C_BLACK
            for x in range(29, 35):
                fpx[x, y] = C_MOUTH_PINK if y >= 24 else C_MOUTH_DARK
    elif mouth == "wavy":
        for x, y in [(28, 24), (29, 23), (30, 23), (31, 24), (32, 24), (33, 23), (34, 23), (35, 24)]:
            fpx[x, y] = C_BLACK
    elif mouth == "flat_focused":
        for x in range(29, 35):
            fpx[x, 23] = C_BLACK
    elif mouth == "sleepy_o":
        # Soft serene resting mouth (subtle closed-lip 'u' instead of bright pink dot)
        for x, y in [(30, 23), (31, 24), (32, 24), (33, 23)]:
            fpx[x, y] = C_BLACK
        fpx[31, 23] = C_SHADE_DEEP
        fpx[32, 23] = C_SHADE_DEEP
    elif mouth == "shy_w":
        for x, y in [(28, 22), (29, 23), (30, 23), (31, 22), (32, 22), (33, 23), (34, 23), (35, 22)]:
            fpx[x, y] = C_BLACK
    elif mouth == "determined":
        # Confident cute closed smirk (never angry frown!)
        for x, y in [(29, 22), (30, 23), (31, 23), (32, 23), (33, 23), (34, 22)]:
            fpx[x, y] = C_BLACK
    elif mouth == "cheeky_v":
        for x, y in [(27, 22), (28, 22), (29, 23), (30, 24), (31, 24), (32, 24), (33, 23), (34, 22), (35, 21)]:
            fpx[x, y] = C_BLACK

    # --- Situational Cheek Blush ---
    if blush == "soft":
        for x in (19, 20, 43, 44):
            fpx[x, 20] = C_BLUSH
    elif blush == "bright":
        for x in (18, 19, 20, 43, 44, 45):
            fpx[x, 20] = C_BLUSH
            if x in (19, 44):
                fpx[x, 21] = C_BLUSH

    if sweat_brow:
        # Subtle blue pixel bead on right temple
        fpx[46, 15] = C_BLACK
        fpx[45, 16] = C_BLACK
        fpx[47, 16] = C_BLACK
        fpx[46, 16] = C_ACC_BLUE
        fpx[45, 17] = C_BLACK
        fpx[47, 17] = C_BLACK
        fpx[46, 17] = C_WHITE
        fpx[46, 18] = C_BLACK

    return h, face


# ---------------------------------------------------------------------------
# Belly Breathing & Squash/Stretch (Integer Pixel-Authentic — Never Blurry!)
# ---------------------------------------------------------------------------
def deform_torso(torso_im: Image.Image, breath: int = 0, squash: int = 0) -> Image.Image:
    """Apply subtle pixel-authentic belly breathing (`+1px` expand) or vertical squash (`-2px`..`+2px`)."""
    out = torso_im.copy()
    if breath == 1:
        # Expand bright belly highlight +1px on sides and bottom for natural breathing feel
        px = out.load()
        for y in range(36, 44):
            if px[21, y] == C_SKIN_BASE:
                px[21, y] = C_BELLY_BASE
            if px[42, y] == C_SKIN_BASE:
                px[42, y] = C_BELLY_BASE
        for x in range(26, 38):
            if px[x, 39] == C_BELLY_BASE:
                px[x, 39] = C_BELLY_HI
    elif breath == -1:
        px = out.load()
        for x in range(25, 39):
            if px[x, 38] == C_BELLY_HI:
                px[x, 38] = C_BELLY_BASE

    if squash == 0:
        return out

    # Integer row drop (squash > 0 compresses vertically & widens 1px; squash < 0 stretches vertically!)
    src = out
    spx = src.load()
    res = Image.new("RGBA", (CANVAS_W, CANVAS_H), C_TRANS)
    rpx = res.load()
    if squash > 0:
        # Drop 1..3 middle belly rows cleanly around y=40, shifting upper rows down
        drop_rows = set(range(39, 39 + min(squash, 4)))
        dst_y = 50
        for src_y in range(50, 29, -1):
            if src_y in drop_rows:
                continue
            for x in range(CANVAS_W):
                if spx[x, src_y][3] > 0:
                    rpx[x, dst_y] = spx[x, src_y]
            dst_y -= 1
        # Subtle +1px horizontal width on squash (belly bulges slightly!)
        if squash >= 2:
            widened = res.copy()
            wpx = widened.load()
            for y in range(36, 49):
                xs = [x for x in range(16, 48) if rpx[x, y][3] > 0]
                if len(xs) > 6:
                    lx, rx = xs[0], xs[-1]
                    wpx[lx - 1, y] = C_BLACK
                    wpx[lx, y] = C_SKIN_BASE
                    wpx[rx + 1, y] = C_BLACK
                    wpx[rx, y] = C_SKIN_BASE
            res = widened
    else:
        # Stretch vertically by duplicating 1..2 clean mid-belly rows (e.g. jump apex!)
        extra = min(abs(squash), 2)
        dst_y = 50
        for src_y in range(50, 29, -1):
            repeat = 2 if src_y in (40, 41)[:extra] else 1
            for _ in range(repeat):
                if dst_y >= 0:
                    for x in range(CANVAS_W):
                        if spx[x, src_y][3] > 0:
                            rpx[x, dst_y] = spx[x, src_y]
                    dst_y -= 1
    return res


def compose_v00_pose(
    *,
    body_dx: int = 0,
    body_dy: int = 0,
    jump_height: int = 0,
    head_dx: int = 0,
    head_dy: int = 0,
    breath: int = 0,
    squash: int = 0,
    eyes: str = "open",
    mouth: str = "v_neutral",
    blush: str = "none",
    sweat_brow: bool = False,
    left_arm: str = "rest",
    right_arm: str = "rest",
    left_arm_dx: int = 0,
    left_arm_dy: int = 0,
    right_arm_dx: int = 0,
    right_arm_dy: int = 0,
    arms_in_front: bool = False,
    feet: str = "stand",
    feet_dy: int = 0,
    shadow_scale: float | None = None,
    accessory_layer: Image.Image | None = None,
    effect_layer: Image.Image | None = None,
) -> list[Image.Image]:
    """Compose a full 5-layer V00-B frame: `[GroundShadow, Body, Face, Accessory, Effect]`.

    All deformation is integer pixel-authentic over real `V00-B` pixels.
    """
    parts = _extract_parts()

    # Effective vertical shift: jump lifts body/head/arms/feet while keeping shadow on ground y=58!
    total_dy = body_dy - jump_height

    # 1. GroundShadow layer (always anchored on baseline y=58!)
    if shadow_scale is None:
        s_scale = max(0.45, 1.0 - jump_height * 0.045 + max(0, squash) * 0.05)
    else:
        s_scale = shadow_scale
    if jump_height == 0 and body_dx == 0 and squash == 0 and feet == "stand":
        shadow_layer = parts["shadow"]
    else:
        shadow_layer = draw_ground_shadow(width_scale=s_scale, dx=body_dx, dy=0)

    # 2. Feet + Torso + Arms + Head -> Body layer (and Face layer separate!)
    torso = deform_torso(parts["torso"], breath=breath, squash=squash)
    feet_im = draw_articulated_feet(feet, dx=body_dx, dy=total_dy + feet_dy)

    # Head drops cleanly with squash and clamps upward lift to -1 so neck NEVER detaches!
    eff_head_dx = body_dx + head_dx
    eff_head_dy = total_dy + max(-1, head_dy) + squash
    head_base, face_raw = apply_face_expression(
        parts["head"],
        eyes=eyes,
        mouth=mouth,
        blush=blush,
        sweat_brow=sweat_brow,
    )
    head_im = shift_img(head_base, eff_head_dx, eff_head_dy)
    face_layer = shift_img(face_raw, eff_head_dx, eff_head_dy)

    arm_drop = max(0, squash // 2)
    la_im = draw_articulated_arm("left", left_arm, body_dx + left_arm_dx, total_dy + arm_drop + left_arm_dy)
    ra_im = draw_articulated_arm("right", right_arm, body_dx + right_arm_dx, total_dy + arm_drop + right_arm_dy)

    body_layer = Image.new("RGBA", (CANVAS_W, CANVAS_H), C_TRANS)
    body_layer.alpha_composite(feet_im)
    if not arms_in_front:
        body_layer.alpha_composite(la_im)
        body_layer.alpha_composite(ra_im)
    body_layer.alpha_composite(shift_img(torso, body_dx, total_dy))
    if arms_in_front:
        body_layer.alpha_composite(la_im)
        body_layer.alpha_composite(ra_im)
    body_layer.alpha_composite(head_im)

    acc_layer = accessory_layer.copy() if accessory_layer is not None else Image.new("RGBA", (CANVAS_W, CANVAS_H), C_TRANS)
    fx_layer = effect_layer.copy() if effect_layer is not None else Image.new("RGBA", (CANVAS_W, CANVAS_H), C_TRANS)

    return [shadow_layer, body_layer, face_layer, acc_layer, fx_layer]


def compose_lying_pose(
    *,
    breath: int = 0,
    eyes: str = "closed",
    mouth: str = "sleepy_o",
    effect_layer: Image.Image | None = None,
) -> list[Image.Image]:
    """Custom curled/lying resting posture (for D04 Dormir Deitado & D05 Sonhar).

    Uses V00-B's exact head pixels centered snugly (`dx=-4, dy=19`) blended smoothly
    into a cozy curled frog back with hind-thigh fold, 3-toed tucked rear foot, and
    two soft front paws pillowing the chin!
    """
    parts = _extract_parts()
    shadow = draw_ground_shadow(width_scale=1.28, dx=1, dy=1)

    body = Image.new("RGBA", (CANVAS_W, CANVAS_H), C_TRANS)
    px = body.load()

    bh = breath  # 0 or 1 expands curled back gently up 1px
    # Cozy curled frog back + folded haunch (x=24..51, y=34..54)
    mask: set[tuple[int, int]] = set()
    for y in range(34 - bh, 55):
        for x in range(22, 52):
            nx = (x - 36.5) / 14.5
            ny = (y - (44.5 - bh * 0.5)) / (9.2 + bh * 0.6)
            if nx * nx + ny * ny <= 1.0:
                mask.add((x, y))
    for x, y in mask:
        for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
            if (nx, ny) not in mask:
                px[nx, ny] = C_BLACK
    for x, y in mask:
        if y <= 38 - bh and 28 <= x <= 44:
            px[x, y] = C_SKIN_HI
        elif y >= 48 and 26 <= x <= 42:
            px[x, y] = C_BELLY_HI if y <= 50 else C_BELLY_BASE
        elif y >= 51:
            px[x, y] = C_SKIN_DARK
        else:
            px[x, y] = C_SKIN_BASE
    # Curved frog hind-thigh crease (makes silhouette read unmistakably as a curled frog!)
    for tx, ty in [(40, 44), (41, 43), (42, 43), (43, 44), (44, 45), (44, 46), (43, 48), (42, 49)]:
        px[tx, ty - bh] = C_SHADE_DEEP

    # Tucked rear frog foot with 3 cute rounded toes tucked snugly inside Dashboard circle (r<=29px!)
    _paint_outlined_capsule(body, [(44, 50), (48, 51)], 2.1, paw_tip=True)

    # Real V00-B head resting snugly at (dx=-4, dy=19)
    hdy = 19 - (1 if breath > 0 else 0)
    head_base, face_raw = apply_face_expression(parts["head"], eyes=eyes, mouth=mouth)
    head_low = shift_img(head_base, -4, hdy)
    face_low = shift_img(face_raw, -4, hdy)
    body.alpha_composite(head_low)

    # Softly blend right cheek into shoulder (remove harsh wall between head & curled back!)
    bpx = body.load()
    for y in range(37, 45):
        if bpx[45, y] == C_BLACK and bpx[46, y] in (C_SKIN_BASE, C_SKIN_HI):
            bpx[45, y] = C_SHADE_DEEP

    # Two cute front paws tucked peacefully under chin!
    _paint_outlined_capsule(body, [(20, 48), (15, 51)], 2.1, open_shoulder=True)
    _paint_outlined_capsule(body, [(35, 48), (39, 51)], 2.1, open_shoulder=True)

    acc = Image.new("RGBA", (CANVAS_W, CANVAS_H), C_TRANS)
    fx = effect_layer.copy() if effect_layer is not None else Image.new("RGBA", (CANVAS_W, CANVAS_H), C_TRANS)
    return [shadow, body, face_low, acc, fx]


# ---------------------------------------------------------------------------
# Crisp Nearest-Neighbor Animated GIF & Bundle Exporter
# ---------------------------------------------------------------------------
def flatten_layers(layers: Sequence[Image.Image]) -> Image.Image:
    out = Image.new("RGBA", (CANVAS_W, CANVAS_H), C_TRANS)
    for lay in layers:
        out.alpha_composite(lay)
    return out


def save_crisp_gif(
    frames_rgba: Sequence[Image.Image],
    durations_ms: Sequence[int],
    out_path: Path,
    scale: int = 1,
    bg_rgba: tuple[int, int, int, int] | None = (20, 26, 36, 255),
) -> None:
    """Save a razor-sharp nearest-neighbor animated GIF with zero ghosting (`disposal=2`).

    Uses an opaque dark card background by default for preview GIFs so semi-transparent
    ground shadows (`alpha=101`) render accurately without GIF 1-bit alpha artifacts!
    """
    out_path.parent.mkdir(parents=True, exist_ok=True)
    pal_frames: list[Image.Image] = []
    for f in frames_rgba:
        w, h = f.size
        if bg_rgba is not None:
            canvas = Image.new("RGBA", (w, h), bg_rgba)
            canvas.alpha_composite(f)
            if scale > 1:
                canvas = canvas.resize((w * scale, h * scale), Image.Resampling.NEAREST)
            # Quantize cleanly without dithering
            p_im = canvas.convert("RGB").quantize(colors=256, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE)
            pal_frames.append(p_im)
        else:
            src = f.resize((w * scale, h * scale), Image.Resampling.NEAREST) if scale > 1 else f
            alpha = src.getchannel("A")
            rgb = src.convert("RGB").quantize(colors=255, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE)
            # Shift indices by +1, reserve 0 for transparent
            pal_data = [0, 0, 0] + rgb.getpalette()[: 255 * 3]
            idx_bytes = bytes((b + 1) if a >= 80 else 0 for b, a in zip(rgb.tobytes(), alpha.tobytes()))
            p_im = Image.frombytes("P", src.size, idx_bytes)
            p_im.putpalette(pal_data)
            p_im.info["transparency"] = 0
            pal_frames.append(p_im)

    kwargs = {
        "save_all": True,
        "append_images": pal_frames[1:],
        "duration": list(durations_ms),
        "loop": 0,
        "disposal": 2,
        "optimize": False,
    }
    if bg_rgba is None:
        kwargs["transparency"] = 0
    pal_frames[0].save(out_path, format="GIF", **kwargs)


def _load_font(size: int) -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    for p in ("C:/Windows/Fonts/segoeui.ttf", "C:/Windows/Fonts/arial.ttf"):
        if Path(p).exists():
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def _load_bold_font(size: int) -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    for p in ("C:/Windows/Fonts/segoeuib.ttf", "C:/Windows/Fonts/arialbd.ttf"):
        if Path(p).exists():
            return ImageFont.truetype(p, size)
    return _load_font(size)


def render_contact_sheet(
    anim_id: str,
    title: str,
    frames_rgba: Sequence[Image.Image],
    durations_ms: Sequence[int],
    key_poses: Sequence[str],
    scale: int = 2,
) -> Image.Image:
    """Render a clean labeled contact sheet for one animation with ground baseline & key-pose tags."""
    fw, fh = CANVAS_W * scale, CANVAS_H * scale
    cols = min(len(frames_rgba), 8)
    rows = math.ceil(len(frames_rgba) / cols)
    pad = 14
    header_h = 46
    cell_w = fw + 16
    cell_h = fh + 42
    W = max(520, pad * 2 + cols * cell_w)
    H = header_h + pad + rows * cell_h + pad

    sheet = Image.new("RGBA", (W, H), (16, 20, 29, 255))
    draw = ImageDraw.Draw(sheet)
    f_title = _load_bold_font(16)
    f_sub = _load_font(12)
    f_tiny = _load_font(11)

    total_ms = sum(durations_ms)
    draw.text((pad, 10), f"{anim_id} — {title}", font=f_title, fill=(230, 248, 224, 255))
    draw.text(
        (pad, 29),
        f"{len(frames_rgba)} quadros · {total_ms}ms total · escala {scale}x nearest-neighbor · linha verde = y={GROUND_Y}",
        font=f_sub,
        fill=(152, 178, 162, 255),
    )

    for idx, (fr, dur, kp) in enumerate(zip(frames_rgba, durations_ms, key_poses)):
        r = idx // cols
        c = idx % cols
        x0 = pad + c * cell_w
        y0 = header_h + r * cell_h
        # Checkerboard box
        box = Image.new("RGBA", (fw, fh), (28, 34, 46, 255))
        bdraw = ImageDraw.Draw(box)
        step = 8 * scale
        for cy in range(0, fh, step):
            for cx in range(0, fw, step):
                if ((cx // step) + (cy // step)) % 2 == 0:
                    bdraw.rectangle([cx, cy, cx + step - 1, cy + step - 1], fill=(35, 42, 56, 255))
        # Ground baseline line
        gy = GROUND_Y * scale
        bdraw.line([(0, gy), (fw, gy)], fill=(96, 170, 114, 150), width=1)
        big = fr.resize((fw, fh), Image.Resampling.NEAREST)
        box.alpha_composite(big)
        sheet.paste(box, (x0 + 8, y0), box)
        draw.rectangle([x0 + 8, y0, x0 + 8 + fw - 1, y0 + fh - 1], outline=(58, 72, 92, 255))

        is_key = bool(kp)
        lbl_col = (174, 233, 147, 255) if is_key else (186, 198, 212, 255)
        draw.text((x0 + 10, y0 + fh + 4), f"F{idx + 1:02d} · {dur}ms", font=f_tiny, fill=lbl_col)
        if kp:
            draw.text((x0 + 10, y0 + fh + 19), kp[:20], font=f_tiny, fill=(248, 206, 72, 255))

    return sheet


@dataclass
class AnimationSpec:
    anim_id: str          # e.g. "A01"
    slug: str             # e.g. "a01_idle_breathe"
    group: str            # "A".."F" or "T" (transitions) or "H" (historical)
    batch: int            # 1..4 (0 for historical/transitions)
    title: str
    description: str
    loop: bool
    priority: int
    category: str         # "persistent" | "temporary" | "micro" | "transition" | "historical"
    frames_layered: list[list[Image.Image]]
    durations_ms: list[int]
    key_poses: list[str]
    uses_v00e_sparkle: bool = False
    accessories: list[str] = field(default_factory=list)
    effects: list[str] = field(default_factory=list)


def export_animation_spec(spec: AnimationSpec) -> dict:
    """Save complete experimental bundle for an animation and return metadata dict."""
    anim_dir = OFFICIAL_SRC_ROOT / "animations" / spec.slug
    frames_dir = anim_dir / "frames"
    frames_dir.mkdir(parents=True, exist_ok=True)
    previews_dir = OFFICIAL_DOCS_ROOT / "previews"
    previews_dir.mkdir(parents=True, exist_ok=True)

    # 1. Editable multi-layer .ase
    doc = AseDocument(
        width=CANVAS_W,
        height=CANVAS_H,
        layer_names=LAYER_NAMES,
        palette=V00_EXTENDED_PALETTE_ENTRIES,
        tags=[FrameTag(spec.slug, 0, len(spec.frames_layered) - 1, (127, 182, 102), spec.loop)],
    )
    composited: list[Image.Image] = []
    for i, (layers, dur) in enumerate(zip(spec.frames_layered, spec.durations_ms)):
        doc.add_frame(dur, layers)
        comp = flatten_layers(layers)
        composited.append(comp)
        comp.save(frames_dir / f"f{i:02d}.png")

    ase_path = anim_dir / f"{spec.slug}.ase"
    doc.save(ase_path)

    # 2. Horizontal spritesheet strip
    strip = Image.new("RGBA", (CANVAS_W * len(composited), CANVAS_H), C_TRANS)
    for i, comp in enumerate(composited):
        strip.paste(comp, (i * CANVAS_W, 0))
    strip.save(anim_dir / f"{spec.slug}_sheet.png")

    # 3. Animated GIFs (1x native & 4x nearest-neighbor preview at real speed!)
    save_crisp_gif(composited, spec.durations_ms, anim_dir / f"{spec.slug}_1x.gif", scale=1, bg_rgba=(20, 26, 36, 255))
    save_crisp_gif(composited, spec.durations_ms, anim_dir / f"{spec.slug}_4x.gif", scale=4, bg_rgba=(20, 26, 36, 255))
    save_crisp_gif(composited, spec.durations_ms, previews_dir / f"{spec.slug}_4x.gif", scale=4, bg_rgba=(20, 26, 36, 255))

    # 4. Labeled contact sheet
    contact = render_contact_sheet(spec.anim_id, spec.title, composited, spec.durations_ms, spec.key_poses, scale=2)
    contact.save(anim_dir / f"{spec.slug}_contact.png")

    # 5. Consistency audit (bounding box, safe circle clip check, unique colors)
    bboxes = [f.getbbox() for f in composited]
    max_r = 0.0
    for f in composited:
        fpx = f.load()
        for y in range(CANVAS_H):
            for x in range(CANVAS_W):
                if fpx[x, y][3] >= 200:
                    d = math.hypot(x - 31.5, y - 31.5)
                    if d > max_r:
                        max_r = d

    meta = {
        "id": spec.anim_id,
        "slug": spec.slug,
        "group": spec.group,
        "batch": spec.batch,
        "title": spec.title,
        "description": spec.description,
        "loop": spec.loop,
        "priority": spec.priority,
        "category": spec.category,
        "frameCount": len(composited),
        "totalDurationMs": sum(spec.durations_ms),
        "usesV00eSparkle": spec.uses_v00e_sparkle,
        "accessories": spec.accessories,
        "effects": spec.effects,
        "maxRadiusFromCenterPx": round(max_r, 2),
        "dashboardCircleSafe": max_r <= 29.44,
        "frames": [
            {
                "index": i,
                "durationMs": dur,
                "keyPose": kp,
                "bbox": list(bb) if bb else None,
            }
            for i, (dur, kp, bb) in enumerate(zip(spec.durations_ms, spec.key_poses, bboxes))
        ],
    }
    (anim_dir / f"{spec.slug}_meta.json").write_text(
        json.dumps(meta, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
    )
    return meta
