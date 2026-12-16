"""Independent pixel-art Accessories & Micro-Effects for Sapinho V00-B.

Every accessory and micro-effect is authored in crisp 1px pixel art using the
extended V00-B palette (total <= 30 colors), matching V00-B's 1px #000000 outline
language, and rendered on independent `.ase` layers (`Accessory` / `Effect`) so
nothing is ever permanently fused into the frog's body.
"""

from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
from v00_core import (  # noqa: E402
    CANVAS_H,
    CANVAS_W,
    C_ACC_BLUE,
    C_ACC_BLUE_D,
    C_ACC_CREAM,
    C_ACC_GOLD,
    C_ACC_GOLD_D,
    C_ACC_PURPLE,
    C_ACC_RED,
    C_ACC_RED_DK,
    C_ACC_SCREEN,
    C_ACC_SLATE,
    C_ACC_SLATED,
    C_ACC_WOOD,
    C_ACC_WOOD_D,
    C_BELLY_BASE,
    C_BELLY_HI,
    C_BLACK,
    C_BLUSH,
    C_SKIN_BASE,
    C_TRANS,
    C_WHITE,
    OFFICIAL_DOCS_ROOT,
    OFFICIAL_SRC_ROOT,
    V00_EXTENDED_PALETTE_ENTRIES,
    _load_bold_font,
    _load_font,
)

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from ase_builder import AseDocument, FrameTag  # noqa: E402


def _rect(px, x0: int, y0: int, x1: int, y1: int, fill, outline=C_BLACK) -> None:
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if 0 <= x < CANVAS_W and 0 <= y < CANVAS_H:
                if outline is not None and (x in (x0, x1) or y in (y0, y1)):
                    px[x, y] = outline
                elif fill is not None:
                    px[x, y] = fill


def _plot_pattern(im: Image.Image, ox: int, oy: int, rows: list[str], legend: dict[str, tuple[int, int, int, int]]) -> None:
    px = im.load()
    for r_idx, row in enumerate(rows):
        for c_idx, ch in enumerate(row):
            col = legend.get(ch)
            if col is not None:
                tx, ty = ox + c_idx, oy + r_idx
                if 0 <= tx < CANVAS_W and 0 <= ty < CANVAS_H:
                    px[tx, ty] = col


# ---------------------------------------------------------------------------
# 6 Modular Accessories (rendered on independent 64x64 Accessory layer)
# ---------------------------------------------------------------------------
def draw_acc_book(ox: int = 21, oy: int = 38, page_flip: int = 0) -> Image.Image:
    """Open cozy hardcover book (blue cover, cream pages, optional flipping page)."""
    im = Image.new("RGBA", (CANVAS_W, CANVAS_H), C_TRANS)
    px = im.load()
    # Blue hardcover base
    _rect(px, ox, oy + 2, ox + 21, oy + 14, C_ACC_BLUE, C_BLACK)
    # Left & right open pages
    _rect(px, ox + 2, oy + 1, ox + 10, oy + 12, C_ACC_CREAM, C_BLACK)
    _rect(px, ox + 11, oy + 1, ox + 19, oy + 12, C_ACC_CREAM, C_BLACK)
    # Spine shadow
    for y in range(oy + 2, oy + 13):
        px[ox + 10, y] = C_ACC_BLUE_D
        px[ox + 11, y] = C_ACC_SLATE
    # Tiny crisp text lines on pages
    for ly in (oy + 4, oy + 6, oy + 8, oy + 10):
        for lx in range(ox + 4, ox + 9):
            px[lx, ly] = C_ACC_SLATED
        for lx in range(ox + 13, ox + 18):
            px[lx, ly] = C_ACC_SLATED
    # Bookmark ribbon peeking bottom
    px[ox + 10, oy + 13] = C_ACC_RED
    px[ox + 10, oy + 14] = C_ACC_RED
    px[ox + 10, oy + 15] = C_ACC_RED_DK
    # Cute green frog thumbs/paws gripping the book edges so it NEVER floats!
    _rect(px, ox - 1, oy + 6, ox + 2, oy + 9, C_SKIN_BASE, C_BLACK)
    _rect(px, ox + 19, oy + 6, ox + 22, oy + 9, C_SKIN_BASE, C_BLACK)
    # Optional curved page turn mid-arc with subtle fold shading!
    if page_flip == 1:
        _rect(px, ox + 11, oy - 1, ox + 15, oy + 11, C_WHITE, C_BLACK)
        px[ox + 15, oy - 1] = C_TRANS
        px[ox + 14, oy - 1] = C_BLACK
        for y in range(oy, oy + 11):
            px[ox + 12, y] = C_ACC_CREAM
    elif page_flip == 2:
        _rect(px, ox + 7, oy - 1, ox + 11, oy + 11, C_WHITE, C_BLACK)
        px[ox + 7, oy - 1] = C_TRANS
        px[ox + 8, oy - 1] = C_BLACK
        for y in range(oy, oy + 11):
            px[ox + 10, y] = C_ACC_CREAM
    return im


def draw_acc_pencil(ox: int = 39, oy: int = 35, tilt: int = 0) -> Image.Image:
    """Classic yellow wooden pixel pencil with pink eraser & dark graphite tip."""
    im = Image.new("RGBA", (CANVAS_W, CANVAS_H), C_TRANS)
    legend = {
        "K": C_BLACK, "G": C_ACC_GOLD, "D": C_ACC_GOLD_D,
        "R": C_BLUSH, "S": C_ACC_SLATE, "W": C_ACC_CREAM,
    }
    if tilt == 0:
        pat = [
            ".....KK.",
            "....KRRK",
            "...KSSKK",
            "..KGGK..",
            ".KGDK...",
            ".KGDK...",
            "KWWK....",
            "KKK.....",
        ]
    else:
        pat = [
            "......KK",
            ".....KRRK",
            "....KSSKK",
            "...KGGK..",
            "..KGDK...",
            ".KGDK....",
            "KWWK.....",
            "KKK......",
        ]
    _plot_pattern(im, ox, oy, pat, legend)
    return im


def draw_acc_paper(ox: int = 20, oy: int = 41, lines_written: int = 3) -> Image.Image:
    """Desk sheet of cream paper with progressive pixel writing lines."""
    im = Image.new("RGBA", (CANVAS_W, CANVAS_H), C_TRANS)
    px = im.load()
    _rect(px, ox, oy, ox + 19, oy + 12, C_ACC_CREAM, C_BLACK)
    # Subtle folded corner
    px[ox + 17, oy + 1] = C_ACC_SLATE
    px[ox + 18, oy + 2] = C_ACC_SLATE
    for idx in range(min(lines_written, 4)):
        ly = oy + 3 + idx * 2
        end_x = ox + (15 if idx < lines_written - 1 else 11)
        for lx in range(ox + 3, end_x):
            px[lx, ly] = C_ACC_BLUE_D if idx == 0 else C_ACC_SLATED
    return im


def draw_acc_clipboard(ox: int = 22, oy: int = 36, checks_done: int = 2) -> Image.Image:
    """Wooden task clipboard with crisp paper checklist and green checkmarks!"""
    im = Image.new("RGBA", (CANVAS_W, CANVAS_H), C_TRANS)
    px = im.load()
    # Wood board
    _rect(px, ox, oy + 2, ox + 18, oy + 18, C_ACC_WOOD, C_BLACK)
    # Metallic top clip
    _rect(px, ox + 6, oy, ox + 12, oy + 3, C_ACC_SLATE, C_BLACK)
    px[ox + 9, oy + 1] = C_WHITE
    # Cream paper checklist
    _rect(px, ox + 2, oy + 4, ox + 16, oy + 16, C_ACC_CREAM, C_BLACK)
    # 3 checklist rows
    for row in range(3):
        ry = oy + 6 + row * 3
        checked = row < checks_done
        px[ox + 4, ry] = C_SKIN_BASE if checked else C_ACC_SLATED
        px[ox + 5, ry + 1] = C_SKIN_BASE if checked else C_ACC_SLATED
        if checked:
            px[ox + 6, ry] = C_SKIN_BASE
        for lx in range(ox + 8, ox + 15):
            px[lx, ry] = C_ACC_SLATED
    # Left green frog paw visibly gripping the left side of the clipboard!
    _rect(px, ox - 1, oy + 8, ox + 2, oy + 11, C_SKIN_BASE, C_BLACK)
    return im


def draw_acc_laptop(ox: int = 19, oy: int = 41, screen_frame: int = 0, tap_side: int = 0) -> Image.Image:
    """Compact pixel laptop resting in front of Sapinho with glowing screen & visible typing paws."""
    im = Image.new("RGBA", (CANVAS_W, CANVAS_H), C_TRANS)
    px = im.load()
    # Lid / display back & bezel
    _rect(px, ox + 2, oy, ox + 23, oy + 10, C_ACC_SLATED, C_BLACK)
    # Glowing mint screen interior
    _rect(px, ox + 4, oy + 2, ox + 21, oy + 8, C_ACC_SCREEN, None)
    # Animated tiny code / task bars on screen
    bar_shift = screen_frame % 3
    for row, (lx, rx) in enumerate([(6, 14), (6, 18), (6, 12)]):
        ry = oy + 3 + row * 2
        col = C_ACC_BLUE_D if (row + bar_shift) % 2 == 0 else C_WHITE
        for x in range(ox + lx, ox + min(20, rx + (bar_shift if row == 1 else 0))):
            px[x, ry] = col
    # Keyboard base deck
    _rect(px, ox, oy + 10, ox + 25, oy + 14, C_ACC_SLATE, C_BLACK)
    for kx in range(ox + 3, ox + 23, 2):
        px[kx, oy + 12] = C_ACC_SLATED
    # Cute green frog fingertips alternating on keyboard sides so typing visibly reads at 1x/2x!
    if tap_side > 0:
        ly = oy + (9 if tap_side == 1 else 10)
        ry = oy + (10 if tap_side == 1 else 9)
        _rect(px, ox + 1, ly, ox + 5, ly + 2, C_SKIN_BASE, C_BLACK)
        _rect(px, ox + 20, ry, ox + 24, ry + 2, C_SKIN_BASE, C_BLACK)
    return im


def draw_acc_hachimaki(head_dx: int = 0, head_dy: int = 0, tail_phase: int = 0) -> Image.Image:
    """Crown-contoured Focus Hachimaki sitting ABOVE V00-B's eyes (zero eye overlap!).

    Hugs the top crown contour (`y=8..10` across eye domes, dipping 1px in center valley
    `x=28..35, y=9..11` with red rising-sun emblem) so 100% of both eyes (`y=12..17`)
    remain completely open, expressive, and cute!
    """
    im = Image.new("RGBA", (CANVAS_W, CANVAS_H), C_TRANS)
    px = im.load()

    def _put(x: int, y: int, col) -> None:
        tx, ty = x + head_dx, y + head_dy
        if 1 <= tx < CANVAS_W - 1 and 1 <= ty < CANVAS_H - 1:
            px[tx, ty] = col

    # Top contour band across crown (x=19..44), dipping cleanly into valley (x=28..35)
    for x in range(19, 45):
        y_top = 9 if 28 <= x <= 35 else 8
        _put(x, y_top - 1, C_BLACK)
        _put(x, y_top, C_ACC_CREAM)
        _put(x, y_top + 1, C_ACC_CREAM)
        _put(x, y_top + 2, C_BLACK)
    # Red rising-sun emblem centered cleanly in the valley between eye domes (x=30..33, y=9..10)
    for x in range(30, 34):
        _put(x, 9, C_ACC_RED)
        _put(x, 10, C_ACC_RED)
    # Narrow temple wrap straps curving gracefully outside eyes (never touching sclera!)
    for sx in (18, 45):
        _put(sx, 9, C_BLACK)
        _put(sx, 10, C_ACC_CREAM)
        _put(sx, 11, C_BLACK)
    # Fluttering side ribbon tails on right temple (kept safely inside r <= 28.5px!)
    tail_offsets = [
        [(46, 10), (47, 10), (48, 10), (49, 11), (47, 12), (48, 13)],
        [(46, 10), (47, 9),  (48, 9),  (49, 10), (47, 11), (48, 12)],
        [(46, 10), (47, 11), (48, 11), (49, 12), (47, 12), (48, 13)],
    ][tail_phase % 3]
    for tx, ty in tail_offsets:
        _put(tx, ty, C_ACC_CREAM)
        for nx, ny in ((tx - 1, ty), (tx + 1, ty), (tx, ty - 1), (tx, ty + 1)):
            rx, ry = nx + head_dx, ny + head_dy
            if 0 <= rx < CANVAS_W and 0 <= ry < CANVAS_H and px[rx, ry] == C_TRANS:
                px[rx, ry] = C_BLACK
    return im


# ---------------------------------------------------------------------------
# 8 Pixel-Art Micro-Effects (independent 64x64 Effect layer — ALL inside r<=29px!)
# ---------------------------------------------------------------------------
def draw_fx_heart(ox: int = 43, oy: int = 10, big: bool = False) -> Image.Image:
    im = Image.new("RGBA", (CANVAS_W, CANVAS_H), C_TRANS)
    legend = {"K": C_BLACK, "R": C_ACC_RED, "P": C_BLUSH, "W": C_WHITE}
    pat = [
        ".KK.KK.",
        "KPRKRRK",
        "KWRRRRK",
        "KRRRRRK",
        ".KRRRK.",
        "..KRK..",
        "...K...",
    ] if big else [
        ".K.K.",
        "KWRRK",
        "KRRRK",
        ".KRK.",
        "..K..",
    ]
    _plot_pattern(im, ox, oy, pat, legend)
    return im


def draw_fx_star(ox: int = 44, oy: int = 10, sparkle_alt: bool = False) -> Image.Image:
    im = Image.new("RGBA", (CANVAS_W, CANVAS_H), C_TRANS)
    legend = {"K": C_BLACK, "G": C_ACC_GOLD, "D": C_ACC_GOLD_D, "W": C_WHITE}
    pat = [
        "...K...",
        "..KWG..",
        "KKWGKK.",
        "KWGGGDK",
        ".KGGGK.",
        "..KDK..",
        "...K...",
    ] if not sparkle_alt else [
        "..K..",
        ".KWK.",
        "KWGWK",
        ".KGK.",
        "..K..",
    ]
    _plot_pattern(im, ox, oy, pat, legend)
    return im


def draw_fx_zzz(step: int = 0, base_y: int = 16) -> Image.Image:
    """Floating Zzz particles climbing gently upward (always inside circular safe zone!)."""
    im = Image.new("RGBA", (CANVAS_W, CANVAS_H), C_TRANS)
    legend = {"K": C_BLACK, "B": C_ACC_BLUE, "W": C_WHITE}
    z_sm = [
        "KKKK",
        "KBBK",
        ".KBK",
        "KBBK",
        "KKKK",
    ]
    z_lg = [
        "KKKKK",
        "KWWBK",
        "..KBK",
        ".KBK.",
        "KBBBK",
        "KKKKK",
    ]
    dy = step % 3
    _plot_pattern(im, 41, base_y - dy, z_sm, legend)
    if step >= 1:
        _plot_pattern(im, 45, max(10, base_y - 5 - dy), z_lg, legend)
    return im


def draw_fx_sweat(ox: int = 46, oy: int = 13) -> Image.Image:
    im = Image.new("RGBA", (CANVAS_W, CANVAS_H), C_TRANS)
    legend = {"K": C_BLACK, "B": C_ACC_BLUE, "W": C_WHITE}
    pat = [
        "..K..",
        ".KBK.",
        "KWBK.",
        "KBBBK",
        ".KKK.",
    ]
    _plot_pattern(im, ox, oy, pat, legend)
    return im


def draw_fx_question(ox: int = 43, oy: int = 9) -> Image.Image:
    im = Image.new("RGBA", (CANVAS_W, CANVAS_H), C_TRANS)
    legend = {"K": C_BLACK, "G": C_ACC_GOLD, "W": C_WHITE}
    pat = [
        ".KKKK.",
        "KWWGGK",
        "KK.KGK",
        "..KGK.",
        "..KK..",
        "..KGK.",
        "..KK..",
    ]
    _plot_pattern(im, ox, oy, pat, legend)
    return im


def draw_fx_exclaim(ox: int = 44, oy: int = 9) -> Image.Image:
    """Crisp golden '!' exclamation spark for Surprise (distinct from Idea lightbulb!)."""
    im = Image.new("RGBA", (CANVAS_W, CANVAS_H), C_TRANS)
    legend = {"K": C_BLACK, "G": C_ACC_GOLD, "W": C_WHITE, "R": C_ACC_RED}
    pat = [
        ".KKK.",
        "KWWGK",
        "KGGGK",
        ".KGK.",
        ".KKK.",
        ".KGK.",
        ".KKK.",
    ]
    _plot_pattern(im, ox, oy, pat, legend)
    return im


def draw_fx_idea(ox: int = 43, oy: int = 8, lit: bool = True) -> Image.Image:
    """Glowing golden pixel lightbulb / inspiration spark!"""
    im = Image.new("RGBA", (CANVAS_W, CANVAS_H), C_TRANS)
    legend = {"K": C_BLACK, "G": C_ACC_GOLD, "W": C_WHITE, "S": C_ACC_SLATE}
    pat = [
        ".G.K.G.",
        "..KKK..",
        ".KWWGK.",
        "KWGGGGK",
        ".KGGGK.",
        "..KSK..",
        "..KKK..",
    ] if lit else [
        "..KKK..",
        ".KGGGK.",
        ".KGGGK.",
        "..KSK..",
        "..KKK..",
    ]
    _plot_pattern(im, ox, oy, pat, legend)
    return im


def draw_fx_dream_bubble(step: int = 0) -> Image.Image:
    """Cozy floating dream cloud connected directly down to lying frog's head (inside r<=28px!)."""
    im = Image.new("RGBA", (CANVAS_W, CANVAS_H), C_TRANS)
    legend = {"K": C_BLACK, "W": C_WHITE, "B": C_ACC_SCREEN, "G": C_ACC_GOLD, "P": C_ACC_PURPLE}
    dy = -(step % 2)
    cloud = [
        "...KKKKKKK...",
        ".KKWWWWWWWKK.",
        "KWWWWWGGWWWWK",
        "KWWWWGGGGWWWK",
        "KWWWWWGGWWWWK",
        ".KKWWWWWWWKK.",
        "...KKKKKKK...",
    ] if step % 2 == 0 else [
        "...KKKKKKK...",
        ".KKWWWWWWWKK.",
        "KWWWWWWPWWWWK",
        "KWWWWWPPPWWWK",
        "KWWWWWWPWWWWK",
        ".KKWWWWWWWKK.",
        "...KKKKKKK...",
    ]
    _plot_pattern(im, 33, 10 + dy, cloud, legend)
    # 3 descending thought bubbles stepping cleanly down to head at (26, 29)!
    _plot_pattern(im, 31, 18 + dy, [".KK.", "KWWK", ".KK."], legend)
    _plot_pattern(im, 28, 22 + dy, [".KK.", "KWWK", ".KK."], legend)
    _plot_pattern(im, 26, 26 + dy, ["KK", "WK"], legend)
    return im


def draw_fx_confetti(step: int = 0) -> Image.Image:
    """Festive pixel confetti bursting in a safe halo around Sapinho (NEVER touches eyes/face!)."""
    im = Image.new("RGBA", (CANVAS_W, CANVAS_H), C_TRANS)
    px = im.load()
    colors = [C_ACC_RED, C_ACC_GOLD, C_ACC_BLUE, C_ACC_PURPLE, C_BELLY_HI]
    # Perimeter halo seeds carefully placed OUTSIDE face box (x=15..48, y=7..33) & INSIDE r<=28.5px!
    seeds = [
        (11, 17), (51, 17), (8, 26), (54, 26), (9, 36), (53, 36),
        (15, 11), (47, 11), (22, 5), (40, 5), (12, 43), (50, 43),
    ]
    for idx, (bx, by) in enumerate(seeds):
        col = colors[(idx + step) % len(colors)]
        x = bx + (((idx % 3) - 1) * (step % 2))
        y = by + (step % 3)
        # Strict face exclusion zone (x=16..47, y=7..32) + strict circular safe radius <= 28.8px!
        if 16 <= x <= 47 and 7 <= y <= 32:
            continue
        if ((x - 31.5) ** 2 + (y - 31.5) ** 2) ** 0.5 > 28.6:
            continue
        if 2 <= x < 61 and 2 <= y < 58:
            px[x, y] = col
            if ((x + 1 - 31.5) ** 2 + (y - 31.5) ** 2) ** 0.5 <= 28.6:
                px[x + 1, y] = col
            if (idx + step) % 2 == 0 and ((x - 31.5) ** 2 + (y + 1 - 31.5) ** 2) ** 0.5 <= 28.6:
                px[x, y + 1] = C_WHITE
    return im


def export_accessories_and_effects_library() -> None:
    """Export standalone editable `.ase` and `.png` files + visual showcase sheet."""
    acc_dir = OFFICIAL_SRC_ROOT / "accessories"
    fx_dir = OFFICIAL_SRC_ROOT / "effects"
    previews_dir = OFFICIAL_DOCS_ROOT / "previews"
    acc_dir.mkdir(parents=True, exist_ok=True)
    fx_dir.mkdir(parents=True, exist_ok=True)
    previews_dir.mkdir(parents=True, exist_ok=True)

    acc_items = [
        ("acc_book", "Livro", [draw_acc_book(21, 30, p) for p in (0, 1, 2)]),
        ("acc_pencil", "Lapis", [draw_acc_pencil(28, 28, t) for t in (0, 1)]),
        ("acc_paper", "Papel", [draw_acc_paper(22, 26, n) for n in (1, 2, 3, 4)]),
        ("acc_clipboard", "Prancheta", [draw_acc_clipboard(23, 24, c) for c in (1, 2, 3)]),
        ("acc_laptop", "Computador", [draw_acc_laptop(19, 25, f) for f in (0, 1, 2)]),
        ("acc_hachimaki", "Hachimaki", [draw_acc_hachimaki(0, 18, p) for p in (0, 1, 2)]),
    ]
    fx_items = [
        ("fx_heart", "Coracao", [draw_fx_heart(28, 28, False), draw_fx_heart(27, 27, True)]),
        ("fx_star", "Estrela", [draw_fx_star(28, 28, False), draw_fx_star(29, 29, True)]),
        ("fx_zzz", "Zzz", [draw_fx_zzz(s) for s in (0, 1, 2)]),
        ("fx_sweat", "Gotinha", [draw_fx_sweat(29, 27), draw_fx_sweat(29, 30)]),
        ("fx_question", "Interrogacao", [draw_fx_question(28, 26), draw_fx_question(28, 24)]),
        ("fx_idea", "Ideia", [draw_fx_idea(28, 26, False), draw_fx_idea(28, 25, True)]),
        ("fx_dream_bubble", "Sonho", [draw_fx_dream_bubble(0), draw_fx_dream_bubble(1)]),
        ("fx_confetti", "Confete", [draw_fx_confetti(s) for s in (0, 1, 2, 3)]),
    ]

    for slug, _lbl, frames in acc_items:
        doc = AseDocument(CANVAS_W, CANVAS_H, ["Accessory"], V00_EXTENDED_PALETTE_ENTRIES, [FrameTag(slug, 0, len(frames) - 1)])
        for f in frames:
            doc.add_frame(180, [f])
        doc.save(acc_dir / f"{slug}.ase")
        frames[0].save(acc_dir / f"{slug}.png")

    for slug, _lbl, frames in fx_items:
        doc = AseDocument(CANVAS_W, CANVAS_H, ["Effect"], V00_EXTENDED_PALETTE_ENTRIES, [FrameTag(slug, 0, len(frames) - 1)])
        for f in frames:
            doc.add_frame(180, [f])
        doc.save(fx_dir / f"{slug}.ase")
        frames[0].save(fx_dir / f"{slug}.png")

    # Build clean showcase PNG
    cell = 136
    W = max(8 * cell + 48, 1120)
    H = 440
    sheet = Image.new("RGBA", (W, H), (15, 20, 29, 255))
    draw = ImageDraw.Draw(sheet)
    f_h1 = _load_bold_font(18)
    f_h2 = _load_bold_font(13)
    f_lbl = _load_font(12)

    draw.text((22, 16), "ACESSORIOS MODULARES (6) E MICROEFEITOS (8) — CAMADAS INDEPENDENTES V00-B", font=f_h1, fill=(230, 248, 224, 255))
    draw.text((22, 48), "ACESSORIOS (camada Accessory — nunca fundidos ao corpo)", font=f_h2, fill=(174, 233, 147, 255))
    for i, (_s, lbl, frames) in enumerate(acc_items):
        x0 = 22 + i * cell
        y0 = 72
        box = Image.new("RGBA", (128, 128), (28, 35, 48, 255))
        box.alpha_composite(frames[0].resize((128, 128), Image.Resampling.NEAREST))
        sheet.paste(box, (x0, y0), box)
        draw.rectangle([x0, y0, x0 + 127, y0 + 127], outline=(62, 78, 102, 255))
        draw.text((x0 + 4, y0 + 132), lbl, font=f_lbl, fill=(220, 236, 245, 255))

    draw.text((22, 234), "MICROEFEITOS VISUAIS (camada Effect — pixel art 1px)", font=f_h2, fill=(248, 206, 72, 255))
    for i, (_s, lbl, frames) in enumerate(fx_items):
        x0 = 22 + i * cell
        y0 = 258
        box = Image.new("RGBA", (128, 128), (28, 35, 48, 255))
        box.alpha_composite(frames[-1].resize((128, 128), Image.Resampling.NEAREST))
        sheet.paste(box, (x0, y0), box)
        draw.rectangle([x0, y0, x0 + 127, y0 + 127], outline=(62, 78, 102, 255))
        draw.text((x0 + 4, y0 + 132), lbl, font=f_lbl, fill=(220, 236, 245, 255))

    sheet.save(previews_dir / "accessories_and_effects_showcase.png")
    sheet.save(acc_dir / "accessories_and_effects_showcase.png")


if __name__ == "__main__":
    export_accessories_and_effects_library()
    print("Exported 6 accessories and 8 micro-effects successfully!")
