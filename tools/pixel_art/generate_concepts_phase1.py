"""Phase 1 Artistic Exploration Generator (Refined Iteration 2) for TaskTasker's Sapinho Mascot.

Applies all visual review refinements:
  - Uses V00 open-eyes neutral frame (sapo_frame_2.png) as historical control
  - Continuous 1px dark colored outer outline for crisp Dark & Light theme readability
  - Cute expressive eyes (no bug-eyed thin white ring): classic frog sclera (V01/V04/V07),
    kawaii glossy dark eyes with double catchlight (V02/V03/V06/V08), chunky 2x2 catchlight (V05)
  - Clean belly without stray orphan navel pixel (except subtle V01 historical reference)
  - Distinct posture + high-contrast outlined Zzz / ? indicators across all 4 static poses
  - Zero mixels on V05 Tamagotchi, clean symmetrical arms on V01, clearer frog anatomy on V03/V04
  - Clean word-wrapped labels on expression_comparison.png

Does NOT touch production assets (assets/pixel_art/), pubspec.yaml, or Flutter code.
"""

from __future__ import annotations

import math
import os
import sys
import textwrap
from dataclasses import dataclass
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
CONCEPTS_SRC = ROOT / "art_source" / "mascot" / "concepts"
CONCEPTS_DOCS = ROOT / "docs" / "art" / "concepts"

W, H = 64, 64
GROUND_Y = 58
EXPRESSIONS = ("neutral", "happy", "sleepy", "curious")
EXPR_LABELS = {
    "neutral": "Neutro",
    "happy": "Feliz",
    "sleepy": "Sonolento",
    "curious": "Curioso / Surpreso",
}


def hex_rgba(h: str, a: int = 255) -> tuple[int, int, int, int]:
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


@dataclass(frozen=True)
class FrogPalette:
    name: str
    outline_dark: tuple[int, int, int, int]
    outline_soft: tuple[int, int, int, int]
    skin_hi: tuple[int, int, int, int]
    skin_base: tuple[int, int, int, int]
    skin_mid: tuple[int, int, int, int]
    skin_shade: tuple[int, int, int, int]
    skin_deep: tuple[int, int, int, int]
    belly_hi: tuple[int, int, int, int]
    belly_base: tuple[int, int, int, int]
    belly_shade: tuple[int, int, int, int]
    eye_white: tuple[int, int, int, int]
    eye_shade: tuple[int, int, int, int]
    pupil: tuple[int, int, int, int]
    catchlight: tuple[int, int, int, int]
    cheek: tuple[int, int, int, int]
    mouth_dark: tuple[int, int, int, int]
    tongue: tuple[int, int, int, int]
    shadow: tuple[int, int, int, int]

    def entries(self) -> list[PaletteEntry]:
        return [
            PaletteEntry("outline_dark", self.outline_dark, "contorno externo principal"),
            PaletteEntry("outline_soft", self.outline_soft, "vinco interno suave"),
            PaletteEntry("skin_hi", self.skin_hi, "luz pele (topo-esquerda)"),
            PaletteEntry("skin_base", self.skin_base, "base pele"),
            PaletteEntry("skin_mid", self.skin_mid, "meio-tom pele"),
            PaletteEntry("skin_shade", self.skin_shade, "sombra pele"),
            PaletteEntry("skin_deep", self.skin_deep, "sombra profunda"),
            PaletteEntry("belly_hi", self.belly_hi, "luz barriga"),
            PaletteEntry("belly_base", self.belly_base, "base barriga"),
            PaletteEntry("belly_shade", self.belly_shade, "sombra barriga"),
            PaletteEntry("eye_white", self.eye_white, "esclera olho"),
            PaletteEntry("eye_shade", self.eye_shade, "sombra olho"),
            PaletteEntry("pupil", self.pupil, "pupila"),
            PaletteEntry("catchlight", self.catchlight, "brilho olho"),
            PaletteEntry("cheek", self.cheek, "bochecha / rubor"),
            PaletteEntry("mouth_dark", self.mouth_dark, "interior boca"),
            PaletteEntry("tongue", self.tongue, "lingua"),
            PaletteEntry("shadow", self.shadow, "sombra contato"),
        ]


PALETTES: dict[str, FrogPalette] = {
    "v01_original_refined": FrogPalette(
        name="V01 Pistache Original Refinado",
        outline_dark=hex_rgba("#122417"),
        outline_soft=hex_rgba("#315E3F"),
        skin_hi=hex_rgba("#C4F79F"),
        skin_base=hex_rgba("#92DC74"),
        skin_mid=hex_rgba("#76C45D"),
        skin_shade=hex_rgba("#559C4B"),
        skin_deep=hex_rgba("#3D763D"),
        belly_hi=hex_rgba("#EEFFDC"),
        belly_base=hex_rgba("#CDF7AE"),
        belly_shade=hex_rgba("#A1DA85"),
        eye_white=hex_rgba("#FFFFFF"),
        eye_shade=hex_rgba("#D6ECD6"),
        pupil=hex_rgba("#102016"),
        catchlight=hex_rgba("#FFFFFF"),
        cheek=hex_rgba("#FF9EAA"),
        mouth_dark=hex_rgba("#6E1E2C"),
        tongue=hex_rgba("#FF7A8A"),
        shadow=(14, 24, 20, 74),
    ),
    "v02_round": FrogPalette(
        name="V02 Mochi Lima-Menta",
        outline_dark=hex_rgba("#14281D"),
        outline_soft=hex_rgba("#356348"),
        skin_hi=hex_rgba("#CEF9AC"),
        skin_base=hex_rgba("#9AE47E"),
        skin_mid=hex_rgba("#7AC968"),
        skin_shade=hex_rgba("#56A154"),
        skin_deep=hex_rgba("#3B7844"),
        belly_hi=hex_rgba("#FFFDE8"),
        belly_base=hex_rgba("#ECF9C8"),
        belly_shade=hex_rgba("#C2E49E"),
        eye_white=hex_rgba("#FFFFFF"),
        eye_shade=hex_rgba("#DCEFE0"),
        pupil=hex_rgba("#12221A"),
        catchlight=hex_rgba("#FFFFFF"),
        cheek=hex_rgba("#FF9FB2"),
        mouth_dark=hex_rgba("#7A2434"),
        tongue=hex_rgba("#FF869A"),
        shadow=(14, 24, 20, 72),
    ),
    "v03_chibi": FrogPalette(
        name="V03 Chibi Primavera",
        outline_dark=hex_rgba("#14261B"),
        outline_soft=hex_rgba("#386646"),
        skin_hi=hex_rgba("#D4FCAE"),
        skin_base=hex_rgba("#9DE678"),
        skin_mid=hex_rgba("#7CCA61"),
        skin_shade=hex_rgba("#57A04C"),
        skin_deep=hex_rgba("#3D7940"),
        belly_hi=hex_rgba("#F7FFE6"),
        belly_base=hex_rgba("#DDF8BE"),
        belly_shade=hex_rgba("#B2DC92"),
        eye_white=hex_rgba("#FFFFFF"),
        eye_shade=hex_rgba("#D8ECF2"),
        pupil=hex_rgba("#111E24"),
        catchlight=hex_rgba("#FFFFFF"),
        cheek=hex_rgba("#FF8EA8"),
        mouth_dark=hex_rgba("#7A2034"),
        tongue=hex_rgba("#FF7E96"),
        shadow=(14, 24, 20, 72),
    ),
    "v04_seated": FrogPalette(
        name="V04 Lagoa Serena",
        outline_dark=hex_rgba("#11231B"),
        outline_soft=hex_rgba("#2F5A45"),
        skin_hi=hex_rgba("#C0F5A2"),
        skin_base=hex_rgba("#8CD876"),
        skin_mid=hex_rgba("#6BB862"),
        skin_shade=hex_rgba("#4A8F50"),
        skin_deep=hex_rgba("#326940"),
        belly_hi=hex_rgba("#F4FFE4"),
        belly_base=hex_rgba("#D6F4BA"),
        belly_shade=hex_rgba("#A8D490"),
        eye_white=hex_rgba("#FFFFFF"),
        eye_shade=hex_rgba("#D0E8D4"),
        pupil=hex_rgba("#102018"),
        catchlight=hex_rgba("#FFFFFF"),
        cheek=hex_rgba("#FF9CA8"),
        mouth_dark=hex_rgba("#6A1D2B"),
        tongue=hex_rgba("#FF8090"),
        shadow=(14, 24, 20, 76),
    ),
    "v05_tamagotchi": FrogPalette(
        name="V05 Tamagotchi Pocket",
        outline_dark=hex_rgba("#112116"),
        outline_soft=hex_rgba("#2B5438"),
        skin_hi=hex_rgba("#CAF896"),
        skin_base=hex_rgba("#8EE26A"),
        skin_mid=hex_rgba("#6DC254"),
        skin_shade=hex_rgba("#4D9643"),
        skin_deep=hex_rgba("#357035"),
        belly_hi=hex_rgba("#F7FFDC"),
        belly_base=hex_rgba("#DAF6AC"),
        belly_shade=hex_rgba("#ACD67E"),
        eye_white=hex_rgba("#FFFFFF"),
        eye_shade=hex_rgba("#D8EED8"),
        pupil=hex_rgba("#101D14"),
        catchlight=hex_rgba("#FFFFFF"),
        cheek=hex_rgba("#FF8C9E"),
        mouth_dark=hex_rgba("#6E1A28"),
        tongue=hex_rgba("#FF7286"),
        shadow=(14, 24, 20, 72),
    ),
    "v06_cozy": FrogPalette(
        name="V06 Cozy Jardim Creme",
        outline_dark=hex_rgba("#1C3022"),
        outline_soft=hex_rgba("#416648"),
        skin_hi=hex_rgba("#D7F5A8"),
        skin_base=hex_rgba("#A3DB7E"),
        skin_mid=hex_rgba("#82BC68"),
        skin_shade=hex_rgba("#5F9654"),
        skin_deep=hex_rgba("#437041"),
        belly_hi=hex_rgba("#FFFDF2"),
        belly_base=hex_rgba("#F6F3CE"),
        belly_shade=hex_rgba("#D4D6A2"),
        eye_white=hex_rgba("#FFFDF8"),
        eye_shade=hex_rgba("#E4E6D6"),
        pupil=hex_rgba("#18291E"),
        catchlight=hex_rgba("#FFFFFF"),
        cheek=hex_rgba("#F79E96"),
        mouth_dark=hex_rgba("#7C3038"),
        tongue=hex_rgba("#F48A8E"),
        shadow=(24, 34, 26, 68),
    ),
    "v07_current_refined": FrogPalette(
        name="V07 Esmeralda Revisado",
        outline_dark=hex_rgba("#112419"),
        outline_soft=hex_rgba("#2B553B"),
        skin_hi=hex_rgba("#C4F8A6"),
        skin_base=hex_rgba("#8FDC74"),
        skin_mid=hex_rgba("#6FBD5C"),
        skin_shade=hex_rgba("#4E954A"),
        skin_deep=hex_rgba("#356E3D"),
        belly_hi=hex_rgba("#ECFFDC"),
        belly_base=hex_rgba("#CAF7B0"),
        belly_shade=hex_rgba("#9ED98A"),
        eye_white=hex_rgba("#FFFFFF"),
        eye_shade=hex_rgba("#CFE6D0"),
        pupil=hex_rgba("#102117"),
        catchlight=hex_rgba("#FFFFFF"),
        cheek=hex_rgba("#FF94A4"),
        mouth_dark=hex_rgba("#761C2A"),
        tongue=hex_rgba("#FF8698"),
        shadow=(14, 24, 20, 74),
    ),
    "v08_creative": FrogPalette(
        name="V08 Gotinha Menta-Lima",
        outline_dark=hex_rgba("#112821"),
        outline_soft=hex_rgba("#2A5E4E"),
        skin_hi=hex_rgba("#C4FCC4"),
        skin_base=hex_rgba("#84E498"),
        skin_mid=hex_rgba("#60C67F"),
        skin_shade=hex_rgba("#409D68"),
        skin_deep=hex_rgba("#2A7452"),
        belly_hi=hex_rgba("#F4FFF4"),
        belly_base=hex_rgba("#DCFCDA"),
        belly_shade=hex_rgba("#ACE2B2"),
        eye_white=hex_rgba("#FFFFFF"),
        eye_shade=hex_rgba("#D0ECE4"),
        pupil=hex_rgba("#0E221D"),
        catchlight=hex_rgba("#FFFFFF"),
        cheek=hex_rgba("#FF9AB4"),
        mouth_dark=hex_rgba("#6E2038"),
        tongue=hex_rgba("#FF84A0"),
        shadow=(12, 26, 22, 72),
    ),
}

ZZZ_FILL = hex_rgba("#D6F2FF")
ZZZ_OUTLINE = hex_rgba("#16283C")
QMARK_FILL = hex_rgba("#FFE566")
QMARK_OUTLINE = hex_rgba("#382208")


def blank(w: int = W, h: int = H) -> Image.Image:
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def fill_ellipse(mask: set[tuple[int, int]], cx: float, cy: float, rx: float, ry: float) -> None:
    x0 = max(1, int(math.floor(cx - rx - 1)))
    x1 = min(W - 2, int(math.ceil(cx + rx + 1)))
    y0 = max(1, int(math.floor(cy - ry - 1)))
    y1 = min(H - 2, int(math.ceil(cy + ry + 1)))
    for y in range(y0, y1 + 1):
        dy = (y - cy) / ry
        for x in range(x0, x1 + 1):
            dx = (x - cx) / rx
            if dx * dx + dy * dy <= 1.0:
                mask.add((x, y))


def remove_single_pixel_spurs(mask: set[tuple[int, int]]) -> set[tuple[int, int]]:
    out = set(mask)
    for _ in range(2):
        for x, y in list(out):
            n = sum(1 for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)) if (x + dx, y + dy) in out)
            if n <= 1:
                out.discard((x, y))
    return out


def shade_skin_mask(
    mask: set[tuple[int, int]],
    pal: FrogPalette,
    light_cx: float,
    light_cy: float,
    radius: float,
    top_highlight_y: int | None = None,
) -> Image.Image:
    """Render skin mask with CONTINUOUS 1px dark outer outline + directional hue-shifted ramp."""
    im = blank()
    px = im.load()

    # Continuous 1px dark outline around entire exterior silhouette (crisp on Dark & Light themes)
    for x, y in mask:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nb = (x + dx, y + dy)
            if nb not in mask and 0 <= nb[0] < W and 0 <= nb[1] < H:
                px[nb[0], nb[1]] = pal.outline_dark

    max_y = max((y for _, y in mask), default=H - 1)
    max_x = max((x for x, _ in mask), default=W - 1)
    for x, y in mask:
        lx = (x - light_cx) / max(1.0, radius)
        ly = (y - light_cy) / max(1.0, radius)
        d = math.sqrt(lx * lx + ly * ly)
        is_bottom_edge = (x, y + 1) not in mask or (x, y + 2) not in mask
        is_right_edge = (x + 1, y) not in mask
        is_top_edge = (x, y - 1) not in mask

        if is_bottom_edge and y >= max_y - 3:
            col = pal.skin_deep
        elif d < 0.42 or (top_highlight_y is not None and y <= top_highlight_y and is_top_edge):
            col = pal.skin_hi
        elif d < 0.86:
            col = pal.skin_base
        elif d < 1.18:
            col = pal.skin_mid
        elif is_right_edge and x >= max_x - 2:
            col = pal.skin_shade
        else:
            col = pal.skin_shade if y < max_y - 4 else pal.skin_deep
        px[x, y] = col

    return im


def draw_belly(
    im: Image.Image,
    belly_mask: set[tuple[int, int]],
    body_mask: set[tuple[int, int]],
    pal: FrogPalette,
    with_navel: bool = False,
) -> None:
    px = im.load()
    clipped = belly_mask & body_mask
    if not clipped:
        return
    min_x = min(x for x, _ in clipped)
    max_x = max(x for x, _ in clipped)
    min_y = min(y for _, y in clipped)
    max_y = max(y for _, y in clipped)
    cx = (min_x + max_x) / 2.0
    cy = (min_y + max_y) / 2.0

    for x, y in clipped:
        bot_border = (x, y + 1) not in clipped
        side_right = (x + 1, y) not in clipped and x > cx
        if bot_border or y >= max_y - 1 or side_right:
            px[x, y] = pal.belly_shade
        elif (x - (cx - 2.5)) ** 2 + (y - (min_y + 3)) ** 2 <= (max_x - min_x) * 1.6:
            px[x, y] = pal.belly_hi
        else:
            px[x, y] = pal.belly_base

    if with_navel:
        nx = int(round(cx))
        ny = int(round(cy)) + 2
        if (nx, ny) in clipped:
            px[nx, ny] = pal.belly_shade
            if (nx + 1, ny) in clipped:
                px[nx + 1, ny] = pal.belly_shade


def draw_contact_shadow(cx: int, y: int, rx: int, ry: int, pal: FrogPalette) -> Image.Image:
    im = blank()
    px = im.load()
    for yy in range(max(0, y - ry), min(H, y + ry + 1)):
        for xx in range(max(0, cx - rx), min(W, cx + rx + 1)):
            dx = (xx - cx) / max(1, rx)
            dy = (yy - y) / max(1, ry)
            if dx * dx + dy * dy <= 1.0:
                px[xx, yy] = pal.shadow
    return im


def draw_kawaii_eye(
    im: Image.Image,
    cx: int,
    cy: int,
    rx: int,
    ry: int,
    pal: FrogPalette,
    expr: str,
    classic_sclera: bool = False,
    curious_raised: bool = False,
) -> None:
    """Draw adorable non-bug-eyed pixel eyes.

    - classic_sclera=True (V01, V04, V07): V00-style clear white eye with sweet capsule pupil
      positioned slightly inward so generous white sclera stays visible (never a thin 1px ring!).
    - classic_sclera=False (V02, V03, V06, V08): Kirby/Sanrio-style glossy dark eye with
      2x2 primary white catchlight + 1x1 secondary sparkle — super cute in 1x!
    """
    px = im.load()
    ey = cy - (1 if (expr == "curious" and curious_raised) else 0)

    if expr == "happy":
        # Thick cute ^ happy eye arc
        for dx in range(-rx, rx + 1):
            dy = int(round((dx * dx) / max(1.5, rx * 1.4))) - 1
            x, y = cx + dx, ey + dy
            if 0 <= x < W and 0 <= y < H:
                px[x, y] = pal.outline_dark
                if abs(dx) < rx and y + 1 < H:
                    px[x, y + 1] = pal.outline_dark
        return

    if expr == "sleepy":
        # Peaceful curved U closed sleeping eye
        for dx in range(-rx, rx + 1):
            dy = 1 - int(round((dx * dx) / max(1.8, rx * 1.5)))
            x, y = cx + dx, ey + dy
            if 0 <= x < W and 0 <= y < H:
                px[x, y] = pal.outline_dark
                if abs(dx) < rx and y + 1 < H:
                    px[x, y + 1] = pal.outline_dark
        return

    if classic_sclera:
        # Classic frog eye (white sclera with cute dark capsule pupil & catchlight)
        sclera: set[tuple[int, int]] = set()
        for yy in range(ey - ry, ey + ry + 1):
            for xx in range(cx - rx, cx + rx + 1):
                dx = (xx - cx) / max(0.8, rx + 0.35)
                dy = (yy - ey) / max(0.8, ry + 0.35)
                if dx * dx + dy * dy <= 1.0:
                    sclera.add((xx, yy))
        for x, y in sclera:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nb = (x + dx, y + dy)
                if nb not in sclera and 0 <= nb[0] < W and 0 <= nb[1] < H:
                    px[nb[0], nb[1]] = pal.outline_dark
        for x, y in sclera:
            px[x, y] = pal.eye_shade if y == ey + ry else pal.eye_white

        # Sweet smaller capsule pupil leaving generous white sclera visible!
        p_off_x = 1 if expr == "curious" else (0 if cx < 32 else 0)
        p_off_y = -1 if expr == "curious" else 0
        prx = max(1, rx - 2) if rx >= 3 else 1
        pry = max(1, ry - 1) if ry >= 3 else 1
        for yy in range(ey + p_off_y - pry, ey + p_off_y + pry + 1):
            for xx in range(cx + p_off_x - prx, cx + p_off_x + prx + 1):
                if (xx, yy) in sclera:
                    px[xx, yy] = pal.pupil
        # Crisp top-left catchlight
        clx, cly = cx + p_off_x - prx, ey + p_off_y - pry
        if (clx, cly) in sclera:
            px[clx, cly] = pal.catchlight
        return

    # Kawaii glossy dark eye (Kirby/Tamagotchi-modern style — zero scary white ring!)
    erx = rx
    ery = ry + (1 if expr == "curious" and curious_raised else 0)
    eye_mask: set[tuple[int, int]] = set()
    for yy in range(ey - ery, ey + ery + 1):
        for xx in range(cx - erx, cx + erx + 1):
            dx = (xx - cx) / max(0.8, erx + 0.25)
            dy = (yy - ey) / max(0.8, ery + 0.25)
            if dx * dx + dy * dy <= 1.0:
                eye_mask.add((xx, yy))
    for x, y in eye_mask:
        px[x, y] = pal.pupil
    # Main 2x2 white catchlight at top-left
    hx = cx - max(1, erx - 2)
    hy = ey - max(1, ery - 2)
    for dy in (0, 1):
        for dx in (0, 1):
            if (hx + dx, hy + dy) in eye_mask:
                px[hx + dx, hy + dy] = pal.catchlight
    # Secondary 1px lower-right gleam
    gx = cx + max(1, erx - 1)
    gy = ey + max(1, ery - 1)
    if (gx, gy) in eye_mask:
        px[gx, gy] = pal.eye_shade


def draw_mouth(
    im: Image.Image,
    cx: int,
    cy: int,
    pal: FrogPalette,
    expr: str,
    width: int = 3,
) -> None:
    px = im.load()
    if expr == "neutral":
        # Gentle cute 'v' / cat-frog smile
        for dx in range(-width, width + 1):
            dy = 1 if abs(dx) < width else 0
            if width >= 4 and abs(dx) <= 1:
                dy = 2
            px[cx + dx, cy + dy] = pal.outline_dark
    elif expr == "happy":
        # Joyful open D-smile with pink tongue
        for dx in range(-width, width + 1):
            px[cx + dx, cy] = pal.outline_dark
        for dy in range(1, 5):
            w_row = max(1, width - (dy - 1))
            for dx in range(-w_row, w_row + 1):
                if abs(dx) == w_row or dy == 4:
                    px[cx + dx, cy + dy] = pal.outline_dark
                else:
                    px[cx + dx, cy + dy] = pal.tongue if dy >= 2 else pal.mouth_dark
    elif expr == "sleepy":
        # Soft little relaxed line / breathing 'u'
        px[cx - 2, cy + 1] = pal.outline_dark
        px[cx - 1, cy + 2] = pal.outline_dark
        px[cx, cy + 2] = pal.outline_dark
        px[cx + 1, cy + 2] = pal.outline_dark
        px[cx + 2, cy + 1] = pal.outline_dark
    elif expr == "curious":
        # Clear legible open "o" surprised mouth (visible even at 1x!)
        for dy in range(0, 5):
            for dx in range(-2, 3):
                if abs(dx) == 2 and dy in (0, 4):
                    continue
                if abs(dx) == 2 or dy in (0, 4):
                    px[cx + dx, cy + dy] = pal.outline_dark
                else:
                    px[cx + dx, cy + dy] = pal.tongue if dy == 3 else pal.mouth_dark


def draw_cheeks(im: Image.Image, lx: int, rx: int, y: int, pal: FrogPalette, size: int = 3) -> None:
    px = im.load()
    for base_x in (lx, rx):
        for dx in range(size):
            px[base_x + dx, y] = pal.cheek
            if size >= 3 and dx == 1:
                px[base_x + dx, y + 1] = pal.cheek


def draw_outlined_glyph(
    im: Image.Image,
    pts: list[tuple[int, int]],
    x0: int,
    y0: int,
    fill: tuple[int, int, int, int],
    outline: tuple[int, int, int, int],
) -> None:
    px = im.load()
    s = {(x0 + dx, y0 + dy) for dx, dy in pts if 1 <= x0 + dx < W - 1 and 1 <= y0 + dy < H - 1}
    for x, y in s:
        for ox, oy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nb = (x + ox, y + oy)
            if nb not in s and 0 <= nb[0] < W and 0 <= nb[1] < H:
                px[nb[0], nb[1]] = outline
    for x, y in s:
        px[x, y] = fill


def draw_sleep_zzz(im: Image.Image, x0: int, y0: int) -> None:
    z_small = [(0, 0), (1, 0), (2, 0), (1, 1), (0, 2), (1, 2), (2, 2)]
    z_big = [(4, -5), (5, -5), (6, -5), (7, -5), (6, -4), (5, -3), (4, -2), (5, -2), (6, -2), (7, -2)]
    draw_outlined_glyph(im, z_small + z_big, x0, y0, ZZZ_FILL, ZZZ_OUTLINE)


def draw_curious_qmark(im: Image.Image, x0: int, y0: int) -> None:
    q_pts = [
        (1, 0), (2, 0), (3, 0),
        (0, 1), (4, 1),
        (4, 2),
        (3, 3), (2, 3),
        (2, 4),
        (2, 6),
    ]
    draw_outlined_glyph(im, q_pts, x0, y0, QMARK_FILL, QMARK_OUTLINE)


# ---------------------------------------------------------------------------
# Concept Renderers (Refined Iteration 2)
# ---------------------------------------------------------------------------

def render_v01_original_refined() -> dict[str, list[Image.Image]]:
    """V01: Faithful evolution of V00 — exact chubby proportions of legacy V00, 100% clean symmetrical arms & belly."""
    pal = PALETTES["v01_original_refined"]
    out: dict[str, list[Image.Image]] = {}

    for expr in EXPRESSIONS:
        y_off = 1 if expr == "sleepy" else (-1 if expr == "happy" else 0)
        body_mask: set[tuple[int, int]] = set()
        # Faithful V00 wide rounded head + big eye domes
        fill_ellipse(body_mask, 32, 23 + y_off, 16.5, 9.8)
        fill_ellipse(body_mask, 22, 15 + y_off, 5.8, 5.5)
        fill_ellipse(body_mask, 42, 15 + y_off, 5.8, 5.5)
        # Faithful V00 chubby wide belly-torso
        fill_ellipse(body_mask, 32, 41 + y_off, 16.2, 12.2)
        # Clean symmetrical cute frog arms (no left-arm artifact!)
        if expr == "happy":
            fill_ellipse(body_mask, 13, 33 + y_off, 4.8, 3.8)
            fill_ellipse(body_mask, 51, 33 + y_off, 4.8, 3.8)
        elif expr == "curious":
            fill_ellipse(body_mask, 14, 41 + y_off, 4.0, 6.2)
            fill_ellipse(body_mask, 50, 35 + y_off, 4.6, 3.8)
        else:
            fill_ellipse(body_mask, 14, 41 + y_off, 4.0, 6.8)
            fill_ellipse(body_mask, 50, 41 + y_off, 4.0, 6.8)
        # Compact V00 feet right underneath the belly
        fill_ellipse(body_mask, 23, 54, 5.4, 2.8)
        fill_ellipse(body_mask, 41, 54, 5.4, 2.8)
        body_mask = remove_single_pixel_spurs(body_mask)

        belly_mask: set[tuple[int, int]] = set()
        fill_ellipse(belly_mask, 32, 42 + y_off, 12.4, 9.5)

        sh = draw_contact_shadow(32, GROUND_Y, 17, 3, pal)
        body = shade_skin_mask(body_mask, pal, light_cx=24, light_cy=16 + y_off, radius=24, top_highlight_y=14 + y_off)
        belly = blank()
        draw_belly(belly, belly_mask, body_mask, pal, with_navel=True)
        face = blank()
        draw_kawaii_eye(face, 22, 17 + y_off, 4, 4, pal, expr, classic_sclera=True, curious_raised=False)
        draw_kawaii_eye(face, 42, 17 + y_off, 4, 4, pal, expr, classic_sclera=True, curious_raised=True)
        draw_mouth(face, 32, 25 + y_off, pal, expr, width=3)
        draw_cheeks(face, 16, 45, 25 + y_off, pal, size=3 if expr == "happy" else 2)
        details = blank()
        if expr == "sleepy":
            draw_sleep_zzz(details, 50, 12)
        elif expr == "curious":
            draw_curious_qmark(details, 52, 9)
        out[expr] = [sh, body, belly, face, details]
    return out


def render_v02_round() -> dict[str, list[Image.Image]]:
    """V02: Ultra-round Mochi frog — seamless squishy sphere, cute tucked front paws, centered nicely."""
    pal = PALETTES["v02_round"]
    out: dict[str, list[Image.Image]] = {}

    for expr in EXPRESSIONS:
        y_off = 1 if expr == "sleepy" else (-2 if expr == "happy" else 0)
        body_mask: set[tuple[int, int]] = set()
        # Slightly taller squishy mochi dome so it fills the dashboard circle cleanly
        fill_ellipse(body_mask, 32, 36 + y_off, 19.5, 17.0)
        # Smooth rounded eye mounds integrated into top
        fill_ellipse(body_mask, 22, 21 + y_off, 6.2, 6.0)
        fill_ellipse(body_mask, 42, 21 + y_off, 6.2, 6.0)
        # Raised cute nubby arms only in happy/curious; otherwise smoothly tucked in silhouette!
        if expr == "happy":
            fill_ellipse(body_mask, 11, 31 + y_off, 4.5, 3.6)
            fill_ellipse(body_mask, 53, 31 + y_off, 4.5, 3.6)
        elif expr == "curious":
            fill_ellipse(body_mask, 52, 32 + y_off, 4.2, 3.4)
        # Cute stubby little feet underneath
        fill_ellipse(body_mask, 23, 54, 5.2, 2.8)
        fill_ellipse(body_mask, 41, 54, 5.2, 2.8)
        body_mask = remove_single_pixel_spurs(body_mask)

        belly_mask: set[tuple[int, int]] = set()
        fill_ellipse(belly_mask, 32, 41 + y_off, 13.5, 10.5)

        sh = draw_contact_shadow(32, GROUND_Y, 19, 3, pal)
        body = shade_skin_mask(body_mask, pal, light_cx=24, light_cy=22 + y_off, radius=25, top_highlight_y=19 + y_off)
        belly = blank()
        draw_belly(belly, belly_mask, body_mask, pal, with_navel=False)
        # Cute subtle tucked front paws hugging the belly in neutral/sleepy
        if expr in ("neutral", "sleepy"):
            bpx = belly.load()
            for pcx in (19, 45):
                for dy in range(-2, 3):
                    for dx in range(-2, 3):
                        if dx * dx + dy * dy <= 4:
                            bpx[pcx + dx, 41 + y_off + dy] = pal.skin_base
                        elif dx * dx + dy * dy <= 7:
                            bpx[pcx + dx, 41 + y_off + dy] = pal.outline_soft

        face = blank()
        draw_kawaii_eye(face, 22, 23 + y_off, 3, 4, pal, expr, classic_sclera=False, curious_raised=False)
        draw_kawaii_eye(face, 42, 23 + y_off, 3, 4, pal, expr, classic_sclera=False, curious_raised=True)
        draw_mouth(face, 32, 28 + y_off, pal, expr, width=3)
        draw_cheeks(face, 14, 47, 29 + y_off, pal, size=3)
        details = blank()
        if expr == "sleepy":
            draw_sleep_zzz(details, 50, 13)
        elif expr == "curious":
            draw_curious_qmark(details, 52, 10)
        out[expr] = [sh, body, belly, face, details]
    return out


def render_v03_chibi() -> dict[str, list[Image.Image]]:
    """V03: Chibi Frog — unmistakably frog (wide frog mouth/cheeks + prominent frog eye domes, wider chubby body W/H ~0.88)."""
    pal = PALETTES["v03_chibi"]
    out: dict[str, list[Image.Image]] = {}

    for expr in EXPRESSIONS:
        y_off = 1 if expr == "sleepy" else (-1 if expr == "happy" else 0)
        body_mask: set[tuple[int, int]] = set()
        # Wide chibi frog head (wider oval than bear head) + distinct frog eye bumps
        fill_ellipse(body_mask, 32, 26 + y_off, 19.5, 11.2)
        fill_ellipse(body_mask, 22, 15 + y_off, 6.2, 5.5)
        fill_ellipse(body_mask, 42, 15 + y_off, 6.2, 5.5)
        # Chubbier compact chibi body (no thin bear neck!)
        fill_ellipse(body_mask, 32, 43 + y_off, 15.2, 10.8)
        # Little expressive chibi arms
        if expr == "happy":
            fill_ellipse(body_mask, 14, 36 + y_off, 4.6, 3.6)
            fill_ellipse(body_mask, 50, 36 + y_off, 4.6, 3.6)
        elif expr == "curious":
            fill_ellipse(body_mask, 16, 43 + y_off, 3.8, 4.6)
            fill_ellipse(body_mask, 49, 37 + y_off, 4.4, 3.4)
        else:
            fill_ellipse(body_mask, 16, 43 + y_off, 3.8, 5.2)
            fill_ellipse(body_mask, 48, 43 + y_off, 3.8, 5.2)
        # Compact webbed frog feet
        fill_ellipse(body_mask, 24, 54, 5.0, 2.8)
        fill_ellipse(body_mask, 40, 54, 5.0, 2.8)
        body_mask = remove_single_pixel_spurs(body_mask)

        belly_mask: set[tuple[int, int]] = set()
        fill_ellipse(belly_mask, 32, 44 + y_off, 10.8, 7.8)

        sh = draw_contact_shadow(32, GROUND_Y, 16, 3, pal)
        body = shade_skin_mask(body_mask, pal, light_cx=23, light_cy=16 + y_off, radius=24, top_highlight_y=14 + y_off)
        belly = blank()
        draw_belly(belly, belly_mask, body_mask, pal, with_navel=False)
        face = blank()
        draw_kawaii_eye(face, 22, 19 + y_off, 4, 4, pal, expr, classic_sclera=False, curious_raised=False)
        draw_kawaii_eye(face, 42, 19 + y_off, 4, 4, pal, expr, classic_sclera=False, curious_raised=True)
        draw_mouth(face, 32, 27 + y_off, pal, expr, width=3)
        draw_cheeks(face, 14, 47, 27 + y_off, pal, size=3)
        details = blank()
        if expr == "sleepy":
            draw_sleep_zzz(details, 51, 10)
        elif expr == "curious":
            draw_curious_qmark(details, 52, 8)
        out[expr] = [sh, body, belly, face, details]
    return out


def render_v04_seated() -> dict[str, list[Image.Image]]:
    """V04: Natural seated frog — clearly separated bright front paws, shaded folded thighs, relaxed posture."""
    pal = PALETTES["v04_seated"]
    out: dict[str, list[Image.Image]] = {}

    for expr in EXPRESSIONS:
        y_off = 1 if expr == "sleepy" else (-1 if expr == "happy" else 0)
        body_mask: set[tuple[int, int]] = set()
        # Seated wide torso
        fill_ellipse(body_mask, 32, 42 + y_off, 15.0, 12.2)
        # Folded hind thighs on sides
        fill_ellipse(body_mask, 16, 46 + y_off, 7.0, 8.0)
        fill_ellipse(body_mask, 48, 46 + y_off, 7.0, 8.0)
        # Wide frog hind feet
        fill_ellipse(body_mask, 14, 54, 5.8, 2.5)
        fill_ellipse(body_mask, 50, 54, 5.8, 2.5)
        # Cozy wide head
        fill_ellipse(body_mask, 32, 28 + y_off, 16.0, 10.0)
        fill_ellipse(body_mask, 23, 19 + y_off, 5.6, 5.2)
        fill_ellipse(body_mask, 41, 19 + y_off, 5.6, 5.2)
        # In happy, raises front paws joyfully!
        if expr == "happy":
            fill_ellipse(body_mask, 13, 31 + y_off, 4.5, 3.6)
            fill_ellipse(body_mask, 51, 31 + y_off, 4.5, 3.6)
        body_mask = remove_single_pixel_spurs(body_mask)

        belly_mask: set[tuple[int, int]] = set()
        fill_ellipse(belly_mask, 32, 44 + y_off, 10.2, 8.8)

        sh = draw_contact_shadow(32, GROUND_Y, 23, 3, pal)
        body = shade_skin_mask(body_mask, pal, light_cx=24, light_cy=20 + y_off, radius=25, top_highlight_y=17 + y_off)
        belly = blank()
        draw_belly(belly, belly_mask, body_mask, pal, with_navel=False)

        # Clearly draw bright outlined front paws resting in front (high contrast vs dark folded thighs!)
        if expr != "happy":
            paw_mask: set[tuple[int, int]] = set()
            fill_ellipse(paw_mask, 24, 51 + y_off, 3.2, 4.5)
            fill_ellipse(paw_mask, 40, 51 + y_off, 3.2, 4.5)
            bpx = belly.load()
            for x, y in paw_mask:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nb = (x + dx, y + dy)
                    if nb not in paw_mask and 0 <= nb[0] < W and 0 <= nb[1] < H:
                        bpx[nb[0], nb[1]] = pal.outline_dark
            for x, y in paw_mask:
                bpx[x, y] = pal.skin_hi if y <= 49 + y_off else pal.skin_base

        face = blank()
        draw_kawaii_eye(face, 23, 20 + y_off, 3, 4, pal, expr, classic_sclera=True, curious_raised=False)
        draw_kawaii_eye(face, 41, 20 + y_off, 3, 4, pal, expr, classic_sclera=True, curious_raised=True)
        draw_mouth(face, 32, 28 + y_off, pal, expr, width=4)
        draw_cheeks(face, 17, 44, 28 + y_off, pal, size=3)
        details = blank()
        if expr == "sleepy":
            draw_sleep_zzz(details, 50, 12)
        elif expr == "curious":
            draw_curious_qmark(details, 52, 10)
        out[expr] = [sh, body, belly, face, details]
    return out


def render_v05_tamagotchi() -> dict[str, list[Image.Image]]:
    """V05: Classic Virtual Pet — pure 32x32 chunky pixels (ZERO 1x1 mixels!), full continuous outline, bright eye catchlights."""
    pal = PALETTES["v05_tamagotchi"]

    def make_32(expr: str) -> list[Image.Image]:
        y_off = 1 if expr == "sleepy" else (-1 if expr == "happy" else 0)
        mask: set[tuple[int, int]] = set()
        # Clean rounded bean-frog body on 32x32 grid
        for y in range(7, 27):
            for x in range(5, 27):
                dx = (x - 15.5) / 9.0
                dy = (y - (18.5 + y_off)) / 7.8
                if dx * dx + dy * dy <= 1.0:
                    mask.add((x, y))
        # Clean rounded eye domes (radius 2.8 -> NO 1px spurs on top!)
        for cx in (11, 20):
            for y in range(6, 15):
                for x in range(cx - 3, cx + 4):
                    if (x - cx) ** 2 + (y - (10 + y_off)) ** 2 <= 8.0:
                        mask.add((x, y))
        # Cute chunky arms (raised in happy!)
        if expr == "happy":
            for y in range(13 + y_off, 17 + y_off):
                mask.add((5, y))
                mask.add((6, y))
                mask.add((25, y))
                mask.add((26, y))
        else:
            for y in range(18 + y_off, 23 + y_off):
                mask.add((5, y))
                mask.add((6, y))
                mask.add((25, y))
                mask.add((26, y))
        # Stubby feet
        for x in (10, 11, 12, 13, 18, 19, 20, 21):
            mask.add((x, 26))
            mask.add((x, 27))

        # Remove any single-pixel spurs on the 32x32 grid BEFORE outlining -> zero mixels!
        clean = set(mask)
        for x, y in list(clean):
            n = sum(1 for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)) if (x + dx, y + dy) in clean)
            if n <= 1:
                clean.discard((x, y))
        mask = clean

        body32 = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
        px = body32.load()
        # Continuous 1px (2px @64) dark outline everywhere including top of head!
        for x, y in mask:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nb = (x + dx, y + dy)
                if nb not in mask and 0 <= nb[0] < 32 and 0 <= nb[1] < 32:
                    px[nb[0], nb[1]] = pal.outline_dark
        for x, y in mask:
            if y <= 11 + y_off and x < 17:
                px[x, y] = pal.skin_hi
            elif y >= 24 or x >= 22:
                px[x, y] = pal.skin_shade
            else:
                px[x, y] = pal.skin_base

        belly32 = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
        bpx = belly32.load()
        for y in range(18, 26):
            for x in range(10, 22):
                if (x, y) in mask and ((x - 15.5) / 5.4) ** 2 + ((y - (21.5 + y_off)) / 3.8) ** 2 <= 1.0:
                    bpx[x, y] = pal.belly_hi if y <= 20 + y_off else pal.belly_base

        face32 = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
        fpx = face32.load()
        ey = 11 + y_off
        for ex in (11, 20):
            if expr == "neutral":
                # Cute glossy 3x3 eye with bright white top-left catchlight!
                for dy in (-1, 0, 1):
                    for dx in (-1, 0, 1):
                        fpx[ex + dx, ey + dy] = pal.pupil
                fpx[ex - 1, ey - 1] = pal.catchlight
            elif expr == "happy":
                fpx[ex - 1, ey] = pal.outline_dark
                fpx[ex, ey - 1] = pal.outline_dark
                fpx[ex + 1, ey] = pal.outline_dark
            elif expr == "sleepy":
                fpx[ex - 1, ey] = pal.outline_dark
                fpx[ex, ey + 1] = pal.outline_dark
                fpx[ex + 1, ey] = pal.outline_dark
            elif expr == "curious":
                for dy in (-1, 0, 1):
                    for dx in (-1, 0, 1):
                        fpx[ex + dx, ey + dy] = pal.eye_white
                fpx[ex + 1, ey] = pal.pupil
                fpx[ex, ey] = pal.pupil
                fpx[ex, ey - 1] = pal.pupil

        my = 15 + y_off
        if expr == "neutral":
            fpx[14, my] = pal.outline_dark
            fpx[15, my + 1] = pal.outline_dark
            fpx[16, my + 1] = pal.outline_dark
            fpx[17, my] = pal.outline_dark
        elif expr == "happy":
            for x in (14, 15, 16, 17):
                fpx[x, my] = pal.outline_dark
            fpx[14, my + 1] = pal.outline_dark
            fpx[15, my + 1] = pal.tongue
            fpx[16, my + 1] = pal.tongue
            fpx[17, my + 1] = pal.outline_dark
            fpx[15, my + 2] = pal.outline_dark
            fpx[16, my + 2] = pal.outline_dark
        elif expr == "sleepy":
            fpx[15, my + 1] = pal.outline_dark
            fpx[16, my + 1] = pal.outline_dark
        elif expr == "curious":
            fpx[15, my] = pal.outline_dark
            fpx[16, my] = pal.outline_dark
            fpx[14, my + 1] = pal.outline_dark
            fpx[15, my + 1] = pal.mouth_dark
            fpx[16, my + 1] = pal.mouth_dark
            fpx[17, my + 1] = pal.outline_dark
            fpx[15, my + 2] = pal.outline_dark
            fpx[16, my + 2] = pal.outline_dark

        fpx[8, my] = pal.cheek
        fpx[9, my] = pal.cheek
        fpx[22, my] = pal.cheek
        fpx[23, my] = pal.cheek

        det32 = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
        dpx = det32.load()
        if expr == "sleepy":
            for x, y in ((25, 5), (26, 5), (27, 5), (26, 6), (25, 7), (26, 7), (27, 7)):
                dpx[x, y] = ZZZ_FILL
        elif expr == "curious":
            for x, y in ((25, 4), (26, 4), (27, 5), (26, 6), (26, 8)):
                dpx[x, y] = QMARK_FILL

        sh32 = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
        spx = sh32.load()
        for x in range(8, 24):
            spx[x, 28] = pal.shadow
            if 10 <= x <= 21:
                spx[x, 29] = pal.shadow

        return [
            layer.resize((W, H), Image.Resampling.NEAREST)
            for layer in (sh32, body32, belly32, face32, det32)
        ]

    return {expr: make_32(expr) for expr in EXPRESSIONS}


def render_v06_cozy() -> dict[str, list[Image.Image]]:
    """V06: Cozy soft organic pear-shaped frog — refreshed warm garden green & cream belly, crisp outline, clean belly."""
    pal = PALETTES["v06_cozy"]
    out: dict[str, list[Image.Image]] = {}

    for expr in EXPRESSIONS:
        y_off = 1 if expr == "sleepy" else (-1 if expr == "happy" else 0)
        body_mask: set[tuple[int, int]] = set()
        fill_ellipse(body_mask, 32, 41 + y_off, 17.2, 13.8)
        fill_ellipse(body_mask, 32, 28 + y_off, 15.6, 10.6)
        fill_ellipse(body_mask, 23, 19 + y_off, 5.6, 5.2)
        fill_ellipse(body_mask, 41, 19 + y_off, 5.6, 5.2)
        if expr == "happy":
            fill_ellipse(body_mask, 13, 33 + y_off, 4.6, 3.6)
            fill_ellipse(body_mask, 51, 33 + y_off, 4.6, 3.6)
        elif expr == "curious":
            fill_ellipse(body_mask, 50, 34 + y_off, 4.4, 3.6)
        fill_ellipse(body_mask, 24, 54, 5.0, 2.8)
        fill_ellipse(body_mask, 40, 54, 5.0, 2.8)
        body_mask = remove_single_pixel_spurs(body_mask)

        belly_mask: set[tuple[int, int]] = set()
        fill_ellipse(belly_mask, 32, 42 + y_off, 12.2, 9.8)

        sh = draw_contact_shadow(32, GROUND_Y, 18, 3, pal)
        body = shade_skin_mask(body_mask, pal, light_cx=23, light_cy=20 + y_off, radius=26, top_highlight_y=17 + y_off)
        belly = blank()
        draw_belly(belly, belly_mask, body_mask, pal, with_navel=False)
        # Cute tucked cozy paws resting gently on front sides (no "handle" bumps!)
        if expr in ("neutral", "sleepy"):
            bpx = belly.load()
            for pcx in (19, 45):
                for dy in range(-2, 3):
                    for dx in range(-2, 3):
                        if dx * dx + dy * dy <= 4:
                            bpx[pcx + dx, 41 + y_off + dy] = pal.skin_base
                        elif dx * dx + dy * dy <= 7:
                            bpx[pcx + dx, 41 + y_off + dy] = pal.outline_soft

        face = blank()
        draw_kawaii_eye(face, 23, 21 + y_off, 3, 4, pal, expr, classic_sclera=False, curious_raised=False)
        draw_kawaii_eye(face, 41, 21 + y_off, 3, 4, pal, expr, classic_sclera=False, curious_raised=True)
        draw_mouth(face, 32, 28 + y_off, pal, expr, width=3)
        draw_cheeks(face, 16, 45, 28 + y_off, pal, size=3)
        details = blank()
        if expr == "sleepy":
            draw_sleep_zzz(details, 50, 12)
        elif expr == "curious":
            draw_curious_qmark(details, 52, 10)
        out[expr] = [sh, body, belly, face, details]
    return out


def render_v07_current_refined() -> dict[str, list[Image.Image]]:
    """V07: Evolved current version — chubbier compact silhouette, sweet classic frog eyes, clean belly, crisp outline."""
    pal = PALETTES["v07_current_refined"]
    out: dict[str, list[Image.Image]] = {}

    for expr in EXPRESSIONS:
        y_off = 1 if expr == "sleepy" else (-1 if expr == "happy" else 0)
        body_mask: set[tuple[int, int]] = set()
        fill_ellipse(body_mask, 32, 26 + y_off, 17.0, 9.8)
        fill_ellipse(body_mask, 22, 17 + y_off, 5.8, 5.5)
        fill_ellipse(body_mask, 42, 17 + y_off, 5.8, 5.5)
        fill_ellipse(body_mask, 32, 42 + y_off, 16.0, 11.6)
        # Organic soft arms curving gently down/up (no flipper nubs!)
        if expr == "happy":
            fill_ellipse(body_mask, 13, 33 + y_off, 4.8, 3.8)
            fill_ellipse(body_mask, 51, 33 + y_off, 4.8, 3.8)
        elif expr == "curious":
            fill_ellipse(body_mask, 15, 41 + y_off, 3.8, 6.2)
            fill_ellipse(body_mask, 50, 34 + y_off, 4.6, 3.6)
        else:
            fill_ellipse(body_mask, 15, 41 + y_off, 3.8, 6.4)
            fill_ellipse(body_mask, 49, 41 + y_off, 3.8, 6.4)
        fill_ellipse(body_mask, 24, 54, 5.2, 2.8)
        fill_ellipse(body_mask, 40, 54, 5.2, 2.8)
        body_mask = remove_single_pixel_spurs(body_mask)

        belly_mask: set[tuple[int, int]] = set()
        fill_ellipse(belly_mask, 32, 43 + y_off, 11.8, 9.0)

        sh = draw_contact_shadow(32, GROUND_Y, 17, 3, pal)
        body = shade_skin_mask(body_mask, pal, light_cx=24, light_cy=18 + y_off, radius=24, top_highlight_y=15 + y_off)
        belly = blank()
        draw_belly(belly, belly_mask, body_mask, pal, with_navel=False)
        face = blank()
        draw_kawaii_eye(face, 22, 18 + y_off, 4, 4, pal, expr, classic_sclera=True, curious_raised=False)
        draw_kawaii_eye(face, 42, 18 + y_off, 4, 4, pal, expr, classic_sclera=True, curious_raised=True)
        draw_mouth(face, 32, 26 + y_off, pal, expr, width=3)
        draw_cheeks(face, 16, 45, 26 + y_off, pal, size=3)
        details = blank()
        if expr == "sleepy":
            draw_sleep_zzz(details, 50, 11)
        elif expr == "curious":
            draw_curious_qmark(details, 52, 9)
        out[expr] = [sh, body, belly, face, details]
    return out


def render_v08_creative() -> dict[str, list[Image.Image]]:
    """V08: Original creative Rain-Frog / Dewdrop Dome — fuller height, mint-lime frog palette, adorable puffy cheeks."""
    pal = PALETTES["v08_creative"]
    out: dict[str, list[Image.Image]] = {}

    for expr in EXPRESSIONS:
        y_off = 1 if expr == "sleepy" else (-2 if expr == "happy" else 0)
        body_mask: set[tuple[int, int]] = set()
        # Fuller rain-frog dome (47px tall so it frames beautifully in dashboard circle!)
        fill_ellipse(body_mask, 32, 39 + y_off, 19.5, 14.5)
        fill_ellipse(body_mask, 17, 38 + y_off, 6.2, 5.5)
        fill_ellipse(body_mask, 47, 38 + y_off, 6.2, 5.5)
        fill_ellipse(body_mask, 22, 24 + y_off, 6.4, 6.0)
        fill_ellipse(body_mask, 42, 24 + y_off, 6.4, 6.0)
        if expr == "happy":
            fill_ellipse(body_mask, 12, 32 + y_off, 4.2, 3.4)
            fill_ellipse(body_mask, 52, 32 + y_off, 4.2, 3.4)
        fill_ellipse(body_mask, 23, 54, 5.0, 2.8)
        fill_ellipse(body_mask, 41, 54, 5.0, 2.8)
        body_mask = remove_single_pixel_spurs(body_mask)

        belly_mask: set[tuple[int, int]] = set()
        fill_ellipse(belly_mask, 32, 43 + y_off, 13.0, 9.0)

        sh = draw_contact_shadow(32, GROUND_Y, 20, 3, pal)
        body = shade_skin_mask(body_mask, pal, light_cx=24, light_cy=24 + y_off, radius=24, top_highlight_y=21 + y_off)
        belly = blank()
        draw_belly(belly, belly_mask, body_mask, pal, with_navel=False)
        if expr != "happy":
            bpx = belly.load()
            for px_c in (21, 43):
                for dy in range(-2, 3):
                    for dx in range(-2, 3):
                        if dx * dx + dy * dy <= 4:
                            bpx[px_c + dx, 45 + y_off + dy] = pal.skin_base
                        elif dx * dx + dy * dy <= 7:
                            bpx[px_c + dx, 45 + y_off + dy] = pal.outline_soft

        face = blank()
        draw_kawaii_eye(face, 22, 25 + y_off, 4, 4, pal, expr, classic_sclera=False, curious_raised=False)
        draw_kawaii_eye(face, 42, 25 + y_off, 4, 4, pal, expr, classic_sclera=False, curious_raised=True)
        draw_mouth(face, 32, 32 + y_off, pal, expr, width=3)
        draw_cheeks(face, 14, 47, 34 + y_off, pal, size=3)
        details = blank()
        if expr == "sleepy":
            draw_sleep_zzz(details, 51, 15)
        elif expr == "curious":
            draw_curious_qmark(details, 52, 13)
        out[expr] = [sh, body, belly, face, details]
    return out


CONCEPT_SPECS = [
    ("v01_original_refined", "V01 — Original Refinado", "Evolucao fiel do Sapinho V00 preservando cabeca larga, olhos doces e barriga fofa", render_v01_original_refined),
    ("v02_round", "V02 — Redondinho (Mochi)", "Corpo esferico compacto estilo mochi, patinhas recolhidas e fofura maxima", render_v02_round),
    ("v03_chibi", "V03 — Chibi", "Cabeca larga de sapinho chibi, olhos brilhantes e corpinho compacto fofo", render_v03_chibi),
    ("v04_seated", "V04 — Sentado", "Postura natural de sapinho descansando com patas dianteiras claras e coxas dobradas", render_v04_seated),
    ("v05_tamagotchi", "V05 — Tamagotchi", "Grade pura 32x32 dobrada (zero mixels), contorno firme e alma de virtual pet", render_v05_tamagotchi),
    ("v06_cozy", "V06 — Cozy", "Silhueta pera organica macia, paleta verde-jardim e creme acolhedora", render_v06_cozy),
    ("v07_current_refined", "V07 — Atual Corrigido", "Base atual achatada e arredondada: olhos doces, cabeca larga e bracos organicos", render_v07_current_refined),
    ("v08_creative", "V08 — Gotinha (Autoral)", "Sapinho-chuva em domo fofo com bochechas macias e paleta menta-lima fresca", render_v08_creative),
]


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


def make_checkerboard(w: int, h: int, cell: int = 8) -> Image.Image:
    im = Image.new("RGBA", (w, h), (30, 35, 46, 255))
    d = ImageDraw.Draw(im)
    for y in range(0, h, cell):
        for x in range(0, w, cell):
            if ((x // cell) + (y // cell)) % 2 == 1:
                d.rectangle([x, y, x + cell - 1, y + cell - 1], fill=(38, 44, 58, 255))
    return im


def to_silhouette(im: Image.Image, fg: tuple[int, int, int, int] = (235, 244, 240, 255)) -> Image.Image:
    out = blank(*im.size)
    src = im.load()
    dst = out.load()
    for y in range(im.size[1]):
        for x in range(im.size[0]):
            if src[x, y][3] >= 128:
                dst[x, y] = fg
    return out


def composite_layers(layers: list[Image.Image]) -> Image.Image:
    out = blank()
    for lyr in layers:
        out.alpha_composite(lyr)
    return out


def center_in_circle_sprite(im: Image.Image, target_size: int = 96) -> Image.Image:
    """Scale 64x64 sprite nearest-neighbor and vertically center its visual bbox inside the avatar circle."""
    bbox = im.getbbox()
    if not bbox:
        return im.resize((target_size, target_size), Image.Resampling.NEAREST)
    # Keep integer-friendly visual framing without distorting aspect ratio
    up = im.resize((target_size, target_size), Image.Resampling.NEAREST)
    # Center vertically inside target_size canvas with gentle bottom weight
    ub = up.getbbox()
    if not ub:
        return up
    h_content = ub[3] - ub[1]
    desired_top = (target_size - h_content) // 2 + 2
    dy = desired_top - ub[1]
    out = Image.new("RGBA", (target_size, target_size), (0, 0, 0, 0))
    out.alpha_composite(up, (0, max(-10, min(10, dy))))
    return out


def generate_all() -> dict[str, dict[str, Image.Image]]:
    CONCEPTS_SRC.mkdir(parents=True, exist_ok=True)
    CONCEPTS_DOCS.mkdir(parents=True, exist_ok=True)

    # 1. Preserve V00 reference copy (sapo_frame_2 = open eyes neutral, sapo_frame_1 = blink!)
    v00_dir = CONCEPTS_SRC / "v00_original_reference"
    v00_dir.mkdir(parents=True, exist_ok=True)
    v00_idle = Image.open(LEGACY_DIR / "sapo_frame_2.png").convert("RGBA")
    v00_blink = Image.open(LEGACY_DIR / "sapo_frame_1.png").convert("RGBA")
    v00_happy = Image.open(LEGACY_DIR / "sapo_frame_3.png").convert("RGBA")
    v00_scratch = Image.open(LEGACY_DIR / "sapo_frame_5.png").convert("RGBA")
    v00_idle.save(v00_dir / "neutral_1x.png")
    v00_idle.resize((256, 256), Image.Resampling.NEAREST).save(v00_dir / "neutral_4x.png")
    v00_blink.save(v00_dir / "blink_1x.png")
    v00_happy.save(v00_dir / "happy_1x.png")
    v00_scratch.save(v00_dir / "scratch_1x.png")

    cur_sheet = Image.open(CURRENT_SHEET).convert("RGBA")
    cur_idle = cur_sheet.crop((0, 0, 64, 64))
    cur_happy = cur_sheet.crop((64 * 5, 64 * 2, 64 * 6, 64 * 3))

    rendered: dict[str, dict[str, Image.Image]] = {}
    for cid, title, summary, fn in CONCEPT_SPECS:
        cdir = CONCEPTS_SRC / cid
        cdir.mkdir(parents=True, exist_ok=True)
        pal = PALETTES[cid]
        expr_layers = fn()

        doc = AseDocument(
            width=W,
            height=H,
            layer_names=["shadow", "body", "belly", "face", "details"],
            palette=pal.entries(),
            tags=[
                FrameTag("neutral", 0, 0, (120, 220, 130), True),
                FrameTag("happy", 1, 1, (255, 210, 90), True),
                FrameTag("sleepy", 2, 2, (130, 160, 240), True),
                FrameTag("curious", 3, 3, (255, 140, 180), True),
            ],
        )

        rendered[cid] = {}
        for expr in EXPRESSIONS:
            layers = expr_layers[expr]
            doc.add_frame(400, layers)
            flat = composite_layers(layers)
            rendered[cid][expr] = flat
            flat.save(cdir / f"{expr}_1x.png")
            flat.resize((256, 256), Image.Resampling.NEAREST).save(cdir / f"{expr}_4x.png")

        (cdir / f"{cid}.ase").write_bytes(doc.to_bytes())
        export_gpl_palette(pal.entries(), pal.name, cdir / "palette.gpl")
        export_json_palette(pal.entries(), pal.name, cdir / "palette.json")

        bbox = rendered[cid]["neutral"].getbbox() or (0, 0, 0, 0)
        bw, bh = bbox[2] - bbox[0], bbox[3] - bbox[1]
        ratio = bw / bh if bh else 0.0
        (cdir / "DESIGN_CARD.md").write_text(
            f"# {title}\n\n"
            f"- **ID:** `{cid}`\n"
            f"- **Resumo:** {summary}\n"
            f"- **Canvas nativo:** `64x64` (âncora de chão `y={GROUND_Y}`)\n"
            f"- **Área útil (neutro):** `{bw}x{bh} px` (razão L/A `{ratio:.2f}`)\n"
            f"- **Paleta:** `{pal.name}` ({len(pal.entries())} cores com RGB565 em `palette.json`)\n"
            f"- **Arquivo editável:** `{cid}.ase` (5 camadas: `shadow`, `body`, `belly`, `face`, `details` · 4 tags de expressão)\n",
            encoding="utf-8",
        )

    build_timeline_sheet(v00_idle, v00_scratch, v00_happy, cur_idle, cur_happy)
    build_main_comparison_sheet(v00_idle, cur_idle, rendered)
    build_silhouette_sheet(v00_idle, cur_idle, rendered)
    build_expression_sheet(rendered)
    build_palette_sheet(v00_idle, cur_idle)
    build_dashboard_mockups(v00_idle, cur_idle, rendered)
    return rendered


def build_timeline_sheet(
    v00_idle: Image.Image,
    v00_scratch: Image.Image,
    v00_happy: Image.Image,
    cur_idle: Image.Image,
    cur_happy: Image.Image,
) -> None:
    font_h = load_bold_font(20)
    font_t = load_bold_font(14)
    font_s = load_font(12)
    items = [
        ("1. V00 Original (Mai/2026)", "sapo_frame_2 (45x51 · W/H 0.88)", v00_idle),
        ("2. V00 Cocar Barriga", "sapo_frame_5 (pixel branco preso)", v00_scratch),
        ("3. V00 Feliz", "sapo_frame_3 (boca aberta)", v00_happy),
        ("4. Atual v1.1 (Dez/2026)", "Idle (42x50 · W/H 0.84, mais alto)", cur_idle),
        ("5. Atual v1.1 Feliz", "Pet/Celebrate (mais fino/rigido)", cur_happy),
    ]
    cw, pad = 230, 24
    canvas = Image.new("RGBA", (pad * 2 + cw * len(items), 330), (15, 19, 28, 255))
    d = ImageDraw.Draw(canvas)
    d.text((pad, 18), "LINHA DO TEMPO VISUAL — SAPINHO (V00 ORIGINAL -> VERSAO ATUAL)", fill=(235, 245, 240, 255), font=font_h)
    for i, (t1, t2, im) in enumerate(items):
        x = pad + i * cw
        bg = make_checkerboard(192, 192, 12)
        canvas.paste(bg, (x + 16, 64))
        canvas.alpha_composite(im.resize((192, 192), Image.Resampling.NEAREST), (x + 16, 64))
        d.line([(x + 16, 64 + GROUND_Y * 3), (x + 208, 64 + GROUND_Y * 3)], fill=(120, 220, 140, 90), width=1)
        d.rectangle([x + 16, 64, x + 208, 256], outline=(70, 90, 110, 255), width=1)
        d.text((x + 16, 266), t1, fill=(235, 245, 240, 255), font=font_t)
        d.text((x + 16, 286), t2, fill=(155, 175, 190, 255), font=font_s)
    canvas.save(CONCEPTS_DOCS / "timeline_v00_vs_current.png")


def build_main_comparison_sheet(
    v00_idle: Image.Image,
    cur_idle: Image.Image,
    rendered: dict[str, dict[str, Image.Image]],
) -> None:
    font_h = load_bold_font(22)
    font_t = load_bold_font(15)
    font_s = load_font(12)

    cards = [
        ("V00 — Original (Controle)", "45x51 · W/H 0.88 · Referencia historica", v00_idle, (110, 195, 255, 255)),
        ("ATUAL — v1.1 Producao", "42x50 · W/H 0.84 · Mais alto/rigido", cur_idle, (255, 145, 130, 255)),
    ]
    for cid, title, _, _ in CONCEPT_SPECS:
        im = rendered[cid]["neutral"]
        b = im.getbbox() or (0, 0, 1, 1)
        bw, bh = b[2] - b[0], b[3] - b[1]
        cards.append((title, f"{bw}x{bh} · W/H {bw/bh:.2f}", im, (150, 240, 165, 255)))

    cols, rows = 5, 2
    card_w, card_h, pad = 286, 330, 24
    canvas = Image.new("RGBA", (pad * 2 + cols * card_w, 90 + rows * card_h + pad), (14, 18, 26, 255))
    d = ImageDraw.Draw(canvas)
    d.text((pad, 20), "TASKTASKER SAPINHO — FOLHA COMPARATIVA PRINCIPAL (REFINADA — V00, ATUAL E V01 a V08)", fill=(240, 248, 244, 255), font=font_h)
    d.text((pad, 50), "Escala 3x (192px) + miniatura 1x (64px) em Nearest-Neighbor | Linha = linha de chao padronizada (y=58)", fill=(160, 180, 195, 255), font=font_s)

    for idx, (title, sub, im, accent) in enumerate(cards):
        r, c = divmod(idx, cols)
        x = pad + c * card_w
        y = 84 + r * card_h
        d.rounded_rectangle([x + 6, y + 6, x + card_w - 6, y + card_h - 8], radius=12, fill=(22, 28, 40, 255), outline=(56, 70, 92, 255), width=1)
        bg = make_checkerboard(192, 192, 12)
        canvas.paste(bg, (x + 18, y + 20))
        canvas.alpha_composite(im.resize((192, 192), Image.Resampling.NEAREST), (x + 18, y + 20))
        d.line([(x + 18, y + 20 + GROUND_Y * 3), (x + 210, y + 20 + GROUND_Y * 3)], fill=(130, 220, 150, 110), width=1)
        bg1 = make_checkerboard(64, 64, 8)
        canvas.paste(bg1, (x + 214, y + 20))
        canvas.alpha_composite(im, (x + 214, y + 20))
        d.text((x + 236, y + 88), "1x", fill=(150, 170, 185, 255), font=font_s)

        d.text((x + 18, y + 224), title, fill=accent, font=font_t)
        d.text((x + 18, y + 248), sub, fill=(185, 200, 215, 255), font=font_s)

    canvas.save(CONCEPTS_DOCS / "mascot_comparison.png")


def build_silhouette_sheet(
    v00_idle: Image.Image,
    cur_idle: Image.Image,
    rendered: dict[str, dict[str, Image.Image]],
) -> None:
    font_h = load_bold_font(22)
    font_t = load_bold_font(14)
    font_s = load_font(12)
    items = [("V00 Original", v00_idle), ("Atual v1.1", cur_idle)] + [
        (title.split(" — ")[0] + " " + title.split(" — ")[1], rendered[cid]["neutral"])
        for cid, title, _, _ in CONCEPT_SPECS
    ]
    cols, rows = 5, 2
    cw, ch, pad = 240, 260, 24
    canvas = Image.new("RGBA", (pad * 2 + cols * cw, 88 + rows * ch + pad), (12, 15, 22, 255))
    d = ImageDraw.Draw(canvas)
    d.text((pad, 20), "FOLHA DE SILHUETAS MONOCROMATICAS (REFINADA) — PROPORCOES E LEITURA PURA", fill=(240, 248, 244, 255), font=font_h)
    d.text((pad, 50), "Sem cor/sombreamento: zero mixels, silhuetas limpas e comparacao direta de largura/altura", fill=(155, 175, 190, 255), font=font_s)
    for idx, (label, im) in enumerate(items):
        r, c = divmod(idx, cols)
        x = pad + c * cw
        y = 84 + r * ch
        d.rounded_rectangle([x + 6, y + 6, x + cw - 6, y + ch - 8], radius=10, fill=(22, 27, 38, 255), outline=(55, 68, 86, 255), width=1)
        sil = to_silhouette(im, (235, 244, 240, 255)).resize((192, 192), Image.Resampling.NEAREST)
        canvas.alpha_composite(sil, (x + 24, y + 18))
        d.line([(x + 24, y + 18 + GROUND_Y * 3), (x + 216, y + 18 + GROUND_Y * 3)], fill=(120, 220, 150, 90), width=1)
        d.text((x + 22, y + 218), label, fill=(220, 235, 230, 255), font=font_t)
    canvas.save(CONCEPTS_DOCS / "silhouette_comparison.png")


def build_expression_sheet(rendered: dict[str, dict[str, Image.Image]]) -> None:
    font_h = load_bold_font(22)
    font_t = load_bold_font(15)
    font_s = load_font(12)

    left_w, cell_w, cell_h, pad = 260, 190, 162, 20
    w = pad * 2 + left_w + cell_w * 4
    h = 96 + len(CONCEPT_SPECS) * cell_h + pad
    canvas = Image.new("RGBA", (w, h), (14, 18, 26, 255))
    d = ImageDraw.Draw(canvas)
    d.text((pad, 18), "MATRIZ DE EXPRESSIVIDADE (REFINADA) — 8 CONCEITOS x 4 POSES ESTATICAS (2x + 1x)", fill=(240, 248, 244, 255), font=font_h)
    for col, expr in enumerate(EXPRESSIONS):
        cx = pad + left_w + col * cell_w + 18
        d.text((cx, 62), EXPR_LABELS[expr], fill=(150, 235, 175, 255), font=font_t)

    for row, (cid, title, summary, _) in enumerate(CONCEPT_SPECS):
        y = 92 + row * cell_h
        d.line([(pad, y), (w - pad, y)], fill=(45, 56, 74, 255), width=1)
        d.text((pad + 6, y + 36), title, fill=(235, 245, 240, 255), font=font_t)
        wrapped = textwrap.wrap(summary, width=32)
        for li, line in enumerate(wrapped[:3]):
            d.text((pad + 6, y + 62 + li * 17), line, fill=(155, 175, 190, 255), font=font_s)
        for col, expr in enumerate(EXPRESSIONS):
            x = pad + left_w + col * cell_w + 10
            im = rendered[cid][expr]
            bg = make_checkerboard(128, 128, 8)
            canvas.paste(bg, (x, y + 16))
            canvas.alpha_composite(im.resize((128, 128), Image.Resampling.NEAREST), (x, y + 16))
            canvas.alpha_composite(im.resize((44, 44), Image.Resampling.NEAREST), (x + 132, y + 100))
    canvas.save(CONCEPTS_DOCS / "expression_comparison.png")


def build_palette_sheet(v00_idle: Image.Image, cur_idle: Image.Image) -> None:
    font_h = load_bold_font(22)
    font_t = load_bold_font(14)
    font_s = load_font(11)

    def unique_sorted(im: Image.Image) -> list[tuple[int, int, int, int]]:
        cols = sorted(
            {p for p in im.get_flattened_data() if p[3] >= 128},
            key=lambda c: (0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]),
        )
        return cols[:18]

    rows_data: list[tuple[str, list[tuple[int, int, int, int]]]] = [
        ("V00 Original (Legacy 14 cores)", unique_sorted(v00_idle)),
        ("Atual v1.1 (Producao)", unique_sorted(cur_idle)),
    ]
    for cid, _, _, _ in CONCEPT_SPECS:
        pal = PALETTES[cid]
        rows_data.append((pal.name, [e.rgba for e in pal.entries() if e.rgba[3] >= 128]))

    row_h, w = 64, 1140
    h = 90 + len(rows_data) * row_h + 24
    canvas = Image.new("RGBA", (w, h), (14, 18, 26, 255))
    d = ImageDraw.Draw(canvas)
    d.text((24, 20), "COMPARACAO DE PALETAS (REFINADA) — ORIGINAL, ATUAL E PROPOSTAS V01 A V08", fill=(240, 248, 244, 255), font=font_h)
    d.text((24, 50), "Ordem: contornos -> rampa pele (luz->sombra) -> barriga -> olhos/bochechas/boca", fill=(155, 175, 190, 255), font=font_s)

    for i, (label, cols) in enumerate(rows_data):
        y = 88 + i * row_h
        d.text((24, y + 14), label, fill=(230, 240, 238, 255), font=font_t)
        sx = 310
        for j, rgba in enumerate(cols):
            x = sx + j * 46
            d.rounded_rectangle([x, y + 4, x + 40, y + 36], radius=5, fill=rgba, outline=(90, 105, 125, 255), width=1)
            hx = f"#{rgba[0]:02X}{rgba[1]:02X}{rgba[2]:02X}"
            d.text((x, y + 40), hx, fill=(155, 170, 185, 255), font=font_s)

    canvas.save(CONCEPTS_DOCS / "palette_comparison.png")


def build_dashboard_mockups(
    v00_idle: Image.Image,
    cur_idle: Image.Image,
    rendered: dict[str, dict[str, Image.Image]],
) -> None:
    font_h = load_bold_font(22)
    font_t = load_bold_font(14)
    font_s = load_font(11)

    items = [("V00 Original", v00_idle), ("Atual v1.1", cur_idle)] + [
        (title, rendered[cid]["neutral"]) for cid, title, _, _ in CONCEPT_SPECS
    ]

    themes = [
        ("Dark (Cyberpunk)", (7, 11, 20, 255), (17, 17, 30, 255), (32, 138, 240, 255), (240, 240, 240, 255), (35, 201, 177, 255)),
        ("Light (Garden Zen)", (240, 246, 241, 255), (250, 253, 250, 255), (50, 122, 40, 255), (28, 38, 30, 255), (18, 100, 175, 255)),
    ]

    cols, rows = 5, 2
    card_w, card_h, pad = 310, 260, 22
    canvas = Image.new("RGBA", (pad * 2 + cols * card_w, 90 + rows * card_h + pad), (12, 15, 22, 255))
    d = ImageDraw.Draw(canvas)
    d.text((pad, 20), "SIMULACAO NO DASHBOARD DO TASKTASKER (REFINADA — TEMA ESCURO x CLARO)", fill=(240, 248, 244, 255), font=font_h)
    d.text((pad, 50), "Container circular real do XpDashboardScreen (Nearest-Neighbor centralizado) — sem alterar codigo de producao", fill=(155, 175, 190, 255), font=font_s)

    for idx, (label, im) in enumerate(items):
        r, c = divmod(idx, cols)
        x = pad + c * card_w
        y = 84 + r * card_h
        d.rounded_rectangle([x + 6, y + 6, x + card_w - 6, y + card_h - 8], radius=12, fill=(22, 28, 40, 255), outline=(60, 75, 98, 255), width=1)
        d.text((x + 16, y + 14), label, fill=(235, 245, 240, 255), font=font_t)

        for ti, (tname, bg, surf, prim, txt, acc) in enumerate(themes):
            tx = x + 14 + ti * 144
            ty = y + 40
            tw, th = 136, 200
            d.rounded_rectangle([tx, ty, tx + tw, ty + th], radius=10, fill=bg, outline=(70, 85, 105, 255), width=1)
            cx, cy, rad = tx + tw // 2, ty + 68, 52
            d.ellipse([cx - rad, cy - rad, cx + rad, cy + rad], fill=surf, outline=prim, width=2)
            sp = center_in_circle_sprite(im, 96)
            canvas.alpha_composite(sp, (cx - 48, cy - 48))
            d.rounded_rectangle([tx + 10, ty + 128, tx + tw - 10, ty + 158], radius=8, fill=surf, outline=acc, width=1)
            d.text((tx + 16, ty + 136), "Bora organizar!", fill=txt, font=font_s)
            d.rounded_rectangle([tx + 12, ty + 168, tx + tw - 12, ty + 175], radius=3, fill=surf)
            d.rounded_rectangle([tx + 12, ty + 168, tx + tw - 42, ty + 175], radius=3, fill=prim)
            d.text((tx + 14, ty + 180), tname, fill=txt, font=font_s)

    canvas.save(CONCEPTS_DOCS / "dashboard_mockups.png")


if __name__ == "__main__":
    generate_all()
    print("Refined Phase 1 concepts and comparison sheets generated successfully!")
