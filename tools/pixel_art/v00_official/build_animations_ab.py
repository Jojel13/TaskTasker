"""Builds Group A (Repouso e Personalidade: A01-A07) and Group B (Movimentação: B01-B07).

Every animation uses authentic V00-B pixels, variable timing, anticipation,
squash & stretch, overlapping action, and articulated arms/feet/head/belly.
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from accessories_and_effects import draw_fx_star, draw_fx_sweat  # noqa: E402
from v00_core import (  # noqa: E402
    AnimationSpec,
    OFFICIAL_SRC_ROOT,
    compose_v00_pose,
    export_animation_spec,
)


def build_group_a() -> list[AnimationSpec]:
    specs: list[AnimationSpec] = []

    # A01 — Repouso natural com respiração (8 frames, loop, 1760ms)
    specs.append(
        AnimationSpec(
            anim_id="A01",
            slug="a01_idle_breathe",
            group="A",
            batch=1,
            title="Repouso Natural (Respiracao)",
            description="Respiracao organica com expansao da barriga, acao sobreposta da cabeca e relaxamento sutil dos bracos.",
            loop=True,
            priority=0,
            category="persistent",
            frames_layered=[
                compose_v00_pose(breath=0, head_dy=0, left_arm="rest", right_arm="rest"),
                compose_v00_pose(breath=1, head_dy=0, left_arm="rest", right_arm="rest"),
                compose_v00_pose(breath=1, head_dy=-1, left_arm="rest", right_arm="rest", left_arm_dy=-1, right_arm_dy=-1),
                compose_v00_pose(breath=1, head_dy=-1, left_arm="down_out", right_arm="down_out", left_arm_dy=-1, right_arm_dy=-1),
                compose_v00_pose(breath=1, head_dy=0, left_arm="rest", right_arm="rest"),
                compose_v00_pose(breath=0, head_dy=0, left_arm="rest", right_arm="rest"),
                compose_v00_pose(breath=-1, head_dy=1, left_arm="rest", right_arm="rest", left_arm_dy=1, right_arm_dy=1),
                compose_v00_pose(breath=0, head_dy=0, left_arm="rest", right_arm="rest"),
            ],
            durations_ms=[340, 240, 260, 340, 240, 240, 260, 260],
            key_poses=["Repouso", "Inicia insp.", "", "Apice insp.", "Expira", "", "Relaxa", "Retorno"],
        )
    )

    # A02 — Piscada simples (4 frames, micro, 480ms)
    specs.append(
        AnimationSpec(
            anim_id="A02",
            slug="a02_blink_single",
            group="A",
            batch=1,
            title="Piscada Simples",
            description="Piscada natural em 3 estagios recuperada do GIF legado (aberto -> meia palpebra -> fechado -> aberto).",
            loop=False,
            priority=1,
            category="micro",
            frames_layered=[
                compose_v00_pose(eyes="open"),
                compose_v00_pose(eyes="half_blink"),
                compose_v00_pose(eyes="closed", head_dy=1),
                compose_v00_pose(eyes="open"),
            ],
            durations_ms=[120, 75, 115, 170],
            key_poses=["Aberto", "Meia palpebra", "Fechado", "Retorno"],
        )
    )

    # A03 — Piscada dupla (7 frames, micro, 790ms)
    specs.append(
        AnimationSpec(
            anim_id="A03",
            slug="a03_blink_double",
            group="A",
            batch=1,
            title="Piscada Dupla",
            description="Duas piscadas rapidas seguidas com ritmo natural assimetrico.",
            loop=False,
            priority=1,
            category="micro",
            frames_layered=[
                compose_v00_pose(eyes="open"),
                compose_v00_pose(eyes="half_blink"),
                compose_v00_pose(eyes="closed"),
                compose_v00_pose(eyes="open"),
                compose_v00_pose(eyes="half_blink"),
                compose_v00_pose(eyes="closed", head_dy=1),
                compose_v00_pose(eyes="open"),
            ],
            durations_ms=[100, 65, 85, 130, 65, 115, 230],
            key_poses=["Aberto", "", "Piscada 1", "Abre", "", "Piscada 2", "Retorno"],
        )
    )

    # A04 — Olhar para os lados (10 frames, micro, 1980ms)
    specs.append(
        AnimationSpec(
            anim_id="A04",
            slug="a04_look_around",
            group="A",
            batch=1,
            title="Olhar para os Lados",
            description="Exploracao curiosa esquerda -> centro -> direita com leve deslocamento de cabeca e piscada de retorno.",
            loop=False,
            priority=2,
            category="micro",
            frames_layered=[
                compose_v00_pose(eyes="open"),
                compose_v00_pose(eyes="look_left", head_dx=-1),
                compose_v00_pose(eyes="look_left", head_dx=-1, breath=1),
                compose_v00_pose(eyes="open", head_dx=0),
                compose_v00_pose(eyes="look_right", head_dx=1),
                compose_v00_pose(eyes="look_right", head_dx=1, breath=1),
                compose_v00_pose(eyes="look_right", head_dx=1),
                compose_v00_pose(eyes="half_blink", head_dx=0),
                compose_v00_pose(eyes="closed", head_dx=0),
                compose_v00_pose(eyes="open", head_dx=0),
            ],
            durations_ms=[180, 160, 420, 180, 160, 400, 160, 75, 95, 150],
            key_poses=["Centro", "Olha esq.", "Mantem esq.", "Centro", "Olha dir.", "Mantem dir.", "", "Pisca", "", "Retorno"],
        )
    )

    # A05 — Coçar a barriga (10 frames, micro/personalidade, 1460ms)
    specs.append(
        AnimationSpec(
            anim_id="A05",
            slug="a05_scratch_belly",
            group="A",
            batch=1,
            title="Cocar a Barriga",
            description="Evolucao direta do gesto classico do V00: braco esquerdo dobra sobre a barriga em 3 ciclos ritmicos com expressao satisfeita.",
            loop=False,
            priority=3,
            category="micro",
            frames_layered=[
                compose_v00_pose(eyes="open", left_arm="rest", right_arm="rest"),
                compose_v00_pose(eyes="look_down", left_arm="forward_hold", right_arm="rest", arms_in_front=True),
                compose_v00_pose(eyes="open", mouth="cheeky_v", left_arm="belly_low", right_arm="rest", arms_in_front=True, head_dx=-1),
                compose_v00_pose(eyes="sparkle", mouth="cheeky_v", left_arm="belly_high", right_arm="rest", arms_in_front=True, breath=1, head_dx=-1),
                compose_v00_pose(eyes="open", mouth="cheeky_v", left_arm="belly_low", right_arm="rest", arms_in_front=True, head_dx=-1),
                compose_v00_pose(eyes="sparkle", mouth="cheeky_v", left_arm="belly_high", right_arm="rest", arms_in_front=True, breath=1, head_dx=-1),
                compose_v00_pose(eyes="happy_arc", mouth="cheeky_v", left_arm="belly_low", right_arm="rest", arms_in_front=True),
                compose_v00_pose(eyes="happy_arc", mouth="v_neutral", left_arm="belly_high", right_arm="rest", arms_in_front=True),
                compose_v00_pose(eyes="open", left_arm="forward_hold", right_arm="rest", arms_in_front=True),
                compose_v00_pose(eyes="open", left_arm="rest", right_arm="rest"),
            ],
            durations_ms=[160, 120, 140, 130, 140, 130, 150, 150, 140, 200],
            key_poses=["Repouso", "Levanta mao", "Coca baixo", "Coca alto", "Coca baixo", "Coca alto", "Satisfeito", "", "Solta", "Retorno"],
            uses_v00e_sparkle=True,
        )
    )

    # A06 — Bocejar (10 frames, personalidade, 1920ms)
    specs.append(
        AnimationSpec(
            anim_id="A06",
            slug="a06_yawn",
            group="A",
            batch=2,
            title="Bocejar",
            description="Bocejo acolhedor com inspiracao profunda, boca bem aberta, olhos cerrados, patinha perto do rosto e relaxamento lento.",
            loop=False,
            priority=3,
            category="temporary",
            frames_layered=[
                compose_v00_pose(eyes="open", mouth="v_neutral"),
                compose_v00_pose(eyes="sleepy", mouth="small_o", breath=1, head_dy=-1, left_arm="forward_hold", arms_in_front=True),
                compose_v00_pose(eyes="closed", mouth="yawn_open", breath=1, head_dy=-1, left_arm="cheek_hug", right_arm="down_out", arms_in_front=True),
                compose_v00_pose(eyes="closed", mouth="yawn_open", breath=1, squash=-1, head_dy=-1, left_arm="cheek_hug", right_arm="down_out", arms_in_front=True),
                compose_v00_pose(eyes="closed", mouth="yawn_open", breath=1, head_dy=-1, left_arm="cheek_hug", right_arm="rest", arms_in_front=True),
                compose_v00_pose(eyes="sleepy", mouth="small_o", breath=0, head_dy=1, left_arm="forward_hold", arms_in_front=True),
                compose_v00_pose(eyes="sleepy", mouth="sleepy_o", breath=-1, head_dy=1, left_arm="rest"),
                compose_v00_pose(eyes="half_blink", mouth="v_neutral", head_dy=1),
                compose_v00_pose(eyes="closed", mouth="v_neutral"),
                compose_v00_pose(eyes="open", mouth="v_neutral"),
            ],
            durations_ms=[160, 150, 220, 380, 240, 170, 220, 140, 100, 140],
            key_poses=["Repouso", "Inicia", "Abre boca", "Apice bocejo", "Mantem", "Fecha", "Suspiro", "Sonolento", "Pisca", "Retorno"],
        )
    )

    # A07 — Espreguiçar-se e relaxar os braços (10 frames, personalidade, 1840ms)
    specs.append(
        AnimationSpec(
            anim_id="A07",
            slug="a07_stretch_arms",
            group="A",
            batch=2,
            title="Espreguicar-se",
            description="Antecipacao em leve agachamento seguida de alongamento completo dos bracos para o alto e queda suave relaxada.",
            loop=False,
            priority=3,
            category="temporary",
            frames_layered=[
                compose_v00_pose(eyes="open"),
                compose_v00_pose(eyes="half_blink", squash=1, left_arm="down_out", right_arm="down_out", feet="squash"),
                compose_v00_pose(eyes="closed", breath=1, left_arm="up_mid", right_arm="up_mid", head_dy=-1),
                compose_v00_pose(eyes="closed", mouth="happy_open", breath=1, squash=-1, left_arm="stretch_up", right_arm="stretch_up", head_dy=-1, feet="tiptoe"),
                compose_v00_pose(eyes="happy_arc", mouth="happy_open", breath=1, squash=-1, left_arm="stretch_up", right_arm="stretch_up", head_dy=-2, feet="tiptoe"),
                compose_v00_pose(eyes="happy_arc", mouth="v_neutral", breath=1, left_arm="up_high", right_arm="up_high", head_dy=-1),
                compose_v00_pose(eyes="sparkle", mouth="v_neutral", left_arm="out_wide", right_arm="out_wide"),
                compose_v00_pose(eyes="open", squash=1, left_arm="down_out", right_arm="down_out"),
                compose_v00_pose(eyes="half_blink", squash=0, left_arm="rest", right_arm="rest"),
                compose_v00_pose(eyes="open", left_arm="rest", right_arm="rest"),
            ],
            durations_ms=[150, 140, 130, 260, 340, 180, 160, 150, 110, 220],
            key_poses=["Repouso", "Antecipacao", "Sobe bracos", "Alongando", "Apice stretch", "Solta", "Abre bracos", "Relaxa", "", "Retorno"],
            uses_v00e_sparkle=True,
        )
    )
    return specs


def build_group_b() -> list[AnimationSpec]:
    specs: list[AnimationSpec] = []

    # B01 — Agachar (6 frames, movimentação, 1020ms)
    specs.append(
        AnimationSpec(
            anim_id="B01",
            slug="b01_crouch",
            group="B",
            batch=1,
            title="Agachar",
            description="Compressao elastica preservando volume lateral da barriga, baseada no agachamento historico U5 do V00.",
            loop=False,
            priority=3,
            category="temporary",
            frames_layered=[
                compose_v00_pose(eyes="open"),
                compose_v00_pose(eyes="open", squash=1, left_arm="down_out", right_arm="down_out", feet="squash"),
                compose_v00_pose(eyes="open", squash=2, left_arm="down_out", right_arm="down_out", left_arm_dy=1, right_arm_dy=1, feet="squash"),
                compose_v00_pose(eyes="sparkle", squash=2, breath=1, left_arm="down_out", right_arm="down_out", left_arm_dy=1, right_arm_dy=1, feet="squash"),
                compose_v00_pose(eyes="open", squash=1, left_arm="rest", right_arm="rest"),
                compose_v00_pose(eyes="open", breath=1, head_dy=-1),
            ],
            durations_ms=[140, 120, 260, 220, 130, 150],
            key_poses=["Em pe", "Descendo", "Agachado", "Mantem", "Subindo", "Recupera"],
            uses_v00e_sparkle=True,
        )
    )

    # B02 — Salto pequeno (10 frames, Lote 1 Essencial, 1160ms)
    specs.append(
        AnimationSpec(
            anim_id="B02",
            slug="b02_jump_small",
            group="B",
            batch=1,
            title="Salto Pequeno",
            description="Pulo alegre e compacto com antecipacao, impulso, fase aerea segura no Dashboard, aterrissagem squash e recuperacao.",
            loop=False,
            priority=5,
            category="temporary",
            frames_layered=[
                compose_v00_pose(eyes="open"),
                compose_v00_pose(eyes="open", squash=2, left_arm="down_out", right_arm="down_out", feet="squash"),
                compose_v00_pose(eyes="sparkle", mouth="happy_open", squash=-1, jump_height=2, left_arm="up_mid", right_arm="up_mid", feet="tiptoe"),
                compose_v00_pose(eyes="happy_arc", mouth="happy_open", jump_height=4, left_arm="up_high", right_arm="up_high", feet="air_tuck", blush="soft"),
                compose_v00_pose(eyes="happy_arc", mouth="happy_open", jump_height=4, head_dy=-1, left_arm="up_high", right_arm="up_high", feet="air_tuck", blush="soft"),
                compose_v00_pose(eyes="sparkle", mouth="v_neutral", jump_height=3, left_arm="up_mid", right_arm="up_mid", feet="air_spread"),
                compose_v00_pose(eyes="open", jump_height=1, left_arm="out_wide", right_arm="out_wide", feet="stand"),
                compose_v00_pose(eyes="open", squash=2, left_arm="down_out", right_arm="down_out", feet="squash"),
                compose_v00_pose(eyes="sparkle", squash=1, left_arm="rest", right_arm="rest"),
                compose_v00_pose(eyes="open", left_arm="rest", right_arm="rest"),
            ],
            durations_ms=[110, 120, 85, 130, 130, 95, 75, 130, 120, 165],
            key_poses=["Base", "Antecipacao", "Impulso", "Apice", "Hang-time", "Descida", "Contato", "Squash", "Rebote", "Repouso"],
            uses_v00e_sparkle=True,
        )
    )

    # B03 — Salto alto (12 frames, Lote 4, 1460ms — max jump_height=7 safe for Dashboard circle!)
    specs.append(
        AnimationSpec(
            anim_id="B03",
            slug="b03_jump_high",
            group="B",
            batch=4,
            title="Salto Alto",
            description="Salto acrobatico expressivo com agachamento profundo, extensao total e aterrissagem amortecida sem sair da zona segura circular.",
            loop=False,
            priority=6,
            category="temporary",
            frames_layered=[
                compose_v00_pose(eyes="open"),
                compose_v00_pose(eyes="focused", squash=2, left_arm="down_out", right_arm="down_out", feet="squash"),
                compose_v00_pose(eyes="focused", squash=3, left_arm="out_wide", right_arm="out_wide", feet="squash"),
                compose_v00_pose(eyes="sparkle", mouth="happy_open", squash=-2, jump_height=2, left_arm="up_mid", right_arm="up_mid", feet="tiptoe"),
                compose_v00_pose(eyes="happy_arc", mouth="big_smile", squash=-1, jump_height=4, left_arm="celebrate_1", right_arm="celebrate_1", feet="air_tuck", blush="soft"),
                compose_v00_pose(eyes="happy_arc", mouth="big_smile", jump_height=4, head_dy=-1, left_arm="celebrate_2", right_arm="celebrate_2", feet="air_tuck", blush="bright", effect_layer=draw_fx_star(43, 9)),
                compose_v00_pose(eyes="happy_arc", mouth="happy_open", jump_height=4, left_arm="celebrate_1", right_arm="celebrate_1", feet="air_tuck", blush="soft"),
                compose_v00_pose(eyes="sparkle", mouth="happy_open", jump_height=3, left_arm="up_high", right_arm="up_high", feet="air_spread"),
                compose_v00_pose(eyes="open", jump_height=1, left_arm="out_wide", right_arm="out_wide", feet="stand"),
                compose_v00_pose(eyes="closed", squash=3, left_arm="down_out", right_arm="down_out", feet="squash"),
                compose_v00_pose(eyes="sparkle", squash=1, left_arm="rest", right_arm="rest"),
                compose_v00_pose(eyes="open", left_arm="rest", right_arm="rest"),
            ],
            durations_ms=[100, 110, 150, 80, 95, 160, 140, 95, 75, 160, 125, 170],
            key_poses=["Base", "Prepara", "Squash max", "Impulso", "Subida", "Apice alto", "Flutua", "Descida", "Toque", "Impacto", "Rebote", "Repouso"],
            uses_v00e_sparkle=True,
            effects=["fx_star"],
        )
    )

    # B04 — Aterrissar e recuperar a postura (8 frames, 960ms)
    specs.append(
        AnimationSpec(
            anim_id="B04",
            slug="b04_land_recover",
            group="B",
            batch=2,
            title="Aterrissar e Recuperar",
            description="Sequencia focada em peso fisico, amortecimento da aterrissagem, rebote elastico e estabilizacao dos bracos.",
            loop=False,
            priority=4,
            category="transition",
            frames_layered=[
                compose_v00_pose(eyes="wide", jump_height=4, left_arm="up_mid", right_arm="up_mid", feet="air_spread"),
                compose_v00_pose(eyes="open", jump_height=1, left_arm="out_wide", right_arm="out_wide", feet="stand"),
                compose_v00_pose(eyes="closed", squash=3, left_arm="down_out", right_arm="down_out", feet="squash"),
                compose_v00_pose(eyes="open", squash=2, left_arm="out_wide", right_arm="out_wide", feet="squash"),
                compose_v00_pose(eyes="open", squash=1, left_arm="down_out", right_arm="down_out", feet="stand"),
                compose_v00_pose(eyes="sparkle", breath=1, head_dy=-1, left_arm="rest", right_arm="rest"),
                compose_v00_pose(eyes="open", breath=0, head_dy=0, left_arm="rest", right_arm="rest"),
                compose_v00_pose(eyes="open", left_arm="rest", right_arm="rest"),
            ],
            durations_ms=[95, 75, 160, 130, 120, 120, 120, 140],
            key_poses=["Queda", "Contato", "Impacto max", "Amortece", "Sobe", "Overshoot", "Assenta", "Repouso"],
            uses_v00e_sparkle=True,
        )
    )

    # B05 — Caminhar (8 frames, loop, Lote 4, 1040ms)
    specs.append(
        AnimationSpec(
            anim_id="B05",
            slug="b05_walk_cycle",
            group="B",
            batch=4,
            title="Caminhar (Ciclo Completo)",
            description="Ciclo de caminhada gingada com passo alternado dos pes, balanco oposto dos bracos e leve oscilacao vertical da cabeca.",
            loop=True,
            priority=4,
            category="persistent",
            frames_layered=[
                compose_v00_pose(body_dx=-1, head_dx=-1, left_arm="walk_back", right_arm="walk_fwd", feet="walk_l_fwd"),
                compose_v00_pose(body_dx=0, body_dy=-1, squash=0, left_arm="rest", right_arm="rest", feet="walk_pass_l"),
                compose_v00_pose(body_dx=0, body_dy=0, squash=1, breath=1, left_arm="walk_fwd", right_arm="walk_back", feet="stand"),
                compose_v00_pose(body_dx=1, head_dx=1, left_arm="walk_fwd", right_arm="walk_back", feet="walk_r_fwd"),
                compose_v00_pose(body_dx=1, head_dx=1, eyes="sparkle", left_arm="walk_fwd", right_arm="walk_back", feet="walk_r_fwd"),
                compose_v00_pose(body_dx=0, body_dy=-1, squash=0, left_arm="rest", right_arm="rest", feet="walk_pass_r"),
                compose_v00_pose(body_dx=0, body_dy=0, squash=1, breath=1, left_arm="walk_back", right_arm="walk_fwd", feet="stand"),
                compose_v00_pose(body_dx=-1, head_dx=-1, left_arm="walk_back", right_arm="walk_fwd", feet="walk_l_fwd"),
            ],
            durations_ms=[135, 125, 130, 135, 135, 125, 130, 125],
            key_poses=["Passo esq.", "Passagem 1", "Impulso 1", "Passo dir.", "Apoio dir.", "Passagem 2", "Impulso 2", "Ciclo"],
            uses_v00e_sparkle=True,
        )
    )

    # B06 — Sentar (8 frames, Lote 2, 1140ms)
    specs.append(
        AnimationSpec(
            anim_id="B06",
            slug="b06_sit_down",
            group="B",
            batch=2,
            title="Sentar",
            description="Transicao suave da postura em pe para sentado no chao com pes abertos lateralmente e patinhas dianteiras apoiadas.",
            loop=False,
            priority=4,
            category="transition",
            frames_layered=[
                compose_v00_pose(eyes="open"),
                compose_v00_pose(eyes="open", squash=1, left_arm="down_out", right_arm="down_out", feet="squash"),
                compose_v00_pose(eyes="half_blink", squash=2, left_arm="forward_hold", right_arm="forward_hold", arms_in_front=True, feet="squash"),
                compose_v00_pose(eyes="open", body_dy=1, squash=2, left_arm="seated_front", right_arm="seated_front", arms_in_front=True, feet="seated_splay", feet_dy=-1),
                compose_v00_pose(eyes="open", body_dy=2, squash=3, left_arm="seated_front", right_arm="seated_front", arms_in_front=True, feet="seated_splay", feet_dy=-2, shadow_scale=1.18),
                compose_v00_pose(eyes="sparkle", body_dy=2, squash=2, left_arm="seated_front", right_arm="seated_front", arms_in_front=True, feet="seated_splay", feet_dy=-2, shadow_scale=1.15),
                compose_v00_pose(eyes="open", body_dy=2, squash=2, breath=1, left_arm="seated_front", right_arm="seated_front", arms_in_front=True, feet="seated_splay", feet_dy=-2, shadow_scale=1.15),
                compose_v00_pose(eyes="open", body_dy=2, squash=2, left_arm="seated_front", right_arm="seated_front", arms_in_front=True, feet="seated_splay", feet_dy=-2, shadow_scale=1.15),
            ],
            durations_ms=[130, 120, 110, 120, 150, 150, 180, 180],
            key_poses=["Em pe", "Dobra", "Desce", "Abre pes", "Assenta", "Acomoda", "Respira", "Sentado"],
            uses_v00e_sparkle=True,
        )
    )

    # B07 — Levantar (8 frames, Lote 2, 1080ms)
    specs.append(
        AnimationSpec(
            anim_id="B07",
            slug="b07_stand_up",
            group="B",
            batch=2,
            title="Levantar",
            description="Movimento inverso natural com apoio das patinhas no chao, impulso suave e estabilizacao em pe.",
            loop=False,
            priority=4,
            category="transition",
            frames_layered=[
                compose_v00_pose(eyes="open", body_dy=2, squash=2, left_arm="seated_front", right_arm="seated_front", arms_in_front=True, feet="seated_splay", feet_dy=-2, shadow_scale=1.15),
                compose_v00_pose(eyes="focused", body_dy=2, squash=3, head_dy=1, left_arm="seated_front", right_arm="seated_front", arms_in_front=True, feet="seated_splay", feet_dy=-2, shadow_scale=1.18),
                compose_v00_pose(eyes="open", body_dy=1, squash=2, left_arm="forward_hold", right_arm="forward_hold", arms_in_front=True, feet="squash", feet_dy=-1),
                compose_v00_pose(eyes="open", squash=1, left_arm="down_out", right_arm="down_out", feet="squash"),
                compose_v00_pose(eyes="sparkle", squash=-1, breath=1, head_dy=-1, left_arm="rest", right_arm="rest", feet="tiptoe"),
                compose_v00_pose(eyes="open", squash=0, breath=0, left_arm="rest", right_arm="rest", feet="stand"),
                compose_v00_pose(eyes="half_blink", left_arm="rest", right_arm="rest"),
                compose_v00_pose(eyes="open", left_arm="rest", right_arm="rest"),
            ],
            durations_ms=[160, 140, 120, 120, 130, 130, 100, 180],
            key_poses=["Sentado", "Apoia maos", "Impulso", "Recolhe pes", "Estica", "Estabiliza", "Pisca", "Em pe"],
            uses_v00e_sparkle=True,
        )
    )
    return specs


def main() -> None:
    all_specs = build_group_a() + build_group_b()
    summary = [export_animation_spec(s) for s in all_specs]
    out_meta = OFFICIAL_SRC_ROOT / "animations" / "_manifest_ab.json"
    out_meta.write_text(json.dumps(summary, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"Exported {len(summary)} animations (Groups A & B) successfully!")


if __name__ == "__main__":
    main()
