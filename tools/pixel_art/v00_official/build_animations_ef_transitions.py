"""Builds Group E (Produtividade: E01-E07), Group F (Interações: F01-F06), and Transitions (T01-T10).

Accessories (`book`, `pencil`, `paper`, `clipboard`, `laptop`, `hachimaki`) and
Effects (`heart`, `star`, `zzz`, `question`, `idea`, `confetti`) always reside on
their own independent `.ase` layers (`Accessory`, `Effect`).
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from accessories_and_effects import (  # noqa: E402
    draw_acc_book,
    draw_acc_clipboard,
    draw_acc_hachimaki,
    draw_acc_laptop,
    draw_acc_paper,
    draw_acc_pencil,
    draw_fx_confetti,
    draw_fx_heart,
    draw_fx_idea,
    draw_fx_question,
    draw_fx_star,
    draw_fx_zzz,
)
from v00_core import (  # noqa: E402
    AnimationSpec,
    CANVAS_H,
    CANVAS_W,
    C_TRANS,
    OFFICIAL_SRC_ROOT,
    compose_v00_pose,
    export_animation_spec,
)


def _merge(*imgs: Image.Image) -> Image.Image:
    out = Image.new("RGBA", (CANVAS_W, CANVAS_H), C_TRANS)
    for im in imgs:
        out.alpha_composite(im)
    return out


def build_group_e() -> list[AnimationSpec]:
    specs: list[AnimationSpec] = []

    # E01 — Estudar (10 frames, loop, Lote 3, 1980ms)
    specs.append(
        AnimationSpec(
            anim_id="E01",
            slug="e01_study",
            group="E",
            batch=3,
            title="Estudar (Livro + Lapis)",
            description="Sapinho sentado estudando: consulta livro aberto, faz anotacoes com lapis e acende lampada de compreensao.",
            loop=True,
            priority=3,
            category="persistent",
            frames_layered=[
                compose_v00_pose(eyes="look_down", body_dy=1, squash=1, left_arm="forward_hold", right_arm="writing_1", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=_merge(draw_acc_book(18, 40, 0), draw_acc_pencil(35, 37, 0))),
                compose_v00_pose(eyes="look_down", head_dx=-1, body_dy=1, squash=1, left_arm="forward_hold", right_arm="writing_2", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=_merge(draw_acc_book(18, 40, 0), draw_acc_pencil(36, 36, 1))),
                compose_v00_pose(eyes="look_down", head_dx=0, body_dy=1, squash=1, left_arm="forward_hold", right_arm="writing_1", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=_merge(draw_acc_book(18, 40, 0), draw_acc_pencil(34, 38, 0))),
                compose_v00_pose(eyes="look_down", head_dx=1, body_dy=1, squash=1, breath=1, left_arm="forward_hold", right_arm="writing_2", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=_merge(draw_acc_book(18, 40, 0), draw_acc_pencil(36, 37, 1))),
                compose_v00_pose(eyes="curious", head_dx=0, body_dy=1, squash=1, left_arm="forward_hold", right_arm="chin_think", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=draw_acc_book(18, 40, 0)),
                compose_v00_pose(eyes="sparkle", mouth="happy_open", body_dy=1, squash=0, head_dy=-1, left_arm="forward_hold", right_arm="up_mid", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=draw_acc_book(18, 40, 0), effect_layer=draw_fx_idea(43, 9, lit=True)),
                compose_v00_pose(eyes="sparkle", mouth="happy_open", body_dy=1, squash=0, head_dy=-1, left_arm="forward_hold", right_arm="up_mid", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=draw_acc_book(18, 40, 0), effect_layer=draw_fx_idea(43, 8, lit=True)),
                compose_v00_pose(eyes="look_down", body_dy=1, squash=1, left_arm="forward_hold", right_arm="writing_1", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=_merge(draw_acc_book(18, 40, 1), draw_acc_pencil(35, 37, 0))),
                compose_v00_pose(eyes="look_down", body_dy=1, squash=1, left_arm="forward_hold", right_arm="writing_2", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=_merge(draw_acc_book(18, 40, 2), draw_acc_pencil(36, 36, 1))),
                compose_v00_pose(eyes="half_blink", body_dy=1, squash=1, left_arm="forward_hold", right_arm="writing_1", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=_merge(draw_acc_book(18, 40, 0), draw_acc_pencil(35, 37, 0))),
            ],
            durations_ms=[220, 180, 180, 200, 220, 240, 240, 170, 170, 160],
            key_poses=["Leitura", "Anota 1", "Anota 2", "Confere", "Pensa", "Entendeu!", "Brilho ideia", "Vira pag.", "Anota 3", "Pisca"],
            uses_v00e_sparkle=True,
            accessories=["acc_book", "acc_pencil"],
            effects=["fx_idea"],
        )
    )

    # E02 — Ler um livro (10 frames, loop, Lote 3, 2060ms)
    specs.append(
        AnimationSpec(
            anim_id="E02",
            slug="e02_read_book",
            group="E",
            batch=3,
            title="Ler um Livro",
            description="Olhos acompanham as paginas da esquerda para a direita, seguido de virada de pagina animada e sorriso de descoberta.",
            loop=True,
            priority=3,
            category="persistent",
            frames_layered=[
                compose_v00_pose(eyes="look_left", head_dx=-1, body_dy=1, squash=1, left_arm="forward_hold", right_arm="forward_hold", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=draw_acc_book(21, 38, 0)),
                compose_v00_pose(eyes="look_down", head_dx=-1, body_dy=1, squash=1, breath=1, left_arm="forward_hold", right_arm="forward_hold", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=draw_acc_book(21, 38, 0)),
                compose_v00_pose(eyes="look_down", head_dx=0, body_dy=1, squash=1, left_arm="forward_hold", right_arm="forward_hold", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=draw_acc_book(21, 38, 0)),
                compose_v00_pose(eyes="look_right", head_dx=1, body_dy=1, squash=1, left_arm="forward_hold", right_arm="forward_hold", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=draw_acc_book(21, 38, 0)),
                compose_v00_pose(eyes="sparkle", mouth="cheeky_v", head_dx=1, body_dy=1, squash=1, left_arm="forward_hold", right_arm="up_mid", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=draw_acc_book(21, 38, 1)),
                compose_v00_pose(eyes="sparkle", mouth="cheeky_v", head_dx=0, body_dy=1, squash=1, left_arm="forward_hold", right_arm="forward_hold", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=draw_acc_book(21, 38, 2)),
                compose_v00_pose(eyes="sparkle", head_dx=-1, body_dy=1, squash=1, breath=1, left_arm="forward_hold", right_arm="forward_hold", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=draw_acc_book(21, 38, 0)),
                compose_v00_pose(eyes="look_down", head_dx=0, body_dy=1, squash=1, left_arm="forward_hold", right_arm="forward_hold", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=draw_acc_book(21, 38, 0)),
                compose_v00_pose(eyes="half_blink", head_dx=0, body_dy=1, squash=1, left_arm="forward_hold", right_arm="forward_hold", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=draw_acc_book(21, 38, 0)),
                compose_v00_pose(eyes="look_left", head_dx=-1, body_dy=1, squash=1, left_arm="forward_hold", right_arm="forward_hold", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=draw_acc_book(21, 38, 0)),
            ],
            durations_ms=[240, 220, 220, 240, 170, 170, 220, 220, 120, 240],
            key_poses=["Pag. esq.", "Le linha", "Centro", "Pag. dir.", "Vira pag. 1", "Vira pag. 2", "Interessado", "Continua", "Pisca", "Ciclo"],
            uses_v00e_sparkle=True,
            accessories=["acc_book"],
        )
    )

    # E03 — Escrever (10 frames, loop, Lote 3, 1620ms)
    specs.append(
        AnimationSpec(
            anim_id="E03",
            slug="e03_write",
            group="E",
            batch=3,
            title="Escrever (Papel + Lapis)",
            description="Patinha direita escrevendo com lapis amarelo sobre folha creme com novas linhas surgindo progressivamente.",
            loop=True,
            priority=3,
            category="persistent",
            frames_layered=[
                compose_v00_pose(eyes="look_down", mouth="flat_focused", body_dy=1, squash=1, left_arm="forward_hold", right_arm="writing_1", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=_merge(draw_acc_paper(20, 41, 1), draw_acc_pencil(36, 36, 0))),
                compose_v00_pose(eyes="look_down", mouth="flat_focused", body_dy=1, squash=1, left_arm="forward_hold", right_arm="writing_2", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=_merge(draw_acc_paper(20, 41, 1), draw_acc_pencil(39, 36, 1))),
                compose_v00_pose(eyes="look_down", mouth="flat_focused", head_dx=1, body_dy=1, squash=1, left_arm="forward_hold", right_arm="writing_1", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=_merge(draw_acc_paper(20, 41, 2), draw_acc_pencil(37, 38, 0))),
                compose_v00_pose(eyes="look_down", mouth="flat_focused", head_dx=1, body_dy=1, squash=1, breath=1, left_arm="forward_hold", right_arm="writing_2", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=_merge(draw_acc_paper(20, 41, 2), draw_acc_pencil(40, 38, 1))),
                compose_v00_pose(eyes="look_down", mouth="flat_focused", head_dx=0, body_dy=1, squash=1, left_arm="forward_hold", right_arm="writing_1", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=_merge(draw_acc_paper(20, 41, 3), draw_acc_pencil(36, 40, 0))),
                compose_v00_pose(eyes="look_down", mouth="flat_focused", head_dx=1, body_dy=1, squash=1, left_arm="forward_hold", right_arm="writing_2", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=_merge(draw_acc_paper(20, 41, 3), draw_acc_pencil(40, 40, 1))),
                compose_v00_pose(eyes="look_down", mouth="v_neutral", head_dx=0, body_dy=1, squash=1, left_arm="forward_hold", right_arm="writing_1", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=_merge(draw_acc_paper(20, 41, 4), draw_acc_pencil(38, 42, 0))),
                compose_v00_pose(eyes="sparkle", mouth="happy_open", body_dy=1, squash=0, left_arm="forward_hold", right_arm="up_mid", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=_merge(draw_acc_paper(20, 41, 4), draw_acc_pencil(47, 22, 1)), effect_layer=draw_fx_star(43, 10, sparkle_alt=True)),
                compose_v00_pose(eyes="sparkle", mouth="v_neutral", body_dy=1, squash=1, left_arm="forward_hold", right_arm="writing_1", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=_merge(draw_acc_paper(20, 41, 4), draw_acc_pencil(38, 37, 0))),
                compose_v00_pose(eyes="half_blink", body_dy=1, squash=1, left_arm="forward_hold", right_arm="writing_1", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=_merge(draw_acc_paper(20, 41, 1), draw_acc_pencil(36, 36, 0))),
            ],
            durations_ms=[150, 150, 150, 150, 150, 150, 170, 240, 160, 150],
            key_poses=["Linha 1", "Traco", "Linha 2", "Traco", "Linha 3", "Traco", "Linha 4", "Concluiu!", "Revisa", "Nova folha"],
            uses_v00e_sparkle=True,
            accessories=["acc_paper", "acc_pencil"],
            effects=["fx_star"],
        )
    )

    # E04 — Pensar (10 frames, Lote 3, 1860ms)
    specs.append(
        AnimationSpec(
            anim_id="E04",
            slug="e04_think",
            group="E",
            batch=3,
            title="Pensar (Eureka!)",
            description="Mao no queixo, olhar para cima ponderando com '?' ate acender a lampada dourada de ideia com sorriso brilhante.",
            loop=False,
            priority=4,
            category="temporary",
            frames_layered=[
                compose_v00_pose(eyes="open"),
                compose_v00_pose(eyes="look_up", head_dx=-1, right_arm="chin_think", arms_in_front=True),
                compose_v00_pose(eyes="look_up", head_dx=-1, breath=1, right_arm="chin_think", arms_in_front=True, effect_layer=draw_fx_question(43, 10)),
                compose_v00_pose(eyes="look_up", head_dx=0, right_arm="chin_think", arms_in_front=True, effect_layer=draw_fx_question(43, 9)),
                compose_v00_pose(eyes="focused", head_dx=1, mouth="flat_focused", right_arm="chin_think", arms_in_front=True, effect_layer=draw_fx_idea(43, 9, lit=False)),
                compose_v00_pose(eyes="sparkle", mouth="happy_open", jump_height=2, left_arm="down_out", right_arm="up_high", feet="tiptoe", effect_layer=draw_fx_idea(43, 8, lit=True)),
                compose_v00_pose(eyes="happy_arc", mouth="happy_open", jump_height=2, left_arm="up_mid", right_arm="up_high", feet="air_tuck", blush="soft", effect_layer=draw_fx_idea(43, 8, lit=True)),
                compose_v00_pose(eyes="sparkle", mouth="happy_open", squash=1, left_arm="down_out", right_arm="up_mid", feet="squash", effect_layer=draw_fx_idea(43, 9, lit=True)),
                compose_v00_pose(eyes="sparkle", mouth="v_neutral", left_arm="rest", right_arm="rest"),
                compose_v00_pose(eyes="open", mouth="v_neutral"),
            ],
            durations_ms=[140, 180, 260, 240, 200, 180, 220, 160, 140, 140],
            key_poses=["Base", "Mao queixo", "Reflete ?", "Pondera", "Quase la", "Eureka!", "Comemora", "Pousa", "Pronto", "Repouso"],
            uses_v00e_sparkle=True,
            effects=["fx_question", "fx_idea"],
        )
    )

    # E05 — Organizar lista de tarefas (10 frames, Lote 3, 1780ms)
    specs.append(
        AnimationSpec(
            anim_id="E05",
            slug="e05_organize_tasks",
            group="E",
            batch=3,
            title="Organizar Tarefas (Prancheta)",
            description="Segurando prancheta de madeira com checklist, marcando itens em verde com o lapis e acenando positivamente.",
            loop=False,
            priority=4,
            category="temporary",
            frames_layered=[
                compose_v00_pose(eyes="look_down", left_arm="forward_hold", right_arm="writing_1", arms_in_front=True, accessory_layer=_merge(draw_acc_clipboard(21, 36, 0), draw_acc_pencil(33, 36, 0))),
                compose_v00_pose(eyes="look_down", head_dy=1, left_arm="forward_hold", right_arm="writing_2", arms_in_front=True, accessory_layer=_merge(draw_acc_clipboard(21, 36, 1), draw_acc_pencil(35, 37, 1))),
                compose_v00_pose(eyes="sparkle", left_arm="forward_hold", right_arm="writing_1", arms_in_front=True, accessory_layer=_merge(draw_acc_clipboard(21, 36, 1), draw_acc_pencil(33, 39, 0))),
                compose_v00_pose(eyes="look_down", head_dy=1, left_arm="forward_hold", right_arm="writing_2", arms_in_front=True, accessory_layer=_merge(draw_acc_clipboard(21, 36, 2), draw_acc_pencil(35, 40, 1))),
                compose_v00_pose(eyes="sparkle", breath=1, left_arm="forward_hold", right_arm="writing_1", arms_in_front=True, accessory_layer=_merge(draw_acc_clipboard(21, 36, 2), draw_acc_pencil(33, 42, 0))),
                compose_v00_pose(eyes="look_down", head_dy=1, left_arm="forward_hold", right_arm="writing_2", arms_in_front=True, accessory_layer=_merge(draw_acc_clipboard(21, 36, 3), draw_acc_pencil(35, 43, 1))),
                compose_v00_pose(eyes="happy_arc", mouth="happy_open", breath=1, head_dy=-1, left_arm="forward_hold", right_arm="up_mid", arms_in_front=True, blush="soft", accessory_layer=draw_acc_clipboard(21, 35, 3), effect_layer=draw_fx_star(43, 10)),
                compose_v00_pose(eyes="happy_arc", mouth="happy_open", left_arm="forward_hold", right_arm="up_high", arms_in_front=True, blush="soft", accessory_layer=draw_acc_clipboard(21, 35, 3), effect_layer=draw_fx_star(43, 9, sparkle_alt=True)),
                compose_v00_pose(eyes="sparkle", mouth="v_neutral", left_arm="forward_hold", right_arm="forward_hold", arms_in_front=True, accessory_layer=draw_acc_clipboard(21, 36, 3)),
                compose_v00_pose(eyes="open", mouth="v_neutral", left_arm="rest", right_arm="rest"),
            ],
            durations_ms=[170, 170, 160, 170, 160, 180, 220, 220, 170, 160],
            key_poses=["Lista 0/3", "Marca 1", "Confere", "Marca 2", "Avanca", "Marca 3!", "Tudo pronto", "Brilha!", "Guarda", "Repouso"],
            uses_v00e_sparkle=True,
            accessories=["acc_clipboard", "acc_pencil"],
            effects=["fx_star"],
        )
    )

    # E06 — Trabalhar no computador (10 frames, loop, Lote 3, 1520ms)
    specs.append(
        AnimationSpec(
            anim_id="E06",
            slug="e06_computer",
            group="E",
            batch=3,
            title="Trabalhar no Computador",
            description="Digitacao ritmica alternando as duas patinhas no notebook com tela iluminada animada e olhar focado.",
            loop=True,
            priority=3,
            category="persistent",
            frames_layered=[
                compose_v00_pose(eyes="focused", mouth="flat_focused", body_dy=1, squash=1, left_arm="typing_1", right_arm="typing_2", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=draw_acc_laptop(19, 42, 0, tap_side=1)),
                compose_v00_pose(eyes="focused", mouth="flat_focused", body_dy=1, squash=1, left_arm="typing_2", right_arm="typing_1", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=draw_acc_laptop(19, 42, 1, tap_side=2)),
                compose_v00_pose(eyes="focused", mouth="flat_focused", head_dx=-1, body_dy=1, squash=1, left_arm="typing_1", right_arm="typing_2", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=draw_acc_laptop(19, 42, 2, tap_side=1)),
                compose_v00_pose(eyes="focused", mouth="flat_focused", head_dx=0, body_dy=1, squash=1, breath=1, left_arm="typing_2", right_arm="typing_1", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=draw_acc_laptop(19, 42, 0, tap_side=2)),
                compose_v00_pose(eyes="focused", mouth="flat_focused", head_dx=1, body_dy=1, squash=1, left_arm="typing_1", right_arm="typing_2", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=draw_acc_laptop(19, 42, 1, tap_side=1)),
                compose_v00_pose(eyes="focused", mouth="flat_focused", head_dx=0, body_dy=1, squash=1, left_arm="typing_2", right_arm="typing_1", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=draw_acc_laptop(19, 42, 2, tap_side=2)),
                compose_v00_pose(eyes="sparkle", mouth="v_neutral", body_dy=1, squash=1, left_arm="typing_1", right_arm="typing_1", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=draw_acc_laptop(19, 42, 0, tap_side=1)),
                compose_v00_pose(eyes="focused", mouth="flat_focused", body_dy=1, squash=1, left_arm="typing_2", right_arm="typing_1", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=draw_acc_laptop(19, 42, 1, tap_side=2)),
                compose_v00_pose(eyes="half_blink", mouth="flat_focused", body_dy=1, squash=1, left_arm="typing_1", right_arm="typing_2", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=draw_acc_laptop(19, 42, 2, tap_side=1)),
                compose_v00_pose(eyes="focused", mouth="flat_focused", body_dy=1, squash=1, left_arm="typing_2", right_arm="typing_1", arms_in_front=True, feet="seated_splay", feet_dy=-1, accessory_layer=draw_acc_laptop(19, 42, 0, tap_side=2)),
            ],
            durations_ms=[140, 140, 150, 150, 150, 140, 210, 140, 130, 170],
            key_poses=["Digita 1", "Digita 2", "Olha esq.", "Inspira", "Olha dir.", "Digita 3", "Compilou!", "Digita 4", "Pisca", "Ciclo"],
            uses_v00e_sparkle=True,
            accessories=["acc_laptop"],
        )
    )

    # E07 — Concentração com faixa Hachimaki (10 frames, loop, Lote 1 & 3, 1820ms)
    specs.append(
        AnimationSpec(
            anim_id="E07",
            slug="e07_focus_hachimaki",
            group="E",
            batch=1,
            title="Concentracao (Hachimaki)",
            description="Modo foco profundo com faixa Hachimaki em camada independente, fitinhas esvoacantes, respiracao firme e olhar determinado.",
            loop=True,
            priority=3,
            category="persistent",
            frames_layered=[
                compose_v00_pose(eyes="focused", mouth="determined", squash=1, left_arm="rest", right_arm="rest", feet="squash", accessory_layer=draw_acc_hachimaki(0, 1, 0)),
                compose_v00_pose(eyes="focused", mouth="determined", squash=1, breath=1, left_arm="rest", right_arm="rest", feet="squash", accessory_layer=draw_acc_hachimaki(0, 1, 1)),
                compose_v00_pose(eyes="focused", mouth="determined", squash=0, breath=1, head_dy=-1, left_arm="rest", right_arm="rest", feet="stand", accessory_layer=draw_acc_hachimaki(0, -1, 2)),
                compose_v00_pose(eyes="focused", mouth="determined", squash=0, breath=1, head_dy=-1, left_arm="rest", right_arm="rest", feet="stand", accessory_layer=draw_acc_hachimaki(0, -1, 0)),
                compose_v00_pose(eyes="focused", mouth="determined", squash=1, breath=0, left_arm="rest", right_arm="rest", feet="squash", accessory_layer=draw_acc_hachimaki(0, 1, 1)),
                compose_v00_pose(eyes="focused", mouth="determined", squash=1, left_arm="rest", right_arm="rest", feet="squash", accessory_layer=draw_acc_hachimaki(0, 1, 2)),
                compose_v00_pose(eyes="half_blink", mouth="determined", squash=1, left_arm="rest", right_arm="rest", feet="squash", accessory_layer=draw_acc_hachimaki(0, 1, 0)),
                compose_v00_pose(eyes="focused", mouth="determined", squash=1, left_arm="rest", right_arm="rest", feet="squash", accessory_layer=draw_acc_hachimaki(0, 1, 1)),
                compose_v00_pose(eyes="focused", mouth="determined", squash=1, breath=1, left_arm="rest", right_arm="rest", feet="squash", accessory_layer=draw_acc_hachimaki(0, 1, 2)),
                compose_v00_pose(eyes="focused", mouth="determined", squash=1, left_arm="rest", right_arm="rest", feet="squash", accessory_layer=draw_acc_hachimaki(0, 1, 0)),
            ],
            durations_ms=[200, 190, 200, 220, 190, 190, 110, 170, 180, 170],
            key_poses=["Base foco", "Inspira", "Fita vento", "Apice foco", "Expira", "Firme", "Pisca", "Retoma", "Fita vento", "Ciclo"],
            accessories=["acc_hachimaki"],
        )
    )
    return specs


def build_group_f() -> list[AnimationSpec]:
    specs: list[AnimationSpec] = []

    # F01 — Receber carinho (10 frames, Lote 1, 1540ms)
    specs.append(
        AnimationSpec(
            anim_id="F01",
            slug="f01_pet_affection",
            group="F",
            batch=1,
            title="Receber Carinho",
            description="Acolhimento afetuoso ao toque: leve squash de aconchego, olhos felizes em arco, bochechas rosadas, balanco doce e coracoes.",
            loop=False,
            priority=7,
            category="temporary",
            frames_layered=[
                compose_v00_pose(eyes="sparkle", blush="soft"),
                compose_v00_pose(eyes="happy_arc", mouth="happy_open", squash=1, blush="bright", left_arm="cheek_hug", right_arm="cheek_hug", arms_in_front=True, effect_layer=draw_fx_heart(43, 12)),
                compose_v00_pose(eyes="happy_arc", mouth="happy_open", squash=2, body_dx=-1, blush="bright", left_arm="cheek_hug", right_arm="cheek_hug", arms_in_front=True, feet="squash", effect_layer=draw_fx_heart(43, 10, big=True)),
                compose_v00_pose(eyes="happy_arc", mouth="happy_open", squash=1, body_dx=0, blush="bright", left_arm="up_mid", right_arm="up_mid", effect_layer=_merge(draw_fx_heart(43, 9), draw_fx_heart(15, 11))),
                compose_v00_pose(eyes="happy_arc", mouth="happy_open", squash=2, body_dx=1, blush="bright", left_arm="cheek_hug", right_arm="cheek_hug", arms_in_front=True, feet="squash", effect_layer=_merge(draw_fx_heart(43, 8), draw_fx_heart(14, 9, big=True))),
                compose_v00_pose(eyes="happy_arc", mouth="happy_open", squash=1, body_dx=0, blush="bright", left_arm="cheek_hug", right_arm="cheek_hug", arms_in_front=True, effect_layer=draw_fx_heart(15, 8)),
                compose_v00_pose(eyes="sparkle", mouth="happy_open", breath=1, blush="soft", left_arm="down_out", right_arm="down_out"),
                compose_v00_pose(eyes="sparkle", mouth="v_neutral", blush="soft", left_arm="rest", right_arm="rest"),
                compose_v00_pose(eyes="half_blink", mouth="v_neutral"),
                compose_v00_pose(eyes="open", mouth="v_neutral"),
            ],
            durations_ms=[110, 140, 190, 160, 190, 180, 160, 160, 100, 150],
            key_poses=["Toque", "Acolhe", "Balanca esq.", "Alegre", "Balanca dir.", "Coracoes", "Sorriso", "Acalma", "Pisca", "Repouso"],
            uses_v00e_sparkle=True,
            effects=["fx_heart"],
        )
    )

    # F02 — Acenar (10 frames, Lote 2, 1460ms)
    specs.append(
        AnimationSpec(
            anim_id="F02",
            slug="f02_wave",
            group="F",
            batch=2,
            title="Acenar (Boas-vindas)",
            description="Saudacao calorosa erguendo o braco direito em 3 acenos fluidos com leve inclinacao da cabeca e sorriso brilhante.",
            loop=False,
            priority=6,
            category="temporary",
            frames_layered=[
                compose_v00_pose(eyes="sparkle"),
                compose_v00_pose(eyes="sparkle", mouth="happy_open", right_arm="up_mid", blush="soft"),
                compose_v00_pose(eyes="happy_arc", mouth="happy_open", head_dx=-1, right_arm="wave_1", blush="soft"),
                compose_v00_pose(eyes="happy_arc", mouth="happy_open", head_dx=0, right_arm="wave_2", blush="soft", effect_layer=draw_fx_star(44, 10, sparkle_alt=True)),
                compose_v00_pose(eyes="happy_arc", mouth="happy_open", head_dx=-1, right_arm="wave_1", blush="soft"),
                compose_v00_pose(eyes="happy_arc", mouth="happy_open", head_dx=0, right_arm="wave_2", blush="soft"),
                compose_v00_pose(eyes="sparkle", mouth="happy_open", head_dx=-1, right_arm="wave_1", blush="soft"),
                compose_v00_pose(eyes="sparkle", mouth="v_neutral", head_dx=0, right_arm="up_mid"),
                compose_v00_pose(eyes="sparkle", mouth="v_neutral", right_arm="down_out"),
                compose_v00_pose(eyes="open", mouth="v_neutral", right_arm="rest"),
            ],
            durations_ms=[120, 120, 140, 140, 140, 140, 150, 140, 150, 220],
            key_poses=["Base", "Ergue mao", "Aceno 1", "Aceno 2", "Aceno 3", "Aceno 4", "Sorriso", "Abaixa", "Solta", "Repouso"],
            uses_v00e_sparkle=True,
            effects=["fx_star"],
        )
    )

    # F03 — Reagir ao toque (8 frames, Lote 1, 1020ms)
    specs.append(
        AnimationSpec(
            anim_id="F03",
            slug="f03_tap_react",
            group="F",
            batch=1,
            title="Reagir ao Toque (Boing)",
            description="Resposta elastica instantanea ao toque rapido: compressao -> pulinho surpreso -> risadinha simpatica.",
            loop=False,
            priority=6,
            category="temporary",
            frames_layered=[
                compose_v00_pose(eyes="wide", mouth="small_o", squash=2, left_arm="out_wide", right_arm="out_wide", feet="squash"),
                compose_v00_pose(eyes="surprised", mouth="small_o", squash=-1, jump_height=2, left_arm="up_mid", right_arm="up_mid", feet="tiptoe"),
                compose_v00_pose(eyes="happy_arc", mouth="happy_open", jump_height=3, left_arm="up_high", right_arm="up_high", feet="air_tuck", blush="soft", effect_layer=draw_fx_star(43, 10, sparkle_alt=True)),
                compose_v00_pose(eyes="happy_arc", mouth="happy_open", jump_height=1, left_arm="up_mid", right_arm="up_mid", feet="stand", blush="soft"),
                compose_v00_pose(eyes="happy_arc", mouth="happy_open", squash=2, left_arm="down_out", right_arm="down_out", feet="squash", blush="soft"),
                compose_v00_pose(eyes="sparkle", mouth="cheeky_v", squash=1, left_arm="rest", right_arm="rest"),
                compose_v00_pose(eyes="sparkle", mouth="v_neutral", left_arm="rest", right_arm="rest"),
                compose_v00_pose(eyes="open", mouth="v_neutral"),
            ],
            durations_ms=[100, 95, 160, 95, 130, 140, 140, 160],
            key_poses=["Boing!", "Impulso", "Risadinha", "Desce", "Amortece", "Sorriso", "Acalma", "Repouso"],
            uses_v00e_sparkle=True,
            effects=["fx_star"],
        )
    )

    # F04 — Comemorar tarefa concluída (12 frames, Lote 1, 1560ms — intensidade média!)
    specs.append(
        AnimationSpec(
            anim_id="F04",
            slug="f04_task_complete",
            group="F",
            batch=1,
            title="Comemorar Tarefa Concluida",
            description="Celebracao proporcional a uma tarefa/habito concluido: antecipacao, pulo alegre com punhos erguidos e estrelas douradas.",
            loop=False,
            priority=8,
            category="temporary",
            frames_layered=[
                compose_v00_pose(eyes="sparkle"),
                compose_v00_pose(eyes="sparkle", squash=2, left_arm="down_out", right_arm="down_out", feet="squash"),
                compose_v00_pose(eyes="sparkle", mouth="happy_open", squash=-1, jump_height=2, left_arm="up_mid", right_arm="up_mid", feet="tiptoe"),
                compose_v00_pose(eyes="happy_arc", mouth="big_smile", jump_height=4, left_arm="celebrate_1", right_arm="celebrate_1", feet="air_tuck", blush="bright", effect_layer=draw_fx_star(43, 10)),
                compose_v00_pose(eyes="happy_arc", mouth="big_smile", jump_height=4, left_arm="celebrate_2", right_arm="celebrate_2", feet="air_tuck", blush="bright", effect_layer=_merge(draw_fx_star(43, 9), draw_fx_star(14, 10, sparkle_alt=True))),
                compose_v00_pose(eyes="sparkle", mouth="happy_open", jump_height=2, left_arm="up_high", right_arm="up_high", feet="air_spread", blush="soft", effect_layer=draw_fx_star(14, 9)),
                compose_v00_pose(eyes="happy_arc", mouth="happy_open", squash=2, left_arm="out_wide", right_arm="out_wide", feet="squash", blush="soft"),
                compose_v00_pose(eyes="sparkle", mouth="happy_open", squash=0, left_arm="up_mid", right_arm="up_mid", blush="soft"),
                compose_v00_pose(eyes="sparkle", mouth="happy_open", breath=1, left_arm="up_mid", right_arm="up_mid"),
                compose_v00_pose(eyes="sparkle", mouth="v_neutral", left_arm="down_out", right_arm="down_out"),
                compose_v00_pose(eyes="sparkle", mouth="v_neutral", left_arm="rest", right_arm="rest"),
                compose_v00_pose(eyes="open", mouth="v_neutral"),
            ],
            durations_ms=[100, 115, 85, 140, 170, 100, 130, 140, 150, 130, 140, 160],
            key_poses=["Base", "Antecipacao", "Impulso", "Salto!", "Apice + estrelas", "Descida", "Pousa", "Orgulhoso", "Mantem", "Relaxa", "Sorriso", "Repouso"],
            uses_v00e_sparkle=True,
            effects=["fx_star"],
        )
    )

    # F05 — Dançar (12 frames, loop, Lote 4, 1560ms)
    specs.append(
        AnimationSpec(
            anim_id="F05",
            slug="f05_dance",
            group="F",
            batch=4,
            title="Dancar (Ritmo Alegre)",
            description="Danca ritmica com passos laterais alternados, bracos em balanco oposto, olhos felizes, bochechas rosadas e estrelas.",
            loop=True,
            priority=7,
            category="temporary",
            frames_layered=[
                compose_v00_pose(eyes="happy_arc", mouth="happy_open", body_dx=-2, head_dx=-1, left_arm="celebrate_1", right_arm="down_out", feet="dance_l", blush="soft", effect_layer=draw_fx_star(14, 11, sparkle_alt=True)),
                compose_v00_pose(eyes="sparkle", mouth="happy_open", body_dx=-1, squash=1, left_arm="up_mid", right_arm="up_mid", feet="squash", blush="soft"),
                compose_v00_pose(eyes="happy_arc", mouth="big_smile", body_dx=0, jump_height=2, left_arm="up_high", right_arm="up_high", feet="tiptoe", blush="bright", effect_layer=draw_fx_star(43, 10)),
                compose_v00_pose(eyes="happy_arc", mouth="happy_open", body_dx=2, head_dx=1, left_arm="down_out", right_arm="celebrate_1", feet="dance_r", blush="soft", effect_layer=draw_fx_star(43, 11, sparkle_alt=True)),
                compose_v00_pose(eyes="sparkle", mouth="happy_open", body_dx=1, squash=1, left_arm="up_mid", right_arm="up_mid", feet="squash", blush="soft"),
                compose_v00_pose(eyes="happy_arc", mouth="big_smile", body_dx=0, jump_height=2, left_arm="celebrate_2", right_arm="celebrate_2", feet="air_tuck", blush="bright", effect_layer=draw_fx_confetti(0)),
                compose_v00_pose(eyes="happy_arc", mouth="happy_open", body_dx=-2, head_dx=-1, left_arm="celebrate_2", right_arm="out_wide", feet="dance_l", blush="soft", effect_layer=draw_fx_confetti(1)),
                compose_v00_pose(eyes="sparkle", mouth="happy_open", body_dx=-1, squash=1, left_arm="down_out", right_arm="up_mid", feet="squash", blush="soft"),
                compose_v00_pose(eyes="starry", mouth="big_smile", body_dx=0, jump_height=2, left_arm="celebrate_1", right_arm="celebrate_1", feet="tiptoe", blush="bright", effect_layer=draw_fx_star(14, 10)),
                compose_v00_pose(eyes="happy_arc", mouth="happy_open", body_dx=2, head_dx=1, left_arm="out_wide", right_arm="celebrate_2", feet="dance_r", blush="soft", effect_layer=draw_fx_confetti(2)),
                compose_v00_pose(eyes="sparkle", mouth="happy_open", body_dx=0, squash=1, left_arm="up_mid", right_arm="down_out", feet="squash", blush="soft"),
                compose_v00_pose(eyes="sparkle", mouth="happy_open", body_dx=-1, breath=1, left_arm="up_mid", right_arm="down_out", feet="stand", blush="soft"),
            ],
            durations_ms=[135, 115, 135, 135, 115, 145, 135, 115, 140, 135, 115, 140],
            key_poses=["Passo esq.", "Groove", "Pulo 1", "Passo dir.", "Groove", "Confete!", "Passo esq. 2", "Balanca", "Estrela!", "Passo dir. 2", "Groove", "Ciclo"],
            uses_v00e_sparkle=True,
            effects=["fx_star", "fx_confetti"],
        )
    )

    # F06 — Celebrar Level-Up (16 frames, Lote 4, 2120ms — grande marco máximo!)
    specs.append(
        AnimationSpec(
            anim_id="F06",
            slug="f06_level_up",
            group="F",
            batch=4,
            title="Celebrar Level-Up!",
            description="Grande comemoracao de marco maximo: antecipacao profunda, salto duplo alto com olhos estrelados, explosao de confetes e pose triunfante.",
            loop=False,
            priority=10,
            category="temporary",
            frames_layered=[
                compose_v00_pose(eyes="sparkle"),
                compose_v00_pose(eyes="focused", squash=2, left_arm="down_out", right_arm="down_out", feet="squash"),
                compose_v00_pose(eyes="focused", squash=3, left_arm="out_wide", right_arm="out_wide", feet="squash"),
                compose_v00_pose(eyes="starry", mouth="big_smile", squash=-2, jump_height=3, left_arm="celebrate_1", right_arm="celebrate_1", feet="tiptoe", blush="bright", effect_layer=draw_fx_confetti(0)),
                compose_v00_pose(eyes="starry", mouth="big_smile", jump_height=4, left_arm="celebrate_2", right_arm="celebrate_2", feet="air_tuck", blush="bright", effect_layer=_merge(draw_fx_confetti(1), draw_fx_star(43, 9))),
                compose_v00_pose(eyes="happy_arc", mouth="big_smile", jump_height=4, head_dy=-1, left_arm="celebrate_2", right_arm="celebrate_2", feet="air_tuck", blush="bright", effect_layer=_merge(draw_fx_confetti(2), draw_fx_star(14, 10), draw_fx_star(43, 9))),
                compose_v00_pose(eyes="starry", mouth="big_smile", jump_height=3, left_arm="celebrate_1", right_arm="celebrate_1", feet="air_spread", blush="bright", effect_layer=draw_fx_confetti(3)),
                compose_v00_pose(eyes="happy_arc", mouth="big_smile", squash=3, left_arm="out_wide", right_arm="out_wide", feet="squash", blush="bright", effect_layer=draw_fx_confetti(0)),
                compose_v00_pose(eyes="starry", mouth="big_smile", squash=-1, jump_height=4, left_arm="celebrate_1", right_arm="celebrate_2", feet="air_tuck", blush="bright", effect_layer=_merge(draw_fx_confetti(1), draw_fx_star(43, 10))),
                compose_v00_pose(eyes="happy_arc", mouth="big_smile", jump_height=4, left_arm="celebrate_2", right_arm="celebrate_1", feet="air_tuck", blush="bright", effect_layer=_merge(draw_fx_confetti(2), draw_fx_star(14, 10))),
                compose_v00_pose(eyes="starry", mouth="happy_open", jump_height=2, left_arm="up_high", right_arm="up_high", feet="stand", blush="bright", effect_layer=draw_fx_confetti(3)),
                compose_v00_pose(eyes="happy_arc", mouth="big_smile", squash=2, left_arm="celebrate_1", right_arm="celebrate_1", feet="squash", blush="bright", effect_layer=draw_fx_star(43, 9)),
                compose_v00_pose(eyes="starry", mouth="big_smile", breath=1, head_dy=-1, left_arm="celebrate_2", right_arm="celebrate_2", feet="stand", blush="bright", effect_layer=_merge(draw_fx_star(43, 8), draw_fx_star(14, 10))),
                compose_v00_pose(eyes="happy_arc", mouth="happy_open", left_arm="up_mid", right_arm="up_mid", blush="soft"),
                compose_v00_pose(eyes="sparkle", mouth="v_neutral", left_arm="down_out", right_arm="down_out"),
                compose_v00_pose(eyes="open", mouth="v_neutral", left_arm="rest", right_arm="rest"),
            ],
            durations_ms=[95, 110, 140, 90, 130, 175, 100, 130, 110, 165, 100, 135, 220, 150, 130, 140],
            key_poses=["Base", "Prepara", "Squash max", "Impulso!", "Salto 1", "Apice maximo!", "Desce 1", "Rebote", "Salto 2!", "Apice 2", "Desce 2", "Pousa", "Triunfo!", "Orgulho", "Acalma", "Repouso"],
            uses_v00e_sparkle=True,
            effects=["fx_star", "fx_confetti"],
        )
    )
    return specs


def build_transitions() -> list[AnimationSpec]:
    """10 explicit transition bridges preventing abrupt teleporting between incompatible states."""
    specs: list[AnimationSpec] = []

    # T01 — Em pé -> Sentado (6 frames, 760ms)
    specs.append(
        AnimationSpec(
            anim_id="T01", slug="t01_stand_to_sit", group="T", batch=0,
            title="Transicao: Em Pe -> Sentado",
            description="Ponte fluida para iniciar leitura, estudo, computador ou sono sentado sem teletransporte.",
            loop=False, priority=4, category="transition",
            frames_layered=[
                compose_v00_pose(eyes="open"),
                compose_v00_pose(eyes="open", squash=1, left_arm="down_out", right_arm="down_out", feet="squash"),
                compose_v00_pose(eyes="half_blink", squash=2, left_arm="forward_hold", right_arm="forward_hold", arms_in_front=True, feet="squash"),
                compose_v00_pose(eyes="open", body_dy=1, squash=2, left_arm="seated_front", right_arm="seated_front", arms_in_front=True, feet="seated_splay", feet_dy=-1),
                compose_v00_pose(eyes="open", body_dy=2, squash=3, left_arm="seated_front", right_arm="seated_front", arms_in_front=True, feet="seated_splay", feet_dy=-2, shadow_scale=1.18),
                compose_v00_pose(eyes="open", body_dy=2, squash=2, left_arm="seated_front", right_arm="seated_front", arms_in_front=True, feet="seated_splay", feet_dy=-2, shadow_scale=1.15),
            ],
            durations_ms=[110, 110, 110, 120, 150, 160],
            key_poses=["Em pe", "Abaixa", "Recolhe", "Senta", "Amortece", "Sentado"],
        )
    )

    # T02 — Sentado -> Em pé (6 frames, 760ms)
    specs.append(
        AnimationSpec(
            anim_id="T02", slug="t02_sit_to_stand", group="T", batch=0,
            title="Transicao: Sentado -> Em Pe",
            description="Retorno natural da postura sentada para o repouso em pe.",
            loop=False, priority=4, category="transition",
            frames_layered=[
                compose_v00_pose(eyes="open", body_dy=2, squash=2, left_arm="seated_front", right_arm="seated_front", arms_in_front=True, feet="seated_splay", feet_dy=-2, shadow_scale=1.15),
                compose_v00_pose(eyes="focused", body_dy=2, squash=3, head_dy=1, left_arm="seated_front", right_arm="seated_front", arms_in_front=True, feet="seated_splay", feet_dy=-2, shadow_scale=1.18),
                compose_v00_pose(eyes="open", body_dy=1, squash=2, left_arm="forward_hold", right_arm="forward_hold", arms_in_front=True, feet="squash", feet_dy=-1),
                compose_v00_pose(eyes="open", squash=1, left_arm="down_out", right_arm="down_out", feet="squash"),
                compose_v00_pose(eyes="sparkle", squash=-1, breath=1, head_dy=-1, left_arm="rest", right_arm="rest", feet="tiptoe"),
                compose_v00_pose(eyes="open", left_arm="rest", right_arm="rest", feet="stand"),
            ],
            durations_ms=[120, 120, 110, 120, 130, 160],
            key_poses=["Sentado", "Impulso", "Sobe", "Recolhe", "Overshoot", "Em pe"],
            uses_v00e_sparkle=True,
        )
    )

    # T03 — Repouso -> Foco (8 frames, 1080ms — coloca faixa Hachimaki!)
    specs.append(
        AnimationSpec(
            anim_id="T03", slug="t03_idle_to_focus", group="T", batch=0,
            title="Transicao: Repouso -> Foco",
            description="Sapinho levanta as patinhas, ajusta a faixa Hachimaki na testa e assume a base determinada de foco.",
            loop=False, priority=5, category="transition",
            frames_layered=[
                compose_v00_pose(eyes="open"),
                compose_v00_pose(eyes="focused", left_arm="up_mid", right_arm="up_mid"),
                compose_v00_pose(eyes="focused", mouth="flat_focused", left_arm="tie_band", right_arm="tie_band", accessory_layer=draw_acc_hachimaki(0, -1, 0)),
                compose_v00_pose(eyes="focused", mouth="determined", left_arm="tie_band", right_arm="tie_band", accessory_layer=draw_acc_hachimaki(0, 0, 1)),
                compose_v00_pose(eyes="focused", mouth="determined", squash=2, left_arm="out_wide", right_arm="out_wide", feet="squash", accessory_layer=draw_acc_hachimaki(0, 2, 2)),
                compose_v00_pose(eyes="focused", mouth="determined", squash=1, left_arm="rest", right_arm="rest", feet="squash", accessory_layer=draw_acc_hachimaki(0, 1, 1), effect_layer=draw_fx_star(44, 10, sparkle_alt=True)),
                compose_v00_pose(eyes="focused", mouth="determined", squash=1, left_arm="rest", right_arm="rest", feet="squash", accessory_layer=draw_acc_hachimaki(0, 1, 0)),
                compose_v00_pose(eyes="focused", mouth="determined", squash=1, left_arm="rest", right_arm="rest", feet="squash", accessory_layer=draw_acc_hachimaki(0, 1, 2)),
            ],
            durations_ms=[120, 120, 140, 160, 140, 140, 130, 130],
            key_poses=["Repouso", "Ergue maos", "Ajusta faixa", "Amarra!", "Firma base", "Pronto!", "Estabiliza", "Foco ativo"],
            accessories=["acc_hachimaki"],
            effects=["fx_star"],
        )
    )

    # T04 — Foco -> Repouso (7 frames, 960ms — retira faixa e relaxa!)
    specs.append(
        AnimationSpec(
            anim_id="T04", slug="t04_focus_to_idle", group="T", batch=0,
            title="Transicao: Foco -> Repouso",
            description="Saida suave do modo foco removendo a faixa Hachimaki, soltando os ombros e sorrindo aliviado.",
            loop=False, priority=4, category="transition",
            frames_layered=[
                compose_v00_pose(eyes="focused", mouth="determined", squash=1, left_arm="rest", right_arm="rest", feet="squash", accessory_layer=draw_acc_hachimaki(0, 1, 0)),
                compose_v00_pose(eyes="open", mouth="v_neutral", left_arm="tie_band", right_arm="tie_band", accessory_layer=draw_acc_hachimaki(0, 0, 1)),
                compose_v00_pose(eyes="happy_arc", mouth="v_neutral", left_arm="tie_band", right_arm="tie_band", accessory_layer=draw_acc_hachimaki(0, -1, 2)),
                compose_v00_pose(eyes="happy_arc", mouth="happy_open", breath=1, left_arm="out_wide", right_arm="out_wide", blush="soft"),
                compose_v00_pose(eyes="sparkle", mouth="v_neutral", left_arm="down_out", right_arm="down_out"),
                compose_v00_pose(eyes="half_blink", mouth="v_neutral", left_arm="rest", right_arm="rest"),
                compose_v00_pose(eyes="open", mouth="v_neutral", left_arm="rest", right_arm="rest"),
            ],
            durations_ms=[130, 130, 140, 170, 140, 100, 150],
            key_poses=["Foco", "Solta faixa", "Retira", "Alivio!", "Relaxa", "Pisca", "Repouso"],
            uses_v00e_sparkle=True,
            accessories=["acc_hachimaki"],
        )
    )

    # T05 — Repouso -> Sono (7 frames, 1140ms)
    specs.append(
        AnimationSpec(
            anim_id="T05", slug="t05_idle_to_sleep", group="T", batch=0,
            title="Transicao: Repouso -> Sono",
            description="Entrada natural em estado de descanso sentado com palpebras descendo gradualmente.",
            loop=False, priority=4, category="transition",
            frames_layered=[
                compose_v00_pose(eyes="open"),
                compose_v00_pose(eyes="sleepy", head_dy=1),
                compose_v00_pose(eyes="sleepy", squash=1, left_arm="forward_hold", right_arm="forward_hold", arms_in_front=True),
                compose_v00_pose(eyes="half_blink", body_dy=1, squash=2, left_arm="seated_front", right_arm="seated_front", arms_in_front=True, feet="seated_splay", feet_dy=-1),
                compose_v00_pose(eyes="closed", mouth="sleepy_o", body_dy=2, squash=2, head_dy=1, left_arm="sleep_tuck", right_arm="sleep_tuck", arms_in_front=True, feet="seated_splay", feet_dy=-2, shadow_scale=1.15),
                compose_v00_pose(eyes="closed", mouth="sleepy_o", body_dy=2, squash=2, head_dy=2, left_arm="sleep_tuck", right_arm="sleep_tuck", arms_in_front=True, feet="seated_splay", feet_dy=-2, shadow_scale=1.15, effect_layer=draw_fx_zzz(0)),
                compose_v00_pose(eyes="closed", mouth="sleepy_o", body_dy=2, squash=2, head_dy=2, breath=1, left_arm="sleep_tuck", right_arm="sleep_tuck", arms_in_front=True, feet="seated_splay", feet_dy=-2, shadow_scale=1.18, effect_layer=draw_fx_zzz(1)),
            ],
            durations_ms=[130, 160, 150, 160, 170, 180, 190],
            key_poses=["Repouso", "Sonolento", "Abaixa", "Senta", "Fecha olhos", "Dorme", "Sono ativo"],
            effects=["fx_zzz"],
        )
    )

    # T06 — Sono -> Despertar (7 frames, 1020ms)
    specs.append(
        AnimationSpec(
            anim_id="T06", slug="t06_sleep_to_wake", group="T", batch=0,
            title="Transicao: Sono -> Despertar",
            description="Despertar suave evitando corte seco quando o usuario toca ou conclui tarefa enquanto o Sapinho dorme.",
            loop=False, priority=5, category="transition",
            frames_layered=[
                compose_v00_pose(eyes="closed", mouth="sleepy_o", body_dy=2, squash=2, head_dy=2, left_arm="sleep_tuck", right_arm="sleep_tuck", arms_in_front=True, feet="seated_splay", feet_dy=-2, shadow_scale=1.15),
                compose_v00_pose(eyes="half_blink", body_dy=2, squash=2, head_dy=1, left_arm="seated_front", right_arm="seated_front", arms_in_front=True, feet="seated_splay", feet_dy=-2, shadow_scale=1.15),
                compose_v00_pose(eyes="wide", mouth="small_o", body_dy=1, squash=1, left_arm="out_wide", right_arm="out_wide", feet="squash", feet_dy=-1),
                compose_v00_pose(eyes="sparkle", mouth="v_neutral", squash=1, left_arm="down_out", right_arm="down_out", feet="squash"),
                compose_v00_pose(eyes="sparkle", mouth="happy_open", breath=1, head_dy=-1, left_arm="up_mid", right_arm="up_mid", feet="tiptoe"),
                compose_v00_pose(eyes="sparkle", mouth="v_neutral", left_arm="rest", right_arm="rest"),
                compose_v00_pose(eyes="open", mouth="v_neutral", left_arm="rest", right_arm="rest"),
            ],
            durations_ms=[160, 140, 130, 140, 160, 140, 150],
            key_poses=["Dormindo", "Abre olho", "Atento", "Levanta", "Pronto!", "Assenta", "Repouso"],
            uses_v00e_sparkle=True,
        )
    )

    # T07 — Repouso -> Salto (5 frames, 520ms)
    specs.append(
        AnimationSpec(
            anim_id="T07", slug="t07_idle_to_jump", group="T", batch=0,
            title="Transicao: Repouso -> Salto",
            description="Bloco de antecipacao e decolagem reutilizavel antes de saltos e comemoracoes.",
            loop=False, priority=5, category="transition",
            frames_layered=[
                compose_v00_pose(eyes="open"),
                compose_v00_pose(eyes="open", squash=1, left_arm="down_out", right_arm="down_out", feet="squash"),
                compose_v00_pose(eyes="focused", squash=2, left_arm="out_wide", right_arm="out_wide", feet="squash"),
                compose_v00_pose(eyes="sparkle", mouth="happy_open", squash=-1, jump_height=2, left_arm="up_mid", right_arm="up_mid", feet="tiptoe"),
                compose_v00_pose(eyes="happy_arc", mouth="happy_open", jump_height=4, left_arm="up_high", right_arm="up_high", feet="air_tuck"),
            ],
            durations_ms=[100, 100, 130, 85, 105],
            key_poses=["Repouso", "Desce", "Antecipacao", "Impulso", "Decola"],
            uses_v00e_sparkle=True,
        )
    )

    # T08 — Aterrissagem -> Repouso (6 frames, 700ms)
    specs.append(
        AnimationSpec(
            anim_id="T08", slug="t08_land_to_idle", group="T", batch=0,
            title="Transicao: Aterrissagem -> Repouso",
            description="Bloco reutilizavel de amortecimento pos-salto ate repouso natural.",
            loop=False, priority=4, category="transition",
            frames_layered=[
                compose_v00_pose(eyes="open", jump_height=3, left_arm="up_mid", right_arm="up_mid", feet="air_spread"),
                compose_v00_pose(eyes="open", jump_height=1, left_arm="out_wide", right_arm="out_wide", feet="stand"),
                compose_v00_pose(eyes="closed", squash=2, left_arm="down_out", right_arm="down_out", feet="squash"),
                compose_v00_pose(eyes="open", squash=1, left_arm="rest", right_arm="rest", feet="squash"),
                compose_v00_pose(eyes="sparkle", breath=1, head_dy=-1, left_arm="rest", right_arm="rest"),
                compose_v00_pose(eyes="open", left_arm="rest", right_arm="rest"),
            ],
            durations_ms=[90, 80, 140, 120, 120, 150],
            key_poses=["Descida", "Contato", "Squash", "Sobe", "Overshoot", "Repouso"],
            uses_v00e_sparkle=True,
        )
    )

    # T09 — Repouso -> Interação (5 frames, 560ms)
    specs.append(
        AnimationSpec(
            anim_id="T09", slug="t09_idle_to_interact", group="T", batch=0,
            title="Transicao: Repouso -> Interacao",
            description="Resposta rapida de atencao positiva ao toque do usuario antes de carinho ou aceno.",
            loop=False, priority=6, category="transition",
            frames_layered=[
                compose_v00_pose(eyes="open"),
                compose_v00_pose(eyes="wide", squash=1, left_arm="down_out", right_arm="down_out"),
                compose_v00_pose(eyes="sparkle", mouth="happy_open", breath=1, head_dy=-1, left_arm="up_mid", right_arm="up_mid", blush="soft"),
                compose_v00_pose(eyes="happy_arc", mouth="happy_open", left_arm="up_mid", right_arm="up_mid", blush="soft", effect_layer=draw_fx_heart(43, 11)),
                compose_v00_pose(eyes="sparkle", mouth="happy_open", left_arm="down_out", right_arm="down_out", blush="soft"),
            ],
            durations_ms=[90, 95, 120, 145, 110],
            key_poses=["Repouso", "Nota toque", "Atento!", "Sorri", "Engajado"],
            uses_v00e_sparkle=True,
            effects=["fx_heart"],
        )
    )

    # T10 — Comemoração -> Repouso (7 frames, 960ms)
    specs.append(
        AnimationSpec(
            anim_id="T10", slug="t10_celebrate_to_idle", group="T", batch=0,
            title="Transicao: Comemoracao -> Repouso",
            description="Desaceleracao graciosa apos comemoracoes de tarefa ou Level-Up, evitando corte brusco para idle.",
            loop=False, priority=5, category="transition",
            frames_layered=[
                compose_v00_pose(eyes="happy_arc", mouth="big_smile", left_arm="celebrate_2", right_arm="celebrate_2", blush="bright", effect_layer=draw_fx_star(43, 9)),
                compose_v00_pose(eyes="happy_arc", mouth="happy_open", left_arm="up_high", right_arm="up_high", blush="soft"),
                compose_v00_pose(eyes="sparkle", mouth="happy_open", left_arm="up_mid", right_arm="up_mid", blush="soft"),
                compose_v00_pose(eyes="sparkle", mouth="cheeky_v", squash=1, left_arm="down_out", right_arm="down_out"),
                compose_v00_pose(eyes="sparkle", mouth="v_neutral", breath=1, left_arm="rest", right_arm="rest"),
                compose_v00_pose(eyes="half_blink", mouth="v_neutral", left_arm="rest", right_arm="rest"),
                compose_v00_pose(eyes="open", mouth="v_neutral", left_arm="rest", right_arm="rest"),
            ],
            durations_ms=[150, 130, 130, 140, 150, 100, 160],
            key_poses=["Triunfo", "Abaixa", "Sorri", "Relaxa", "Satisfeito", "Pisca", "Repouso"],
            uses_v00e_sparkle=True,
            effects=["fx_star"],
        )
    )
    return specs


def main() -> None:
    all_specs = build_group_e() + build_group_f() + build_transitions()
    summary = [export_animation_spec(s) for s in all_specs]
    out_meta = OFFICIAL_SRC_ROOT / "animations" / "_manifest_eft.json"
    out_meta.write_text(json.dumps(summary, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"Exported {len(summary)} animations (Groups E, F & Transitions T01-T10) successfully!")


if __name__ == "__main__":
    main()
