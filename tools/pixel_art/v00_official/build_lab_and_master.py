"""Packs all V00-B official animations into master spritesheet, group contact sheets,
and a 100% offline standalone HTML Animation Lab (`docs/art/v00_official/animation_lab/index.html`).

Zero server required: all spritesheet PNGs are base64-encoded inside `lab_data.js`
so opening `index.html` via `file://` works instantaneously without CORS issues.
"""

from __future__ import annotations

import base64
import json
import math
import sys
import textwrap
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
from v00_core import (  # noqa: E402
    ANCHOR_X,
    ANCHOR_Y,
    CANVAS_H,
    CANVAS_W,
    C_TRANS,
    GROUND_Y,
    OFFICIAL_DOCS_ROOT,
    OFFICIAL_SRC_ROOT,
    _load_bold_font,
    _load_font,
)

GROUP_INFO = {
    "A": ("group_a_idle_contact.png", "GRUPO A — REPOUSO E PERSONALIDADE (A01-A07)"),
    "B": ("group_b_movement_contact.png", "GRUPO B — MOVIMENTACAO (B01-B07)"),
    "C": ("group_c_emotions_contact.png", "GRUPO C — EMOCOES (C01-C08)"),
    "D": ("group_d_rest_contact.png", "GRUPO D — DESCANSO E SONO (D01-D06)"),
    "E": ("group_e_productivity_contact.png", "GRUPO E — PRODUTIVIDADE E ACESSORIOS (E01-E07)"),
    "F": ("group_f_interactions_contact.png", "GRUPO F — INTERACOES E RECOMPENSAS (F01-F06)"),
    "T": ("transitions_contact.png", "TRANSICOES ENTRE ESTADOS (T01-T10)"),
}


def load_all_manifests() -> list[dict]:
    anim_root = OFFICIAL_SRC_ROOT / "animations"
    items: list[dict] = []
    for m_name in ("_manifest_ab.json", "_manifest_cd.json", "_manifest_eft.json"):
        p = anim_root / m_name
        if p.exists():
            items.extend(json.loads(p.read_text(encoding="utf-8")))
    return items


def build_group_contact_sheets(manifests: list[dict]) -> None:
    out_dir = OFFICIAL_DOCS_ROOT / "contact_sheets"
    out_dir.mkdir(parents=True, exist_ok=True)
    anim_root = OFFICIAL_SRC_ROOT / "animations"

    by_group: dict[str, list[dict]] = {k: [] for k in GROUP_INFO}
    for m in manifests:
        by_group.setdefault(m["group"], []).append(m)

    f_h1 = _load_bold_font(18)
    f_h2 = _load_bold_font(13)
    f_tiny = _load_font(11)

    for grp, (filename, banner) in GROUP_INFO.items():
        items = by_group.get(grp, [])
        if not items:
            continue
        scale = 2
        fw, fh = CANVAS_W * scale, CANVAS_H * scale
        max_cols = min(10, max(m["frameCount"] for m in items))
        pad = 16
        info_w = 272
        row_h = fh + 48
        W = max(980, pad * 2 + info_w + 12 + max_cols * (fw + 8))
        H = 68 + len(items) * row_h + pad

        sheet = Image.new("RGBA", (W, H), (14, 18, 27, 255))
        draw = ImageDraw.Draw(sheet)
        draw.text((pad, 14), banner, font=f_h1, fill=(230, 248, 224, 255))
        draw.text((pad, 38), "Escala 2x (128px = tamanho real Dashboard) · Nearest-Neighbor puro · Linha verde = chao y=58", font=f_tiny, fill=(148, 178, 162, 255))

        for r_idx, m in enumerate(items):
            y0 = 66 + r_idx * row_h
            # Left label column (widened to 272px with clean title truncation/fit — zero overflow!)
            draw.rectangle([pad, y0, pad + info_w, y0 + fh + 24], fill=(22, 28, 40, 255), outline=(48, 62, 84, 255))
            title_lines = textwrap.wrap(f"{m['id']} · {m['title']}", width=30)[:2]
            for li, tl in enumerate(title_lines):
                draw.text((pad + 10, y0 + 8 + li * 16), tl, font=f_h2, fill=(174, 233, 147, 255))
            meta_y = y0 + (44 if len(title_lines) > 1 else 32)
            n_fr = m["frameCount"]
            sample_note = f" (amostra {max_cols}/{n_fr})" if n_fr > max_cols else ""
            draw.text((pad + 10, meta_y), f"{n_fr} quadros · {m['totalDurationMs']}ms{sample_note}", font=f_tiny, fill=(210, 224, 238, 255))
            loop_txt = "Loop continuo" if m["loop"] else "One-shot"
            sparkle_txt = " · V00-E brilho" if m.get("usesV00eSparkle") else ""
            draw.text((pad + 10, meta_y + 18), f"{loop_txt} · {m['category']}{sparkle_txt}", font=f_tiny, fill=(150, 174, 196, 255))
            safe_ok = m.get("dashboardCircleSafe", True)
            safe_col = (127, 220, 140, 255) if safe_ok else (244, 180, 96, 255)
            draw.text((pad + 10, meta_y + 36), f"Raio max: {m.get('maxRadiusFromCenterPx', 0)}px ({'OK' if safe_ok else 'Atencao'})", font=f_tiny, fill=safe_col)
            if m.get("accessories"):
                draw.text((pad + 10, meta_y + 54), f"Acess.: {', '.join(m['accessories'])}", font=f_tiny, fill=(248, 206, 72, 255))
            if m.get("effects"):
                draw.text((pad + 10, meta_y + 72), f"Efeito: {', '.join(m['effects'])}", font=f_tiny, fill=(132, 210, 248, 255))

            strip_im = Image.open(anim_root / m["slug"] / f"{m['slug']}_sheet.png").convert("RGBA")
            if n_fr <= max_cols:
                indices = list(range(n_fr))
            else:
                indices = [round(i * (n_fr - 1) / (max_cols - 1)) for i in range(max_cols)]

            for c_idx, fi in enumerate(indices):
                fx = pad + info_w + 12 + c_idx * (fw + 8)
                frame_crop = strip_im.crop((fi * CANVAS_W, 0, (fi + 1) * CANVAS_W, CANVAS_H))
                box = Image.new("RGBA", (fw, fh), (26, 32, 44, 255))
                bdraw = ImageDraw.Draw(box)
                bdraw.line([(0, GROUND_Y * scale), (fw, GROUND_Y * scale)], fill=(90, 166, 110, 130), width=1)
                box.alpha_composite(frame_crop.resize((fw, fh), Image.Resampling.NEAREST))
                sheet.paste(box, (fx, y0), box)
                draw.rectangle([fx, y0, fx + fw - 1, y0 + fh - 1], outline=(52, 66, 88, 255))
                f_meta = m["frames"][fi]
                kp = f_meta.get("keyPose", "")
                draw.text((fx + 2, y0 + fh + 3), f"F{fi + 1} {f_meta['durationMs']}ms", font=f_tiny, fill=(192, 210, 224, 255))
                if kp:
                    draw.text((fx + 2, y0 + fh + 17), kp[:15], font=f_tiny, fill=(248, 206, 72, 255))

        sheet.save(out_dir / filename)


def build_master_spritesheet_and_atlas(manifests: list[dict]) -> dict:
    """Pack all 51 experimental animations into a single grid PNG + atlas JSON."""
    anim_root = OFFICIAL_SRC_ROOT / "animations"
    out_dir = OFFICIAL_SRC_ROOT / "spritesheets"
    out_dir.mkdir(parents=True, exist_ok=True)

    all_frames: list[Image.Image] = []
    states_atlas: dict[str, dict] = {}
    cols = 16

    for m in manifests:
        strip_im = Image.open(anim_root / m["slug"] / f"{m['slug']}_sheet.png").convert("RGBA")
        start_idx = len(all_frames)
        frame_entries = []
        for i in range(m["frameCount"]):
            fr = strip_im.crop((i * CANVAS_W, 0, (i + 1) * CANVAS_W, CANVAS_H))
            g_idx = len(all_frames)
            all_frames.append(fr)
            gx = (g_idx % cols) * CANVAS_W
            gy = (g_idx // cols) * CANVAS_H
            frame_entries.append({
                "index": g_idx,
                "localIndex": i,
                "x": gx,
                "y": gy,
                "w": CANVAS_W,
                "h": CANVAS_H,
                "durationMs": m["frames"][i]["durationMs"],
                "keyPose": m["frames"][i]["keyPose"],
            })
        states_atlas[m["slug"]] = {
            "id": m["id"],
            "group": m["group"],
            "batch": m["batch"],
            "title": m["title"],
            "category": m["category"],
            "fromFrame": start_idx,
            "toFrame": start_idx + m["frameCount"] - 1,
            "loop": m["loop"],
            "priority": m["priority"],
            "totalDurationMs": m["totalDurationMs"],
            "usesV00eSparkle": m.get("usesV00eSparkle", False),
            "accessories": m.get("accessories", []),
            "effects": m.get("effects", []),
            "maxRadiusFromCenterPx": m.get("maxRadiusFromCenterPx", 0),
            "dashboardCircleSafe": m.get("dashboardCircleSafe", True),
            "frames": frame_entries,
        }

    rows = math.ceil(len(all_frames) / cols)
    master = Image.new("RGBA", (cols * CANVAS_W, rows * CANVAS_H), C_TRANS)
    for idx, fr in enumerate(all_frames):
        master.paste(fr, ((idx % cols) * CANVAS_W, (idx // cols) * CANVAS_H))
    master.save(out_dir / "v00_b_master_sheet.png")

    all_safe = all(m.get("dashboardCircleSafe", True) for m in manifests)
    max_global_r = max((m.get("maxRadiusFromCenterPx", 0) for m in manifests), default=0)

    atlas = {
        "schemaVersion": 2,
        "status": "experimental_phase3_awaiting_approval",
        "characterId": "sapinho_v00_b_official",
        "filterQuality": "none",
        "dashboardSafeRadiusPx": 29.4,
        "maxGlobalRadiusPx": max_global_r,
        "allDashboardCircleSafe": all_safe,
        "spritesheet": "art_source/mascot/v00_official/spritesheets/v00_b_master_sheet.png",
        "sheetWidth": master.width,
        "sheetHeight": master.height,
        "frameWidth": CANVAS_W,
        "frameHeight": CANVAS_H,
        "columns": cols,
        "rows": rows,
        "totalFrames": len(all_frames),
        "totalAnimations": len(manifests),
        "anchor": {"x": ANCHOR_X, "y": ANCHOR_Y},
        "groundY": GROUND_Y,
        "transitions": {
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
        },
        "states": states_atlas,
    }
    (out_dir / "v00_b_master_atlas.json").write_text(
        json.dumps(atlas, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
    )
    return atlas


def build_offline_animation_lab(manifests: list[dict]) -> None:
    """Create a 100% self-contained offline HTML Animation Lab (zero web server needed!)."""
    lab_dir = OFFICIAL_DOCS_ROOT / "animation_lab"
    lab_dir.mkdir(parents=True, exist_ok=True)
    anim_root = OFFICIAL_SRC_ROOT / "animations"
    hist_dir = OFFICIAL_SRC_ROOT / "historical_restored"

    def _b64_png(path: Path) -> str:
        return "data:image/png;base64," + base64.b64encode(path.read_bytes()).decode("ascii")

    # Build strips for Historical Original GIF & Historical Restored GIF too!
    hist_meta = json.loads((hist_dir / "legacy_gif_restored_meta.json").read_text(encoding="utf-8"))
    # Build original strip on the fly from saved uX_original_1x.png
    orig_strip = Image.new("RGBA", (CANVAS_W * hist_meta["frameCount"], CANVAS_H), C_TRANS)
    for item in hist_meta["sequence"]:
        uid = item["uniqueId"].lower()
        fi = item["frameIndex"]
        u_img = Image.open(hist_dir / "frames" / f"{uid}_original_1x.png").convert("RGBA")
        orig_strip.paste(u_img, (fi * CANVAS_W, 0))
    orig_strip_path = hist_dir / "legacy_gif_original_sheet.png"
    orig_strip.save(orig_strip_path)

    lab_entries: list[dict] = [
        {
            "id": "H00",
            "slug": "h00_legacy_original",
            "group": "H",
            "batch": 0,
            "title": "Historico Original (saposapinho.gif)",
            "description": "GIF original sem alteracoes com timing real (15 quadros, 2600ms) para comparacao direta.",
            "loop": True,
            "category": "historical",
            "frameCount": hist_meta["frameCount"],
            "totalDurationMs": hist_meta["totalDurationMs"],
            "stripDataUrl": _b64_png(orig_strip_path),
            "frames": [
                {"index": it["frameIndex"], "durationMs": it["durationMs"], "keyPose": it["uniqueId"]}
                for it in hist_meta["sequence"]
            ],
        },
        {
            "id": "H01",
            "slug": "h01_legacy_restored",
            "group": "H",
            "batch": 0,
            "title": "Historico Restaurado (V00-B)",
            "description": "Os mesmos 15 quadros e timing exato do GIF historico com mao esquerda restaurada e paleta limpa.",
            "loop": True,
            "category": "historical",
            "frameCount": hist_meta["frameCount"],
            "totalDurationMs": hist_meta["totalDurationMs"],
            "stripDataUrl": _b64_png(hist_dir / "legacy_gif_restored_sheet.png"),
            "frames": [
                {"index": it["frameIndex"], "durationMs": it["durationMs"], "keyPose": it["uniqueId"]}
                for it in hist_meta["sequence"]
            ],
        },
    ]

    for m in manifests:
        strip_p = anim_root / m["slug"] / f"{m['slug']}_sheet.png"
        lab_entries.append({
            "id": m["id"],
            "slug": m["slug"],
            "group": m["group"],
            "batch": m["batch"],
            "title": m["title"],
            "description": m["description"],
            "loop": m["loop"],
            "category": m["category"],
            "usesV00eSparkle": m.get("usesV00eSparkle", False),
            "accessories": m.get("accessories", []),
            "effects": m.get("effects", []),
            "frameCount": m["frameCount"],
            "totalDurationMs": m["totalDurationMs"],
            "stripDataUrl": _b64_png(strip_p),
            "frames": m["frames"],
        })

    (lab_dir / "lab_data.js").write_text(
        "window.SAPINHO_LAB_DATA = " + json.dumps(lab_entries, ensure_ascii=False) + ";\n",
        encoding="utf-8",
    )

    html = """<!DOCTYPE html>
<html lang="pt-BR">
<head>
<meta charset="utf-8" />
<meta name="viewport" content="width=device-width, initial-scale=1" />
<title>TaskTasker — Laboratório Offline de Animações Sapinho V00-B</title>
<style>
  :root {
    --bg: #0f141d; --panel: #171f2e; --border: #2c3a52; --text: #e6f4e4;
    --muted: #93ab9d; --accent: #7fb666; --gold: #f8ce48; --blue: #56a2e8;
  }
  * { box-sizing: border-box; }
  body {
    margin: 0; font-family: "Segoe UI", system-ui, sans-serif;
    background: var(--bg); color: var(--text); display: grid;
    grid-template-columns: 320px 1fr; min-height: 100vh;
  }
  aside {
    background: var(--panel); border-right: 1px solid var(--border);
    display: flex; flex-direction: column; height: 100vh; overflow: hidden;
  }
  .brand { padding: 14px 16px; border-bottom: 1px solid var(--border); }
  .brand h1 { margin: 0; font-size: 15px; color: #aee993; }
  .brand p { margin: 4px 0 0; font-size: 11px; color: var(--muted); }
  .filters {
    display: flex; flex-wrap: wrap; gap: 4px; padding: 10px 12px;
    border-bottom: 1px solid var(--border);
  }
  .filters button {
    background: #1f2a3d; color: var(--text); border: 1px solid var(--border);
    border-radius: 6px; padding: 4px 8px; font-size: 11px; cursor: pointer;
  }
  .filters button.active { background: var(--accent); color: #0c140a; font-weight: 700; border-color: #aee993; }
  .list { overflow-y: auto; flex: 1; padding: 8px; }
  .item {
    padding: 8px 10px; border-radius: 8px; cursor: pointer; margin-bottom: 4px;
    border: 1px solid transparent; display: flex; justify-content: space-between; align-items: center;
  }
  .item:hover { background: #202c40; }
  .item.active { background: #223526; border-color: var(--accent); }
  .item .id { font-weight: 700; color: #aee993; margin-right: 6px; font-size: 12px; }
  .item .name { font-size: 12px; }
  .item .meta { font-size: 10px; color: var(--muted); white-space: nowrap; }

  main { padding: 18px 22px; overflow-y: auto; display: flex; flex-direction: column; gap: 14px; }
  .top-bar { display: flex; justify-content: space-between; align-items: flex-start; gap: 12px; flex-wrap: wrap; }
  .title-block h2 { margin: 0; font-size: 20px; color: #c4f6ae; }
  .title-block p { margin: 4px 0 0; font-size: 13px; color: var(--muted); max-width: 720px; }
  .badges { display: flex; gap: 6px; flex-wrap: wrap; margin-top: 6px; }
  .badge { font-size: 11px; padding: 2px 8px; border-radius: 99px; background: #202b3d; border: 1px solid var(--border); }
  .badge.gold { color: var(--gold); border-color: #6b5a22; }
  .badge.green { color: #aee993; border-color: #3f6230; }

  .stage-wrap { display: flex; gap: 18px; flex-wrap: wrap; align-items: flex-start; }
  .stage-card {
    background: var(--panel); border: 1px solid var(--border); border-radius: 14px;
    padding: 16px; display: flex; flex-direction: column; align-items: center; gap: 10px;
  }
  .stage-card h3 { margin: 0; font-size: 12px; color: var(--muted); text-transform: uppercase; letter-spacing: .05em; }
  .canvas-box {
    display: flex; align-items: center; justify-content: center; border-radius: 12px;
    border: 1px solid var(--border); padding: 12px; position: relative;
  }
  .canvas-box.dark { background: #101622; }
  .canvas-box.light { background: #f3f7f2; }
  .canvas-box.checker {
    background-image: linear-gradient(45deg, #222a38 25%, transparent 25%),
      linear-gradient(-45deg, #222a38 25%, transparent 25%),
      linear-gradient(45deg, transparent 75%, #222a38 75%),
      linear-gradient(-45deg, transparent 75%, #222a38 75%);
    background-size: 16px 16px; background-position: 0 0, 0 8px, 8px -8px, -8px 0;
    background-color: #19202c;
  }
  .canvas-box.dashboard {
    background: #0d131d; border-radius: 999px; border: 3px solid #2b82f6;
    box-shadow: 0 0 18px rgba(43, 130, 246, .35); padding: 6px;
  }
  canvas { image-rendering: pixelated; image-rendering: crisp-edges; display: block; }

  .controls {
    background: var(--panel); border: 1px solid var(--border); border-radius: 12px;
    padding: 12px 14px; display: flex; flex-wrap: wrap; gap: 10px; align-items: center;
  }
  .ctrl-group { display: flex; align-items: center; gap: 6px; padding-right: 10px; border-right: 1px solid var(--border); }
  .ctrl-group:last-child { border-right: none; }
  .controls button, .controls select {
    background: #222e42; color: var(--text); border: 1px solid #354866;
    border-radius: 6px; padding: 6px 10px; font-size: 12px; cursor: pointer;
  }
  .controls button.primary { background: var(--accent); color: #0b1409; font-weight: 700; border-color: #aee993; }
  .controls label { font-size: 12px; color: var(--muted); display: flex; align-items: center; gap: 4px; cursor: pointer; }

  .readout {
    display: grid; grid-template-columns: repeat(auto-fit, minmax(140px, 1fr)); gap: 8px;
  }
  .metric {
    background: var(--panel); border: 1px solid var(--border); border-radius: 8px; padding: 8px 12px;
  }
  .metric .k { font-size: 10px; color: var(--muted); text-transform: uppercase; }
  .metric .v { font-size: 15px; font-weight: 700; color: #e4f8de; margin-top: 2px; }

  .timeline {
    background: var(--panel); border: 1px solid var(--border); border-radius: 10px;
    padding: 10px; display: flex; gap: 6px; overflow-x: auto;
  }
  .frame-pill {
    min-width: 72px; padding: 6px 8px; border-radius: 6px; background: #1d2637;
    border: 1px solid var(--border); cursor: pointer; text-align: center; font-size: 11px;
  }
  .frame-pill.active { background: #263f2b; border-color: #aee993; }
  .frame-pill .kp { color: var(--gold); font-size: 10px; margin-top: 2px; white-space: nowrap; }
</style>
</head>
<body>
<aside>
  <div class="brand">
    <h1>Sapinho V00-B · Animation Lab</h1>
    <p>100% Offline · 51 Animações + 2 Históricas</p>
  </div>
  <div class="filters" id="groupFilters"></div>
  <div class="list" id="animList"></div>
</aside>

<main>
  <div class="top-bar">
    <div class="title-block">
      <h2 id="animTitle">Carregando...</h2>
      <p id="animDesc"></p>
      <div class="badges" id="animBadges"></div>
    </div>
  </div>

  <div class="controls">
    <div class="ctrl-group">
      <button id="btnPlay" class="primary">Pausar</button>
      <button id="btnRestart">Reiniciar</button>
      <button id="btnPrev">◀ -1 Quadro</button>
      <button id="btnNext">+1 Quadro ▶</button>
    </div>
    <div class="ctrl-group">
      <label>Velocidade:
        <select id="selSpeed">
          <option value="0.25">0.25x</option>
          <option value="0.5">0.5x</option>
          <option value="1" selected>1.0x (Real)</option>
          <option value="1.5">1.5x</option>
          <option value="2">2.0x</option>
        </select>
      </label>
      <label>Escala:
        <select id="selScale">
          <option value="1">1x (64px)</option>
          <option value="2">2x (128px App)</option>
          <option value="4" selected>4x (256px)</option>
          <option value="6">6x (384px)</option>
        </select>
      </label>
      <label>Fundo:
        <select id="selBg">
          <option value="dark" selected>Escuro (Cyberpunk)</option>
          <option value="light">Claro (Garden Zen)</option>
          <option value="checker">Transparência</option>
          <option value="dashboard">Círculo Dashboard</option>
        </select>
      </label>
    </div>
    <div class="ctrl-group">
      <label><input type="checkbox" id="chkLoop" checked /> Loop</label>
      <label><input type="checkbox" id="chkGuides" /> Guias (chão/círculo)</label>
      <label><input type="checkbox" id="chkCompare" checked /> Comparar c/ Histórico</label>
    </div>
  </div>

  <div class="readout">
    <div class="metric"><div class="k">Estado / ID</div><div class="v" id="mState">—</div></div>
    <div class="metric"><div class="k">Quadro Atual</div><div class="v" id="mFrame">—</div></div>
    <div class="metric"><div class="k">Duração Quadro</div><div class="v" id="mDur">—</div></div>
    <div class="metric"><div class="k">Pose-Chave</div><div class="v" id="mKeyPose" style="color:#f8ce48">—</div></div>
    <div class="metric"><div class="k">Duração Total</div><div class="v" id="mTotal">—</div></div>
  </div>

  <div class="stage-wrap">
    <div class="stage-card">
      <h3 id="mainStageLabel">Animação Selecionada</h3>
      <div class="canvas-box dark" id="mainBox"><canvas id="mainCanvas" width="256" height="256"></canvas></div>
    </div>
    <div class="stage-card" id="realSizeCard">
      <h3>Tamanho Real App (128px)</h3>
      <div class="canvas-box dashboard"><canvas id="dashCanvas" width="128" height="128"></canvas></div>
    </div>
    <div class="stage-card" id="compareCard">
      <h3>Histórico Restaurado (H01 · V00-B)</h3>
      <div class="canvas-box dark" id="cmpBox"><canvas id="cmpCanvas" width="256" height="256"></canvas></div>
      <select id="selCompare" style="background:#222e42;color:#e6f4e4;border:1px solid #354866;border-radius:6px;padding:4px 8px;font-size:11px;">
        <option value="h01_legacy_restored" selected>H01 · Histórico Restaurado V00-B</option>
        <option value="h00_legacy_original">H00 · Histórico Original (saposapinho.gif)</option>
        <option value="a01_idle_breathe">A01 · Repouso Natural</option>
      </select>
    </div>
  </div>

  <div class="timeline" id="timeline"></div>
</main>

<script src="lab_data.js"></script>
<script>
const DATA = window.SAPINHO_LAB_DATA || [];
const GROUPS = [
  { id: "ALL", label: "Todos" },
  { id: "H", label: "Histórico" },
  { id: "A", label: "A · Repouso" },
  { id: "B", label: "B · Movimento" },
  { id: "C", label: "C · Emoções" },
  { id: "D", label: "D · Descanso" },
  { id: "E", label: "E · Produtiv." },
  { id: "F", label: "F · Interações" },
  { id: "T", label: "Transições" },
];

const imageCache = new Map();
function getStripImg(entry) {
  if (!imageCache.has(entry.slug)) {
    const img = new Image();
    img.src = entry.stripDataUrl;
    imageCache.set(entry.slug, img);
  }
  return imageCache.get(entry.slug);
}

let activeGroup = "ALL";
let current = DATA.find(x => x.id === "A01") || DATA[0];
let cmpAnim = DATA.find(x => x.slug === "h01_legacy_restored") || DATA[0];
let frameIdx = 0;
let cmpIdx = 0;
let elapsed = 0;
let cmpElapsed = 0;
let playing = true;
let lastTs = performance.now();

const elFilters = document.getElementById("groupFilters");
const elList = document.getElementById("animList");
const mainCanvas = document.getElementById("mainCanvas");
const dashCanvas = document.getElementById("dashCanvas");
const cmpCanvas = document.getElementById("cmpCanvas");

function renderFilters() {
  elFilters.innerHTML = "";
  GROUPS.forEach(g => {
    const btn = document.createElement("button");
    btn.textContent = g.label;
    if (g.id === activeGroup) btn.classList.add("active");
    btn.onclick = () => { activeGroup = g.id; renderFilters(); renderList(); };
    elFilters.appendChild(btn);
  });
}

function renderList() {
  elList.innerHTML = "";
  DATA.filter(x => activeGroup === "ALL" || x.group === activeGroup).forEach(entry => {
    const div = document.createElement("div");
    div.className = "item" + (entry.slug === current.slug ? " active" : "");
    div.innerHTML = `<div><span class="id">${entry.id}</span><span class="name">${entry.title}</span></div>
      <span class="meta">${entry.frameCount}f · ${entry.totalDurationMs}ms</span>`;
    div.onclick = () => selectAnim(entry);
    elList.appendChild(div);
  });
}

function selectAnim(entry) {
  current = entry;
  frameIdx = 0;
  elapsed = 0;
  document.getElementById("chkLoop").checked = true;
  document.getElementById("animTitle").textContent = `${entry.id} — ${entry.title}`;
  document.getElementById("animDesc").textContent = entry.description || "";
  const badges = document.getElementById("animBadges");
  badges.innerHTML = "";
  const addB = (txt, cls="") => {
    const s = document.createElement("span"); s.className = "badge " + cls; s.textContent = txt; badges.appendChild(s);
  };
  addB(`Grupo ${entry.group}`);
  addB(entry.category, "green");
  addB(entry.loop ? "Loop contínuo" : "One-shot");
  if (entry.usesV00eSparkle) addB("Brilho V00-E", "gold");
  (entry.accessories || []).forEach(a => addB("Acessório: " + a, "gold"));
  (entry.effects || []).forEach(e => addB("Efeito: " + e));
  renderList();
  renderTimeline();
  drawAll();
}

function renderTimeline() {
  const tl = document.getElementById("timeline");
  tl.innerHTML = "";
  current.frames.forEach((f, idx) => {
    const p = document.createElement("div");
    p.className = "frame-pill" + (idx === frameIdx ? " active" : "");
    p.innerHTML = `<div><b>F${idx + 1}</b> · ${f.durationMs}ms</div><div class="kp">${f.keyPose || "—"}</div>`;
    p.onclick = () => { playing = false; updatePlayBtn(); frameIdx = idx; elapsed = 0; drawAll(); updateTimelineHighlight(); };
    tl.appendChild(p);
  });
}

function updateTimelineHighlight() {
  const pills = document.querySelectorAll(".frame-pill");
  pills.forEach((p, idx) => p.classList.toggle("active", idx === frameIdx));
}

function drawSprite(canvas, entry, idx, scale, showGuides) {
  const size = 64 * scale;
  if (canvas.width !== size || canvas.height !== size) {
    canvas.width = size; canvas.height = size;
  }
  const ctx = canvas.getContext("2d");
  ctx.imageSmoothingEnabled = false;
  ctx.clearRect(0, 0, size, size);

  if (showGuides) {
    ctx.strokeStyle = "rgba(86, 162, 232, 0.55)";
    ctx.lineWidth = 2;
    ctx.beginPath();
    ctx.arc(32 * scale, 32 * scale, 29.4 * scale, 0, Math.PI * 2);
    ctx.stroke();

    ctx.strokeStyle = "rgba(127, 230, 140, 0.75)";
    ctx.beginPath();
    ctx.moveTo(0, 58 * scale); ctx.lineTo(size, 58 * scale);
    ctx.stroke();
  }
  const img = getStripImg(entry);
  if (img.complete && img.naturalWidth > 0) {
    ctx.drawImage(img, idx * 64, 0, 64, 64, 0, 0, size, size);
  }
}

function drawAll() {
  const scale = parseInt(document.getElementById("selScale").value, 10);
  const guides = document.getElementById("chkGuides").checked;
  drawSprite(mainCanvas, current, frameIdx, scale, guides);
  drawSprite(dashCanvas, current, frameIdx, 2, false);
  drawSprite(cmpCanvas, cmpAnim, cmpIdx, Math.min(scale, 4), guides);

  const f = current.frames[frameIdx] || { durationMs: 0, keyPose: "" };
  document.getElementById("mState").textContent = `${current.id} (${current.slug})`;
  document.getElementById("mFrame").textContent = `${frameIdx + 1} / ${current.frameCount}`;
  document.getElementById("mDur").textContent = `${f.durationMs} ms`;
  document.getElementById("mKeyPose").textContent = f.keyPose || "In-between";
  document.getElementById("mTotal").textContent = `${current.totalDurationMs} ms`;
  updateTimelineHighlight();
}

function updatePlayBtn() {
  document.getElementById("btnPlay").textContent = playing ? "Pausar" : "Reproduzir";
}

function tick(now) {
  const dt = Math.min(100, now - lastTs);
  lastTs = now;
  const speed = parseFloat(document.getElementById("selSpeed").value);
  const loop = document.getElementById("chkLoop").checked;

  if (playing && current) {
    elapsed += dt * speed;
    const curDur = (current.frames[frameIdx]?.durationMs) || 120;
    if (elapsed >= curDur) {
      elapsed -= curDur;
      if (frameIdx + 1 < current.frameCount) {
        frameIdx++;
      } else if (loop) {
        frameIdx = 0;
      } else {
        playing = false;
        updatePlayBtn();
      }
      drawAll();
    }
  }
  if (playing && cmpAnim && document.getElementById("chkCompare").checked) {
    cmpElapsed += dt * speed;
    const cDur = (cmpAnim.frames[cmpIdx]?.durationMs) || 120;
    if (cmpElapsed >= cDur) {
      cmpElapsed -= cDur;
      cmpIdx = (cmpIdx + 1) % cmpAnim.frameCount;
      drawSprite(cmpCanvas, cmpAnim, cmpIdx, Math.min(parseInt(document.getElementById("selScale").value, 10), 4), document.getElementById("chkGuides").checked);
    }
  }
  requestAnimationFrame(tick);
}

document.getElementById("btnPlay").onclick = () => { playing = !playing; updatePlayBtn(); };
document.getElementById("btnRestart").onclick = () => { frameIdx = 0; elapsed = 0; playing = true; updatePlayBtn(); drawAll(); };
document.getElementById("btnPrev").onclick = () => { playing = false; updatePlayBtn(); frameIdx = (frameIdx - 1 + current.frameCount) % current.frameCount; elapsed = 0; drawAll(); };
document.getElementById("btnNext").onclick = () => { playing = false; updatePlayBtn(); frameIdx = (frameIdx + 1) % current.frameCount; elapsed = 0; drawAll(); };
document.getElementById("selScale").onchange = drawAll;
document.getElementById("chkGuides").onchange = drawAll;
document.getElementById("selBg").onchange = (e) => {
  const cls = "canvas-box " + e.target.value;
  document.getElementById("mainBox").className = cls;
  document.getElementById("cmpBox").className = cls;
};
document.getElementById("chkCompare").onchange = (e) => {
  document.getElementById("compareCard").style.display = e.target.checked ? "flex" : "none";
};
document.getElementById("selCompare").onchange = (e) => {
  cmpAnim = DATA.find(x => x.slug === e.target.value) || DATA[0];
  cmpIdx = 0; cmpElapsed = 0; drawAll();
};

DATA.forEach(getStripImg);
renderFilters();
selectAnim(current);
setTimeout(drawAll, 150);
requestAnimationFrame(tick);
</script>
</body>
</html>
"""
    (lab_dir / "index.html").write_text(html, encoding="utf-8")


def main() -> None:
    manifests = load_all_manifests()
    build_group_contact_sheets(manifests)
    atlas = build_master_spritesheet_and_atlas(manifests)
    build_offline_animation_lab(manifests)
    print(json.dumps({
        "totalAnimations": atlas["totalAnimations"],
        "totalFrames": atlas["totalFrames"],
        "sheetSize": [atlas["sheetWidth"], atlas["sheetHeight"]],
        "labHtml": "docs/art/v00_official/animation_lab/index.html",
    }, indent=2))


if __name__ == "__main__":
    main()
