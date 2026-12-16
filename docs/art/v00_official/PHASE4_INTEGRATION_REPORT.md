# TaskTasker — Relatório Final da Fase Artística 4: Integração `V00-B`, Motor de Animações e Sistema de Comportamentos

**Branch publicada:** `feat/sapinho-v00b-integracao` (baseada em `art/sapinho-exploracao-de-design` que contém integralmente as Fases Operacionais 0–8 e Artísticas 1–3; `main` preservada intocada).  
**Qualidade verificada:** `flutter analyze` → **0 problemas** · `flutter test` → **100 / 100 testes aprovados** · `validate_assets.py` → **PASSED**.

---

## 1. Revisão Final das Animações e Ajustes Artísticos Pontuais

Antes de gerar o atlas de produção, foi realizada uma rodada pontual de acabamento sem alterar a identidade neutra aprovada da `V00-B`:
- **Braços e proporções nos saltos (`B02`, `B03`, `F04`, `F06`, `T07`):** extremidades de `up_high`, `celebrate_1` e `celebrate_2` compactadas em `1–2 px` e altura máxima de salto ajustada para `4 px` (com `head_dy=-1` no ápice) → **51 / 51 animações (100%) estritamente dentro do raio seguro exato do círculo do Dashboard (`r ≤ 29,44 px`)**, eliminando qualquer possibilidade de recorte nas bordas.
- **Acessórios segurados de verdade (`E01`, `E02`, `E05`):** patinhas verdes adicionadas abraçando as bordas laterais do livro (`acc_book`) e da prancheta (`acc_clipboard`), eliminando o efeito de acessório flutuando.
- **Histórico preservado:** `art_source/mascot/sapo_mascot.ase` da v1.1 arquivado em `art_source/mascot/legacy/sapo_mascot_v1_1_archive.ase`; `art_source/mascot/legacy/` e conceitos da Fase 1/2 intactos e **fora do APK**.

---

## 2. Atlas Definitivo de Runtime e Otimização de Memória

O exportador [export_runtime_v00b.py](file:///c:/project/TaskTasker/tools/pixel_art/v00_official/export_runtime_v00b.py) aplica **deduplicação exata SHA-256 pixel a pixel** sobre todos os 445 slots de quadros das 51 animações oficiais (`A01–F06` + `T01–T10`), excluindo `H00`/`H01` e conceitos rejeitados do pacote do aplicativo:

| Métrica | Antes (Atlas Bruto) | Depois (Atlas Deduplicado Runtime) | Ganho |
|---|---:|---:|---:|
| Estados integrados | 51 + 10 aliases | **51 oficiais + 10 aliases legados + 10 transições** | 100% retrocompatível |
| Slots lógicos → Tiles físicos | `445` → `445` | **`445` → `287` tiles únicos (`64×64`)** | **-35,5% quadros** |
| Dimensões do PNG | `1024 × 1792` | **`1024 × 1152`** | -35,7% área |
| Memória RGBA decodificada | `7,00 MiB` | **`4,50 MiB` (cache único compartilhado)** | **-2,50 MiB RAM** |
| Tamanho comprimido no APK | ~140 KiB | **`97,5 KiB`** | Ultraleve |
| Raio máximo global (`64×64`) | `35,36 px` (Fase 3 v1) | **`29,44 px` (`allDashboardCircleSafe: true`)** | **0 recortes** |

**Estratégia escolhida:** **Atlas único deduplicado + cache compartilhado (`MascotAssetCache`)**. A decodificação única de `4,5 MiB` RGBA elimina qualquer engasgo de carregamento sob demanda entre transições e mantém `FilterQuality.none` (nearest-neighbor puro) em todas as telas.

---

## 3. Arquitetura do Controlador e Diagrama de Estados

Componentes evoluídos em `lib/shared/mascot/`:
- [mascot_atlas.dart](file:///c:/project/TaskTasker/lib/shared/mascot/mascot_atlas.dart): suporte completo a `schemaVersion: 2`, resolução transparente de aliases (`resolveStateName`), grafo de transições (`transitionBetween`) e métricas do atlas.
- [mascot_state_controller.dart](file:///c:/project/TaskTasker/lib/shared/mascot/mascot_state_controller.dart): máquina de estados hierárquica (`MascotPersistentPosture`: `idle`, `seated`, `sleep`, `focus`), fila limitada com coalescência (`maxQueueLength = 3`), histórico anti-repetição (`maxHistoryLength = 5`), relógio e `Random` injetáveis, retorno automático à postura persistente anterior (ex.: lendo/foco) após reações temporárias.
- [mascot_settings.dart](file:///c:/project/TaskTasker/lib/shared/mascot/mascot_settings.dart): controles enxutos (`MascotMotionMode`: `full` / `reduced` / `staticOnly`; `touchInteractionsEnabled`; `MascotSpontaneityLevel`: `calm` / `balanced` / `lively`).
- [mascot_speech_engine.dart](file:///c:/project/TaskTasker/lib/shared/mascot/mascot_speech_engine.dart): motor determinístico offline de frases contextuais honestas (sem IA paga, nunca inventa progresso inexistente, nunca pune o usuário).

```mermaid
stateDiagram-v2
    [*] --> Idle : a01_idle_breathe (saudação 1x/sessão)
    Idle --> MicroAcoes : A02/A03/A04/A05/A06/A07/C04/B01
    MicroAcoes --> Idle
    Idle --> Foco : t03_idle_to_focus
    Foco --> AtividadesFoco : E07 / E01 / E02 / E03 / E06
    AtividadesFoco --> Foco
    Foco --> Idle : t04_focus_to_idle
    Idle --> SonoSentado : t05_idle_to_sleep (48s dia / 24s noite)
    SonoSentado --> SonoDeitado : d04_sleep_lying (>90s)
    SonoDeitado --> Sonhando : d05_dreaming
    SonoSentado --> Acordar : t06_sleep_to_wake (toque/tarefa)
    SonoDeitado --> Acordar : t06_sleep_to_wake
    Acordar --> ReacaoTemporaria
    Idle --> ReacaoTemporaria : Toque / Carinho / Tarefa / Level-Up
    Foco --> ReacaoTemporaria : Tarefa concluída
    ReacaoTemporaria --> TransicaoSaida : t10_celebrate_to_idle (marcos)
    TransicaoSaida --> PosturaAnterior : retorna a Idle ou Foco/Leitura
    ReacaoTemporaria --> PosturaAnterior : retorna sem perder postura
```

---

## 4. Mapeamento de Eventos, Prioridades, Autonomia e Interações

- **Prioridades (0–10):** `10` Level-Up (`f06_level_up`, protegido por `LevelUpCelebrationGuard`) → `9` Rotina 100% (`f05_dance`) → `7–8` Carinho / Tarefa (`f01_pet_affection`, `f04_task_complete`) → `6` Toque / Aceno / Empolgação → `4–5` Transições / Emoções → `1–3` Microações / Persistentes → `0` Repouso (`a01_idle_breathe`).
- **Coalescência & Fila:** múltiplas subtarefas em rajada coalescem em 1 único evento (`subtask_complete`), evitando repetições mecânicas; fila limitada a 3 itens ordenados por prioridade.
- **Autonomia controlada:** pesos ponderados por horário local (à noite `22h–06h` prioriza bocejo/sonolência e sono em `24s`, **exceto em Modo Foco**, onde o Sapinho nunca dorme e alterna calmamente entre Hachimaki, estudo, leitura, escrita e computador).
- **Interações diretas ([sapo_mascot_widget.dart](file:///c:/project/TaskTasker/lib/shared/widgets/sapo_mascot_widget.dart)):**
  - **Toque simples (`onTap`):** alterna `f03_tap_react`, `b02_jump_small`, `f02_wave`, `c04_curious`, `c03_surprised` com proteção anti-spam de `450ms`.
  - **Toque prolongado (`onLongPress`):** carinho afetuoso (`f01_pet_affection` + corações).
  - **Deslizar horizontal (`onHorizontalDragUpdate`, ≥24px):** simula carinho (`f01_pet_affection` / `c07_shy`) sem conflitar com a rolagem vertical do Dashboard.

---

## 5. Telas Integradas, Configurações e Painel Experimental Debug

- **Dashboard ([xp_dashboard_screen.dart](file:///c:/project/TaskTasker/lib/features/dashboard/xp_dashboard_screen.dart)):** Sapinho `V00-B` `128px` com `MascotSpeechEngine` alimentado por dados reais (progresso de hoje, tarefas críticas atrasadas, streak, nível, hora e estado do mascote), toggle rápido de movimento e botão do Laboratório em `kDebugMode`.
- **Foco ([focus_screen.dart](file:///c:/project/TaskTasker/lib/features/focus/focus_screen.dart)):** transição `T03`/`T04` ao iniciar/pausar sessão (`useTransitions: true`) com mensagem contextual.
- **Home ([home_screen.dart](file:///c:/project/TaskTasker/lib/features/home/home_screen.dart)):** saudação única por sessão (`notifyAppOpened`) e reação de escrita ao capturar item na Inbox (`notifyTaskCreated`).
- **Configurações ([settings_screen.dart](file:///c:/project/TaskTasker/lib/features/home/settings_screen.dart)):** seção retrátil **"Mascote Sapinho"** (Modo Completo/Reduzido/Estático, switch de Interações por toque, Espontaneidade Calmo/Equilibrado/Animado e acesso ao Laboratório em `kDebugMode`).
- **Laboratório Flutter Debug ([mascot_debug_lab_screen.dart](file:///c:/project/TaskTasker/lib/features/debug/mascot_debug_lab_screen.dart)):** totalmente isolado (instância local de `MascotStateMachine`, zero impacto em Isar/XP), com seleção das 51 animações, play/pause/step/velocidade, simulação de eventos e telemetria ao vivo.

---

## 6. Validação, Desempenho e Homologação Visual Real no Flutter

- **Captura real do engine Flutter:** [flutter_v00b_dark_light_capture.png](file:///c:/project/TaskTasker/docs/art/v00_official/flutter_homologation/flutter_v00b_dark_light_capture.png) (renderizada por `CustomPaint` + `FilterQuality.none` + `ClipOval` em tema escuro e tema claro — zero recorte e nitidez pixel-perfect).
- **Testes automatizados:** `100 / 100` aprovados (`87` operacionais preservados + `13` novos testes comportamentais e de homologação visual em [mascot_v00b_behavior_test.dart](file:///c:/project/TaskTasker/test/mascot_v00b_behavior_test.dart) + [mascot_and_assets_test.dart](file:///c:/project/TaskTasker/test/mascot_and_assets_test.dart)).
- **Desempenho e bateria:** 1 único timer sob demanda por instância visível (pausa automática em `AppLifecycleState != resumed`, `TickerMode == false`, `MediaQuery.disableAnimations` ou `MascotMotionMode.staticOnly`), `RepaintBoundary` isolado, zero Engine pesada (sem Flame), `4,50 MiB` RGBA em cache único.

---

## 7. Plano de Homologação Física no Samsung

1. Abrir **Dashboard** nos temas escuro e claro → verificar nitidez do `V00-B`, balão de fala coerente com as tarefas reais de hoje e ausência de recorte no círculo durante saltos.
2. Testar os 3 gestos no Sapinho: **toque rápido** (pulinho/aceno/curioso sem spam), **segurar** (carinho com corações) e **deslizar horizontalmente** (carinho sem travar a rolagem vertical).
3. Concluir uma subtarefa e uma tarefa comum → confirmar reações proporcionais (sem exagerar na subtarefa) e zero alteração indevida de XP.
4. Abrir **Modo Foco** e clicar em **Iniciar** → observar o Sapinho amarrando a faixa Hachimaki (`T03 → E07`) e alternando atividades de foco sem dormir.
5. Abrir **Configurações → Mascote Sapinho** → testar `Completo`, `Reduzido`, `Estático`, desativar toques e abrir o **Laboratório Debug** em build de debug.
6. Minimizar o aplicativo e retornar → confirmar pausa/retomada limpa sem saltos ou consumo de bateria em segundo plano.
