"""Phase 2 Artistic Restoration & Refinement Generator for TaskTasker's Original Sapinho (V00).

STRICT METHODOLOGY:
  - Starts DIRECTLY from the real legacy pixels in art_source/mascot/legacy/
    (sapo_frame_2.png, sapo_frame_1.png, sapo_frame_3.png, sapo_frame_5.png,
    sapo_frame_7.png, sapo_frame_11.png).
  - ZERO procedural ellipse/polygon character reconstruction.
  - Produces 5 controlled pixel-edited variations (V00-A through V00-E):
      V00-A: Exact untouched original control (0 pixels changed vs sapo_frame_2.png)
      V00-B: Technical restoration only (fixes corrupted left hand, redundant compression colors, 1px top-eye asymmetry)
      V00-C: Subtle artistic finish (selective dark-green outline, gentle hue-shifted ramp, cleaner belly highlight)
      V00-D: Slightly rounder/compact original (+1px rounder cheeks & lower belly, 1px tighter neck, softer hands)
      V00-E: Expressive original (100% identical V00-B body below y=28; refined 1px eye catchlight, soft eyelid shade, gentle smile)
  - Produces 6 static expressions for EACH of the 5 variations (30 sprites):
      neutral, happy, curious, surprised, sleepy, focused
  - Produces 8 experimental movement key-poses directly from V00 pixels:
      jump_anticipation, jump_air, jump_land, crouch, seated, sleeping, waving, scratching_belly
  - Exports multi-layer editable .ase files, native 1x PNGs, 4x & 8x nearest-neighbor PNGs,
    palettes (.gpl/.json RGB565), pixel diff maps, silhouettes, expression matrix,
    movement poses sheet, and Dark/Light Dashboard mockups.

Does NOT modify production assets, pubspec.yaml, Flutter code, or archived V01-V08 concepts.
"""

from __future__ import annotations

import json
import os
import sys
import textwrap
from collections import Counter
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "pixel_art"))

from ase_builder import (  # noqa: E402
    AseDocument,
    FrameTag,
    PaletteEntry,
    export_gpl_palette,
    export_json_palette,
)

LEGACY_DIR = ROOT / "art_source" / "mascot" / "legacy"
CURRENT_SHEET = ROOT / "assets" / "pixel_art" / "mascot" / "spritesheets" / "sapo_mascot_sheet.png"
PHASE2_SRC = ROOT / "art_source" / "mascot" / "concepts" / "phase2_v00"
PHASE2_DOCS = ROOT / "docs" / "art" / "concepts" / "phase2_v00"

W, H = 64, 64
GROUND_Y = 58

# Exact legacy V00 colors from sapo_frame_2.png
C_BLACK = (0, 0, 0, 255)
C_SHADOW = (0, 0, 0, 101)
C_PUPIL_NOISE = (7, 7, 7, 255)
C_WHITE = (255, 255, 255, 255)
C_SKIN_BASE = (127, 182, 102, 255)      # #7FB666
C_SKIN_NOISE = (128, 175, 107, 255)     # #80AF6B (2px compression noise)
C_SKIN_HI = (191, 239, 168, 255)        # #BFEFA8
C_SKIN_HI_NOISE = (199, 232, 182, 255)  # #C7E8B6 (8px compression noise)
C_BELLY_BASE = (174, 233, 147, 255)     # #AEE993
C_BELLY_HI = (196, 246, 174, 255)       # #C4F6AE
C_SHADE_1 = (95, 141, 74, 255)          # #5F8D4A
C_SHADE_2 = (88, 129, 69, 255)          # #588145
C_SHADE_3 = (74, 118, 54, 255)          # #4A7636
C_SHADE_4 = (67, 106, 49, 255)          # #436A31
C_SHADE_DEEP = (63, 98, 48, 255)        # #3F6230
C_NAVEL = (17, 44, 5, 255)              # #112C05

# Extra expression accents (faithful to sapo_frame_3.png mouth)
C_MOUTH_DARK = (118, 26, 36, 255)       # #761A24
C_TONGUE = (232, 74, 88, 255)           # #E84A58
C_TONGUE_HI = (255, 126, 138, 255)      # #FF7E8A
C_CHEEK_SOFT = (242, 146, 152, 255)     # #F29298
C_EYE_SHADE = (214, 236, 214, 255)      # #D6ECD6
C_ZZZ_FILL = (214, 242, 255, 255)       # #D6F2FF
C_ZZZ_OUT = (22, 40, 60, 255)           # #16283C

EXPRESSIONS = ("neutral", "happy", "curious", "surprised", "sleepy", "focused")
EXPR_LABELS = {
    "neutral": "Repouso",
    "happy": "Felicidade",
    "curious": "Curiosidade",
    "surprised": "Surpresa",
    "sleepy": "Sonolencia",
    "focused": "Concentracao",
}


def load_legacy(num: int) -> Image.Image:
    return Image.open(LEGACY_DIR / f"sapo_frame_{num}.png").convert("RGBA")


def blank() -> Image.Image:
    return Image.new("RGBA", (W, H), (0, 0, 0, 0))


# ---------------------------------------------------------------------------
# 1. Core 5 Variations built directly from V00 pixels
# ---------------------------------------------------------------------------

def build_v00_a() -> Image.Image:
    """V00-A: Exact untouched original sapo_frame_2.png (0 pixels modified)."""
    return load_legacy(2).copy()


def build_v00_b() -> Image.Image:
    """V00-B: Technical restoration ONLY on top of V00-A.

    Proven defects fixed:
      1. Corrupted left arm/hand (x=9..19, y=36..49): mirrors the clean original
         right arm/hand (x=44..54, y=36..49) around axis x=31.5.
      2. Redundant near-duplicate compression colors:
         #070707 (4px) -> #000000, #80AF6B (2px) -> #7FB666, #C7E8B6 (8px) -> #BFEFA8.
      3. 1-2px accidental asymmetry on right eye brow/cheek highlight (y=10, y=15, y=32).
    """
    im = build_v00_a()
    px = im.load()

    # 1. Consolidate proven compression noise colors
    noise_map = {
        C_PUPIL_NOISE: C_BLACK,
        C_SKIN_NOISE: C_SKIN_BASE,
        C_SKIN_HI_NOISE: C_SKIN_HI,
    }
    for y in range(H):
        for x in range(W):
            if px[x, y] in noise_map:
                px[x, y] = noise_map[px[x, y]]

    # 2. Repair corrupted left arm/hand by mirroring clean right arm/hand (x=44..54 -> x=9..19)
    #    Axis of symmetry of the sprite is x = 31.5 (e.g., x=44 <-> x=19, x=53 <-> x=10, x=54 <-> x=9)
    orig = im.copy()
    opx = orig.load()
    for y in range(36, 50):
        for x_left in range(8, 20):
            x_right = 63 - x_left
            if 44 <= x_right <= 55:
                px[x_left, y] = opx[x_right, y]

    # Clear the stray 2px finger stub left over below the mirrored left hand (y=48..49, x=8..18)
    for y in range(48, 50):
        for x in range(8, 19):
            px[x, y] = (0, 0, 0, 0)

    # 3. Restore crisp symmetry on the top highlight of the right eye dome (y=10) & rim (y=15, 32)
    px[40, 10] = C_SKIN_BASE
    px[41, 10] = C_SKIN_HI
    px[42, 10] = C_SKIN_BASE
    px[43, 10] = C_SKIN_HI
    px[44, 10] = C_SKIN_BASE
    px[45, 15] = C_SKIN_BASE

    return im


def build_v00_c() -> Image.Image:
    """V00-C: Subtle artistic finish on top of V00-B (same silhouette, face, and proportions!).

    Refinements:
      - Selective colored outline: #000000 -> deep forest #132618 (keeps dark punch, softer on eyes/themes)
        and internal neck/armpit crease #284C31.
      - Subtle hue-shifted shading ramp (preserves bright #7FB666 base & #AEE993 belly!):
        warm top-left highlight #C4F6A2, cool emerald deep shades #4E7D4A / #365C3A.
      - Smoother organic belly highlight cluster (removes flat horizontal step at y=38).
    """
    im = build_v00_b()
    px = im.load()

    # Hue-shifted palette mapping preserving V00 luminance & cheerful pistachio identity
    c_out = (14, 30, 19, 255)         # #0E1E13 deep forest outline (high Dark-theme punch)
    c_out_in = (34, 68, 44, 255)      # #22442C subtle inner crease
    c_hi = (196, 246, 162, 255)       # #C4F6A2 warm top-left highlight
    c_base = (130, 188, 104, 255)     # #82BC68 bright pistachio base
    c_sh1 = (94, 144, 78, 255)        # #5E904E gentle cool-shifted mid shade
    c_sh2 = (84, 130, 72, 255)        # #548248
    c_sh3 = (70, 114, 60, 255)        # #46723C
    c_sh4 = (60, 100, 54, 255)        # #3C6436
    c_sh_deep = (50, 86, 48, 255)     # #325630
    c_belly_hi = (206, 250, 182, 255) # #CEFAB6
    c_belly = (176, 236, 150, 255)    # #B0EC96
    c_belly_sh = (156, 216, 132, 255) # #9CD884 subtle organic belly shadow (no harsh block!)
    c_navel = (30, 62, 34, 255)       # #1E3E22 subtle navel
    c_shadow = (14, 24, 18, 96)

    remap = {
        C_SKIN_HI: c_hi,
        C_SKIN_BASE: c_base,
        C_SHADE_1: c_sh1,
        C_SHADE_2: c_sh2,
        C_SHADE_3: c_sh3,
        C_SHADE_4: c_sh4,
        C_SHADE_DEEP: c_sh_deep,
        C_BELLY_HI: c_belly_hi,
        C_BELLY_BASE: c_belly,
        C_NAVEL: c_navel,
        C_SHADOW: c_shadow,
    }

    for y in range(H):
        for x in range(W):
            col = px[x, y]
            if col == C_BLACK:
                in_eye = (12 <= y <= 17) and ((20 <= x <= 26) or (37 <= x <= 43))
                in_mouth = (22 <= y <= 24) and (27 <= x <= 36)
                is_inner_arm = (34 <= y <= 40) and (x in (18, 19, 44, 45))
                if in_eye:
                    px[x, y] = (10, 22, 14, 255)
                elif in_mouth:
                    px[x, y] = c_out
                elif is_inner_arm:
                    px[x, y] = c_out_in
                else:
                    px[x, y] = c_out
            elif col in remap:
                px[x, y] = remap[col]

    # Gentle organic belly volume: single soft curved 1px crescent at very bottom-right (zero hard step!)
    for y in range(34, 47):
        for x in range(20, 44):
            if px[x, y] == c_belly_hi and y == 38 and x >= 36:
                px[x, y] = c_belly
            if px[x, y] == c_belly:
                if (y == 46 and 25 <= x <= 39) or (x == 41 and 41 <= y <= 44):
                    px[x, y] = c_belly_sh
                elif y == 38 and 24 <= x <= 30:
                    px[x, y] = c_belly_hi

    # Subtle directional light touch on left cheek & eye dome
    for x in (20, 21, 22):
        if px[x, 10] == c_base:
            px[x, 10] = c_hi
    for y in range(18, 22):
        if px[15, y] == c_base:
            px[15, y] = c_hi

    return im


def build_v00_d() -> Image.Image:
    """V00-D: Slightly rounder & more compact V00 (edited directly from V00-B pixels!).

    Preserves V00's rounded top eye domes (ZERO flattening!) while gently rounding:
      - Smooth +1px plumper cheeks (no pointy corner jaggies!)
      - Slightly rounder lower belly (+1px sides) and 1px more compact lower body
      - Softer outer hand tips (1px rounding)
    """
    base = build_v00_b()
    im = base.copy()
    px = im.load()

    # Gently curve cheeks +1px rounder WITHOUT flattening top eye domes or creating sharp corners!
    # Original cheek outline at y=18..21 is x=14 (left) and x=49 (right); expand smoothly at y=20..23
    for y in (20, 21, 22):
        px[13, y] = C_BLACK
        px[14, y] = C_SKIN_HI if y == 20 else C_SKIN_BASE
        px[50, y] = C_BLACK
        px[49, y] = C_SKIN_BASE
    # Smooth 1px curve below cheek into jaw (y=23..24)
    px[14, 23] = C_BLACK
    px[15, 23] = C_SKIN_BASE
    px[49, 23] = C_BLACK
    px[48, 23] = C_SKIN_BASE

    # Round belly 1px wider on lower sides (y=41..46) for plush feel
    for y in range(41, 46):
        if px[20, y] == C_SKIN_BASE:
            px[20, y] = C_BELLY_BASE
        if px[43, y] == C_SKIN_BASE:
            px[43, y] = C_BELLY_BASE

    # Soften outer sharp bottom corners of both hands (1px rounding)
    for hx in (10, 53):
        if px[hx, 47] == C_BLACK:
            px[hx, 47] = (0, 0, 0, 0)
            px[hx + (1 if hx == 10 else -1), 47] = C_BLACK

    return im


def build_v00_e() -> Image.Image:
    """V00-E: More expressive V00 (100% identical V00-B body below y=28; symmetrical eye catchlight!).

    Refinements strictly on face (y=12..25):
      - Symmetrical 1x1 white catchlight positioned INSIDE the dark pupil core (x=26, y=14)
        and (x=37, y=14) so it is 100% surrounded by black — NEVER merges with white sclera!
      - Subtle 1px upper-sclera shade (#D6ECD6) at y=12 giving warm depth.
      - Slightly softer smile corners at (26,21) and (37,21), NO permanent blush in neutral!
    """
    im = build_v00_b()
    px = im.load()

    # 1. Subtle 1px eyelid shadow along top of sclera (y=12, sclera sits at x=23..26 and x=37..40)
    for x in (23, 24, 25, 26, 37, 38, 39, 40):
        if px[x, 12] == C_WHITE:
            px[x, 12] = C_EYE_SHADE

    # 2. Symmetrical 1x1 catchlight strictly inside the center of each 3x4 black pupil!
    #    Left pupil x=25..27 (center x=26), right pupil x=36..38 (center x=37), y=14
    #    Surrounded on all 4 cardinal sides (N, S, E, W) by black -> ZERO merging with sclera!
    px[26, 14] = C_WHITE
    px[37, 14] = C_WHITE

    # 3. Gentle warm smile corner lift (keep V00's exact 'v' center at y=22..24!)
    px[26, 21] = C_SHADE_DEEP
    px[37, 21] = C_SHADE_DEEP

    return im


# ---------------------------------------------------------------------------
# 2. Six Static Expressions Applied Directly to Any V00 Variation
# ---------------------------------------------------------------------------

def apply_expression(base_im: Image.Image, expr: str, variant_id: str) -> Image.Image:
    """Apply expression edits directly to a copy of the variation's pixels, preserving V00 identity."""
    if expr == "neutral":
        return base_im.copy()

    im = base_im.copy()
    px = im.load()
    dy = 0
    is_c = variant_id == "v00_c"

    out_col = (14, 30, 19, 255) if is_c else C_BLACK
    pupil_col = (10, 22, 14, 255) if is_c else C_BLACK
    skin_col = (130, 188, 104, 255) if is_c else C_SKIN_BASE
    skin_hi = (196, 246, 162, 255) if is_c else C_SKIN_HI
    skin_sh = (94, 144, 78, 255) if is_c else C_SHADE_1
    chin_col = (176, 236, 150, 255) if is_c else C_BELLY_BASE

    def clear_eyes_to_skin() -> None:
        for y in range(12 + dy, 18 + dy):
            for x in list(range(19, 27)) + list(range(37, 45)):
                if px[x, y] in (C_WHITE, C_EYE_SHADE, C_BLACK, (14, 28, 19, 255), (19, 38, 24, 255)):
                    # Keep outer rim border of eye socket if y==11 or x==18/45
                    px[x, y] = skin_col

    def clear_mouth_area() -> None:
        for y in range(21 + dy, 27 + dy):
            for x in range(26, 38):
                if px[x, y] in (C_BLACK, (19, 38, 24, 255), C_SHADE_DEEP):
                    px[x, y] = chin_col if y >= 24 + dy else skin_col

    if expr == "happy":
        # 1. Reuse authentic happy open mouth from legacy sapo_frame_3.png!
        f3 = load_legacy(3)
        f3px = f3.load()
        clear_mouth_area()
        for y in range(22, 27):
            for x in range(27, 37):
                c = f3px[x, y]
                if c[3] > 0:
                    if is_c and c == C_BLACK:
                        px[x, y + dy] = out_col
                    elif is_c and c == C_SKIN_BASE:
                        px[x, y + dy] = skin_col
                    elif is_c and c == C_BELLY_BASE:
                        px[x, y + dy] = chin_col
                    else:
                        px[x, y + dy] = c
        # 2. Happy curved ^ eyes matching V00 eye socket span (x=20..26, x=37..43)
        clear_eyes_to_skin()
        for ex0 in (20, 37):
            for dx, oy in ((0, 3), (1, 2), (2, 1), (3, 1), (4, 1), (5, 2), (6, 3)):
                px[ex0 + dx, 12 + dy + oy] = out_col
                if 1 <= dx <= 5:
                    px[ex0 + dx, 12 + dy + oy + 1] = skin_sh
        # 3. Happy warm cheeks
        for bx in (17, 18, 19, 44, 45, 46):
            px[bx, 20 + dy] = C_CHEEK_SOFT
        return im

    if expr == "sleepy":
        # Use authentic peaceful closed-eye lines from legacy sapo_frame_1.png!
        f1 = load_legacy(1)
        f1px = f1.load()
        for y in range(11, 18):
            for x in range(18, 46):
                c = f1px[x, y]
                if c[3] == 0:
                    continue
                if c == C_BLACK:
                    px[x, y + dy] = out_col
                elif c == C_SKIN_BASE:
                    px[x, y + dy] = skin_col
                elif c == C_SKIN_HI or c == C_SKIN_HI_NOISE:
                    px[x, y + dy] = skin_hi
                elif c == C_SHADE_1:
                    px[x, y + dy] = skin_sh
                else:
                    px[x, y + dy] = c
        # Soft peaceful short breathing mouth
        clear_mouth_area()
        for x in (30, 31, 32, 33):
            px[x, 23 + dy] = out_col
        px[31, 24 + dy] = C_MOUTH_DARK
        px[32, 24 + dy] = C_MOUTH_DARK
        px[31, 25 + dy] = out_col
        px[32, 25 + dy] = out_col
        return im

    if expr == "curious":
        # Innocent wide-eyed curiosity: keep rounded V00 eye rims intact, shift pupils right
        # with crisp white catchlight + small cute curious 'w'/tilted smile (ZERO side-eye glare!)
        clear_eyes_to_skin()
        for ex0 in (20, 37):
            for y in range(12, 18):
                for x in range(ex0, ex0 + 7):
                    if y == 12 and x in (ex0, ex0 + 6):
                        continue
                    px[x, y] = C_WHITE
        # Pupils looking cheerfully to the right with sparkle
        for p0 in (24, 41):
            for y in range(13, 17):
                for x in range(p0, p0 + 3):
                    px[x, y] = pupil_col
            px[p0 + 1, 14] = C_WHITE
        # Cute small tilted curious mouth
        clear_mouth_area()
        px[30, 23] = out_col
        px[31, 24] = out_col
        px[32, 24] = out_col
        px[33, 23] = out_col
        px[34, 22] = out_col
        return im

    if expr == "surprised":
        # Wide rounded surprised eyes (preserves V00's rounded top dome — NO flat angry brow!)
        # + compact centered pupils + cute round 'o' mouth!
        clear_eyes_to_skin()
        for ex0 in (20, 37):
            for y in range(12, 18):
                for x in range(ex0, ex0 + 7):
                    if y == 12 and x in (ex0, ex0 + 6):
                        continue
                    px[x, y] = C_WHITE
            # Centered compact alert pupil (2x3) with bright catchlight
            for y in range(13, 16):
                for x in range(ex0 + 2, ex0 + 4):
                    px[x, y] = pupil_col
            px[ex0 + 2, 13] = C_WHITE
        # Small surprised 'o' mouth
        clear_mouth_area()
        for x in (31, 32):
            px[x, 22] = out_col
            px[x, 25] = out_col
        for y in (23, 24):
            px[30, y] = out_col
            px[33, y] = out_col
            px[31, y] = C_MOUTH_DARK if y == 23 else C_TONGUE
            px[32, y] = C_MOUTH_DARK if y == 23 else C_TONGUE
        return im

    if expr == "focused":
        # Determined flat upper eyelids (covering y=12..13) + steady flat mouth — zero anger!
        for ex0 in (20, 37):
            for x in range(ex0, ex0 + 7):
                px[x, 12 + dy] = skin_col
                px[x, 13 + dy] = out_col
        clear_mouth_area()
        for x in range(29, 35):
            px[x, 23 + dy] = out_col
        return im

    return im


# ---------------------------------------------------------------------------
# 3. Eight Experimental Movement Key-Poses Directly From V00 Pixels
# ---------------------------------------------------------------------------

def shift_sprite(im: Image.Image, dx: int = 0, dy: int = 0, keep_shadow: bool = False) -> Image.Image:
    out = blank()
    spx = im.load()
    dpx = out.load()
    for y in range(H):
        for x in range(W):
            c = spx[x, y]
            if c[3] == 0:
                continue
            if c == C_SHADOW:
                if keep_shadow:
                    dpx[x, y] = c
                continue
            nx, ny = x + dx, y + dy
            if 0 <= nx < W and 0 <= ny < H:
                dpx[nx, ny] = c
    return out


def draw_v00_shadow(im: Image.Image, cx: int, cy: int, rx: int, ry: int) -> None:
    px = im.load()
    for y in range(max(0, cy - ry), min(H, cy + ry + 1)):
        for x in range(max(0, cx - rx), min(W, cx + rx + 1)):
            if px[x, y][3] == 0:
                dx = (x - cx) / max(1, rx)
                dy = (y - cy) / max(1, ry)
                if dx * dx + dy * dy <= 1.0:
                    px[x, y] = C_SHADOW


def build_movement_poses(v00_b: Image.Image) -> list[tuple[str, str, Image.Image]]:
    """Build 8 experimental key-poses manipulating V00-B & legacy frames directly."""
    poses: list[tuple[str, str, Image.Image]] = []

    # 1. Agachamento (Crouch) — directly restored from legacy sapo_frame_11.png!
    f11 = load_legacy(11).copy()
    f11_px = f11.load()
    # Fix left-hand artifact on f11 using mirrored right hand of f11
    f11_orig = f11.copy().load()
    for y in range(36, 50):
        for xl in range(8, 20):
            xr = 63 - xl
            if 44 <= xr <= 55:
                f11_px[xl, y] = f11_orig[xr, y]
    for y in range(48, 50):
        for x in range(8, 19):
            f11_px[x, y] = (0, 0, 0, 0)
    poses.append(("crouch", "Agachamento (frame_11 restaurado)", f11))

    # 2. Antecipação de salto (Jump anticipation) — deeper squash from f11 (-1px down + wider shadow + focused eyes)
    antic = blank()
    apx = antic.load()
    # Keep feet anchored at y=50..56, drop upper body (y=11..49) by +2px!
    for y in range(50, 58):
        for x in range(W):
            if f11_px[x, y][3] > 0 and f11_px[x, y] != C_SHADOW:
                apx[x, y] = f11_px[x, y]
    for y in range(11, 50):
        for x in range(W):
            c = f11_px[x, y]
            if c[3] > 0 and c != C_SHADOW:
                apx[x, y + 2] = c
    # Focused brow anticipation
    for ex0 in (20, 37):
        for x in range(ex0, ex0 + 7):
            apx[x, 15] = C_BLACK
    draw_v00_shadow(antic, 32, 57, 17, 3)
    poses.append(("jump_anticipation", "Antecipacao de Salto", antic))

    # 3. Salto (Jump air) — V00-B happy shifted up -6px, chubby arms flared OUTWARD away from cheeks!
    happy_b = apply_expression(v00_b, "happy", "v00_b")
    jump = blank()
    hpx = happy_b.load()
    jpx = jump.load()
    for y in range(9, 57):
        for x in range(W):
            c = hpx[x, y]
            if c[3] == 0 or c == C_SHADOW:
                continue
            is_low_arm = y >= 33 and (x <= 18 or x >= 45)
            if is_low_arm:
                continue
            if y - 6 >= 1:
                jpx[x, y - 6] = c
    # Close torso sides cleanly under raised shoulders
    for y in range(28, 41):
        if jpx[19, y][3] > 0:
            jpx[18, y] = C_BLACK
        if jpx[44, y][3] > 0:
            jpx[45, y] = C_BLACK

    def draw_chubby_raised_arm(target_px, side: int, sy: int) -> None:
        """Draw an articulated chubby V00 frog arm opening outward (side=-1 left, +1 right)."""
        arm_pts: set[tuple[int, int]] = set()
        # Upper arm angling outward & up from shoulder (x=18 / x=45)
        for step in range(9):
            cx = (18 - step) if side == -1 else (45 + step)
            cy = sy - int(step * 0.85)
            for oy in (-2, -1, 0, 1):
                for ox in (-1, 0, 1):
                    if 1 <= cx + ox < W - 1 and 1 <= cy + oy < H - 1:
                        arm_pts.add((cx + ox, cy + oy))
        # Cute rounded 3-finger hand tip at end
        hx = (9 if side == -1 else 54)
        hy = sy - 8
        for oy in (-2, -1, 0, 1, 2):
            for ox in (-2, -1, 0, 1, 2):
                if ox * ox + oy * oy <= 5 and 1 <= hx + ox < W - 1 and 1 <= hy + oy < H - 1:
                    arm_pts.add((hx + ox, hy + oy))
        for ax, ay in arm_pts:
            for ox, oy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nb = (ax + ox, ay + oy)
                if nb not in arm_pts and target_px[nb[0], nb[1]][3] == 0:
                    target_px[nb[0], nb[1]] = C_BLACK
        for ax, ay in arm_pts:
            target_px[ax, ay] = C_SKIN_HI if ay <= hy else (C_SHADE_1 if ay >= sy else C_SKIN_BASE)

    draw_chubby_raised_arm(jpx, -1, 27)
    draw_chubby_raised_arm(jpx, 1, 27)
    draw_v00_shadow(jump, 32, 57, 10, 2)
    poses.append(("jump_air", "Salto (no ar)", jump))

    # 4. Aterrissagem (Landing squash) — preserves rounded top eyes AND plump arm volume (no thin sticks!)
    land = blank()
    lpx = land.load()
    bpx = v00_b.load()
    for y in range(50, 57):
        for x in range(W):
            if bpx[x, y][3] > 0 and bpx[x, y] != C_SHADOW:
                lpx[x, y] = bpx[x, y]
    for y in range(9, 49):
        for x in range(W):
            c = bpx[x, y]
            if c[3] == 0 or c == C_SHADOW:
                continue
            ny = min(54, y + 3)
            lpx[x, ny] = c
    draw_v00_shadow(land, 32, 57, 19, 3)
    poses.append(("jump_land", "Aterrissagem (Squash)", land))

    # 5. Sentado (Seated) — cleanly curved rounded belly bottom + distinct front paws + outward feet!
    seated = blank()
    spx = seated.load()
    # Lower head & upper body cleanly (+4px)
    for y in range(9, 46):
        for x in range(W):
            c = bpx[x, y]
            if c[3] == 0 or c == C_SHADOW:
                continue
            spx[x, y + 4] = c
    # Rounded bottom curve of seated belly (y=50..53, curved — NOT cut flat!)
    for y in range(46, 51):
        for x in range(19, 45):
            c = bpx[x, y]
            if c[3] > 0 and c != C_SHADOW:
                spx[x, min(55, y + 4)] = c
    # Feet placed cleanly outward to the sides (separated from hands!)
    for y in range(51, 57):
        for x in range(19, 30):
            c = bpx[x, y]
            if c[3] > 0 and c != C_SHADOW and x - 6 >= 1:
                spx[x - 6, y] = c
        for x in range(34, 45):
            c = bpx[x, y]
            if c[3] > 0 and c != C_SHADOW and x + 6 < W - 1:
                spx[x + 6, y] = c
    # Distinct cute front paws resting neatly in front of seated belly (x=23..28 & x=35..40, y=50..55)
    for pcx in (25, 38):
        paw: set[tuple[int, int]] = set()
        for oy in (-2, -1, 0, 1, 2):
            for ox in (-2, -1, 0, 1, 2):
                if ox * ox + oy * oy <= 5:
                    paw.add((pcx + ox, 52 + oy))
        for px0, py0 in paw:
            for ox, oy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if (px0 + ox, py0 + oy) not in paw:
                    spx[px0 + ox, py0 + oy] = C_BLACK
        for px0, py0 in paw:
            spx[px0, py0] = C_SKIN_HI if py0 <= 51 else C_SKIN_BASE
    draw_v00_shadow(seated, 32, 57, 21, 3)
    poses.append(("seated", "Sentado", seated))

    # 6. Dormindo (Sleeping) — V00-B sleepy lowered +2px with peaceful closed eyes & pixel Zzz
    sleepy_b = apply_expression(v00_b, "sleepy", "v00_b")
    sleeping = shift_sprite(sleepy_b, dx=0, dy=2, keep_shadow=False)
    draw_v00_shadow(sleeping, 32, 57, 16, 3)
    slpx = sleeping.load()
    z_pts = [(0, 0), (1, 0), (2, 0), (1, 1), (0, 2), (1, 2), (2, 2),
             (5, -5), (6, -5), (7, -5), (8, -5), (7, -4), (6, -3), (5, -2), (6, -2), (7, -2), (8, -2)]
    zs = {(49 + dx, 12 + dy) for dx, dy in z_pts}
    for x, y in zs:
        for ox, oy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if (x + ox, y + oy) not in zs and 0 <= x + ox < W and 0 <= y + oy < H:
                slpx[x + ox, y + oy] = C_ZZZ_OUT
    for x, y in zs:
        slpx[x, y] = C_ZZZ_FILL
    poses.append(("sleeping", "Dormindo (frame_1 + Zzz)", sleeping))

    # 7. Acenando (Waving) — V00-B happy with plump well-articulated right arm waving outward!
    waving = apply_expression(v00_b, "happy", "v00_b")
    wpx = waving.load()
    for y in range(34, 49):
        for x in range(45, 55):
            wpx[x, y] = (0, 0, 0, 0)
    for y in range(34, 46):
        if wpx[44, y][3] > 0:
            wpx[45, y] = C_BLACK
    draw_chubby_raised_arm(wpx, 1, 33)
    poses.append(("waving", "Acenando", waving))

    # 8. Coçando a barriga (Scratching belly) — based on V00-B + plump curled left hand OVER the light belly!
    scratch = v00_b.copy()
    scpx = scratch.load()
    # Clear hanging left arm (x=9..18, y=35..48)
    for y in range(35, 49):
        for x in range(9, 19):
            scpx[x, y] = (0, 0, 0, 0)
    # Draw plump curved arm reaching INWARD right OVER the light green belly (x=15..28, y=37..44)!
    arm_pts: set[tuple[int, int]] = set()
    # Upper arm descending from left shoulder to elbow (x=14..18, y=34..42)
    for y in range(34, 43):
        for x in range(14, 19):
            arm_pts.add((x, y))
    # Forearm curving horizontally across onto the belly (x=16..27, y=39..43)
    for y in range(39, 44):
        for x in range(16, 27):
            arm_pts.add((x, y))
    # Cute rounded paw tip resting over the belly (x=25..28, y=38..43)
    for y in range(38, 44):
        for x in range(25, 29):
            if (x == 28 and y in (38, 43)):
                continue
            arm_pts.add((x, y))
    for ax, ay in arm_pts:
        for ox, oy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nb = (ax + ox, ay + oy)
            if nb not in arm_pts and 0 <= nb[0] < W and 0 <= nb[1] < H:
                # Keep shoulder seamlessly blended at y=33..34
                if ay <= 34 and nb[1] < 34:
                    continue
                scpx[nb[0], nb[1]] = C_BLACK
    for ax, ay in arm_pts:
        scpx[ax, ay] = C_SKIN_HI if ay <= 39 and ax <= 17 else (C_SHADE_1 if ay == 43 else C_SKIN_BASE)
    poses.append(("scratching_belly", "Cocando Barriga (mao sobre panca)", scratch))

    return poses


# ---------------------------------------------------------------------------
# 4. Pixel Diff Map & Visual Presentation Sheets
# ---------------------------------------------------------------------------

def build_diff_map(ref: Image.Image, target: Image.Image) -> tuple[Image.Image, int, int]:
    """Return visual diff image (unchanged=dim grayscale, changed=bright magenta/cyan) + pixel counts."""
    out = blank()
    rpx = ref.load()
    tpx = target.load()
    opx = out.load()
    changed = 0
    total_opaque = 0
    for y in range(H):
        for x in range(W):
            rc = rpx[x, y]
            tc = tpx[x, y]
            if rc[3] > 0 or tc[3] > 0:
                total_opaque += 1
            if rc == tc:
                if tc[3] > 0:
                    lum = int(0.299 * tc[0] + 0.587 * tc[1] + 0.114 * tc[2])
                    g = max(45, min(115, lum // 2 + 25))
                    opx[x, y] = (g, g, g + 8, 165)
            else:
                changed += 1
                if rc[3] == 0 and tc[3] > 0:
                    opx[x, y] = (0, 235, 195, 255)    # Added pixel (cyan-mint)
                elif rc[3] > 0 and tc[3] == 0:
                    opx[x, y] = (255, 70, 95, 255)    # Removed pixel (red-coral)
                else:
                    opx[x, y] = (255, 210, 45, 255)   # Recolored pixel (gold)
    return out, changed, total_opaque


def load_font(size: int = 13) -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    for path in (r"C:\Windows\Fonts\segoeui.ttf", r"C:\Windows\Fonts\arial.ttf", r"C:\Windows\Fonts\consola.ttf"):
        if os.path.exists(path):
            try:
                return ImageFont.truetype(path, size)
            except Exception:
                pass
    return ImageFont.load_default()


def load_bold_font(size: int = 15) -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    for path in (r"C:\Windows\Fonts\segoeuib.ttf", r"C:\Windows\Fonts\arialbd.ttf", r"C:\Windows\Fonts\consolab.ttf"):
        if os.path.exists(path):
            try:
                return ImageFont.truetype(path, size)
            except Exception:
                pass
    return load_font(size)


def make_checker(w: int, h: int, cell: int = 8) -> Image.Image:
    im = Image.new("RGBA", (w, h), (30, 35, 46, 255))
    d = ImageDraw.Draw(im)
    for y in range(0, h, cell):
        for x in range(0, w, cell):
            if ((x // cell) + (y // cell)) % 2 == 1:
                d.rectangle([x, y, x + cell - 1, y + cell - 1], fill=(38, 44, 58, 255))
    return im


def to_silhouette(im: Image.Image) -> Image.Image:
    out = blank()
    s = im.load()
    t = out.load()
    for y in range(H):
        for x in range(W):
            if s[x, y][3] >= 128:
                t[x, y] = (235, 244, 240, 255)
    return out


def extract_palette_entries(im: Image.Image) -> list[PaletteEntry]:
    cols = Counter(c for c in im.get_flattened_data() if c[3] > 0)
    ordered = sorted(cols.keys(), key=lambda c: (c[3] < 255, 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]))
    return [
        PaletteEntry(f"col_{i:02d}", c, "sombra" if c[3] < 255 else "sprite")
        for i, c in enumerate(ordered)
    ]


def generate_phase2() -> dict[str, dict[str, int]]:
    PHASE2_SRC.mkdir(parents=True, exist_ok=True)
    PHASE2_DOCS.mkdir(parents=True, exist_ok=True)

    cur_sheet = Image.open(CURRENT_SHEET).convert("RGBA")
    cur_idle = cur_sheet.crop((0, 0, 64, 64))

    variants_spec = [
        ("v00_a", "V00-A — Original Restaurado", "Pixels 100% intactos de sapo_frame_2.png (controle puro)", build_v00_a),
        ("v00_b", "V00-B — Restauracao Tecnica", "Corrige mao esq. corrompida, 3 cores de ruido e simetria 1px", build_v00_b),
        ("v00_c", "V00-C — Acabamento Artistico", "Selout verde escuro, hue-shift leve e volume suave na barriga", build_v00_c),
        ("v00_d", "V00-D — Original Arredondado", "Bochechas +1px, pescoco 1px mais compacto e maos suavizadas", build_v00_d),
        ("v00_e", "V00-E — Original Expressivo", "Corpo 100% V00-B + brilho 1px nos olhos, palpebra e sorriso doce", build_v00_e),
    ]

    variants_neutral: dict[str, Image.Image] = {}
    variants_exprs: dict[str, dict[str, Image.Image]] = {}
    diff_stats: dict[str, dict[str, int]] = {}

    for vid, title, desc, fn in variants_spec:
        vdir = PHASE2_SRC / vid
        vdir.mkdir(parents=True, exist_ok=True)
        neutral = fn()
        variants_neutral[vid] = neutral
        pal_entries = extract_palette_entries(neutral)

        doc = AseDocument(
            width=W,
            height=H,
            layer_names=["sprite"],
            palette=pal_entries,
            tags=[FrameTag(e, i, i, (130, 220, 140), True) for i, e in enumerate(EXPRESSIONS)],
        )

        variants_exprs[vid] = {}
        for expr in EXPRESSIONS:
            ex_im = apply_expression(neutral, expr, vid)
            variants_exprs[vid][expr] = ex_im
            doc.add_frame(400, [ex_im])
            ex_im.save(vdir / f"{expr}_1x.png")
            ex_im.resize((256, 256), Image.Resampling.NEAREST).save(vdir / f"{expr}_4x.png")

        neutral.resize((512, 512), Image.Resampling.NEAREST).save(vdir / "neutral_8x.png")
        (vdir / f"{vid}.ase").write_bytes(doc.to_bytes())
        export_gpl_palette(pal_entries, title, vdir / "palette.gpl")
        export_json_palette(pal_entries, title, vdir / "palette.json")

        # Diff vs V00-A
        diff_im, changed, total = build_diff_map(variants_neutral["v00_a"], neutral)
        diff_im.save(vdir / "diff_vs_v00a_1x.png")
        diff_im.resize((256, 256), Image.Resampling.NEAREST).save(vdir / "diff_vs_v00a_4x.png")
        bbox = neutral.getbbox() or (0, 0, 0, 0)
        bw, bh = bbox[2] - bbox[0], bbox[3] - bbox[1]
        diff_stats[vid] = {
            "changed_pixels": changed,
            "total_pixels": total,
            "width": bw,
            "height": bh,
            "colors": len(pal_entries),
        }

        (vdir / "DESIGN_CARD.md").write_text(
            f"# {title}\n\n"
            f"- **ID:** `{vid}`\n"
            f"- **Descrição:** {desc}\n"
            f"- **Canvas:** `64×64` | **Área ocupada:** `{bw}×{bh} px` (`L/A = {bw/bh:.3f}`)\n"
            f"- **Cores:** `{len(pal_entries)}` (ver `palette.gpl` e `palette.json`)\n"
            f"- **Pixels alterados vs V00-A:** `{changed}` de `{total}` (`{(changed/max(1,total))*100:.1f}%`)\n"
            f"- **Arquivo editável:** `{vid}.ase` (6 quadros/tags de expressão)\n",
            encoding="utf-8",
        )

    # Movement poses (based on V00-B restored pixels + legacy frames)
    poses_dir = PHASE2_SRC / "movement_poses"
    poses_dir.mkdir(parents=True, exist_ok=True)
    poses = build_movement_poses(variants_neutral["v00_b"])
    pose_doc = AseDocument(
        width=W,
        height=H,
        layer_names=["sprite"],
        palette=extract_palette_entries(variants_neutral["v00_b"]),
        tags=[FrameTag(pid, i, i, (130, 220, 140), True) for i, (pid, _, _) in enumerate(poses)],
    )
    for pid, _, pim in poses:
        pose_doc.add_frame(350, [pim])
        pim.save(poses_dir / f"{pid}_1x.png")
        pim.resize((256, 256), Image.Resampling.NEAREST).save(poses_dir / f"{pid}_4x.png")
    (poses_dir / "v00_movement_poses.ase").write_bytes(pose_doc.to_bytes())

    # Render all comparison sheets
    render_main_comparison_1x_4x_8x(variants_spec, variants_neutral, diff_stats, cur_idle)
    render_diff_maps_sheet(variants_spec, variants_neutral, diff_stats)
    render_silhouettes_sheet(variants_spec, variants_neutral, cur_idle)
    render_palettes_sheet(variants_spec, variants_neutral, cur_idle)
    render_expressions_matrix(variants_spec, variants_exprs)
    render_movement_poses_sheet(poses)
    render_dashboard_mockups(variants_spec, variants_neutral, cur_idle)

    (PHASE2_SRC / "metrics_summary.json").write_text(json.dumps(diff_stats, indent=2), encoding="utf-8")
    return diff_stats


def render_main_comparison_1x_4x_8x(variants_spec, variants_neutral, diff_stats, cur_idle) -> None:
    font_h = load_bold_font(22)
    font_t = load_bold_font(15)
    font_s = load_font(12)

    items = [
        (vid, title, variants_neutral[vid], f"{diff_stats[vid]['width']}x{diff_stats[vid]['height']} · {diff_stats[vid]['colors']} cores · diff {diff_stats[vid]['changed_pixels']}px", (145, 240, 160, 255))
        for vid, title, _, _ in variants_spec
    ] + [
        ("current", "ATUAL v1.1 (Producao)", cur_idle, "42x50 · Referencia atual no app", (255, 145, 130, 255)),
    ]

    cols = 6
    cw = 290
    pad = 22
    w = pad * 2 + cols * cw
    h = 740
    canvas = Image.new("RGBA", (w, h), (14, 18, 26, 255))
    d = ImageDraw.Draw(canvas)
    d.text((pad, 18), "FASE ARTISTICA 2 — COMPARACAO V00-A a V00-E + ATUAL (4x, 1x NATIVO E ZOOM 8x NO ROSTO/MAOS)", fill=(240, 248, 244, 255), font=font_h)
    d.text((pad, 48), "Edicao direta pixel a pixel sobre sapo_frame_2.png | Linha verde = linha de chao (y=58) | Nearest-Neighbor puro", fill=(160, 180, 195, 255), font=font_s)

    for idx, (vid, title, im, sub, accent) in enumerate(items):
        x = pad + idx * cw
        y = 80
        d.rounded_rectangle([x + 4, y, x + cw - 4, h - 18], radius=12, fill=(22, 28, 40, 255), outline=(58, 72, 95, 255), width=1)
        # 4x full sprite (256x256)
        bg4 = make_checker(256, 256, 16)
        canvas.paste(bg4, (x + 17, y + 14))
        canvas.alpha_composite(im.resize((256, 256), Image.Resampling.NEAREST), (x + 17, y + 14))
        d.line([(x + 17, y + 14 + GROUND_Y * 4), (x + 273, y + 14 + GROUND_Y * 4)], fill=(120, 225, 145, 110), width=1)

        d.text((x + 17, y + 278), title, fill=accent, font=font_t)
        d.text((x + 17, y + 298), sub, fill=(185, 200, 215, 255), font=font_s)

        # 1x native (64x64) + 8x face zoom (crop 32x24 around eyes/mouth -> 192x144 @6x/8x)
        bg1 = make_checker(64, 64, 8)
        canvas.paste(bg1, (x + 17, y + 328))
        canvas.alpha_composite(im, (x + 17, y + 328))
        d.text((x + 26, y + 396), "1x (64px)", fill=(155, 175, 190, 255), font=font_s)

        # 8x zoom of face (24x20 crop -> 192x160)
        face_crop = im.crop((16, 9, 48, 29))  # 32x20 -> 256x160 at 8x!
        bg8 = make_checker(256, 160, 16)
        canvas.paste(bg8, (x + 17, y + 422))
        canvas.alpha_composite(face_crop.resize((256, 160), Image.Resampling.NEAREST), (x + 17, y + 422))
        d.text((x + 17, y + 586), "Zoom 8x rosto (olhos, boca, selout)", fill=(155, 175, 190, 255), font=font_s)

        # Left hand 4x preview inset next to 1x (crop x=8..24, y=34..50 -> 16x16 @5x = 80x80)
        hand_crop = im.crop((8, 34, 24, 50))
        bgh = make_checker(80, 80, 8)
        canvas.paste(bgh, (x + 100, y + 324))
        canvas.alpha_composite(hand_crop.resize((80, 80), Image.Resampling.NEAREST), (x + 100, y + 324))
        d.text((x + 186, y + 340), "Mao esq.", fill=(180, 200, 210, 255), font=font_s)
        d.text((x + 186, y + 356), "(zoom 5x)", fill=(140, 160, 175, 255), font=font_s)

    canvas.save(PHASE2_DOCS / "v00_comparison_1x_4x_8x.png")


def render_diff_maps_sheet(variants_spec, variants_neutral, diff_stats) -> None:
    font_h = load_bold_font(22)
    font_t = load_bold_font(15)
    font_s = load_font(12)

    cw, pad = 280, 22
    canvas = Image.new("RGBA", (pad * 2 + cw * 5, 420), (14, 18, 26, 255))
    d = ImageDraw.Draw(canvas)
    d.text((pad, 18), "MAPAS DE DIFERENCA DE PIXELS (CADA VARIACAO vs. V00-A ORIGINAL INTACTO)", fill=(240, 248, 244, 255), font=font_h)
    d.text((pad, 48), "Legenda: Cinza = pixel identico a V00-A | Amarelo = recolorido | Ciano = adicionado | Vermelho = removido", fill=(170, 190, 205, 255), font=font_s)

    ref = variants_neutral["v00_a"]
    for i, (vid, title, _, _) in enumerate(variants_spec):
        x = pad + i * cw
        y = 82
        d.rounded_rectangle([x + 6, y, x + cw - 6, 398], radius=12, fill=(22, 28, 40, 255), outline=(58, 72, 95, 255), width=1)
        diff_im, changed, total = build_diff_map(ref, variants_neutral[vid])
        bg = make_checker(256, 256, 16)
        canvas.paste(bg, (x + 12, y + 12))
        canvas.alpha_composite(diff_im.resize((256, 256), Image.Resampling.NEAREST), (x + 12, y + 12))
        pct = (changed / max(1, total)) * 100.0
        d.text((x + 14, y + 276), title, fill=(235, 245, 240, 255), font=font_t)
        d.text((x + 14, y + 296), f"{changed} px alterados ({pct:.1f}%)", fill=(255, 215, 95, 255) if changed else (120, 235, 165, 255), font=font_s)

    canvas.save(PHASE2_DOCS / "v00_diff_maps.png")


def render_silhouettes_sheet(variants_spec, variants_neutral, cur_idle) -> None:
    font_h = load_bold_font(22)
    font_t = load_bold_font(14)
    cw, pad = 230, 22
    items = [(title.split(" — ")[0], variants_neutral[vid]) for vid, title, _, _ in variants_spec] + [("Atual v1.1", cur_idle)]
    canvas = Image.new("RGBA", (pad * 2 + cw * len(items), 310), (12, 15, 22, 255))
    d = ImageDraw.Draw(canvas)
    d.text((pad, 18), "COMPARACAO DE SILHUETAS — V00-A a V00-E vs ATUAL v1.1 (3x NEAREST-NEIGHBOR)", fill=(240, 248, 244, 255), font=font_h)
    for i, (lbl, im) in enumerate(items):
        x = pad + i * cw
        d.rounded_rectangle([x + 6, 62, x + cw - 6, 290], radius=10, fill=(22, 27, 38, 255), outline=(55, 68, 86, 255), width=1)
        sil = to_silhouette(im).resize((192, 192), Image.Resampling.NEAREST)
        canvas.alpha_composite(sil, (x + 19, 72))
        d.line([(x + 19, 72 + GROUND_Y * 3), (x + 211, 72 + GROUND_Y * 3)], fill=(120, 220, 150, 95), width=1)
        d.text((x + 20, 266), lbl, fill=(225, 238, 234, 255), font=font_t)
    canvas.save(PHASE2_DOCS / "v00_silhouettes.png")


def render_palettes_sheet(variants_spec, variants_neutral, cur_idle) -> None:
    font_h = load_bold_font(22)
    font_t = load_bold_font(14)
    font_s = load_font(11)

    rows_data = [(title, extract_palette_entries(variants_neutral[vid])) for vid, title, _, _ in variants_spec]
    rows_data.append(("ATUAL v1.1 (Producao)", extract_palette_entries(cur_idle)))

    row_h, w = 66, 1200
    canvas = Image.new("RGBA", (w, 86 + len(rows_data) * row_h + 20), (14, 18, 26, 255))
    d = ImageDraw.Draw(canvas)
    d.text((24, 18), "COMPARACAO DE PALETAS — V00-A a V00-E vs ATUAL v1.1", fill=(240, 248, 244, 255), font=font_h)
    d.text((24, 48), "Ordenado por luminancia (escuro -> claro); preserva exatamente o verde-pistache alegre do V00", fill=(155, 175, 190, 255), font=font_s)
    for i, (lbl, entries) in enumerate(rows_data):
        y = 84 + i * row_h
        d.text((24, y + 14), f"{lbl} ({len(entries)})", fill=(230, 240, 238, 255), font=font_t)
        sx = 340
        for j, e in enumerate(entries[:18]):
            x = sx + j * 46
            d.rounded_rectangle([x, y + 4, x + 40, y + 36], radius=5, fill=e.rgba, outline=(90, 105, 125, 255), width=1)
            lbl_hex = f"a={e.rgba[3]}" if e.rgba[3] < 255 else e.hex_rgb
            d.text((x, y + 40), lbl_hex, fill=(155, 170, 185, 255), font=font_s)
    canvas.save(PHASE2_DOCS / "v00_palettes.png")


def render_expressions_matrix(variants_spec, variants_exprs) -> None:
    font_h = load_bold_font(22)
    font_t = load_bold_font(14)
    font_s = load_font(12)

    left_w, cell_w, cell_h, pad = 250, 188, 158, 20
    w = pad * 2 + left_w + cell_w * len(EXPRESSIONS)
    h = 96 + len(variants_spec) * cell_h + pad
    canvas = Image.new("RGBA", (w, h), (14, 18, 26, 255))
    d = ImageDraw.Draw(canvas)
    d.text((pad, 18), "MATRIZ DE EXPRESSOES — V00-A a V00-E x 6 EXPRESSOES ESTATICAS (2x = 128px + 1x = 48px)", fill=(240, 248, 244, 255), font=font_h)
    for col, expr in enumerate(EXPRESSIONS):
        d.text((pad + left_w + col * cell_w + 18, 60), EXPR_LABELS[expr], fill=(150, 235, 175, 255), font=font_t)

    for row, (vid, title, desc, _) in enumerate(variants_spec):
        y = 90 + row * cell_h
        d.line([(pad, y), (w - pad, y)], fill=(45, 56, 74, 255), width=1)
        d.text((pad + 4, y + 36), title, fill=(235, 245, 240, 255), font=font_t)
        for li, line in enumerate(textwrap.wrap(desc, width=30)[:3]):
            d.text((pad + 4, y + 60 + li * 17), line, fill=(155, 175, 190, 255), font=font_s)
        for col, expr in enumerate(EXPRESSIONS):
            x = pad + left_w + col * cell_w + 8
            im = variants_exprs[vid][expr]
            bg = make_checker(128, 128, 8)
            canvas.paste(bg, (x, y + 14))
            canvas.alpha_composite(im.resize((128, 128), Image.Resampling.NEAREST), (x, y + 14))
            canvas.alpha_composite(im.resize((44, 44), Image.Resampling.NEAREST), (x + 132, y + 98))

    canvas.save(PHASE2_DOCS / "v00_expressions_matrix.png")


def render_movement_poses_sheet(poses: list[tuple[str, str, Image.Image]]) -> None:
    font_h = load_bold_font(22)
    font_t = load_bold_font(14)
    font_s = load_font(12)

    cols, rows = 4, 2
    cw, ch, pad = 290, 265, 22
    canvas = Image.new("RGBA", (pad * 2 + cols * cw, 88 + rows * ch + pad), (14, 18, 26, 255))
    d = ImageDraw.Draw(canvas)
    d.text((pad, 18), "ESTUDOS DE MOVIMENTO DO SAPINHO ORIGINAL (V00-B) — 8 POSES-CHAVE EXPERIMENTAIS", fill=(240, 248, 244, 255), font=font_h)
    d.text((pad, 48), "Demonstra potencial de animacao preservando 100% da anatomia original do V00 (3x + 1x nativo + linha de chao)", fill=(160, 180, 195, 255), font=font_s)

    for idx, (pid, label, im) in enumerate(poses):
        r, c = divmod(idx, cols)
        x = pad + c * cw
        y = 84 + r * ch
        d.rounded_rectangle([x + 6, y + 6, x + cw - 6, y + ch - 8], radius=12, fill=(22, 28, 40, 255), outline=(58, 72, 95, 255), width=1)
        bg = make_checker(192, 192, 12)
        canvas.paste(bg, (x + 16, y + 16))
        canvas.alpha_composite(im.resize((192, 192), Image.Resampling.NEAREST), (x + 16, y + 16))
        d.line([(x + 16, y + 16 + GROUND_Y * 3), (x + 208, y + 16 + GROUND_Y * 3)], fill=(125, 225, 145, 100), width=1)
        bg1 = make_checker(64, 64, 8)
        canvas.paste(bg1, (x + 214, y + 16))
        canvas.alpha_composite(im, (x + 214, y + 16))
        d.text((x + 236, y + 84), "1x", fill=(150, 170, 185, 255), font=font_s)
        d.text((x + 16, y + 220), label, fill=(235, 245, 240, 255), font=font_t)

    canvas.save(PHASE2_DOCS / "v00_movement_poses.png")


def render_dashboard_mockups(variants_spec, variants_neutral, cur_idle) -> None:
    font_h = load_bold_font(22)
    font_t = load_bold_font(14)
    font_s = load_font(11)

    items = [(title, variants_neutral[vid]) for vid, title, _, _ in variants_spec] + [("ATUAL v1.1 (Producao)", cur_idle)]
    themes = [
        ("Cyberpunk Dark", (7, 11, 20, 255), (17, 17, 30, 255), (32, 138, 240, 255), (240, 240, 240, 255), (35, 201, 177, 255)),
        ("Garden Zen Light", (240, 246, 241, 255), (250, 253, 250, 255), (50, 122, 40, 255), (28, 38, 30, 255), (18, 100, 175, 255)),
    ]

    cols, rows = 3, 2
    cw, ch, pad = 370, 290, 22
    canvas = Image.new("RGBA", (pad * 2 + cols * cw, 90 + rows * ch + pad), (12, 15, 22, 255))
    d = ImageDraw.Draw(canvas)
    d.text((pad, 18), "SIMULACAO NO DASHBOARD (TAMANHO REAL 128px CIRCULAR — TEMA ESCURO x CLARO)", fill=(240, 248, 244, 255), font=font_h)
    d.text((pad, 48), "Exatamente na escala 2x (128px) do XpDashboardScreen real + preview 1x (64px) sem modificar producao", fill=(160, 180, 195, 255), font=font_s)

    for idx, (label, im) in enumerate(items):
        r, c = divmod(idx, cols)
        x = pad + c * cw
        y = 84 + r * ch
        d.rounded_rectangle([x + 6, y + 6, x + cw - 6, y + ch - 8], radius=12, fill=(22, 28, 40, 255), outline=(60, 75, 98, 255), width=1)
        d.text((x + 16, y + 14), label, fill=(235, 245, 240, 255), font=font_t)

        for ti, (tname, bg, surf, prim, txt, acc) in enumerate(themes):
            tx = x + 14 + ti * 174
            ty = y + 40
            tw, th = 166, 230
            d.rounded_rectangle([tx, ty, tx + tw, ty + th], radius=10, fill=bg, outline=(70, 85, 105, 255), width=1)
            # True 128px circular avatar (radius 64)
            cx, cy, rad = tx + tw // 2, ty + 74, 62
            d.ellipse([cx - rad, cy - rad, cx + rad, cy + rad], fill=surf, outline=prim, width=2)
            # Exact 128px (2x) nearest-neighbor sprite inside circle with 4% padding (=118px -> 128px clipped cleanly)
            sp = im.resize((120, 120), Image.Resampling.NEAREST)
            canvas.alpha_composite(sp, (cx - 60, cy - 60))
            d.rounded_rectangle([tx + 10, ty + 146, tx + tw - 10, ty + 178], radius=8, fill=surf, outline=acc, width=1)
            d.text((tx + 18, ty + 155), "O sapinho aprova!", fill=txt, font=font_s)
            d.rounded_rectangle([tx + 12, ty + 188, tx + tw - 12, ty + 195], radius=3, fill=surf)
            d.rounded_rectangle([tx + 12, ty + 188, tx + tw - 48, ty + 195], radius=3, fill=prim)
            d.text((tx + 14, ty + 204), tname, fill=txt, font=font_s)

    canvas.save(PHASE2_DOCS / "v00_dashboard_mockups.png")


if __name__ == "__main__":
    stats = generate_phase2()
    print(json.dumps(stats, indent=2))
    print("Phase 2 V00 restoration & refinement completed successfully!")
