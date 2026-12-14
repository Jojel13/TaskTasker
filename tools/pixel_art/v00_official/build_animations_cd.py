"""Builds Group C (Emoções: C01-C08) and Group D (Descanso: D01-D06).

Uses authentic V00-B pixels, V00-E eye catchlights strictly on positive/expressive
moments, genuine posture changes for rest/sleep (seated & lying down), and
independent Effect layers.
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from accessories_and_effects import (  # noqa: E402
    draw_fx_dream_bubble,
    draw_fx_exclaim,
    draw_fx_heart,
    draw_fx_idea,
    draw_fx_question,
    draw_fx_star,
    draw_fx_sweat,
    draw_fx_zzz,
)
from v00_core import (  # noqa: E402
    AnimationSpec,
    OFFICIAL_SRC_ROOT,
    compose_lying_pose,
    compose_v00_pose,
    export_animation_spec,
)


def build_group_c() -> list[AnimationSpec]:
    specs: list[AnimationSpec] = []

    # C01 — Felicidade (8 frames, Lote 1, 1260ms)
    specs.append(
        AnimationSpec(
            anim_id="C01",
            slug="c01_happy",
            group="C",
            batch=1,
            title="Felicidade",
            description="Sorriso aberto caloroso com brilho V00-E, olhos em arco alegre, pulinho leve e coracao flutuante.",
            loop=False,
            priority=5,
            category="temporary",
            frames_layered=[
                compose_v00_pose(eyes="sparkle", mouth="v_neutral"),
                compose_v00_pose(eyes="sparkle", mouth="happy_open", squash=1, left_arm="down_out", right_arm="down_out", blush="soft"),
                compose_v00_pose(eyes="happy_arc", mouth="happy_open", jump_height=2, left_arm="up_mid", right_arm="up_mid", feet="tiptoe", blush="bright", effect_layer=draw_fx_heart(43, 11)),
                compose_v00_pose(eyes="happy_arc", mouth="happy_open", jump_height=2, head_dy=-1, left_arm="up_high", right_arm="up_high", feet="air_tuck", blush="bright", effect_layer=draw_fx_heart(43, 9, big=True)),
                compose_v00_pose(eyes="happy_arc", mouth="happy_open", jump_height=0, squash=1, left_arm="up_mid", right_arm="up_mid", feet="squash", blush="soft", effect_layer=draw_fx_heart(43, 8)),
                compose_v00_pose(eyes="sparkle", mouth="happy_open", breath=1, left_arm="down_out", right_arm="down_out", blush="soft"),
                compose_v00_pose(eyes="sparkle", mouth="v_neutral", left_arm="rest", right_arm="rest"),
                compose_v00_pose(eyes="open", mouth="v_neutral"),
            ],
            durations_ms=[130, 120, 140, 240, 150, 160, 150, 170],
            key_poses=["Brilho", "Prepara", "Sobe alegre", "Apice feliz", "Pousa", "Sorriso", "Acalma", "Repouso"],
            uses_v00e_sparkle=True,
            effects=["fx_heart"],
        )
    )

    # C02 — Empolgação (10 frames, Lote 2, 1240ms)
    specs.append(
        AnimationSpec(
            anim_id="C02",
            slug="c02_excited",
            group="C",
            batch=2,
            title="Empolgacao",
            description="Alta energia com olhos estrelados, saltinhos alternados, bracos erguidos ritmicamente e estrelas cintilantes.",
            loop=False,
            priority=6,
            category="temporary",
            frames_layered=[
                compose_v00_pose(eyes="sparkle", squash=1, left_arm="down_out", right_arm="down_out"),
                compose_v00_pose(eyes="starry", mouth="big_smile", jump_height=3, left_arm="celebrate_1", right_arm="up_mid", feet="air_tuck", blush="bright", effect_layer=draw_fx_star(43, 10)),
                compose_v00_pose(eyes="happy_arc", mouth="big_smile", squash=1, left_arm="up_mid", right_arm="celebrate_1", feet="squash", blush="bright", effect_layer=draw_fx_star(14, 10, sparkle_alt=True)),
                compose_v00_pose(eyes="starry", mouth="big_smile", jump_height=3, left_arm="celebrate_2", right_arm="celebrate_2", feet="air_tuck", blush="bright", effect_layer=draw_fx_star(43, 9)),
                compose_v00_pose(eyes="happy_arc", mouth="happy_open", squash=1, left_arm="celebrate_1", right_arm="up_mid", feet="squash", blush="soft", effect_layer=draw_fx_star(14, 9)),
                compose_v00_pose(eyes="starry", mouth="big_smile", jump_height=2, left_arm="up_high", right_arm="celebrate_2", feet="tiptoe", blush="bright", effect_layer=draw_fx_star(43, 10, sparkle_alt=True)),
                compose_v00_pose(eyes="happy_arc", mouth="happy_open", squash=1, left_arm="up_mid", right_arm="up_mid", feet="squash", blush="soft"),
                compose_v00_pose(eyes="sparkle", mouth="happy_open", left_arm="down_out", right_arm="down_out", blush="soft"),
                compose_v00_pose(eyes="sparkle", mouth="v_neutral", left_arm="rest", right_arm="rest"),
                compose_v00_pose(eyes="open", mouth="v_neutral"),
            ],
            durations_ms=[100, 120, 110, 140, 110, 130, 120, 130, 130, 150],
            key_poses=["Antecipacao", "Salto 1", "Alterna", "Salto 2", "Pousa", "Salto 3", "Amortece", "Sorriso", "Acalma", "Repouso"],
            uses_v00e_sparkle=True,
            effects=["fx_star"],
        )
    )

    # C03 — Surpresa (8 frames, Lote 2, 1140ms)
    specs.append(
        AnimationSpec(
            anim_id="C03",
            slug="c03_surprised",
            group="C",
            batch=2,
            title="Surpresa",
            description="Susto simpatico instantaneo com pulo curto de recuo, olhos bem abertos arredondados, boquinha em 'o' e bracos abertos.",
            loop=False,
            priority=5,
            category="temporary",
            frames_layered=[
                compose_v00_pose(eyes="open"),
                compose_v00_pose(eyes="surprised", mouth="small_o", jump_height=3, left_arm="out_wide", right_arm="out_wide", feet="air_spread", effect_layer=draw_fx_exclaim(44, 10)),
                compose_v00_pose(eyes="surprised", mouth="small_o", jump_height=2, head_dy=-1, left_arm="up_mid", right_arm="up_mid", feet="air_tuck", effect_layer=draw_fx_exclaim(44, 9)),
                compose_v00_pose(eyes="surprised", mouth="small_o", squash=2, left_arm="out_wide", right_arm="out_wide", feet="squash"),
                compose_v00_pose(eyes="wide", mouth="small_o", squash=1, left_arm="down_out", right_arm="down_out"),
                compose_v00_pose(eyes="half_blink", mouth="v_neutral", left_arm="rest", right_arm="rest"),
                compose_v00_pose(eyes="sparkle", mouth="v_neutral", left_arm="rest", right_arm="rest"),
                compose_v00_pose(eyes="open", mouth="v_neutral"),
            ],
            durations_ms=[100, 140, 180, 150, 180, 110, 130, 150],
            key_poses=["Base", "Recuo!", "Arregala", "Pousa", "Processa", "Pisca", "Alivio", "Repouso"],
            uses_v00e_sparkle=True,
            effects=["fx_exclaim"],
        )
    )

    # C04 — Curiosidade (8 frames, Lote 1, 1520ms)
    specs.append(
        AnimationSpec(
            anim_id="C04",
            slug="c04_curious",
            group="C",
            batch=1,
            title="Curiosidade",
            description="Inclinacao atenta da cabeca, mao direita no queixo, olhos brilhantes curiosos e simbolo '?' flutuante.",
            loop=False,
            priority=4,
            category="temporary",
            frames_layered=[
                compose_v00_pose(eyes="open"),
                compose_v00_pose(eyes="curious", head_dx=-1, right_arm="forward_hold", arms_in_front=True),
                compose_v00_pose(eyes="curious", head_dx=-1, head_dy=-1, right_arm="chin_think", arms_in_front=True, effect_layer=draw_fx_question(43, 10)),
                compose_v00_pose(eyes="curious", head_dx=-1, head_dy=-1, breath=1, right_arm="chin_think", arms_in_front=True, effect_layer=draw_fx_question(43, 9)),
                compose_v00_pose(eyes="look_right", head_dx=1, right_arm="chin_think", arms_in_front=True, effect_layer=draw_fx_question(43, 10)),
                compose_v00_pose(eyes="curious", head_dx=1, right_arm="chin_think", arms_in_front=True),
                compose_v00_pose(eyes="sparkle", head_dx=0, right_arm="forward_hold", arms_in_front=True),
                compose_v00_pose(eyes="open", head_dx=0, right_arm="rest"),
            ],
            durations_ms=[140, 150, 260, 260, 220, 190, 140, 160],
            key_poses=["Base", "Aproxima mao", "Inclina esq.", "Observa", "Olha dir.", "Reflete", "Volta", "Repouso"],
            uses_v00e_sparkle=True,
            effects=["fx_question"],
        )
    )

    # C05 — Confusão (10 frames, Lote 2, 1680ms)
    specs.append(
        AnimationSpec(
            anim_id="C05",
            slug="c05_confused",
            group="C",
            batch=2,
            title="Confusao",
            description="Olhos assimetricos, boca ondulada, cabeca balancando de um lado ao outro com mao na bochecha e '?' flutuante.",
            loop=False,
            priority=4,
            category="temporary",
            frames_layered=[
                compose_v00_pose(eyes="open"),
                compose_v00_pose(eyes="confused", mouth="wavy", head_dx=-1, left_arm="cheek_hug", arms_in_front=True, effect_layer=draw_fx_question(43, 10)),
                compose_v00_pose(eyes="confused", mouth="wavy", head_dx=-1, head_dy=1, left_arm="cheek_hug", arms_in_front=True, effect_layer=draw_fx_question(43, 9)),
                compose_v00_pose(eyes="confused", mouth="wavy", head_dx=0, left_arm="cheek_hug", arms_in_front=True, sweat_brow=True, effect_layer=draw_fx_question(43, 10)),
                compose_v00_pose(eyes="confused", mouth="wavy", head_dx=1, left_arm="rest", right_arm="chin_think", arms_in_front=True, sweat_brow=True, effect_layer=draw_fx_question(43, 9)),
                compose_v00_pose(eyes="confused", mouth="wavy", head_dx=1, head_dy=1, right_arm="chin_think", arms_in_front=True, sweat_brow=True),
                compose_v00_pose(eyes="half_blink", mouth="wavy", head_dx=0, right_arm="forward_hold", arms_in_front=True),
                compose_v00_pose(eyes="open", mouth="small_o", head_dx=0, right_arm="rest"),
                compose_v00_pose(eyes="open", mouth="v_neutral"),
                compose_v00_pose(eyes="open", mouth="v_neutral"),
            ],
            durations_ms=[130, 170, 220, 180, 200, 220, 140, 140, 140, 140],
            key_poses=["Base", "Confuso esq.", "Inclina", "Gota", "Confuso dir.", "Pensa", "Pisca", "Entende", "Acalma", "Repouso"],
            effects=["fx_question"],
        )
    )

    # C06 — Preocupação (8 frames, Lote 2, 1540ms — empático, nunca punitivo!)
    specs.append(
        AnimationSpec(
            anim_id="C06",
            slug="c06_worried",
            group="C",
            batch=2,
            title="Preocupacao Empatica",
            description="Expressao solidaria para tarefas criticas atrasadas: bracos recolhidos a frente, leve suspiro e gotinha sutil (sem punicao).",
            loop=False,
            priority=4,
            category="temporary",
            frames_layered=[
                compose_v00_pose(eyes="open"),
                compose_v00_pose(eyes="worried", mouth="wavy", squash=1, left_arm="forward_hold", right_arm="forward_hold", arms_in_front=True),
                compose_v00_pose(eyes="worried", mouth="wavy", squash=1, head_dy=1, left_arm="hug_self", right_arm="hug_self", arms_in_front=True, effect_layer=draw_fx_sweat(47, 11)),
                compose_v00_pose(eyes="worried", mouth="wavy", squash=1, breath=1, head_dy=1, left_arm="hug_self", right_arm="hug_self", arms_in_front=True, effect_layer=draw_fx_sweat(47, 13)),
                compose_v00_pose(eyes="worried", mouth="wavy", squash=1, head_dx=-1, left_arm="hug_self", right_arm="hug_self", arms_in_front=True),
                compose_v00_pose(eyes="worried", mouth="flat_focused", squash=1, head_dx=0, left_arm="forward_hold", right_arm="forward_hold", arms_in_front=True),
                compose_v00_pose(eyes="open", mouth="v_neutral", squash=0, left_arm="rest", right_arm="rest"),
                compose_v00_pose(eyes="sparkle", mouth="v_neutral", left_arm="rest", right_arm="rest"),
            ],
            durations_ms=[140, 170, 260, 260, 210, 180, 150, 170],
            key_poses=["Base", "Recolhe", "Preocupado", "Gota", "Olha", "Respira", "Encoraja", "Apoio"],
            uses_v00e_sparkle=True,
            effects=["fx_sweat"],
        )
    )

    # C07 — Vergonha (8 frames, Lote 2, 1580ms)
    specs.append(
        AnimationSpec(
            anim_id="C07",
            slug="c07_shy",
            group="C",
            batch=2,
            title="Vergonha / Timidez",
            description="Bochechas bem rosadas, maos cobrindo as bochechas, olhar baixinho brilhante e balanco timido lateral.",
            loop=False,
            priority=4,
            category="temporary",
            frames_layered=[
                compose_v00_pose(eyes="open"),
                compose_v00_pose(eyes="shy", mouth="shy_w", blush="soft", left_arm="forward_hold", right_arm="forward_hold", arms_in_front=True),
                compose_v00_pose(eyes="shy", mouth="shy_w", blush="bright", body_dx=-1, head_dy=1, left_arm="cheek_hug", right_arm="cheek_hug", arms_in_front=True),
                compose_v00_pose(eyes="happy_arc", mouth="shy_w", blush="bright", body_dx=-1, head_dy=1, left_arm="cheek_hug", right_arm="cheek_hug", arms_in_front=True, effect_layer=draw_fx_heart(43, 10)),
                compose_v00_pose(eyes="shy", mouth="shy_w", blush="bright", body_dx=1, head_dy=1, left_arm="cheek_hug", right_arm="cheek_hug", arms_in_front=True, effect_layer=draw_fx_heart(43, 9)),
                compose_v00_pose(eyes="shy", mouth="shy_w", blush="bright", body_dx=0, head_dy=1, left_arm="cheek_hug", right_arm="cheek_hug", arms_in_front=True),
                compose_v00_pose(eyes="sparkle", mouth="v_neutral", blush="soft", left_arm="forward_hold", right_arm="forward_hold", arms_in_front=True),
                compose_v00_pose(eyes="open", mouth="v_neutral", left_arm="rest", right_arm="rest"),
            ],
            durations_ms=[140, 160, 220, 240, 240, 220, 170, 190],
            key_poses=["Base", "Corando", "Balanca esq.", "Sorri timido", "Balanca dir.", "Acolhe", "Solta", "Repouso"],
            uses_v00e_sparkle=True,
            effects=["fx_heart"],
        )
    )

    # C08 — Determinação (8 frames, Lote 2, 1340ms)
    specs.append(
        AnimationSpec(
            anim_id="C08",
            slug="c08_determined",
            group="C",
            batch=2,
            title="Determinacao",
            description="Postura firme de foco, sobrancelhas determinadas, punho erguido em incentivo e brilho de confianca.",
            loop=False,
            priority=5,
            category="temporary",
            frames_layered=[
                compose_v00_pose(eyes="open"),
                compose_v00_pose(eyes="focused", mouth="determined", squash=1, left_arm="down_out", right_arm="down_out", feet="squash"),
                compose_v00_pose(eyes="focused", mouth="determined", squash=2, left_arm="down_out", right_arm="forward_hold", feet="squash"),
                compose_v00_pose(eyes="focused", mouth="determined", breath=1, head_dy=-1, left_arm="down_out", right_arm="up_high", feet="stand", effect_layer=draw_fx_star(44, 10, sparkle_alt=True)),
                compose_v00_pose(eyes="focused", mouth="determined", breath=1, head_dy=-1, left_arm="down_out", right_arm="up_high", feet="stand", effect_layer=draw_fx_star(44, 9)),
                compose_v00_pose(eyes="focused", mouth="determined", left_arm="rest", right_arm="up_mid"),
                compose_v00_pose(eyes="sparkle", mouth="v_neutral", left_arm="rest", right_arm="rest"),
                compose_v00_pose(eyes="open", mouth="v_neutral"),
            ],
            durations_ms=[130, 130, 150, 240, 240, 150, 140, 160],
            key_poses=["Base", "Firma base", "Prepara", "Punho alto!", "Mantem foco", "Desce", "Confiante", "Repouso"],
            uses_v00e_sparkle=True,
            effects=["fx_star"],
        )
    )
    return specs


def build_group_d() -> list[AnimationSpec]:
    specs: list[AnimationSpec] = []

    # D01 — Sonolência (10 frames, Lote 1, 1980ms)
    specs.append(
        AnimationSpec(
            anim_id="D01",
            slug="d01_sleepy",
            group="D",
            batch=1,
            title="Sonolencia (Pescando)",
            description="Palpebras pesadas, cabeca pendendo lentamente para frente em dois cochilos curtos com pequeno sobressalto fofo.",
            loop=False,
            priority=3,
            category="temporary",
            frames_layered=[
                compose_v00_pose(eyes="sleepy", mouth="v_neutral"),
                compose_v00_pose(eyes="sleepy", mouth="sleepy_o", head_dy=1, breath=-1),
                compose_v00_pose(eyes="closed", mouth="sleepy_o", head_dy=2, squash=1, left_arm="sleep_tuck", right_arm="sleep_tuck", arms_in_front=True),
                compose_v00_pose(eyes="closed", mouth="sleepy_o", head_dy=2, squash=1, left_arm="sleep_tuck", right_arm="sleep_tuck", arms_in_front=True, effect_layer=draw_fx_zzz(0)),
                compose_v00_pose(eyes="wide", mouth="small_o", head_dy=-1, squash=0, left_arm="down_out", right_arm="down_out"),
                compose_v00_pose(eyes="half_blink", mouth="v_neutral", head_dy=0, left_arm="rest", right_arm="rest"),
                compose_v00_pose(eyes="sleepy", mouth="sleepy_o", head_dy=1),
                compose_v00_pose(eyes="closed", mouth="sleepy_o", head_dy=2, squash=1, left_arm="sleep_tuck", right_arm="sleep_tuck", arms_in_front=True),
                compose_v00_pose(eyes="sleepy", mouth="v_neutral", head_dy=1, left_arm="rest", right_arm="rest"),
                compose_v00_pose(eyes="sleepy", mouth="v_neutral"),
            ],
            durations_ms=[220, 220, 280, 280, 140, 160, 200, 240, 120, 120],
            key_poses=["Pesado", "Inclina", "Pescando", "Quase dorme", "Acorda susto!", "Pisca", "Pesado 2", "Pescando 2", "Volta", "Sonolento"],
            effects=["fx_zzz"],
        )
    )

    # D02 — Adormecer (10 frames, Lote 1, 1880ms)
    specs.append(
        AnimationSpec(
            anim_id="D02",
            slug="d02_falling_asleep",
            group="D",
            batch=1,
            title="Adormecer",
            description="Transicao completa de repouso -> bocejo -> sentar-se confortavelmente -> recolher os bracos -> cair no sono com Zzz.",
            loop=False,
            priority=4,
            category="transition",
            frames_layered=[
                compose_v00_pose(eyes="sleepy", mouth="v_neutral"),
                compose_v00_pose(eyes="closed", mouth="yawn_open", breath=1, head_dy=-1, left_arm="cheek_hug", arms_in_front=True),
                compose_v00_pose(eyes="sleepy", mouth="small_o", squash=1, left_arm="forward_hold", right_arm="forward_hold", arms_in_front=True),
                compose_v00_pose(eyes="sleepy", body_dy=1, squash=2, left_arm="seated_front", right_arm="seated_front", arms_in_front=True, feet="seated_splay", feet_dy=-1),
                compose_v00_pose(eyes="half_blink", body_dy=2, squash=2, left_arm="seated_front", right_arm="seated_front", arms_in_front=True, feet="seated_splay", feet_dy=-2, shadow_scale=1.15),
                compose_v00_pose(eyes="closed", mouth="sleepy_o", body_dy=2, squash=2, head_dy=1, left_arm="sleep_tuck", right_arm="sleep_tuck", arms_in_front=True, feet="seated_splay", feet_dy=-2, shadow_scale=1.15),
                compose_v00_pose(eyes="closed", mouth="sleepy_o", body_dy=2, squash=2, head_dy=2, breath=1, left_arm="sleep_tuck", right_arm="sleep_tuck", arms_in_front=True, feet="seated_splay", feet_dy=-2, shadow_scale=1.15, effect_layer=draw_fx_zzz(0)),
                compose_v00_pose(eyes="closed", mouth="sleepy_o", body_dy=2, squash=2, head_dy=2, breath=1, left_arm="sleep_tuck", right_arm="sleep_tuck", arms_in_front=True, feet="seated_splay", feet_dy=-2, shadow_scale=1.15, effect_layer=draw_fx_zzz(1)),
                compose_v00_pose(eyes="closed", mouth="sleepy_o", body_dy=2, squash=2, head_dy=2, breath=0, left_arm="sleep_tuck", right_arm="sleep_tuck", arms_in_front=True, feet="seated_splay", feet_dy=-2, shadow_scale=1.15, effect_layer=draw_fx_zzz(2)),
                compose_v00_pose(eyes="closed", mouth="sleepy_o", body_dy=2, squash=2, head_dy=2, breath=0, left_arm="sleep_tuck", right_arm="sleep_tuck", arms_in_front=True, feet="seated_splay", feet_dy=-2, shadow_scale=1.15, effect_layer=draw_fx_zzz(0)),
            ],
            durations_ms=[180, 240, 160, 160, 170, 190, 200, 200, 190, 190],
            key_poses=["Sonolento", "Boceja", "Abaixa", "Senta", "Acomoda", "Fecha olhos", "Dorme Z", "Zzz sobe", "Zzz alto", "Sono estavel"],
            effects=["fx_zzz"],
        )
    )

    # D03 — Dormir sentado (8 frames, loop, Lote 1, 2240ms)
    specs.append(
        AnimationSpec(
            anim_id="D03",
            slug="d03_sleep_seated",
            group="D",
            batch=1,
            title="Dormir Sentado",
            description="Ciclo sereno de sono sentado com respiracao visivel na barriga, cabeca pendendo no ritmo do ar e particulas Zzz.",
            loop=True,
            priority=2,
            category="persistent",
            frames_layered=[
                compose_v00_pose(eyes="closed", mouth="sleepy_o", body_dy=2, squash=2, head_dy=2, breath=0, left_arm="sleep_tuck", right_arm="sleep_tuck", arms_in_front=True, feet="seated_splay", feet_dy=-2, shadow_scale=1.15, effect_layer=draw_fx_zzz(0)),
                compose_v00_pose(eyes="closed", mouth="sleepy_o", body_dy=2, squash=2, head_dy=1, breath=1, left_arm="sleep_tuck", right_arm="sleep_tuck", arms_in_front=True, feet="seated_splay", feet_dy=-2, shadow_scale=1.18, effect_layer=draw_fx_zzz(0)),
                compose_v00_pose(eyes="closed", mouth="small_o", body_dy=2, squash=2, head_dy=1, breath=1, left_arm="sleep_tuck", right_arm="sleep_tuck", arms_in_front=True, feet="seated_splay", feet_dy=-2, shadow_scale=1.18, effect_layer=draw_fx_zzz(1)),
                compose_v00_pose(eyes="closed", mouth="small_o", body_dy=2, squash=2, head_dy=1, breath=1, left_arm="sleep_tuck", right_arm="sleep_tuck", arms_in_front=True, feet="seated_splay", feet_dy=-2, shadow_scale=1.18, effect_layer=draw_fx_zzz(1)),
                compose_v00_pose(eyes="closed", mouth="sleepy_o", body_dy=2, squash=2, head_dy=2, breath=0, left_arm="sleep_tuck", right_arm="sleep_tuck", arms_in_front=True, feet="seated_splay", feet_dy=-2, shadow_scale=1.15, effect_layer=draw_fx_zzz(2)),
                compose_v00_pose(eyes="closed", mouth="sleepy_o", body_dy=2, squash=2, head_dy=2, breath=-1, left_arm="sleep_tuck", right_arm="sleep_tuck", arms_in_front=True, feet="seated_splay", feet_dy=-2, shadow_scale=1.14, effect_layer=draw_fx_zzz(2)),
                compose_v00_pose(eyes="closed", mouth="sleepy_o", body_dy=2, squash=2, head_dy=2, breath=-1, left_arm="sleep_tuck", right_arm="sleep_tuck", arms_in_front=True, feet="seated_splay", feet_dy=-2, shadow_scale=1.14, effect_layer=draw_fx_zzz(0)),
                compose_v00_pose(eyes="closed", mouth="sleepy_o", body_dy=2, squash=2, head_dy=2, breath=0, left_arm="sleep_tuck", right_arm="sleep_tuck", arms_in_front=True, feet="seated_splay", feet_dy=-2, shadow_scale=1.15, effect_layer=draw_fx_zzz(0)),
            ],
            durations_ms=[280, 260, 300, 320, 260, 260, 280, 280],
            key_poses=["Repouso", "Inspira", "Barriga cheia", "Mantem ar", "Expira", "Relaxa", "Pausa", "Ciclo"],
            effects=["fx_zzz"],
        )
    )

    # D04 — Dormir deitado (8 frames, loop, Lote 4, 2400ms — postura deitada completa!)
    specs.append(
        AnimationSpec(
            anim_id="D04",
            slug="d04_sleep_lying",
            group="D",
            batch=4,
            title="Dormir Deitado",
            description="Postura inteiramente deitada e encolhida apoiando a cabeca V00-B sobre a patinha, com respiracao lenta nas costas e Zzz.",
            loop=True,
            priority=2,
            category="persistent",
            frames_layered=[
                compose_lying_pose(breath=0, eyes="closed", mouth="sleepy_o", effect_layer=draw_fx_zzz(0, base_y=24)),
                compose_lying_pose(breath=1, eyes="closed", mouth="sleepy_o", effect_layer=draw_fx_zzz(0, base_y=24)),
                compose_lying_pose(breath=1, eyes="closed", mouth="small_o", effect_layer=draw_fx_zzz(1, base_y=24)),
                compose_lying_pose(breath=1, eyes="closed", mouth="small_o", effect_layer=draw_fx_zzz(1, base_y=24)),
                compose_lying_pose(breath=0, eyes="closed", mouth="sleepy_o", effect_layer=draw_fx_zzz(2, base_y=24)),
                compose_lying_pose(breath=0, eyes="closed", mouth="sleepy_o", effect_layer=draw_fx_zzz(2, base_y=24)),
                compose_lying_pose(breath=0, eyes="closed", mouth="v_neutral", effect_layer=draw_fx_zzz(0, base_y=24)),
                compose_lying_pose(breath=0, eyes="closed", mouth="sleepy_o", effect_layer=draw_fx_zzz(0, base_y=24)),
            ],
            durations_ms=[300, 280, 320, 340, 280, 280, 300, 300],
            key_poses=["Deitado", "Inspira", "Costas sobem", "Mantem", "Expira", "Sereno", "Sorri dormindo", "Ciclo"],
            effects=["fx_zzz"],
        )
    )

    # D05 — Sonhar (10 frames, loop, Lote 4, 2520ms)
    specs.append(
        AnimationSpec(
            anim_id="D05",
            slug="d05_dreaming",
            group="D",
            batch=4,
            title="Sonhar",
            description="Sapinho deitado sonhando tranquilamente com nuvem de sonho animada (estrelinhas) e sorriso feliz adormecido.",
            loop=True,
            priority=2,
            category="persistent",
            frames_layered=[
                compose_lying_pose(breath=0, eyes="closed", mouth="v_neutral", effect_layer=draw_fx_dream_bubble(0)),
                compose_lying_pose(breath=1, eyes="closed", mouth="v_neutral", effect_layer=draw_fx_dream_bubble(0)),
                compose_lying_pose(breath=1, eyes="happy_arc", mouth="happy_open", effect_layer=draw_fx_dream_bubble(1)),
                compose_lying_pose(breath=1, eyes="happy_arc", mouth="happy_open", effect_layer=draw_fx_dream_bubble(1)),
                compose_lying_pose(breath=0, eyes="closed", mouth="v_neutral", effect_layer=draw_fx_dream_bubble(0)),
                compose_lying_pose(breath=0, eyes="closed", mouth="sleepy_o", effect_layer=draw_fx_dream_bubble(0)),
                compose_lying_pose(breath=1, eyes="closed", mouth="v_neutral", effect_layer=draw_fx_dream_bubble(1)),
                compose_lying_pose(breath=1, eyes="happy_arc", mouth="v_neutral", effect_layer=draw_fx_dream_bubble(1)),
                compose_lying_pose(breath=0, eyes="closed", mouth="v_neutral", effect_layer=draw_fx_dream_bubble(0)),
                compose_lying_pose(breath=0, eyes="closed", mouth="sleepy_o", effect_layer=draw_fx_dream_bubble(0)),
            ],
            durations_ms=[260, 240, 280, 280, 240, 240, 240, 260, 240, 240],
            key_poses=["Dorme", "Nuvem surge", "Sonho bom!", "Sorri dormindo", "Respira", "Pausa", "Pulsa sonho", "Alegre", "Acalma", "Ciclo"],
            effects=["fx_dream_bubble"],
        )
    )

    # D06 — Despertar (10 frames, Lote 1, 1620ms)
    specs.append(
        AnimationSpec(
            anim_id="D06",
            slug="d06_wake_up",
            group="D",
            batch=1,
            title="Despertar",
            description="Transicao de sono sentado -> abrir olhos devagar -> espreguicar -> levantar-se -> sorriso brilhante pronto para o dia.",
            loop=False,
            priority=5,
            category="transition",
            frames_layered=[
                compose_v00_pose(eyes="closed", mouth="sleepy_o", body_dy=2, squash=2, head_dy=2, left_arm="sleep_tuck", right_arm="sleep_tuck", arms_in_front=True, feet="seated_splay", feet_dy=-2, shadow_scale=1.15),
                compose_v00_pose(eyes="half_blink", mouth="v_neutral", body_dy=2, squash=2, head_dy=1, left_arm="seated_front", right_arm="seated_front", arms_in_front=True, feet="seated_splay", feet_dy=-2, shadow_scale=1.15),
                compose_v00_pose(eyes="closed", mouth="yawn_open", body_dy=2, squash=1, head_dy=0, left_arm="up_mid", right_arm="up_mid", feet="seated_splay", feet_dy=-2, shadow_scale=1.15),
                compose_v00_pose(eyes="happy_arc", mouth="happy_open", body_dy=1, squash=1, left_arm="stretch_up", right_arm="stretch_up", feet="squash", feet_dy=-1),
                compose_v00_pose(eyes="sparkle", mouth="v_neutral", body_dy=0, squash=1, left_arm="out_wide", right_arm="out_wide", feet="squash"),
                compose_v00_pose(eyes="sparkle", mouth="happy_open", squash=-1, breath=1, head_dy=-1, left_arm="up_mid", right_arm="up_mid", feet="tiptoe", effect_layer=draw_fx_star(44, 10, sparkle_alt=True)),
                compose_v00_pose(eyes="sparkle", mouth="v_neutral", squash=0, left_arm="down_out", right_arm="down_out", feet="stand"),
                compose_v00_pose(eyes="half_blink", mouth="v_neutral", left_arm="rest", right_arm="rest"),
                compose_v00_pose(eyes="sparkle", mouth="v_neutral", left_arm="rest", right_arm="rest"),
                compose_v00_pose(eyes="open", mouth="v_neutral", left_arm="rest", right_arm="rest"),
            ],
            durations_ms=[220, 170, 220, 180, 140, 160, 140, 100, 140, 150],
            key_poses=["Dormindo", "Abre olhos", "Boceja", "Espreguica", "Levanta", "Energia!", "Assenta", "Pisca", "Pronto", "Repouso"],
            uses_v00e_sparkle=True,
            effects=["fx_star"],
        )
    )
    return specs


def main() -> None:
    all_specs = build_group_c() + build_group_d()
    summary = [export_animation_spec(s) for s in all_specs]
    out_meta = OFFICIAL_SRC_ROOT / "animations" / "_manifest_cd.json"
    out_meta.write_text(json.dumps(summary, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"Exported {len(summary)} animations (Groups C & D) successfully!")


if __name__ == "__main__":
    main()
