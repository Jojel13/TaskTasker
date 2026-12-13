"""Generate editable multi-layer .ase pixel-art sources for TaskTasker's Sapo Mascot and UI effects.

Iteration 2 — Incorporates all 12 findings from independent visual review:
  1. Organic connected shoulders, splayed 3-finger frog hands, rounded 3-toed amphibian feet.
  2. Raised arms anchored cleanly to upper shoulders with smooth limbs.
  3. Generous light-lime belly extending naturally toward chin with directional shading.
  4. Centered friendly forward eye gaze in idle + crisp distinct left/right curious looks.
  5. Natural half-blink eyelids keeping pupil visible (no white bottom slit) + 5px curved sleep lids.
  6. Warm upturned frog smile + curved U-shaped joyful open mouth + preserved eye-mound dip on squash.
  7. Curved organic belly-scratch forearm with splayed fingers (zero L-bar notch, zero white artifact).
  8. Forehead-hugging Focus Hachimaki with outlined knot & diagonal flowing tails (zero overhang).
  9. Zero forehead-colliding baked sparkles (delegated to outlined pixel_star particle sprites).
 10. Balanced dark-forest exterior outline + subtle right-side bounce rim for #000000 & Garden Zen themes,
     plus a single clean low-alpha contact shadow ellipse for Minimal Light & Solarized Ochre.
 11. Polished 16x16 effect sprites (pulsing heart, centered symmetrical star, drifting Zzz, full-body flame).
"""

from __future__ import annotations

import argparse
import asyncio
import json
import math
import os
import shutil
import sys
from pathlib import Path
from PIL import Image

REPO_ROOT = Path(__file__).resolve().parents[2]
if str(REPO_ROOT / "tools" / "pixel_art") not in sys.path:
    sys.path.insert(0, str(REPO_ROOT / "tools" / "pixel_art"))

from ase_builder import (  # noqa: E402
    AseDocument,
    FrameTag,
    PaletteEntry,
    export_gpl_palette,
    export_json_palette,
)

RGBA = tuple[int, int, int, int]

# ── Curated 28-color Hue-Shifted Master Palette (RGB565 / ESP32-S3 ready) ─────
C_TRANS: RGBA = (0, 0, 0, 0)
C_OUT_DEEP: RGBA = (18, 36, 26, 255)       # #12241A - pupils, soles & bottom anchor
C_OUT_MID: RGBA = (27, 54, 38, 255)        # #1B3626 - balanced exterior contour
C_OUT_INTERNAL: RGBA = (44, 84, 58, 255)   # #2C543A - soft internal creases (neck/belly)
# Frog green skin ramp (warm sunlit lime -> lush frog green -> cool teal moss)
C_SKIN_HI: RGBA = (188, 245, 160, 255)     # #BCF5A0 - top-left rim highlight
C_SKIN_LIGHT: RGBA = (150, 220, 122, 255)  # #96DC7A - lit upper head/shoulders
C_SKIN_BASE: RGBA = (116, 185, 94, 255)    # #74B95E - primary frog green
C_SKIN_SHADE: RGBA = (82, 146, 75, 255)    # #52924B - mid shadow & dark-theme right bounce rim
C_SKIN_DEEP: RGBA = (58, 110, 62, 255)     # #3A6E3E - deep cool crease shadow (readable on black!)
# Generous lime belly ramp (directional top-left light, zero concentric bullseye)
C_BELLY_HI: RGBA = (224, 255, 204, 255)    # #E0FFCC - upper-left soft belly sheen
C_BELLY_BASE: RGBA = (196, 246, 172, 255)  # #C4F6AC - iconic light-lime belly
C_BELLY_SHADE: RGBA = (156, 216, 136, 255) # #9CD888 - lower-right belly volume shadow
# Face & expressions
C_EYE_WHITE: RGBA = (247, 255, 245, 255)   # #F7FFF5 - clean warm sclera
C_EYE_SHADE: RGBA = (207, 230, 208, 255)   # #CFE6D0 - upper sclera softness
C_SHINE: RGBA = (255, 255, 255, 255)       # #FFFFFF - 1px catchlight / sparkle core
C_MOUTH_DARK: RGBA = (118, 28, 42, 255)    # #761C2A - deep open mouth interior
C_MOUTH_RED: RGBA = (217, 65, 82, 255)     # #D94152 - cheerful open mouth red
C_TONGUE: RGBA = (255, 138, 154, 255)      # #FF8A9A - cute pink tongue
C_BLUSH: RGBA = (255, 148, 161, 255)       # #FF94A1 - rosy cheek blush
# Focus headband & UI micro-effect ramps
C_BAND_HI: RGBA = (130, 214, 255, 255)     # #82D6FF - focus headband sheen & Zzz bright
C_BAND_MAIN: RGBA = (38, 148, 246, 255)    # #2694F6 - focus headband blue & Zzz body
C_BAND_DARK: RGBA = (18, 72, 138, 255)     # #12488A - focus headband outline & Zzz outline
C_GOLD_HI: RGBA = (255, 245, 170, 255)     # #FFF5AA - star/emblem bright core
C_GOLD_MAIN: RGBA = (255, 212, 59, 255)    # #FFD43B - star gold
C_GOLD_DARK: RGBA = (164, 102, 16, 255)    # #A46610 - star crisp warm outline
C_HEART_MAIN: RGBA = (255, 77, 109, 255)   # #FF4D6D - pixel heart coral-pink
C_FLAME_ORANGE: RGBA = (255, 136, 36, 255) # #FF8824 - pixel flame orange
# Clean single-tone low-alpha contact shadow (crisp on both light and dark themes)
C_SHADOW: RGBA = (14, 24, 20, 78)

MASTER_PALETTE: list[PaletteEntry] = [
    PaletteEntry("transparent", C_TRANS, "background"),
    PaletteEntry("outline_deep", C_OUT_DEEP, "outline"),
    PaletteEntry("outline_mid", C_OUT_MID, "outline"),
    PaletteEntry("outline_internal", C_OUT_INTERNAL, "outline"),
    PaletteEntry("skin_highlight", C_SKIN_HI, "skin"),
    PaletteEntry("skin_light", C_SKIN_LIGHT, "skin"),
    PaletteEntry("skin_base", C_SKIN_BASE, "skin"),
    PaletteEntry("skin_shade", C_SKIN_SHADE, "skin"),
    PaletteEntry("skin_deep", C_SKIN_DEEP, "skin"),
    PaletteEntry("belly_highlight", C_BELLY_HI, "belly"),
    PaletteEntry("belly_base", C_BELLY_BASE, "belly"),
    PaletteEntry("belly_shade", C_BELLY_SHADE, "belly"),
    PaletteEntry("eye_white", C_EYE_WHITE, "face"),
    PaletteEntry("eye_shade", C_EYE_SHADE, "face"),
    PaletteEntry("pure_shine", C_SHINE, "highlight"),
    PaletteEntry("mouth_dark", C_MOUTH_DARK, "face"),
    PaletteEntry("mouth_red", C_MOUTH_RED, "face"),
    PaletteEntry("tongue_pink", C_TONGUE, "face"),
    PaletteEntry("cheek_blush", C_BLUSH, "face"),
    PaletteEntry("focus_blue_hi", C_BAND_HI, "accessory"),
    PaletteEntry("focus_blue_main", C_BAND_MAIN, "accessory"),
    PaletteEntry("focus_blue_dark", C_BAND_DARK, "accessory"),
    PaletteEntry("gold_hi", C_GOLD_HI, "effect"),
    PaletteEntry("gold_main", C_GOLD_MAIN, "effect"),
    PaletteEntry("gold_dark", C_GOLD_DARK, "effect"),
    PaletteEntry("heart_coral", C_HEART_MAIN, "effect"),
    PaletteEntry("flame_orange", C_FLAME_ORANGE, "effect"),
    PaletteEntry("shadow_contact", C_SHADOW, "shadow"),
]


# ── Low-level crisp integer pixel raster helpers ─────────────────────────────
def new_canvas(w: int = 64, h: int = 64) -> Image.Image:
    return Image.new("RGBA", (w, h), C_TRANS)


def put_px(im: Image.Image, x: int, y: int, c: RGBA) -> None:
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), c)


def hspan(im: Image.Image, y: int, x0: int, x1: int, c: RGBA) -> None:
    if not (0 <= y < im.height):
        return
    for x in range(max(0, x0), min(im.width - 1, x1) + 1):
        im.putpixel((x, y), c)


def fill_ellipse(im: Image.Image, cx: float, cy: float, rx: float, ry: float, c: RGBA) -> None:
    x_min = max(0, int(math.floor(cx - rx - 1)))
    x_max = min(im.width - 1, int(math.ceil(cx + rx + 1)))
    y_min = max(0, int(math.floor(cy - ry - 1)))
    y_max = min(im.height - 1, int(math.ceil(cy + ry + 1)))
    for y in range(y_min, y_max + 1):
        dy = (y - cy) / ry
        for x in range(x_min, x_max + 1):
            dx = (x - cx) / rx
            if dx * dx + dy * dy <= 1.0:
                im.putpixel((x, y), c)


def apply_balanced_outline(
    im: Image.Image,
    bottom_y_cutoff: int = 50,
    outline_color: RGBA = C_OUT_MID,
    deep_color: RGBA = C_OUT_DEEP,
) -> Image.Image:
    """Wrap opaque pixel clusters in a crisp, balanced 1px dark-forest exterior outline."""
    out = im.copy()
    w, h = im.size
    src = im.load()
    dst = out.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] > 0:
                continue
            for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 0:
                    dst[x, y] = deep_color if y >= bottom_y_cutoff else outline_color
                    break
    return out


def _shade_green_region(
    mask_im: Image.Image,
    cx: float,
    cy: float,
    rx: float,
    ry: float,
    rim_top_left: bool = True,
    right_bounce_rim: bool = True,
) -> None:
    """Directional top-left hue-shifted frog skin shading + subtle right bounce rim for black themes."""
    px = mask_im.load()
    w, h = mask_im.size
    for y in range(h):
        for x in range(w):
            if px[x, y][3] == 0:
                continue
            nx = (x - cx) / max(rx, 1.0)
            ny = (y - cy) / max(ry, 1.0)
            light = -(nx * 0.58 + ny * 0.74)
            if rim_top_left and light > 0.66:
                px[x, y] = C_SKIN_HI
            elif light > 0.25:
                px[x, y] = C_SKIN_LIGHT
            elif light > -0.35:
                px[x, y] = C_SKIN_BASE
            elif light > -0.78:
                px[x, y] = C_SKIN_SHADE
            else:
                px[x, y] = C_SKIN_DEEP

            # Subtle 1px bounce rim along the shadowed right exterior edge so silhouette
            # stays clearly separated from #000000 (Matrix/Monochrome) & dark green (Garden Zen)
            if right_bounce_rim and nx > 0.45 and px[x, y] == C_SKIN_DEEP:
                if x + 1 >= w or px[x + 1, y][3] == 0:
                    px[x, y] = C_SKIN_SHADE


def _draw_capsule(im: Image.Image, points: list[tuple[float, float, float]]) -> None:
    for i in range(len(points) - 1):
        x0, y0, r0 = points[i]
        x1, y1, r1 = points[i + 1]
        steps = max(int(math.hypot(x1 - x0, y1 - y0) * 2.5), 1)
        for s in range(steps + 1):
            t = s / steps
            fill_ellipse(
                im,
                x0 + (x1 - x0) * t,
                y0 + (y1 - y0) * t,
                r0 + (r1 - r0) * t,
                r0 + (r1 - r0) * t,
                C_SKIN_BASE,
            )


# ── Modular Layer Builders for Sapo Mascot (64x64) ───────────────────────────
def draw_shadow_layer(rx: int = 16, ry: float = 2.6, cy: int = 56) -> Image.Image:
    """Single clean low-alpha contact ellipse (zero muddy banding on light/cream themes)."""
    im = new_canvas()
    fill_ellipse(im, 31.5, cy, rx, ry, C_SHADOW)
    return im


def draw_body_and_arms_layers(
    *,
    head_dx: int = 0,
    head_dy: int = 0,
    torso_dy: int = 0,
    squash_x: int = 0,
    stretch_y: int = 0,
    belly_breath: int = 0,
    feet_mode: str = "planted",
    arms_mode: str = "rest",
) -> tuple[Image.Image, Image.Image]:
    """Build organic Layer 1 (`body`) + Layer 2 (`arms`) with seamless shoulder flow."""
    # 1. Rounded 3-toed amphibian frog feet (fixing flat slipper & fork feet!)
    feet_im = new_canvas()
    if feet_mode in ("planted", "crouch"):
        fy = 51.0 if feet_mode == "planted" else 51.4
        splay = 0.0 if feet_mode == "planted" else 1.2
        # Left foot + 3 rounded amphibian toes arching gently downward
        fill_ellipse(feet_im, 23.0 - splay, fy, 4.3, 2.8, C_SKIN_BASE)
        fill_ellipse(feet_im, 19.2 - splay, fy + 1.5, 1.8, 1.6, C_SKIN_LIGHT)
        fill_ellipse(feet_im, 22.6 - splay, fy + 2.1, 1.9, 1.7, C_SKIN_LIGHT)
        fill_ellipse(feet_im, 26.0 - splay, fy + 1.6, 1.8, 1.6, C_SKIN_BASE)
        # Right foot + 3 rounded amphibian toes
        fill_ellipse(feet_im, 40.0 + splay, fy, 4.3, 2.8, C_SKIN_BASE)
        fill_ellipse(feet_im, 37.0 + splay, fy + 1.6, 1.8, 1.6, C_SKIN_BASE)
        fill_ellipse(feet_im, 40.4 + splay, fy + 2.1, 1.9, 1.7, C_SKIN_BASE)
        fill_ellipse(feet_im, 43.8 + splay, fy + 1.5, 1.8, 1.6, C_SKIN_SHADE)
    else:  # air_up / air_down — rounded 3-toed jumping feet tucked playfully!
        fy = (48.5 if feet_mode == "air_up" else 49.5) + torso_dy
        fill_ellipse(feet_im, 23.2, fy, 3.8, 2.6, C_SKIN_BASE)
        fill_ellipse(feet_im, 20.2, fy + 1.8, 1.5, 1.5, C_SKIN_LIGHT)
        fill_ellipse(feet_im, 22.8, fy + 2.4, 1.6, 1.6, C_SKIN_LIGHT)
        fill_ellipse(feet_im, 25.4, fy + 1.9, 1.5, 1.5, C_SKIN_BASE)
        fill_ellipse(feet_im, 39.8, fy, 3.8, 2.6, C_SKIN_BASE)
        fill_ellipse(feet_im, 37.6, fy + 1.9, 1.5, 1.5, C_SKIN_BASE)
        fill_ellipse(feet_im, 40.2, fy + 2.4, 1.6, 1.6, C_SKIN_BASE)
        fill_ellipse(feet_im, 42.8, fy + 1.8, 1.5, 1.5, C_SKIN_SHADE)

    _shade_green_region(feet_im, 30.5, 51 + min(0, torso_dy), 14.5, 4.5, rim_top_left=False)
    feet_outlined = apply_balanced_outline(feet_im, bottom_y_cutoff=52)

    # 2. Organic connected torso + wide shoulders (zero neck-armpit notches!)
    torso_im = new_canvas()
    tcx = 31.5
    tcy = 39.2 + torso_dy
    trx = 15.2 + squash_x * 0.9
    try_r = 10.2 + stretch_y * 0.65 - squash_x * 0.4
    fill_ellipse(torso_im, tcx, tcy, trx, try_r, C_SKIN_BASE)
    # Smooth broad upper shoulder mass curving directly out from under the chin!
    fill_ellipse(torso_im, tcx, tcy - 5.2, trx - 0.5, 5.8, C_SKIN_BASE)
    _shade_green_region(torso_im, tcx - 1.8, tcy - 1.5, trx, try_r + 1.0)

    # Generous chubby light-lime belly extending naturally toward the chin (zero armor vest!)
    brx = 12.2 + squash_x * 0.75 + belly_breath * 0.5
    bry = 8.4 + stretch_y * 0.5 - squash_x * 0.3 + belly_breath * 0.45
    bcy = tcy - 0.2
    for y in range(max(0, int(bcy - bry - 1)), min(63, int(bcy + bry + 2))):
        dy = (y - bcy) / bry
        for x in range(max(0, int(tcx - brx - 1)), min(63, int(tcx + brx + 2))):
            if torso_im.getpixel((x, y))[3] == 0:
                continue
            dx = (x - tcx) / brx
            if dx * dx + dy * dy <= 1.0:
                # Pure directional top-left shading (NO concentric bullseye rings!)
                light = -(dx * 0.60 + dy * 0.78)
                if light > 0.42:
                    torso_im.putpixel((x, y), C_BELLY_HI)
                elif light > -0.35:
                    torso_im.putpixel((x, y), C_BELLY_BASE)
                else:
                    torso_im.putpixel((x, y), C_BELLY_SHADE)

    # Soft cast shadow directly beneath the chin crease onto upper belly/chest
    chin_y = int(round(29.0 + head_dy + torso_dy))
    for y in range(max(0, chin_y), min(63, chin_y + 2)):
        for x in range(20, 44):
            if torso_im.getpixel((x, y))[3] > 0:
                torso_im.putpixel((x, y), C_SKIN_SHADE if y == chin_y + 1 else C_SKIN_DEEP)

    # Signature 1px olive navel (umbigo) on lower-center belly
    navel_y = int(round(bcy + bry * 0.44))
    put_px(torso_im, 31, navel_y, C_SKIN_SHADE)
    put_px(torso_im, 32, navel_y, C_BELLY_SHADE)

    torso_outlined = apply_balanced_outline(torso_im, bottom_y_cutoff=49)

    # 3. Expressive organic arms anchored directly to the upper shoulder mass!
    arms_raw = new_canvas()
    sy = 32.0 + torso_dy
    lx = 18.2 - squash_x * 0.7
    rx = 44.8 + squash_x * 0.7

    def add_organic_left(dy_hand: float = 0.0, dx_out: float = 0.0) -> None:
        _draw_capsule(
            arms_raw,
            [
                (lx + 1.5, sy - 0.8, 3.2),
                (lx - 2.6 - dx_out * 0.5, sy + 2.8, 3.0),
                (lx - 4.0 - dx_out, sy + 8.5, 2.8),
                (lx - 3.6 - dx_out, sy + 12.2 + dy_hand, 2.4),
            ],
        )
        # Cute splayed 3-finger frog hand!
        hx, hy = lx - 3.6 - dx_out, sy + 13.6 + dy_hand
        fill_ellipse(arms_raw, hx - 2.1, hy - 0.3, 1.2, 1.4, C_SKIN_BASE)
        fill_ellipse(arms_raw, hx - 0.1, hy + 0.6, 1.2, 1.5, C_SKIN_BASE)
        fill_ellipse(arms_raw, hx + 1.9, hy - 0.2, 1.1, 1.3, C_SKIN_BASE)

    def add_organic_right(dy_hand: float = 0.0, dx_out: float = 0.0) -> None:
        _draw_capsule(
            arms_raw,
            [
                (rx - 1.5, sy - 0.8, 3.2),
                (rx + 2.6 + dx_out * 0.5, sy + 2.8, 3.0),
                (rx + 4.0 + dx_out, sy + 8.5, 2.8),
                (rx + 3.6 + dx_out, sy + 12.2 + dy_hand, 2.4),
            ],
        )
        hx, hy = rx + 3.6 + dx_out, sy + 13.6 + dy_hand
        fill_ellipse(arms_raw, hx - 1.9, hy - 0.2, 1.1, 1.3, C_SKIN_BASE)
        fill_ellipse(arms_raw, hx + 0.1, hy + 0.6, 1.2, 1.5, C_SKIN_BASE)
        fill_ellipse(arms_raw, hx + 2.1, hy - 0.3, 1.2, 1.4, C_SKIN_BASE)

    if arms_mode == "rest":
        add_organic_left()
        add_organic_right()
    elif arms_mode == "buoyant":
        add_organic_left(dy_hand=-0.8, dx_out=0.6)
        add_organic_right(dy_hand=-0.8, dx_out=0.6)
    elif arms_mode == "crouch":
        add_organic_left(dy_hand=-0.6, dx_out=1.6)
        add_organic_right(dy_hand=-0.6, dx_out=1.6)
    elif arms_mode in ("scratch_a", "scratch_b"):
        # Smoothly curved organic forearm arching onto his lime belly (zero Tetris L-bar!)
        sx_off = 0.0 if arms_mode == "scratch_a" else 1.5
        sy_off = 0.0 if arms_mode == "scratch_a" else -1.2
        _draw_capsule(
            arms_raw,
            [
                (lx + 1.6, sy - 0.6, 3.1),
                (lx - 2.6, sy + 3.2, 2.9),
                (lx - 1.5, sy + 7.2, 2.7),
                (lx + 3.0 + sx_off, sy + 8.4 + sy_off, 2.4),
                (lx + 7.0 + sx_off, sy + 7.2 + sy_off, 2.1),
            ],
        )
        # 3 distinct cute splayed frog fingers scratching his tummy!
        hx, hy = lx + 8.6 + sx_off, sy + 6.8 + sy_off
        fill_ellipse(arms_raw, hx - 0.2, hy - 1.8, 1.4, 1.1, C_SKIN_LIGHT)
        fill_ellipse(arms_raw, hx + 0.9, hy - 0.1, 1.5, 1.1, C_SKIN_LIGHT)
        fill_ellipse(arms_raw, hx + 0.0, hy + 1.6, 1.4, 1.1, C_SKIN_BASE)
        add_organic_right()
    elif arms_mode == "thumbs_up":
        add_organic_left(dy_hand=-0.5, dx_out=0.4)
        # Right arm smoothly curving up from upper shoulder into crisp thumbs-up!
        _draw_capsule(
            arms_raw,
            [
                (rx - 1.4, sy - 0.8, 3.1),
                (rx + 3.4, sy + 0.6, 2.9),
                (rx + 6.4, sy - 1.4, 2.7),
                (rx + 7.2, sy - 5.2, 2.7),
            ],
        )
        # Clear rounded frog fist + distinct upward thumb + curled finger bumps!
        fx, fy = rx + 7.0, sy - 6.6
        fill_ellipse(arms_raw, fx, fy, 2.8, 2.5, C_SKIN_LIGHT)
        fill_ellipse(arms_raw, fx - 1.8, fy - 3.2, 1.5, 2.2, C_SKIN_HI)
        fill_ellipse(arms_raw, fx + 1.6, fy - 0.8, 1.2, 1.1, C_SKIN_BASE)
        fill_ellipse(arms_raw, fx + 1.6, fy + 1.0, 1.2, 1.1, C_SKIN_SHADE)
    elif arms_mode == "hop_out":
        # Cheerful open frog arms anchored to upper shoulders with 3 splayed fingers!
        _draw_capsule(
            arms_raw,
            [
                (lx + 1.4, sy - 0.8, 3.1),
                (lx - 3.2, sy + 0.6, 2.9),
                (lx - 7.0, sy - 0.8, 2.6),
            ],
        )
        for dx_f, dy_f in ((-8.8, -2.2), (-9.4, -0.4), (-8.4, 1.2)):
            fill_ellipse(arms_raw, lx + dx_f, sy + dy_f, 1.3, 1.2, C_SKIN_LIGHT)
        _draw_capsule(
            arms_raw,
            [
                (rx - 1.4, sy - 0.8, 3.1),
                (rx + 3.2, sy + 0.6, 2.9),
                (rx + 7.0, sy - 0.8, 2.6),
            ],
        )
        for dx_f, dy_f in ((8.8, -2.2), (9.4, -0.4), (8.4, 1.2)):
            fill_ellipse(arms_raw, rx + dx_f, sy + dy_f, 1.3, 1.2, C_SKIN_BASE)
    elif arms_mode in ("cheer_high", "cheer_wave"):
        # Thick organic celebration arms anchored directly to UPPER shoulders (zero waist sticks!)
        w_off = 0.0 if arms_mode == "cheer_high" else 1.4
        _draw_capsule(
            arms_raw,
            [
                (lx + 1.2, sy - 1.0, 3.2),
                (lx - 3.2, sy - 2.6, 3.0),
                (lx - 5.8 + w_off * 0.5, sy - 6.8, 2.8),
                (lx - 5.4 + w_off, sy - 11.4, 2.6),
            ],
        )
        for dx_f, dy_f in ((-1.8, -1.6), (0.0, -2.2), (1.8, -1.5)):
            fill_ellipse(arms_raw, lx - 5.4 + w_off + dx_f, sy - 11.4 + dy_f, 1.3, 1.3, C_SKIN_HI)
        _draw_capsule(
            arms_raw,
            [
                (rx - 1.2, sy - 1.0, 3.2),
                (rx + 3.2, sy - 2.6, 3.0),
                (rx + 5.8 - w_off * 0.5, sy - 6.8, 2.8),
                (rx + 5.4 - w_off, sy - 11.4, 2.6),
            ],
        )
        for dx_f, dy_f in ((-1.8, -1.5), (0.0, -2.2), (1.8, -1.6)):
            fill_ellipse(arms_raw, rx + 5.4 - w_off + dx_f, sy - 11.4 + dy_f, 1.3, 1.3, C_SKIN_LIGHT)

    _shade_green_region(arms_raw, 31.5, sy + 1.5, 22.0, 14.0)
    arms_outlined = apply_balanced_outline(arms_raw, bottom_y_cutoff=50)

    # Seamlessly blend shoulder roots into upper torso (erase hard dividing outline at armpit/shoulder)
    for y in range(max(0, int(sy - 5)), min(63, int(sy + 4))):
        for x in list(range(15, 23)) + list(range(41, 49)):
            if arms_outlined.getpixel((x, y)) == C_OUT_MID and torso_outlined.getpixel((x, y))[3] > 0:
                arms_outlined.putpixel((x, y), C_SKIN_BASE if x < 32 else C_SKIN_SHADE)

    # 4. Wide frog head + distinct twin top-mounted eye mounds (dip preserved even on squash!)
    head_im = new_canvas()
    hcx = 31.5 + head_dx
    hcy = 20.4 + head_dy + torso_dy
    hrx = 18.0 + squash_x * 0.85
    hry = 8.2 - squash_x * 0.35 + stretch_y * 0.35
    fill_ellipse(head_im, hcx, hcy, hrx, hry, C_SKIN_BASE)
    # Keep central forehead bridge slightly lower than eye mounds so twin mounds NEVER flatten!
    fill_ellipse(head_im, hcx, hcy - 3.6, 12.2, 4.4, C_SKIN_BASE)
    mound_y = hcy - 6.0 + squash_x * 0.15  # Preserves clear frog dome valley!
    fill_ellipse(head_im, hcx - 9.2, mound_y, 5.5, 5.1, C_SKIN_BASE)
    fill_ellipse(head_im, hcx + 9.2, mound_y, 5.5, 5.1, C_SKIN_BASE)

    _shade_green_region(head_im, hcx - 2.0, hcy - 2.5, hrx, hry + 3.5)
    head_outlined = apply_balanced_outline(head_im, bottom_y_cutoff=60)

    # Soften central chin seam where head meets torso/belly
    for x in range(int(hcx - 8), int(hcx + 9)):
        for y in range(int(hcy + hry - 1), int(hcy + hry + 3)):
            if 0 <= x < 64 and 0 <= y < 64 and head_outlined.getpixel((x, y)) == C_OUT_MID:
                if torso_outlined.getpixel((x, y))[3] > 0:
                    head_outlined.putpixel((x, y), C_OUT_INTERNAL)

    # Layer 1 (`body`) = feet + torso + head; Layer 2 (`arms`) stays independently editable!
    body_layer = new_canvas()
    body_layer.alpha_composite(feet_outlined)
    body_layer.alpha_composite(torso_outlined)
    body_layer.alpha_composite(head_outlined)

    # Ensure head overlaps the top of shoulder roots cleanly in arms layer where appropriate
    if arms_mode not in ("cheer_high", "cheer_wave", "thumbs_up"):
        h_px = head_outlined.load()
        a_px = arms_outlined.load()
        for y in range(0, 32):
            for x in range(0, 64):
                if h_px[x, y][3] > 0:
                    a_px[x, y] = C_TRANS

    return body_layer, arms_outlined


def draw_face_layer(
    *,
    head_dx: int = 0,
    head_dy: int = 0,
    torso_dy: int = 0,
    eye_mode: str = "open",      # open | look_left | look_right | half | closed | sleep | happy | wink | focus
    mouth_mode: str = "smile",   # smile | open_happy | small_breath | grin_wide
    blush: bool = False,
) -> Image.Image:
    """Draw Layer 3 (`face`): centered friendly eyes, natural half-blink, curved U-mouth."""
    im = new_canvas()
    ox = head_dx
    oy = head_dy + torso_dy

    # Eye sockets centered neatly inside the twin mounds: left x=20..24, right x=39..43
    eye_boxes = [(20 + ox, 12 + oy, True), (39 + ox, 12 + oy, False)]

    for ex, ey, is_left in eye_boxes:
        this_mode = eye_mode
        if eye_mode == "wink" and not is_left:
            this_mode = "happy"
        elif eye_mode == "wink" and is_left:
            this_mode = "open"

        if this_mode in ("open", "look_left", "look_right", "half", "focus"):
            # Rounded 5x6 sclera
            hspan(im, ey, ex + 1, ex + 3, C_EYE_WHITE)
            for ry in range(ey + 1, ey + 5):
                hspan(im, ry, ex, ex + 4, C_EYE_WHITE)
            hspan(im, ey + 5, ex + 1, ex + 3, C_EYE_WHITE)
            put_px(im, ex + (1 if is_left else 3), ey, C_EYE_SHADE)

            # Balanced dark-forest eye socket ring
            hspan(im, ey - 1, ex + 1, ex + 3, C_OUT_MID)
            put_px(im, ex, ey, C_OUT_MID)
            put_px(im, ex + 4, ey, C_OUT_MID)
            for ry in range(ey + 1, ey + 5):
                put_px(im, ex - 1, ry, C_OUT_MID)
                put_px(im, ex + 5, ry, C_OUT_MID)
            put_px(im, ex, ey + 5, C_OUT_MID)
            put_px(im, ex + 4, ey + 5, C_OUT_MID)
            hspan(im, ey + 6, ex + 1, ex + 3, C_SKIN_SHADE)

            # CENTERED friendly forward gaze in idle (fixing permanent right side-eye!)
            if this_mode == "look_left":
                px0 = ex          # Clear shift left!
            elif this_mode == "look_right":
                px0 = ex + 2      # Clear shift right!
            else:
                px0 = ex + 1      # Centered warm forward eye contact!

            py0 = ey + 2 if this_mode == "half" else ey + 1
            pupil_h = 2 if this_mode == "half" else 3
            for py in range(py0, py0 + pupil_h):
                hspan(im, py, px0, px0 + 2, C_OUT_DEEP)
            # Crisp 1px top-left catchlight
            if this_mode != "half":
                put_px(im, px0, py0, C_SHINE)
            else:
                put_px(im, px0, py0 + 1, C_SHINE)

            if this_mode == "half":
                # Natural lowered upper eyelid leaving dark pupil visible directly underneath!
                hspan(im, ey, ex + 1, ex + 3, C_SKIN_LIGHT)
                hspan(im, ey + 1, ex, ex + 4, C_SKIN_BASE)
                hspan(im, ey + 2, ex, ex + 4, C_OUT_MID)
                # Keep dark pupil peeking cleanly at rows ey+3..ey+4!
                hspan(im, ey + 3, px0, px0 + 2, C_OUT_DEEP)
                hspan(im, ey + 4, px0, px0 + 2, C_OUT_DEEP)
            elif this_mode == "focus":
                # Determined inward-angled concentration brow!
                if is_left:
                    hspan(im, ey, ex + 1, ex + 3, C_SKIN_BASE)
                    put_px(im, ex, ey + 1, C_OUT_MID)
                    hspan(im, ey + 1, ex + 1, ex + 2, C_OUT_DEEP)
                    hspan(im, ey + 2, ex + 3, ex + 4, C_OUT_DEEP)
                else:
                    hspan(im, ey, ex + 1, ex + 3, C_SKIN_BASE)
                    put_px(im, ex + 4, ey + 1, C_OUT_MID)
                    hspan(im, ey + 1, ex + 2, ex + 3, C_OUT_DEEP)
                    hspan(im, ey + 2, ex, ex + 1, C_OUT_DEEP)

        elif this_mode in ("closed", "sleep"):
            # Wider 5px gentle downward-curved sleeping/blinking eyelid arc!
            cy_lid = ey + 3
            put_px(im, ex - 1, cy_lid - 1, C_OUT_INTERNAL)
            put_px(im, ex, cy_lid, C_OUT_MID)
            hspan(im, cy_lid + 1, ex + 1, ex + 3, C_OUT_DEEP)
            put_px(im, ex + 4, cy_lid, C_OUT_MID)
            put_px(im, ex + 5, cy_lid - 1, C_OUT_INTERNAL)
            hspan(im, cy_lid + 2, ex + 1, ex + 3, C_SKIN_SHADE)

        elif this_mode == "happy":
            # Joyful upward crescent ^ ^ eye!
            cy_arc = ey + 3
            put_px(im, ex - 1, cy_arc + 1, C_OUT_MID)
            put_px(im, ex, cy_arc, C_OUT_DEEP)
            put_px(im, ex + 1, cy_arc - 1, C_OUT_DEEP)
            hspan(im, cy_arc - 1, ex + 1, ex + 3, C_OUT_DEEP)
            put_px(im, ex + 4, cy_arc, C_OUT_DEEP)
            put_px(im, ex + 5, cy_arc + 1, C_OUT_MID)

    # Rosy coral cheek blush clusters
    if blush:
        for bx in (16 + ox, 45 + ox):
            hspan(im, 20 + oy, bx, bx + 2, C_BLUSH)
            hspan(im, 21 + oy, bx, bx + 2, C_BLUSH)

    # Signature frog mouth centered around x=31.5, y=22..26
    mx = 27 + ox
    my = 22 + oy
    if mouth_mode == "smile":
        # Warm upturned frog smile with gentle horizontal tips (matching original charm!)
        for dx, dy in (
            (0, 0),
            (1, 0),
            (2, 1),
            (3, 1),
            (4, 2),
            (5, 2),
            (6, 1),
            (7, 1),
            (8, 0),
            (9, 0),
        ):
            put_px(im, mx + dx, my + dy, C_OUT_MID)
        hspan(im, my + 3, mx + 4, mx + 5, C_SKIN_SHADE)
    elif mouth_mode == "grin_wide":
        for dx, dy in (
            (-1, 0),
            (0, 0),
            (1, 1),
            (2, 1),
            (3, 2),
            (4, 2),
            (5, 2),
            (6, 2),
            (7, 1),
            (8, 1),
            (9, 0),
            (10, 0),
        ):
            put_px(im, mx + dx, my + dy, C_OUT_DEEP)
    elif mouth_mode == "small_breath":
        # Peaceful small rounded sleep mouth
        hspan(im, my + 1, mx + 4, mx + 5, C_OUT_MID)
        put_px(im, mx + 3, my + 2, C_OUT_INTERNAL)
        put_px(im, mx + 6, my + 2, C_OUT_INTERNAL)
        hspan(im, my + 2, mx + 4, mx + 5, C_MOUTH_DARK)
    elif mouth_mode == "open_happy":
        # Curved U-shaped joyful frog mouth (replacing rigid 90-degree rectangle!)
        # Top smile lip curving up at corners
        put_px(im, mx + 1, my, C_OUT_DEEP)
        hspan(im, my, mx + 2, mx + 7, C_OUT_DEEP)
        put_px(im, mx + 8, my, C_OUT_DEEP)
        # Side curves tapering softly into rounded U-bottom
        put_px(im, mx + 1, my + 1, C_OUT_DEEP)
        put_px(im, mx + 8, my + 1, C_OUT_DEEP)
        put_px(im, mx + 2, my + 2, C_OUT_DEEP)
        put_px(im, mx + 7, my + 2, C_OUT_DEEP)
        put_px(im, mx + 2, my + 3, C_OUT_DEEP)
        put_px(im, mx + 7, my + 3, C_OUT_DEEP)
        hspan(im, my + 4, mx + 3, mx + 6, C_OUT_DEEP)
        # Rich ruby interior + cheerful red mid + rounded pink tongue!
        hspan(im, my + 1, mx + 2, mx + 7, C_MOUTH_DARK)
        hspan(im, my + 2, mx + 3, mx + 6, C_MOUTH_RED)
        hspan(im, my + 3, mx + 3, mx + 6, C_TONGUE)

    return im


def draw_accessories_fx_layer(
    *,
    head_dx: int = 0,
    head_dy: int = 0,
    torso_dy: int = 0,
    headband_flutter: int | None = None,
) -> Image.Image:
    """Draw Layer 4 (`accessories_fx`): crisp forehead-hugging Focus Hachimaki (zero overhang!).

    Sparkles are delegated to outlined `pixel_star` particle sprites so nothing collides with
    Sapinho's forehead or disappears on light themes.
    """
    im = new_canvas()
    if headband_flutter is None:
        return im

    oy = head_dy + torso_dy
    ox = head_dx

    # Draw clean forehead-hugging blue Hachimaki strictly INSIDE head width (no left overhang!)
    band = new_canvas()
    # Forehead bridge strictly between inner eye edges (x=26..37, y=12..14) + gold focus emblem!
    hspan(band, 12 + oy, 26 + ox, 37 + ox, C_BAND_HI)
    hspan(band, 13 + oy, 26 + ox, 37 + ox, C_BAND_MAIN)
    hspan(band, 14 + oy, 27 + ox, 36 + ox, C_BAND_DARK)
    # Crisp 2x2 golden focus emblem at forehead center
    put_px(band, 31 + ox, 12 + oy, C_GOLD_HI)
    put_px(band, 32 + ox, 12 + oy, C_GOLD_MAIN)
    put_px(band, 31 + ox, 13 + oy, C_GOLD_MAIN)
    put_px(band, 32 + ox, 13 + oy, C_GOLD_DARK)

    # Outer temple straps hugging cheek curve (x=15..18 left, x=45..48 right at y=16..17 — zero overhang!)
    hspan(band, 16 + oy, 16 + ox, 18 + ox, C_BAND_HI)
    hspan(band, 17 + oy, 15 + ox, 18 + ox, C_BAND_MAIN)
    hspan(band, 16 + oy, 45 + ox, 47 + ox, C_BAND_HI)
    hspan(band, 17 + oy, 45 + ox, 48 + ox, C_BAND_MAIN)

    # Side knot at right temple (49, 17) + two diagonal flowing outlined ribbon tails!
    fill_ellipse(band, 49.0 + ox, 17.0 + oy, 1.6, 1.5, C_BAND_MAIN)
    put_px(band, 49 + ox, 16 + oy, C_BAND_HI)

    # Upper tail & lower tail draping diagonally downward-right with gentle flutter
    fy = headband_flutter
    upper_pts = [(50, 16), (51, 16), (52, 16 - (1 if fy > 0 else 0)), (53, 17 - (1 if fy > 0 else 0)), (54, 17)]
    lower_pts = [(50, 18), (51, 19), (52, 20), (53, 21 + (1 if fy < 0 else 0))]
    for i, (tx, ty) in enumerate(upper_pts):
        put_px(band, tx + ox, ty + oy, C_BAND_HI if i < 2 else C_BAND_MAIN)
        put_px(band, tx + ox, ty + oy + 1, C_BAND_MAIN)
    for i, (tx, ty) in enumerate(lower_pts):
        put_px(band, tx + ox, ty + oy, C_BAND_MAIN)
        put_px(band, tx + ox, ty + oy + 1, C_BAND_DARK)

    # Wrap headband & tails in a crisp dark-navy outline so it pops on BOTH light and cyan themes!
    outlined_band = apply_balanced_outline(
        band,
        bottom_y_cutoff=60,
        outline_color=C_BAND_DARK,
        deep_color=C_BAND_DARK,
    )
    im.alpha_composite(outlined_band)
    return im


def build_sapo_mascot_document() -> AseDocument:
    """Assemble the complete 40-frame, 5-layer, 10-tag sapo_mascot.ase master document."""
    doc = AseDocument(
        width=64,
        height=64,
        layer_names=["shadow", "body", "arms", "face", "accessories_fx"],
        palette=MASTER_PALETTE,
    )

    def add(
        dur: int,
        *,
        shadow_rx: int = 16,
        head_dx: int = 0,
        head_dy: int = 0,
        torso_dy: int = 0,
        squash_x: int = 0,
        stretch_y: int = 0,
        belly_breath: int = 0,
        feet_mode: str = "planted",
        arms_mode: str = "rest",
        eye_mode: str = "open",
        mouth_mode: str = "smile",
        blush: bool = False,
        headband_flutter: int | None = None,
    ) -> int:
        body_im, arms_im = draw_body_and_arms_layers(
            head_dx=head_dx,
            head_dy=head_dy,
            torso_dy=torso_dy,
            squash_x=squash_x,
            stretch_y=stretch_y,
            belly_breath=belly_breath,
            feet_mode=feet_mode,
            arms_mode=arms_mode,
        )
        return doc.add_frame(
            dur,
            [
                draw_shadow_layer(rx=shadow_rx),
                body_im,
                arms_im,
                draw_face_layer(
                    head_dx=head_dx,
                    head_dy=head_dy,
                    torso_dy=torso_dy,
                    eye_mode=eye_mode,
                    mouth_mode=mouth_mode,
                    blush=blush,
                ),
                draw_accessories_fx_layer(
                    head_dx=head_dx,
                    head_dy=head_dy,
                    torso_dy=torso_dy,
                    headband_flutter=headband_flutter,
                ),
            ],
        )

    # 1. idle (frames 0..3): organic breathing with natural holds
    f0 = add(920)
    add(230, head_dy=-1, belly_breath=1, arms_mode="buoyant")
    add(680, head_dy=-1, belly_breath=1, arms_mode="buoyant")
    f3 = add(240, belly_breath=0)
    doc.tags.append(FrameTag("idle", f0, f3, (90, 210, 110), loop=True))

    # 2. blink (frames 4..6): crisp 3-frame blink with natural half-lid
    f4 = add(55, eye_mode="half")
    add(115, eye_mode="closed")
    f6 = add(65, eye_mode="half")
    doc.tags.append(FrameTag("blink", f4, f6, (120, 200, 240), loop=False))

    # 3. curious_look (frames 7..10): distinct left & right gaze + 1px head shift
    f7 = add(100, head_dy=1, squash_x=1, eye_mode="look_left")
    add(640, head_dx=-1, eye_mode="look_left")
    add(110, eye_mode="half")
    f10 = add(640, head_dx=1, eye_mode="look_right")
    doc.tags.append(FrameTag("curious_look", f7, f10, (100, 220, 190), loop=False))

    # 4. curious_scratch (frames 11..14): organic curved belly scratch
    f11 = add(145, arms_mode="scratch_a", eye_mode="open", mouth_mode="smile")
    add(145, arms_mode="scratch_b", eye_mode="half", mouth_mode="smile")
    add(145, arms_mode="scratch_a", eye_mode="half", mouth_mode="smile")
    f14 = add(230, arms_mode="scratch_b", eye_mode="happy", mouth_mode="grin_wide")
    doc.tags.append(FrameTag("curious_scratch", f11, f14, (170, 235, 130), loop=False))

    # 5. sleep (frames 15..17): calm cozy resting breath with clear belly expansion
    f15 = add(1150, head_dy=1, torso_dy=1, squash_x=1, eye_mode="sleep", mouth_mode="smile", shadow_rx=17)
    add(460, head_dy=1, torso_dy=1, belly_breath=2, eye_mode="sleep", mouth_mode="small_breath", shadow_rx=18)
    f17 = add(980, head_dy=0, torso_dy=1, belly_breath=2, eye_mode="sleep", mouth_mode="small_breath", shadow_rx=18)
    doc.tags.append(FrameTag("sleep", f15, f17, (110, 150, 235), loop=True))

    # 6. wake (frames 18..20): anticipation squash -> joyful morning stretch -> settle
    f18 = add(115, head_dy=1, torso_dy=1, squash_x=1, feet_mode="crouch", arms_mode="crouch", eye_mode="half", shadow_rx=18)
    add(240, head_dy=-1, torso_dy=-1, stretch_y=1, arms_mode="hop_out", eye_mode="open", mouth_mode="open_happy", shadow_rx=15)
    f20 = add(145, eye_mode="open", mouth_mode="smile")
    doc.tags.append(FrameTag("wake", f18, f20, (150, 220, 255), loop=False))

    # 7. pet (frames 21..25): direct tap joy hop + blush + curved U-smile!
    f21 = add(85, head_dy=1, torso_dy=1, squash_x=2, feet_mode="crouch", arms_mode="crouch", eye_mode="open", blush=True, shadow_rx=18)
    add(145, head_dy=-1, torso_dy=-3, stretch_y=1, feet_mode="air_up", arms_mode="hop_out", eye_mode="happy", mouth_mode="open_happy", blush=True, shadow_rx=12)
    add(260, head_dy=-1, torso_dy=-4, stretch_y=1, feet_mode="air_up", arms_mode="hop_out", eye_mode="happy", mouth_mode="open_happy", blush=True, shadow_rx=11)
    add(95, head_dy=1, torso_dy=1, squash_x=1, feet_mode="crouch", arms_mode="buoyant", eye_mode="happy", mouth_mode="grin_wide", blush=True, shadow_rx=17)
    f25 = add(420, eye_mode="open", mouth_mode="grin_wide", blush=True)
    doc.tags.append(FrameTag("pet", f21, f25, (255, 130, 165), loop=False))

    # 8. task_complete (frames 26..29): proportional upbeat thumbs-up + proud wink
    f26 = add(75, head_dy=1, squash_x=1, arms_mode="crouch")
    add(165, head_dy=-1, belly_breath=1, arms_mode="thumbs_up", eye_mode="open", mouth_mode="open_happy", blush=True)
    add(300, head_dy=-1, belly_breath=1, arms_mode="thumbs_up", eye_mode="wink", mouth_mode="grin_wide", blush=True)
    f29 = add(120, arms_mode="buoyant", mouth_mode="smile")
    doc.tags.append(FrameTag("task_complete", f26, f29, (70, 230, 170), loop=False))

    # 9. celebrate (frames 30..35): energetic star-jump for Level-Up & 100% routine!
    f30 = add(95, head_dy=1, torso_dy=2, squash_x=2, feet_mode="crouch", arms_mode="crouch", eye_mode="open", mouth_mode="grin_wide", shadow_rx=19)
    add(110, head_dy=-1, torso_dy=-3, stretch_y=2, feet_mode="air_up", arms_mode="hop_out", eye_mode="open", mouth_mode="open_happy", blush=True, shadow_rx=12)
    add(185, head_dy=-1, torso_dy=-6, stretch_y=1, feet_mode="air_up", arms_mode="cheer_high", eye_mode="happy", mouth_mode="open_happy", blush=True, shadow_rx=10)
    add(185, head_dy=-1, torso_dy=-5, stretch_y=1, feet_mode="air_up", arms_mode="cheer_wave", eye_mode="happy", mouth_mode="open_happy", blush=True, shadow_rx=11)
    add(105, head_dy=0, torso_dy=-2, feet_mode="air_down", arms_mode="hop_out", eye_mode="open", mouth_mode="grin_wide", blush=True, shadow_rx=14)
    f35 = add(125, head_dy=1, torso_dy=1, squash_x=2, feet_mode="crouch", arms_mode="buoyant", eye_mode="happy", mouth_mode="grin_wide", blush=True, shadow_rx=18)
    doc.tags.append(FrameTag("celebrate", f30, f35, (255, 212, 59), loop=True))

    # 10. focus (frames 36..39): determined brow + forehead-hugging Hachimaki + tail flutter
    f36 = add(960, eye_mode="focus", mouth_mode="smile", headband_flutter=0)
    add(250, head_dy=-1, belly_breath=1, arms_mode="buoyant", eye_mode="focus", mouth_mode="smile", headband_flutter=1)
    add(780, head_dy=-1, belly_breath=1, arms_mode="buoyant", eye_mode="focus", mouth_mode="smile", headband_flutter=-1)
    f39 = add(250, eye_mode="focus", mouth_mode="smile", headband_flutter=0)
    doc.tags.append(FrameTag("focus", f36, f39, (38, 148, 246), loop=True))

    return doc


# ── Polished Pixel-Art 16x16 UI Effect Sprites (Heart, Star, Zzz, Flame) ─────
def _grid_to_layer(rows: list[str], legend: dict[str, RGBA]) -> Image.Image:
    im = new_canvas(16, 16)
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            c = legend.get(ch, C_TRANS)
            if c[3] > 0:
                im.putpixel((x, y), c)
    return im


def build_pixel_heart_doc() -> AseDocument:
    """3-frame pulsing pixel heart (clean silhouette, zero stray outline pixels!)."""
    doc = AseDocument(16, 16, ["base", "gleam"], palette=MASTER_PALETTE)
    legend = {
        ".": C_TRANS,
        "o": C_MOUTH_DARK,
        "r": C_MOUTH_RED,
        "p": C_HEART_MAIN,
        "h": C_BLUSH,
        "w": C_SHINE,
    }
    heart_rest = [
        "................",
        "................",
        "...ooo....ooo...",
        "..oppbo..oppbo..",
        ".ophhppooppprpo.",
        ".opwhppppppprpo.",
        ".ophhppppppprpo.",
        "..opppppppprpo..",
        "...opppppprpo...",
        "....opppprpo....",
        ".....opprpo.....",
        "......opro......",
        ".......oo.......",
        "................",
        "................",
        "................",
    ]
    # Replace 'b' typo cleanly in legend
    legend["b"] = C_HEART_MAIN
    heart_pulse = [
        "................",
        "..oooo....oooo..",
        ".oppppo..oppppo.",
        "opphhppoopppprpo",
        "ophwhpppppppprpo",
        "ophhppppppppprpo",
        "opppppppppppprpo",
        ".opppppppppprpo.",
        "..opppppppprpo..",
        "...opppppprpo...",
        "....opppprpo....",
        ".....opprpo.....",
        "......opro......",
        ".......oo.......",
        "................",
        "................",
    ]
    heart_bob = [
        "................",
        "...ooo....ooo...",
        "..opppo..opppo..",
        ".ophhppooppprpo.",
        ".opwhppppppprpo.",
        ".ophhppppppprpo.",
        "..opppppppprpo..",
        "...opppppprpo...",
        "....opppprpo....",
        ".....opprpo.....",
        "......opro......",
        ".......oo.......",
        "................",
        "................",
        "................",
        "................",
    ]
    empty = new_canvas(16, 16)
    gleam_mid = new_canvas(16, 16)
    put_px(gleam_mid, 3, 4, C_SHINE)
    put_px(gleam_mid, 4, 3, C_BLUSH)

    doc.add_frame(160, [_grid_to_layer(heart_rest, legend), empty])
    doc.add_frame(190, [_grid_to_layer(heart_pulse, legend), gleam_mid])
    doc.add_frame(150, [_grid_to_layer(heart_bob, legend), empty])
    doc.tags.append(FrameTag("float", 0, 2, (255, 77, 109), loop=True))
    return doc


def build_pixel_star_doc() -> AseDocument:
    """4-frame centered, symmetrical golden sparkle-star cycle (zero stray dots!)."""
    doc = AseDocument(16, 16, ["star", "gleam"], palette=MASTER_PALETTE)
    legend = {
        ".": C_TRANS,
        "o": C_GOLD_DARK,
        "g": C_GOLD_MAIN,
        "y": C_GOLD_HI,
        "w": C_SHINE,
    }
    f0_small = [
        "................",
        "................",
        "................",
        ".......oo.......",
        "......oyyo......",
        "......oygo......",
        "....oooygooo....",
        "...oyyywwgggo...",
        "...oyyywwgggo...",
        "....oooggooo....",
        "......oggo......",
        "......oggo......",
        ".......oo.......",
        "................",
        "................",
        "................",
    ]
    f1_mid = [
        "................",
        ".......oo.......",
        "......oyyo......",
        "......oyyo......",
        ".....ooyyoo.....",
        "..ooooywwyoooo..",
        ".oyyyyywwyyyygo.",
        "..oooyywwyggoo..",
        "....ooyyyggoo...",
        ".....ooyggoo....",
        "......oyggo.....",
        "......oggo......",
        ".......oo.......",
        "................",
        "................",
        "................",
    ]
    f2_full = [
        ".......oo.......",
        "......oyyo......",
        "......oyyo......",
        ".....ooyyoo.....",
        ".oooooywwyooooo.",
        "oyyyyyywwyyyyyyo",
        ".oyyyyywwyyyggo.",
        "..oooyywwyggoo..",
        "...ooyyyyyggoo..",
        "....ooyyyggoo...",
        ".....ooyggoo....",
        "......oyggo.....",
        "......oyggo.....",
        ".......oo.......",
        "................",
        "................",
    ]
    f3_settle = [
        "................",
        ".......oo.......",
        "......oyyo......",
        ".....ooyyoo.....",
        "...oooywwyooo...",
        "..oyyyywwyyygo..",
        ".oyyyyywwyyyggo.",
        "..oyyyywwyyggo..",
        "...oooyyyggoo...",
        ".....ooyggoo....",
        "......oyggo.....",
        ".......oo.......",
        "................",
        "................",
        "................",
        "................",
    ]
    g_empty = new_canvas(16, 16)
    g_core = new_canvas(16, 16)
    put_px(g_core, 7, 5, C_SHINE)
    put_px(g_core, 8, 6, C_SHINE)

    doc.add_frame(120, [_grid_to_layer(f0_small, legend), g_empty])
    doc.add_frame(140, [_grid_to_layer(f1_mid, legend), g_empty])
    doc.add_frame(190, [_grid_to_layer(f2_full, legend), g_core])
    doc.add_frame(130, [_grid_to_layer(f3_settle, legend), g_empty])
    doc.tags.append(FrameTag("twinkle", 0, 3, (255, 212, 59), loop=True))
    return doc


def build_pixel_zzz_doc() -> AseDocument:
    """3-frame drifting pixel Zzz with crisp diagonal strokes and >=1px top margin."""
    doc = AseDocument(16, 16, ["zzz"], palette=MASTER_PALETTE)
    legend = {".": C_TRANS, "o": C_BAND_DARK, "b": C_BAND_MAIN, "h": C_BAND_HI, "w": C_SHINE}
    f0 = [
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "..ooooooo.......",
        "..owhhhho.......",
        ".....ooho.......",
        "....oobo........",
        "...oobo.........",
        "..obbbbbo.......",
        "..ooooooo.......",
        "................",
    ]
    f1 = [
        "................",
        "................",
        "................",
        "......oooooooo..",
        "......owhhhhho..",
        ".........oooho..",
        "........oohbo...",
        ".......oobbo....",
        "......obbbbbbo..",
        ".oooo.oooooooo..",
        ".owhho..........",
        "...oho..........",
        "..obo...........",
        ".obbbo..........",
        ".ooooo..........",
        "................",
    ]
    f2 = [
        "................",
        "......oooooooo..",
        "......owhhhhho..",
        ".........oooho..",
        "........oohbo...",
        ".......oobbo....",
        "......obbbbbbo..",
        "..ooo.oooooooo..",
        "..owho..........",
        "....ho..........",
        "...bo...........",
        "..obbo..........",
        "..oooo..........",
        "................",
        "................",
        "................",
    ]
    doc.add_frame(420, [_grid_to_layer(f0, legend)])
    doc.add_frame(420, [_grid_to_layer(f1, legend)])
    doc.add_frame(540, [_grid_to_layer(f2, legend)])
    doc.tags.append(FrameTag("zzz", 0, 2, (130, 214, 255), loop=True))
    return doc


def build_pixel_flame_doc() -> AseDocument:
    """3-frame full-body flickering pixel flame (walls + inner core animate across all frames)."""
    doc = AseDocument(16, 16, ["flame"], palette=MASTER_PALETTE)
    legend = {
        ".": C_TRANS,
        "o": C_MOUTH_DARK,
        "r": C_MOUTH_RED,
        "f": C_FLAME_ORANGE,
        "y": C_GOLD_MAIN,
        "w": C_GOLD_HI,
    }
    frames = [
        [
            ".......oo.......",
            "......orfo......",
            ".....orffo......",
            "....orffffo.....",
            "...orfffyffo....",
            "..orffyywyffo...",
            "..orfyywwwyfo...",
            ".orrfywwwwyffo..",
            ".orfyywwwwyyfo..",
            ".orfyyywwyyyfo..",
            "..orfyyyyyyfo...",
            "..orrfyyyyffro..",
            "...oorffffroo...",
            "....oorrrroo....",
            ".....oooooo.....",
            "................",
        ],
        [
            "........oo......",
            ".......orfo.....",
            "......orffo.....",
            "....oorfffo.....",
            "...orfffyffo....",
            "...orffyyfffo...",
            "..orffywwwyffo..",
            "..orfyywwwyyfo..",
            ".orrfyywwwyyffo.",
            ".orfyyyywyyyfo..",
            "..orfyyyyyyffo..",
            "..oorfyyyyffro..",
            "...oorffffroo...",
            "....oorrrroo....",
            ".....oooooo.....",
            "................",
        ],
        [
            "......oo........",
            ".....orfo.......",
            ".....orffo......",
            "....orffffoo....",
            "...orffyfffo....",
            "..orffywwwyfo...",
            ".orrfyywwwyyfo..",
            ".orfyywwwwyyfo..",
            "..orfyywwyyffo..",
            "..orfyyyyyyfo...",
            "...orfyyyyffo...",
            "..oorffffffroo..",
            "...oorrrrrroo...",
            "....oooooooo....",
            "................",
            "................",
        ],
    ]
    for rows in frames:
        doc.add_frame(130, [_grid_to_layer(rows, legend)])
    doc.tags.append(FrameTag("burn", 0, 2, (255, 136, 36), loop=True))
    return doc


async def verify_via_libresprite_mcp(mascot_ase: Path, heart_ase: Path) -> None:
    """Verify generated multi-layer/multi-frame .ase files through real LibreSprite MCP stdio calls."""
    from mcp import ClientSession, StdioServerParameters
    from mcp.client.stdio import stdio_client

    mcp_cmd = os.environ.get("LIBRESPRITE_MCP_CMD") or shutil.which("libresprite-mcp")
    if not mcp_cmd:
        candidate = Path(sys.executable).parent / (
            "libresprite-mcp.exe" if os.name == "nt" else "libresprite-mcp"
        )
        if candidate.exists():
            mcp_cmd = str(candidate)
    if not mcp_cmd:
        raise RuntimeError(
            "libresprite-mcp executable not found. Set LIBRESPRITE_MCP_CMD or run from its venv."
        )

    params = StdioServerParameters(command=mcp_cmd, args=[], env=os.environ.copy())
    async with stdio_client(params) as (read_stream, write_stream):
        async with ClientSession(read_stream, write_stream) as session:
            await session.initialize()
            # 1. Inspect centered eye catchlight on face layer (layer=3), idle frame 0 via MCP get_pixel
            res_eye = await session.call_tool(
                "get_pixel",
                {"path": str(mascot_ase), "x": 21, "y": 13, "layer": 3, "frame": 0},
            )
            assert not res_eye.is_error, res_eye
            eye_px = json.loads(res_eye.content[0].text)
            assert eye_px == {"r": 255, "g": 255, "b": 255, "a": 255}, f"Unexpected eye catchlight: {eye_px}"

            # 2. Inspect gold focus emblem on accessories_fx layer (layer=4), focus frame 36 via MCP get_pixel
            res_band = await session.call_tool(
                "get_pixel",
                {"path": str(mascot_ase), "x": 31, "y": 12, "layer": 4, "frame": 36},
            )
            assert not res_band.is_error, res_band
            band_px = json.loads(res_band.content[0].text)
            assert band_px == {"r": 255, "g": 245, "b": 170, "a": 255}, f"Unexpected emblem px: {band_px}"

            # 3. Perform explicit MCP set_pixel touch-up on pixel_heart.ase gleam layer (layer=1, frame=1)
            res_set = await session.call_tool(
                "set_pixel",
                {
                    "path": str(heart_ase),
                    "x": 3,
                    "y": 4,
                    "r": 255,
                    "g": 255,
                    "b": 255,
                    "a": 255,
                    "layer": 1,
                    "frame": 1,
                },
            )
            assert not res_set.is_error, res_set
            print("MCP stdio verification PASSED: multi-layer/frame get_pixel & set_pixel confirmed!")


def main() -> None:
    parser = argparse.ArgumentParser(description="Generate TaskTasker .ase pixel-art sources.")
    parser.add_argument(
        "--verify-mcp",
        action="store_true",
        help="Verify & touch up generated .ase files through real LibreSprite MCP stdio calls.",
    )
    args = parser.parse_args()

    art_src = REPO_ROOT / "art_source"
    pal_dir = art_src / "palettes"
    mascot_ase = art_src / "mascot" / "sapo_mascot.ase"
    effects_dir = art_src / "effects"

    export_gpl_palette(MASTER_PALETTE, "TaskTasker Sapo Mascot", pal_dir / "sapo_mascot.gpl")
    export_json_palette(MASTER_PALETTE, "TaskTasker Sapo Mascot", pal_dir / "sapo_mascot.json")

    mascot_doc = build_sapo_mascot_document()
    mascot_doc.save(mascot_ase)

    heart_ase = effects_dir / "pixel_heart.ase"
    star_ase = effects_dir / "pixel_star.ase"
    zzz_ase = effects_dir / "pixel_zzz.ase"
    flame_ase = effects_dir / "pixel_flame.ase"

    build_pixel_heart_doc().save(heart_ase)
    build_pixel_star_doc().save(star_ase)
    build_pixel_zzz_doc().save(zzz_ase)
    build_pixel_flame_doc().save(flame_ase)

    print(f"Generated {mascot_ase.relative_to(REPO_ROOT)} ({len(mascot_doc.frames)} frames, {len(mascot_doc.tags)} tags)")
    print(f"Generated 4 effect .ase files in {effects_dir.relative_to(REPO_ROOT)}")

    if args.verify_mcp:
        asyncio.run(verify_via_libresprite_mcp(mascot_ase, heart_ase))


if __name__ == "__main__":
    main()
