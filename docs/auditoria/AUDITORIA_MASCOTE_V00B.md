# TASKTASKER — AUDITORIA DO MASCOTE SAPINHO `V00-B`, MÁQUINA DE ESTADOS E GAMIFICAÇÃO

> **Atualização Pós-Implementação (commit `0e05002`):** Ambos os soft-locks `P0` foram eliminados (`f05_dance` com `loop: false` no manifesto/exportador/validador; contrato de término explícito `isTemporary` com teto de `8000ms` para `e03_write` e `e05_organize_tasks`; Step 7 `t10_celebrate_to_idle` antes do Step 6). Gatilhos contextuais ricos conectados (`notifyXpEvent`, `notifyCompletionUndone`, `notifyRoutineStarted`→`c08_determined`, `e04_think`, `t01→t02`, `t05`/`d02`→`sleep`), `MascotSpeechEngine` restrito a `inFocusMode=true`, cache leve separado (`loadEffects()` ~`13 KiB`), `MascotSettings` persistido no Isar + backup, `_MascotSpeechBubble` isolado com `.select` e escala inteira exata (`128×128` = `2.0×` / `64×64` = `1.0×`). Todas as 51 animações, `.ase` e recursos históricos foram integralmente preservados.

**Data:** 16 de dezembro de 2026  
**Escopo auditado:** `lib/shared/mascot/*`, `lib/shared/widgets/sapo_mascot_widget.dart`, `pixel_effect_sprite.dart`, `xp_bar.dart`, `lib/features/dashboard/xp_dashboard_screen.dart`, `focus_screen.dart`, `weekly_summary_screen.dart`, `home_screen.dart`, `settings_screen.dart`, `mascot_debug_lab_screen.dart`, `assets/pixel_art/mascot/animations/mascot_atlas.json`, `sapo_mascot_sheet.png`, `export_runtime_v00b.py`, 8 pranchas de contato e captura real `flutter_v00b_dark_light_capture.png`.

---

## 1. Diagnóstico Executivo do Sapinho `V00-B`

A restauração artística da identidade original `V00-B` foi bem-sucedida em carisma, silhueta compacta e nitidez pixel-art, e o atlas deduplicado (`445` slots → `287` tiles únicos `64×64`, `97,5 KiB` PNG, `4,50 MiB` RGBA) foi uma decisão técnica sólida.

Entretanto, a auditoria independente de runtime encontrou **falhas severas na máquina de estados, na integração Flutter e na alcançabilidade do catálogo**:

- **2 Soft-Locks Permanentes (`P0`):** `e03_write` (Inbox) e `f05_dance` (qualquer tarefa vermelha `30 XP >= 25`) têm `loop: true` no `mascot_atlas.json`, prendendo o mascote global para sempre até matar o app.
- **37,3% do catálogo é código/arte morta em produção:** apenas **32 / 51** animações são alcançáveis fora do Debug Lab; **19 / 51** são inalcançáveis (`84 / 287` tiles = **29,3% da folha = ~1,25 MiB de VRAM desperdiçados**).
- **Regressão de desempenho (`P1`):** `XpDashboardScreen` reconstrói a tela inteira (`HeatMap` + `ListView`) **4–13 vezes por segundo** por observar `mascotStateMachineProvider` sem `.select(...)`.
- **Escala não-inteira e sub-1× (`P1`):** nenhuma tela em produção desenha o sprite `64×64` em escala inteira (`1×` ou `2×`). O Dashboard desenha em `1,8175×`, e `FocusScreen`/`WeeklySummaryScreen` reduzem para `0,75×`/`0,717×`, descartando 25–28% dos pixels!
- **Configurações voláteis (`P1`):** `MascotSettings` existe só em RAM e reseta a cada abertura do app.

---

## 2. Matriz Completa de Alcançabilidade das 51 Animações

**Resumo:** `32` Alcançáveis em produção (`7A + 2B + 4C + 5D + 5E + 6F + 3T`) · `19` Inalcançáveis/Mortas (`0A + 5B + 4C + 1D + 2E + 0F + 7T`).

| ID | Slug | Gatilho em Produção | Alcançável? | Prior. | Duração | Avaliação Técnica & Artística |
|---|---|---|---:|---:|---:|---|
| A01 | `a01_idle_breathe` | Estado base padrão (`idle`) | **SIM** | 0 | 2180ms | OK — Respiração 8q suave e fiel à V00-B |
| A02 | `a02_blink_single` | Diretor autônomo (`w=0.34`) | **SIM** | 1 | 480ms | OK |
| A03 | `a03_blink_double` | Diretor autônomo (`w=0.12`) | **SIM** | 1 | 790ms | OK |
| A04 | `a04_look_around` | Diretor autônomo (`w=0.16`) | **SIM** | 2 | 1980ms | OK |
| A05 | `a05_scratch_belly` | Diretor autônomo (`w=0.12`) | **SIM** | 3 | 1460ms | OK — Preserva charme do GIF histórico |
| A06 | `a06_yawn` | Diretor (`w=0.06/0.22`) + `notifyAppOpened` (noite) | **SIM** | 3 | 1920ms | AVISO — `notifyAppOpened` dispara na `HomeScreen` sem mascote visível |
| A07 | `a07_stretch_arms` | Diretor (`w=0.08/0.03`) + `notifyAppOpened` (dia) | **SIM** | 3 | 1840ms | AVISO — Braços levemente longos em F4–F5; saudação invisível na Home |
| B01 | `b01_crouch` | Diretor autônomo (`w=0.03`) | **SIM** | 3 | 1020ms | OK |
| B02 | `b02_jump_small` | `triggerTap()` slot 2 | **SIM** | 5 | 1160ms | AVISO — Descartado silenciosamente se tocado <1020ms durante `f03` (prio 5 < 6) |
| B03 | `b03_jump_high` | Nenhum (0 refs em `lib/`) | **NÃO (MORTA)** | 6 | 1460ms | MORTA — Ótima candidata para metas/sequência ou 5º toque combo |
| B04 | `b04_land_recover` | Nenhum (0 refs em `lib/`) | **NÃO (MORTA)** | 4 | 960ms | MORTA — Redundante (`B02`/`B03` já aterrissam) |
| B05 | `b05_walk_cycle` | Nenhum (0 refs em `lib/`) | **NÃO (MORTA)** | 4 | 1040ms | MORTA — Marcha frontal rígida; baixa utilidade em avatar circular estático |
| B06 | `b06_sit_down` | Nenhum (0 refs em `lib/`) | **NÃO (MORTA)** | 4 | 1140ms | MORTA — Quase idêntica a `T01` |
| B07 | `b07_stand_up` | Apenas em guarda de exclusão (`L885`) | **NÃO (MORTA)** | 4 | 1080ms | MORTA — Quase idêntica a `T02` |
| C01 | `c01_happy` | `notifySubtaskCompleted()` (`subtarefa` ou `<=3 XP`) | **SIM** | 5 | 1260ms | OK — Não casa `'Subtasks concluídas em cascata'` nem MiniTask (`+5 XP`) |
| C02 | `c02_excited` | `mascot_state_controller.dart:1093` busca `'hábito'`/`'habito'` | **NÃO (QUEBRADA)** | 6 | 1240ms | **BUG** — `RoutineService` grava `'Task (blue)'` / `'Task concluída via alarme (blue)'`, nunca `'hábito'`! |
| C03 | `c03_surprised` | `triggerTap()` slot 5 | **SIM** | 5 | 1140ms | OK |
| C04 | `c04_curious` | Diretor (`w=0.07`) + `triggerTap()` slot 4 | **SIM** | 4 | 1520ms | AVISO — Descartado se tocado durante `f02_wave` (prio 4 < 6) |
| C05 | `c05_confused` | Nenhum (0 refs em `lib/`) | **NÃO (MORTA)** | 4 | 1680ms | MORTA — Boa arte; útil em erro de importação ou rotina vazia tarde da noite |
| C06 | `c06_worried` | `notifyOverdueAttention()` | **NÃO (MORTA)** | 4 | 1540ms | **NÃO LIGADA** — `notifyOverdueAttention()` tem 0 chamadores em produção (só Debug Lab) |
| C07 | `c07_shy` | `triggerSwipePet()` a cada 3º carinho | **SIM** | 4 | 1580ms | OK |
| C08 | `c08_determined` | Enfileirada após `c06_worried` | **NÃO (MORTA)** | 5 | 1340ms | **NÃO LIGADA** — Inalcançável porque `notifyOverdueAttention()` não é chamado |
| D01 | `d01_sleepy` | Diretor autônomo (`w=0.02/0.18`) | **SIM** | 3 | 1980ms | OK |
| D02 | `d02_falling_asleep` | Nenhum (0 refs em `lib/`) | **NÃO (MORTA)** | 4 | 1880ms | MORTA — Duplica `T05`; sono pula direto de pé para `d03_sleep_seated` |
| D03 | `d03_sleep_seated` | Diretor após 48s/24s via `sleep` | **SIM** | 2 | 2240ms | AVISO — Corte brusco sem `T05`; Zzz duplicado (baked + `PixelEffectSprite`) |
| D04 | `d04_sleep_lying` | Sono profundo após 90s em `d03` | **SIM** | 2 | 2400ms | AVISO — Zzz duplicado; sombra suave chega a `r=32.07px` |
| D05 | `d05_dreaming` | Sono profundo (45% após 90s em `d04`) | **SIM** | 2 | 2520ms | AVISO — `PixelEffectSprite('pixel_zzz')` sobrepõe nuvem de sonho desenhada |
| D06 | `d06_wake_up` | `notifyTaskCompleted()` dormindo (`wake`) | **SIM** | 5 | 1620ms | OK — Inconsistente com `triggerPet()` que usa `T06` |
| E01 | `e01_study` | Variedade de Foco (`FocusScreen`) | **SIM** | 3 | 1980ms | AVISO — Lâmpada "Eureka" repete a cada 2s em loop; ignora `reduced` |
| E02 | `e02_read_book` | Variedade de Foco (`FocusScreen`) | **SIM** | 3 | 2060ms | OK — Ignora `MascotMotionMode.reduced` |
| E03 | `e03_write` | Variedade Foco + Inbox `notifyTaskCreated()` | **SIM (P0 BUG)** | 3 | 1620ms | **SOFT-LOCK P0!** `loop: true` prende mascote global para sempre após criar item na Inbox |
| E04 | `e04_think` | Nenhum (0 refs em `lib/`) | **NÃO (MORTA)** | 4 | 1860ms | MORTA — Nunca disparada fora do Debug Lab |
| E05 | `e05_organize_tasks` | `notifyRoutineStarted()` | **NÃO (MORTA)** | 4 | 1780ms | **NÃO LIGADA** — `notifyRoutineStarted()` tem 0 chamadores em todo `lib/` |
| E06 | `e06_computer` | Variedade de Foco (`FocusScreen`) | **SIM** | 3 | 1520ms | OK — Ignora `MascotMotionMode.reduced` |
| E07 | `e07_focus_hachimaki` | `FocusScreen` quando `_isRunning == true` | **SIM** | 3 | 1820ms | AVISO — Reduzido para `0.75×` (48px), perdendo pixels do nó da faixa |
| F01 | `f01_pet_affection` | `triggerPet()` + `triggerSwipePet()` | **SIM** | 7 | 1540ms | OK |
| F02 | `f02_wave` | `notifyAppOpened()` + `triggerTap()` slot 3 | **SIM** | 6 | 1460ms | OK |
| F03 | `f03_tap_react` | `triggerTap()` slot 1 | **SIM** | 6 | 1020ms | OK |
| F04 | `f04_task_complete` | `notifyTaskCompleted()` (`4..24 XP`) | **SIM** | 8 | 1560ms | OK |
| F05 | `f05_dance` | `notifyTaskCompleted(isMajorMilestone: true)` | **SIM (P0 BUG)** | 7 | 1560ms | **SOFT-LOCK P0 + GATILHO ERRADO!** `loop: true` bloqueia saída `T10` e dispara em qualquer tarefa vermelha (`30 XP`) |
| F06 | `f06_level_up` | `XpBar` Level-Up + `userProfileProvider` | **SIM** | 10 | 2120ms | OK — No diálogo de Level-Up, texto fica preto-no-preto em temas claros |
| T01 | `t01_stand_to_sit` | `transitions['idle->seated']` (nunca usado) | **NÃO (MORTA)** | 4 | 760ms | MORTA |
| T02 | `t02_sit_to_stand` | `transitions['seated->idle']` (só guarda `L884`) | **NÃO (MORTA)** | 4 | 760ms | MORTA |
| T03 | `t03_idle_to_focus` | `FocusScreen` `_isRunning: false → true` | **SIM** | 5 | 1080ms | AVISO — Só funciona via `didUpdateWidget`; falha se montado já em `focus` |
| T04 | `t04_focus_to_idle` | `setForcedBaseState(null, useTransition: true)` | **NÃO (QUEBRADA)** | 4 | 960ms | **BUG** — `sapo_mascot_widget.dart:129-137` destrói `_localMachine` ao pausar, pulando `T04`! |
| T05 | `t05_idle_to_sleep` | `transitions['idle->sleep']` (nunca consultado) | **NÃO (MORTA)** | 4 | 1140ms | **BUG** — `mascot_state_controller.dart:815` pula direto para `d03_sleep_seated` |
| T06 | `t06_sleep_to_wake` | `triggerPet()` dormindo | **SIM** | 5 | 1020ms | OK |
| T07 | `t07_idle_to_jump` | `transitions['idle->jump']` (nunca consultado) | **NÃO (MORTA)** | 5 | 520ms | MORTA |
| T08 | `t08_land_to_idle` | `transitions['land->idle']` (nunca consultado) | **NÃO (MORTA)** | 4 | 700ms | MORTA |
| T09 | `t09_idle_to_interact` | `transitions['idle->interact']` (nunca consultado) | **NÃO (MORTA)** | 6 | 560ms | MORTA |
| T10 | `t10_celebrate_to_idle` | Passo 7 após `f06_level_up` no global | **SIM (parcial)** | 5 | 960ms | AVISO — Morta para `f05_dance` (interceptada por Passo 6 `spec.loop`) |

---

## 3. Detalhamento dos Bugs da Máquina de Estados e Widget

1. **`P0-3` — Soft-lock em `e03_write` (`mascot_state_controller.dart:337-349, 554-558, 845-855`):**
   - `mascot_atlas.json` define `"e03_write": { "loop": true, "category": "persistent", "nextState": "e03_write" }`.
   - Ao capturar tarefa na Inbox (`home_screen.dart:511`), `notifyTaskCreated()` coloca o mascote global em `e03_write`. O Passo 6 (`if (spec.loop && state.forcedBaseState == null)`) repete `e03_write` infinitamente; `requestState` (`L554-558`) salva qualquer `spec.loop == true` em `returnStateAfterReaction`, fazendo toques/carinhos sempre voltarem a `e03_write`; `_isFocusActivityState` retorna `true` (bloqueando sono, microações e subtarefas) e `MascotSpeechEngine` (`L90`) trava a fala em modo Foco.
   - **Correção:** usar `e05_organize_tasks` (não-looping) em `notifyTaskCreated()`, e separar explicitamente `category == 'persistent'` de reações `oneShot` na máquina de estados.
2. **`P0-4` — Soft-lock em `f05_dance` + gatilho errado (`mascot_state_controller.dart:461-475, 745-747, 845-872, 1091-1092`):**
   - `f05_dance` tem `"loop": true` apesar de `"category": "temporary"`. O Passo 6 (`L845`) roda antes do Passo 7 (`L858`), fazendo `f05_dance` rodar infinitamente e tornando a saída `t10_celebrate_to_idle` inalcançável. Além disso, `L1091-1092` marca `isRoutine100 = newest.amount >= 25 || desc.contains('rotina')`, disparando *"100% feito hoje!"* em **toda tarefa vermelha (`30 XP`)** ou tarefa cujo título contenha *"rotina"*.
   - **Correção:** corrigir `f05_dance.loop = false` no exportador/atlas, checar Passo 7 antes do Passo 6, e acionar `isMajorMilestone` apenas em conclusão real de 100% da rotina ou marco de Streak (`7d`/`30d`), nunca por `amount >= 25`.
3. **`P1` — Rebuild completo da `XpDashboardScreen` 4–13×/s (`xp_dashboard_screen.dart:29`):**
   - `ref.watch(mascotStateMachineProvider)` dispara rebuild de toda a tela (incluindo `HeatMap` e `ListView`) a cada mudança de `stepIndex`.
   - **Correção:** `ref.watch(mascotStateMachineProvider.select((s) => (s.stateName, s.interactionCount)))` isolado no balão de fala.
4. **`P1` — `MascotSettings` sem persistência (`mascot_settings.dart:64-91`) + dessincronia com `mascotReduceMotionProvider` (`mascot_state_controller.dart:1055-1057`):**
   - Preferências de movimento, toque e espontaneidade somem ao reiniciar o app; `PixelEffectSprite` ignora `mascotSettingsProvider.isStatic`; o toggle rápido no Dashboard pode travar em estado estático se `mascotReduceMotionProvider` divergir.
   - **Correção:** persistir os 3 campos no `UserProfile` (Isar) e tornar `mascotReduceMotionProvider` um `Provider<bool>` derivado somente leitura.
5. **`P1` — `T04` quebrada e `_localMachine` ignorando `MascotSettings` (`sapo_mascot_widget.dart:89-95, 118-138`):**
   - Ao pausar o Pomodoro, `didUpdateWidget` dá `_localMachine?.dispose()` imediatamente em vez de tocar `t04_focus_to_idle`. `_localMachine` também ignora `MascotMotionMode.reduced`.
6. **`P2` — Risco de velocidade `2×` + salto de quadros por timer defasado (`sapo_mascot_widget.dart:167-191, 278-286`):**
   - Dois `SapoMascotWidget` globais ativos simultaneamente dobram chamadas de `advanceBy()`; uma interrupção de estado durante um quadro longo (340ms) não reseta o timer em curso, pulando até 3 quadros da nova animação.
7. **`P2` — `MascotAssetCache` (`mascot_atlas.dart:344-397`):**
   - `_pendingBundle` não limpa em caso de erro (envenena loads futuros); `codec.dispose()` nunca é chamado; `HomeScreen` carrega os `4,50 MiB` da spritesheet no boot só para mostrar o ícone `pixel_flame` de `13 KiB`.
8. **`P2` — `MascotDebugLabScreen` (`mascot_debug_lab_screen.dart:33-37, 73-146`):**
   - Não assina `_labMachine.addListener`, congelando a telemetria ao vivo no quadro 1, e fica bloqueado se o usuário ativou modo estático global nas Configurações.
9. **`P2` — `cooldown` furado pela fila (`mascot_state_controller.dart:571-600, 729-748`):**
   - Quando `requestState` rejeita por cooldown, `_enqueueOrPlay` ainda enfileira o evento e o Passo 2 executa a fila sem revalidar cooldown.

---

## 4. Geometria e Enquadramento no Dashboard (Preservando `V00-B`)

Medições diretas na folha `assets/pixel_art/mascot/spritesheets/sapo_mascot_sheet.png` (`64×64`, centro `(32,32)`):
- `A01` repouso opaco (`alpha >= 128`): `44 × 49 px`, `maxR = 26,50 px` (`28,50 px` com sombra).
- Ápice de salto (`B02`, `B03`, `F06`): `maxR = 29,44 px` opaco (`29,74 px` com sombra).
- Sono deitado (`D04`, `D05`): opaco `29,13 px`, sombra suave chega a `32,07 px`.

| Tela / Uso | Tamanho Atual | Área Interna Real | Escala Real | Problema | Recomendação (Escala Inteira Exata) |
|---|---:|---:|---:|---|---|
| **Dashboard (`XpDashboardScreen`)** | `128px` (borda 2px + pad 3%) | `116,32px` | **`1,8175×`** | Distorção fracionária (linhas 1px/2px irregulares) | **`132px` externos** (borda 2px, pad `0px` → **`128px` = `2,0×` exato**; +21% área visual; margem `5,12px` no salto, 0 recortes) |
| **Diálogo Level-Up (`XpBar`)** | `112px` (borda 2px + pad 3%) | `101,28px` | **`1,5825×`** | Distorção fracionária | **`132px` externos** (`128px` internos = **`2,0×` exato**) |
| **Foco (`FocusScreen`)** | `48px` (sem borda) | `48,00px` | **`0,75×`** | Sub-1× com `FilterQuality.none` descarta 25% dos pixels (corta contorno 1px e faixa Hachimaki) | **`64px`** (`1,0×` exato, sem borda) |
| **Resumo Semanal (`WeeklySummaryScreen`)** | `52px` (borda 1,5px + pad 3%) | `45,88px` | **`0,717×`** | Descarta 28% dos pixels | **`67px` externos** (borda 1,5px, pad `0px` → **`64px` = `1,0×` exato**) |

### Polimentos Artísticos Pontuais (Sem Alterar o Design `V00-B`)
1. Remover o `PixelEffectSprite('pixel_zzz')` externo em `sapo_mascot_widget.dart:359-370` quando o estado já possuir `fx_zzz` ou `fx_dream_bubble` em `spec.effects` (elimina Zzz duplo em `D03`/`D04`/`D05`).
2. Na decisão sobre os **19 estados mortos**: ligar os 7 mais úteis (`C02` hábitos azuis, `C06`+`C08` atrasadas no Radar/Dashboard, `E05` Inbox/início de rotina, `T04` pausa de foco, `T05` adormecer, `B03` marco de sequência) e avaliar futuramente podar duplicatas puras (`B04`, `B05`, `B06`, `B07`, `D02`, `T01`, `T02`, `T07`, `T08`, `T09`) para economizar ~1 MiB de VRAM sem perda perceptível.
3. Suavizar o loop de `E01` (`e01_study`, lâmpada piscando a cada 2s) em sessões longas de foco.

---

## 5. Auditoria de Gamificação (XP, Níveis, Streak e Heatmap)

| Problema | Local (`arquivo:linha`) | Consequência | Recomendação |
|---|---|---|---|
| **Hierarquia invertida de XP** | `xp_service.dart:13-14` | **MiniTask vale `+5 XP` > Subtask `+3 XP`** (nível folha vale 67% mais que o pai!), sem teto por tarefa (1 tarefa dividida pode render 125+ XP). | Ajustar para `MiniTask = 1 XP`, `Subtask = 2 XP` e teto máximo de `+15 XP` de filhos por tarefa pai. |
| **5 vetores de XP farming infinito** | `routine_service.dart:313, 754, 1081, 1233, 1557, 2031, 2045, 2140` | Arbitragem de cor (`Red +30 → clearRed → uncomplete -10 = +20 XP/ciclo`), exclusão sem estorno de subtarefas/FDS, e `deleteRoutine` + hábito antecipado. | Bloquear troca de cor em tarefa concluída e centralizar cálculo `totalEarnedXp(Task)` dentro da mesma `writeTxn`. |
| **Rebaixamento punitivo de nível** | `xp_service.dart:58-59`, `task_tree_screen.dart:221` | Limpar/apagar subtarefa concluída reduz nível do usuário (desmotivador). | Manter nível monotônico em limpezas (reverter XP apenas em **Desfazer** ou reabertura). |
| **Foco `+8 XP` plano** | `routine_service.dart:1528` | 15 min e 60 min de estudo profundo dão exatamente o mesmo `+8 XP`. | Escalar proporcionalmente (`15m → 5`, `25m → 8`, `45m → 14`, `60m → 18 XP`). |
| **Streak de hábito zerado toda manhã** | `task_stats_screen.dart:104-111` | Mostra `0 dias` às 8h antes de marcar hoje, punindo visualmente quem confere cedo. | Se ontem foi concluído e hoje ainda está em curso, manter a sequência ativa (estilo Duolingo/Finch). |
| **Heatmap monocromático sem detalhes** | `xp_dashboard_screen.dart:239-259` | `ColorMode.opacity` ignora `colorsets[2..4]` (usa só opacidade de amarelo) e toque só diz `"Atividade no dia d/m"`. | Trocar para `ColorMode.color`, adicionar legenda (25%/50%/75%/100%) e exibir `"X/Y tarefas (Z%)"` ao tocar. |
