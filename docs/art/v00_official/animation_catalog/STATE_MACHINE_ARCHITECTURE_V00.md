# Arquitetura Futura da Máquina de Estados & Eventos — Sapinho `V00-B`

> **Escopo:** Projeto arquitetural conceitual para a futura **Fase Artística 4 (Integração Flutter)**. Nenhum arquivo em `lib/` foi alterado nesta etapa. Baseado na leitura integral de `lib/shared/mascot/mascot_state_controller.dart`, `mascot_atlas.dart`, `sapo_mascot_widget.dart` e `pixel_effect_sprite.dart`.

---

## 1. Taxonomia em 7 Camadas (Evolução do `MascotStateMachine`)

Para evitar que o Sapinho pareça um GIF repetitivo e eliminar cortes bruscos entre poses incompatíveis, o controlador futuro evolui em 7 conceitos ortogonais:

| Camada | Papel | Exemplos no Catálogo `V00-B` |
|---|---|---|
| **1. Estado Persistente (`BasePosture`)** | Loop calmo que representa o contexto atual do usuário | `a01_idle_breathe`, `d03_sleep_seated`, `d04_sleep_lying`, `d05_dreaming`, `e07_focus_hachimaki`, `e02_read_book`, `e06_computer` |
| **2. Animação Temporária (`OneShotReaction`)** | Resposta expressiva com início/meio/fim a eventos reais | `f01_pet_affection`, `f02_wave`, `f03_tap_react`, `f04_task_complete`, `f06_level_up`, `c01_happy`, `c03_surprised`, `c06_worried`, `b02_jump_small` |
| **3. Microanimação (`IdleMicroAction`)** | Vida orgânica intercalada entre ciclos de `a01_idle_breathe` | `a02_blink_single`, `a03_blink_double`, `a04_look_around`, `a05_scratch_belly`, `a06_yawn`, `a07_stretch_arms`, `c04_curious` |
| **4. Transição (`StateTransition`)** | Ponte obrigatória entre posturas incompatíveis (zero teletransporte!) | `t01_stand_to_sit` .. `t10_celebrate_to_idle` (mapeados no campo `transitions` do `v00_b_master_atlas.json`) |
| **5. Acessório (`AccessoryOverlay`)** | Camada visual opcional (`acc_hachimaki`, `acc_book`, `acc_laptop`, `acc_clipboard`) | Sempre desacoplado do corpo — nunca gravado no estado persistente do banco |
| **6. Efeito Visual (`PixelEffectOverlay`)** | Partículas (`fx_heart`, `fx_star`, `fx_zzz`, `fx_confetti`, `fx_idea`, `fx_question`, `fx_sweat`) | Reutiliza `PixelEffectSprite` existente com `RepaintBoundary` e `FilterQuality.none` |
| **7. Comportamento Autônomo (`AmbientDirector`)** | Sorteio ponderado com *anti-repeat bag* e sensibilidade ao horário | Escolhe variações sutis sem agitar o mascote; reduz frequência em horários noturnos |

---

## 2. Regras de Prioridade, Cooldown, Interrupção e Retomada

1. **Hierarquia de Prioridade (0 a 10):**
   - `10` — **Marco Máximo:** `f06_level_up` (interrompe qualquer estado; protegido pelo `LevelUpCelebrationGuard` já existente para disparar no máximo 1x por nível).
   - `8–9` — **Recompensa de Produtividade:** `f05_dance` (rotina 100%), `f04_task_complete` (tarefa/hábito concluído).
   - `6–7` — **Interação Direta do Usuário:** `f01_pet_affection`, `f03_tap_react`, `f02_wave`.
   - `4–5` — **Transições & Emoções Contextuais:** `t01..t10`, `c01..c08`, `b02_jump_small`.
   - `1–3` — **Microanimações & Estados Persistentes:** `a02..a07`, `e01..e07`, `d01..d05`.
   - `0` — **Base padrão:** `a01_idle_breathe`.
2. **Transição Automática via Grafo (`transitions`):**
   - Se o estado atual for `d03_sleep_seated` ou `d04_sleep_lying` e chegar `f01_pet_affection` ou `f04_task_complete`, a máquina enfileira automaticamente `t06_sleep_to_wake` → reação → `t10_celebrate_to_idle` → `a01_idle_breathe`.
   - Ao entrar na `FocusScreen`, enfileira `t03_idle_to_focus` → loop `e07_focus_hachimaki`; ao sair, enfileira `t04_focus_to_idle` → `a01_idle_breathe`.
3. **Anti-fadiga e Cooldown:**
   - **Shuffle-bag para microanimações:** após `2` a `4` ciclos de respiração (`~4.5s` a `~8.7s`), sorteia sem repetir a anterior: `45%` piscada simples (`A02`), `15%` piscada dupla (`A03`), `15%` olhar lados (`A04`), `12%` coçar barriga (`A05`), `8%` espreguiçar (`A07`), `5%` bocejar (`A06`).
   - **Cooldowns:** `f03_tap_react` (`600ms`), `f01_pet_affection` (`1.500ms`), `c06_worried` (`5 min` — evita ansiedade visual), `a05_scratch_belly` (`18s`).
   - **Retomada segura:** ao pausar por `AppLifecycleState != resumed`, `TickerMode == false` ou `mascotReduceMotionProvider == true`, congela no quadro `0` de repouso sem disparar timers em background.

---

## 3. Mapeamento de Eventos Reais do TaskTasker (100% Somente Leitura)

> **Garantia arquitetural absoluta:** o mascote **nunca** escreve no Isar, não altera XP, não altera tarefas nem agenda/cancela alarmes. Apenas observa streams somente leitura (`recentXpEventsProvider`, `userProfileProvider`, contexto da tela ativa e hora local).

| Evento Real do TaskTasker | Intensidade | Sequência de Animação Proposta | Tom Emocional |
|---|---|---|---|
| **Abertura do aplicativo** | Saudação | `f02_wave` (1x/sessão) → `a01_idle_breathe` | Acolhedor, companheiro |
| **Início / revisão da rotina diária** | Planejamento | `e05_organize_tasks` (1 ciclo) → `c08_determined` | Incentivo gentil |
| **Conclusão de subtarefa** | Pequena recompensa | `c01_happy` ou `b02_jump_small` (`1` estrela) | Leve, sem exagerar |
| **Conclusão de tarefa comum** | Média recompensa | `f04_task_complete` → `t10_celebrate_to_idle` | Orgulho proporcional |
| **Conclusão de hábito azul** | Consistência | `c02_excited` ou `f04_task_complete` (`fx_star`) | Reforço de constância |
| **Finalização de 100% da rotina** | Grande marco | `f05_dance` (2 ciclos) → `t10_celebrate_to_idle` | Festa merecida |
| **Ganho de XP simples** | Micro-feedback | `c01_happy` (se não houver reação maior na fila) | Positivo |
| **Level-Up (`nextLevel > prevLevel`)** | Marco máximo | `f06_level_up` (2 ciclos, protegido por guard) → `t10_celebrate_to_idle` | Triunfo máximo |
| **Modo Foco (`FocusScreen`)** | Contextual | `t03_idle_to_focus` → loop `e07_focus_hachimaki` (ou `e01_study`/`e06_computer` opcional) | Companhia silenciosa |
| **Período noturno (`22h–06h`) / inatividade (`>48s`)** | Descanso | `d01_sleepy` → `t05_idle_to_sleep` → `d03_sleep_seated` (→ `d04_sleep_lying` / `d05_dreaming` após 3 min) | Sereno, calmo |
| **Toque rápido no mascote** | Interação | Alterna `f01_pet_affection` (carinho) e `f03_tap_react` (boing) — acorda antes se dormindo (`t06_sleep_to_wake`) | Brincalhão |
| **Tarefas críticas vermelhas atrasadas** | Atenção gentil | `c06_worried` (1x ao abrir Radar, cooldown 5 min) → seguido de `c08_determined` | **Nunca punitivo:** transmite "vamos resolver juntos!" |
