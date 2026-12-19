# TASKTASKER — AUDITORIA INTEGRAL V3 (INDEPENDENTE, CRÍTICA E CONTEXTUALIZADA)

> **Atualização Pós-Implementação (Alternativa B Revisada — branch `feat/v3-alternativa-b-estabilizacao`):** Os Ciclos 1, 2 e 3 foram implementados e validados localmente (`flutter analyze` = 0 issues, `flutter test` = **132/132 aprovados**, `validate_assets.py` = aprovado). Commits principais: `972a746` (Android/Boot/Alarmes), `8ca74b0` (Backup `.ZIP` SHA-256 + limpeza), `9d599e4` (Histórico/FDS/XP/Migração/Exportação), `0e05002` (Sapinho `V00-B`/Rebuilds/Escala inteira/36 variantes WCAG AA) e `57a6a7f` (`TaskTreeDelegate`/UX/`Isolate.spawn`). Ciclo 5 documentado em [`PLANEJAMENTO_CICLO5_EXPANSAO.md`](./PLANEJAMENTO_CICLO5_EXPANSAO.md). Homologação física no Samsung pendente de conexão USB.

**Data da auditoria:** 16 de dezembro de 2026  
**Branch auditada:** `feat/sapinho-v00b-integracao` (`0ab0585`) → documentação registrada em `docs/auditoria-integral-v3`  
**Escopo:** Somente diagnóstico, evidências, pesquisa e planejamento (zero alterações em código de produção, testes, assets, banco ou configurações Android).  
**Documentos complementares desta auditoria:**
- [MATRIZ_DE_REGRESSAO.md](./MATRIZ_DE_REGRESSAO.md) — Reauditoria linha a linha de `TT-01..TT-14`, `N-01..N-22`, `R-01..R-12` e achados artísticos/V00-B.
- [AUDITORIA_MASCOTE_V00B.md](./AUDITORIA_MASCOTE_V00B.md) — Matriz completa de alcançabilidade das 51 animações, soft-locks P0, geometria no círculo do Dashboard, desempenho e gamificação.
- [PESQUISA_FUNCIONALIDADES.md](./PESQUISA_FUNCIONALIDADES.md) — Pesquisa externa (`2026-12-16`), benchmark de produtividade, automações locais gratuitas e reavaliação da Fase 9 (ChatGPT Plus / Custom MCP / Apps SDK).
- [BACKLOG_EVOLUCAO.md](./BACKLOG_EVOLUCAO.md) — Catálogo priorizado `P0–P3`, matriz multicritério, Quick Wins e lista explícita de "Não implementar agora".
- [ROADMAP_V3.md](./ROADMAP_V3.md) — Alternativas A / B / C, roadmap recomendado para uso pessoal, plano anti-regressão e checklist de homologação física no Samsung.

---

## 1. Sumário Executivo e Veredito Honesto

O TaskTasker evoluiu significativamente nas Fases Operacionais 0–8 e Artísticas 1–4: possui identidade visual forte (12 temas + Sapinho `V00-B` restaurado com fidelidade artesanal), funcionamento 100% offline (sem permissão `INTERNET` no release), 100 testes passando e `flutter analyze` zerado.

Contudo, **a auditoria independente linha por linha derruba a premissa otimista de que a versão atual (`0ab0585`) está "pronta para uso diário confiável"**. Os 100 testes automatizados mascararam **7 bugs críticos (`P0`)** e **mais de 20 defeitos altos (`P1`)** comprovados diretamente no código-fonte — incluindo **regressões introduzidas pelas próprias Fases 3–7 e Fase Artística 4**:

| # | Achado P0 Comprovado no Código | Impacto Real no Uso Diário | Prova (`arquivo:linha`) |
|---|---|---|---|
| **P0-1** | **`ActionBroadcastReceiver` ausente no `AndroidManifest.xml`** | **TT-03 está 100% morto no Android real.** Tocar em *"✓ Concluir"*, *"Adiar"* ou *"Silenciar"* na notificação descarta o broadcast silenciosamente; o som `FLAG_INSISTENT` sequer silencia. | `android/app/src/main/AndroidManifest.xml:43-52` vs `alarm_service.dart:581-600` |
| **P0-2** | **`AlarmReconciler.reconcile()` sem `try/catch` em `main.dart` antes de `runApp()`** | Se `zonedSchedule` lançar `ExactAlarmPermissionException` (Android 12 ou permissão revogada) ou `SecurityException` (teto de 500 alarmes Samsung), o app **congela para sempre na tela splash nativa**. | `lib/main.dart:19, 29-32` + `alarm_reconciler.dart:200-211` |
| **P0-3** | **Soft-lock permanente do mascote ao capturar tarefa na Inbox (`e03_write` com `loop: true`)** | Capturar qualquer item na Inbox na `HomeScreen` trava o Sapinho global em `e03_write` **para sempre** (bloqueando sono, idle, subtarefas e travando a fala do Dashboard em *"Hora de focar!"*) até fechar à força o app. | `assets/pixel_art/mascot/animations/mascot_atlas.json` + `mascot_state_controller.dart:337-349, 845-855` |
| **P0-4** | **Soft-lock permanente do mascote em `f05_dance` ao concluir qualquer tarefa vermelha (`30 XP >= 25`)** | `f05_dance` tem `loop: true` (contradizendo `category: temporary`), interceptando o loop antes da saída `T10`. Concluir **uma única tarefa vermelha** dispara *"Rotina 100% completa!"* e trava o Sapinho dançando infinitamente. | `mascot_atlas.json` + `mascot_state_controller.dart:461-475, 845-872, 1091-1092` |
| **P0-5** | **Botões, títulos e modais ilegíveis (1.00:1 branco-no-branco / preto-no-preto) em múltiplos temas** | 10+ telas fixam `Colors.white` sobre `theme.primary`/`accent`/`taskRed`/`taskBlue` (1.00:1 no `Slate Monochrome`, `<1.7:1` em 5 outros temas); título da `RoutineScreen` é branco-no-branco em temas claros; diálogo de Level-Up é preto-no-preto em temas claros. | `app_theme.dart:15-17`, `routine_screen.dart:178`, `xp_bar.dart:167`, `settings_screen.dart:946`, `alarm_sheet.dart:664`, `focus_screen.dart:437`, `weekend_drawer_sheet.dart:117` |
| **P0-6** | **Tema `Aero Glassmorphic` deixa todos os modais, SnackBars e BottomBar 90% transparentes sem blur** | `surface: 0x1AFFFFFF` (10% opacidade) é usado em todos os sheets/diálogos (inclusive `BlurConfirmDialog`, que **não possui `BackdropFilter`**), tornando o texto sobreposto ao fundo quase ilegível. | `theme_config.dart:409-411, 773-775`, `blur_confirm_dialog.dart:32`, `alarm_sheet.dart:264`, `floating_bottom_bar.dart:32` |
| **P0-7** | **Corpo do `RoutineCard` de hoje na `HomeScreen` não responde a toque** | O card principal do dia só tem `onLongPress` (sem `onTap`); o usuário precisa acertar a pequena seta `>` à direita para abrir a rotina. | `lib/features/home/widgets/routine_card.dart:126-212` |

**Veredito geral:** A base arquitetural **não exige reescrita do zero**, mas precisa de um **ciclo curto e disciplinado de estabilização real (Fase de Hardening)** antes de qualquer nova funcionalidade grande ou integração com IA. Os ganhos mais urgentes custam pouco esforço e eliminam falhas que afetam diretamente a confiança diária no aplicativo.

---

## 2. Estado Real do Repositório, Cobertura e Evidências Executadas

### 2.1. Estado Git e Versões Reais (Verificado em 16/12/2026)

| Item | Estado Real Verificado |
|---|---|
| **Branch base auditada** | `feat/sapinho-v00b-integracao` (`0ab0585`, sincronizada com `origin/feat/sapinho-v00b-integracao`) |
| **Branch de documentação** | `docs/auditoria-integral-v3` (criada a partir de `0ab0585`; árvore limpa antes dos relatórios) |
| **Outras branches preservadas** | `main` (`9736599`), `checkpoint/wip-bluehabit-2026-12-13` (`25ce8f9`), `fase1/testes-e-correcoes` (`8029d7a`), `fase2/integridade-dados` (`0c89f5f`), `art/mascote-e-libresprite-mcp` (`07264d2`), `art/sapinho-exploracao-de-design` (`15ab7c3`), `feat/fases-3-a-7-estabilizacao-operacional` (`c08c01a`) |
| **Versão do App** | `1.1.0+2` (`pubspec.yaml:5`), `applicationId: com.tasktasker.task_tasker` |
| **SDK real instalado** | Flutter **3.47.5** (stable) · Dart **3.13.4** · DevTools 2.60.0 (`pubspec.yaml` declara `sdk: ^3.11.5`) |
| **Dependências principais** | `flutter_riverpod: ^2.5.1`, `isar: ^3.1.0`, `flutter_local_notifications: ^21.0.0`, `workmanager: ^0.9.0+3`, `google_fonts: ^6.2.1`, `timezone: ^0.11.0`, `flutter_timezone: ^5.0.2`, `share_plus: 12.0.2`, `file_picker: ^11.0.0`, `wakelock_plus: ^1.5.2` |
| **Dependências mortas / redundantes** | `lottie: ^3.1.0` (**0 imports**), `camera: ^0.12.0+1` (**0 imports**, puxa CameraX nativo sem uso), `clipboard: ^3.0.14` (1 import substituível por `services.Clipboard`) |
| **Schema Isar atual** | **v5** (`MigrationService.currentSchemaVersion = 5`, não v4 como citado em relatórios anteriores) |

### 2.2. Resultados Recém-Executados no HEAD `0ab0585` (16/12/2026)

| Comando | Resultado | Observação Crítica |
|---|---|---|
| `validate_assets.py` (venv LibreSprite MCP) | **PASSED** (`exit 0`) | Valida integridade estrutural de `.ase`, PNG e JSON; **não detecta** estados inalcançáveis (19/51) nem inconsistência `category: temporary` + `loop: true`. |
| `flutter analyze` | **0 issues** (`71.1s`) | Nenhum lint/erro estático. |
| `flutter test` | **100 / 100 passed** (`64s`) | Contém ~15 testes fracos/tautológicos (Seção 10); não cobrem `AndroidManifest.xml`, arquivos de imagem no backup, persistência de `MascotSettings` nem soft-locks de `e03_write`/`f05_dance`. |
| Homologação física no Samsung | **NÃO REALIZADA** | Apenas `Windows` e `Edge` detectados em `flutter devices` na Fase 4; todas as garantias de Android/One UI permanecem pendentes de teste em aparelho real. |

### 2.3. Registro de Cobertura (100% do Código Autoral Lido Linha a Linha)

A auditoria foi dividida em 5 frentes independentes + revisão cruzada direta do coordenador, cobrindo **100% dos arquivos autorais**:

| Módulo | Arquivos Lidos | LOC Lidos | Auditor Responsável |
|---|---:|---:|---|
| Core Models, Services, Migrations, Backup, XP, Share, Image, Utils | 19 arquivos | 4.496 | Core Services & Data Model Auditor + Coordenador |
| Boot (`main.dart`), Providers, Alarmes, Reconciler, Notificações, Isolates, Android XML/Gradle, CI + fontes nativas do plugin `flutter_local_notifications` v21 | 15 arquivos | 3.012 | Alarms, Isolates & Android Auditor + Coordenador |
| UI, Features, Widgets, Temas, Splash, MainWrapper | 35 arquivos | 16.687 | UI/UX & Daily Flow Auditor + Coordenador |
| Mascote `V00-B`, Atlas JSON, Settings, Speech Engine, Debug Lab, Exportador Python + 8 Contact Sheets + Captura Flutter | 12 arquivos + 9 imagens | ~3.200 | Mascot V00-B Auditor + Coordenador |
| Testes (21 arquivos + `test_env.dart`), `README.md`, `SKILL.md` e todos os 14 docs em `docs/` | 38 arquivos | ~6.400 | Critical Test & Documentation Auditor + Coordenador |
| **Total Autoral Auditado** | **119 arquivos + 9 pranchas** | **~33.795 LOC** | **100% de cobertura autoral** |

### 2.4. Separação Epistemológica das Conclusões

Para evitar qualquer confusão entre certeza técnica e inferência:
- **Fatos comprovados no código:** todos os achados `P0`–`P3` com `arquivo:linha` citados neste relatório e nos documentos anexos (incluindo inspeção direta de `FlutterLocalNotificationsPlugin.java` e `ActionBroadcastReceiver.java` no pub-cache instalado).
- **Comportamentos reproduzidos por testes:** `validate_assets.py` (PASSED), `flutter analyze` (0 issues), `flutter test` (100/100), medições exatas de tamanho de assets (`assets/` e `google_fonts/`) e inspeção programática de `mascot_atlas.json` e `sapo_mascot_sheet.png`.
- **Hipóteses não validadas em runtime real:** magnitude exata da latência do `IsolateNameServer` quando o processo está em segundo plano no Samsung One UI; frequência real de adiamento do `WorkManager` sob *Deep Sleeping Apps* após >14 dias sem abrir o app.
- **Limitações exclusivamente validáveis em dispositivo físico (Samsung):** disparo real de `ActionBroadcastReceiver` após correção do manifest, `FLAG_INSISTENT` com DND/Silencioso, `USE_FULL_SCREEN_INTENT` na tela bloqueada (Android 14+), teto exato de 500 alarmes no One UI, throttle de 9 min do Doze sobre repetições `+5 min`, e ergonomia tátil/legibilidade real dos 12 temas em tela AMOLED.

---

## 3. Auditoria Integral da Arquitetura Atual

### 3.1. Diagrama da Arquitetura Efetivamente Implementada

```mermaid
flowchart TD
    subgraph UI["Camada de Apresentação (35 arquivos · 16.687 LOC)"]
        Splash["SplashScreen\n(850ms fake delay + 800ms trans.)"]
        MainW["MainWrapper\n(WidgetsBindingObserver + ReceivePort)"]
        Home["HomeScreen + DailyReviewSheet"]
        RoutineUI["RoutineScreen + TaskCard (1.119 LOC)\n+ WeekendDrawerSheet (1.528 LOC)"]
        TreeUI["TaskTreeScreen (967 LOC)\n⚠️ 7x isar.writeTxn direto"]
        RadarUI["RadarScreen + BlueTasksManager"]
        DashUI["XpDashboardScreen\n⚠️ full rebuild 4-13x/s"]
        FocusUI["FocusScreen\n(wall-clock _endTime, sem zonedSchedule)"]
        SettingsUI["SettingsScreen (1.361 LOC)\n⚠️ isar.writeTxn direto"]
    end

    subgraph State["Gerenciamento de Estado (Riverpod)"]
        CoreProv["core_providers.dart (449 LOC)\n• radarProvider (O(N×M) scan)\n• todayRoutineProvider\n• weekend/inbox/blueHabits streams"]
        MascotProv["mascotStateMachineProvider (1.113 LOC)\n• MascotSettingsNotifier (⚠️ só RAM)\n• MascotAssetCache (4.50 MiB RGBA)"]
    end

    subgraph Domain["Serviços de Domínio (Monólito + Especialistas)"]
        RoutineSvc["RoutineService — GOD SERVICE\n2.189 LOC · 57 métodos · 42 writeTxn()"]
        Reconciler["AlarmReconciler (260 LOC)\n⚠️ sem mutex · O(N×M) scan"]
        AlarmSvc["AlarmService (677 LOC)\n⚠️ IDs 300M/400M overflow id*16"]
        NotifSvc["NotificationService (630 LOC)\n+ notificationTapBackground\n+ WorkManager callbackDispatcher"]
        BackupSvc["BackupService (524 LOC)\n⚠️ JSON-only (sem imagens)"]
        MigSvc["MigrationService (411 LOC)\nSchema v1 -> v5"]
        ShareSvc["ShareExportService (563 LOC)\nText/MD/JSON/PDF/PNG"]
        XpSvc["XpService (76 LOC)"]
    end

    subgraph Storage["Persistência & Plataforma"]
        Isar[("Isar 3.1.0 (6 coleções)\ntasktasker_db")]
        Disk["ApplicationSupport/task_images/\n(JPEG anexos fora do backup)"]
        Android["Android API 24..36\nAlarmManager + WorkManager\n⚠️ Sem ActionBroadcastReceiver"]
    end

    Splash --> MainW
    MainW --> Home & RadarUI & RoutineUI
    RoutineUI --> TreeUI & FocusUI
    Home --> DashUI & SettingsUI
    UI --> CoreProv & MascotProv
    UI --> RoutineSvc
    TreeUI -. "burla service" .-> Isar
    SettingsUI -. "burla service" .-> Isar
    RoutineUI -. "_WeekendEditSheet burla" .-> Isar
    CoreProv --> Isar & RoutineSvc
    MascotProv -. "observa XPEvent/UserProfile" .-> CoreProv
    RoutineSvc --> Isar & XpSvc & AlarmSvc & Disk
    Reconciler --> Isar & AlarmSvc
    NotifSvc --> Isar & RoutineSvc & Reconciler & Android
    BackupSvc --> Isar & MigSvc & Reconciler
    MigSvc --> Isar
```

### 3.2. Diagnóstico Estrutural: Coerência vs Complexidade Acidental

1. **God Service em expansão contínua (`RoutineService`):** saltou de ~1.300 LOC (Auditoria V2) para **2.189 LOC**, **57 métodos** e **42 `writeTxn()`**. Concentra 10 responsabilidades (criação/propagação diária, streak, CRUD, conclusão/undo, subtasks, cores, alarmes, catálogo `BlueHabit`, imagens, foco, Inbox e FDS).
2. **Camada de serviço furada pela UI:** apesar do tamanho de `RoutineService`, `TaskTreeScreen` (`L94,122,139,160,216,242,265`), `_WeekendEditSheet` (`weekend_drawer_sheet.dart:1210`) e `SettingsScreen` (`L166`) gravam diretamente com `isar.writeTxn(...)`, ignorando `Task.version`, sincronização de alarmes e invariantes pai↔filho.
3. **Mutação de entidades obsoletas em memória (Stale Write Hazard):** 6 métodos públicos (`cycleColor`, `setTaskRed`, `clearTaskRed`, `setAlarm`, `clearAlarm`, `updateTaskSortOrder` em `routine_service.dart:1081-1555`) recebem `Task` por referência e fazem `_isar.tasks.put(task)` sem reler do Isar dentro da transação — podendo sobrescrever conclusões feitas em background por notificação.
4. **Varredura completa `O(N × M)` em memória quente:** tanto `radarProvider` (`core_providers.dart:179-200`) quanto `AlarmReconciler.reconcile` (`alarm_reconciler.dart:55-88`) carregam **todas as rotinas da história inteira** + todos os `RoutineDay`s + todos os `Task`s a cada escrita no Isar ou retorno ao foreground. Após 1 ano de uso (365 rotinas × 4 divisões), cada toque em checkbox executa **1.460 cargas sequenciais de `IsarLinks`**.
5. **Dependência estrutural de `isar: ^3.1.0` (`N-22`):** biblioteca descontinuada na linha 3.x, exigindo patch `sed` em `.pub-cache` no CI (`.github/workflows/build_apk.yml:63-74`) para injetar `namespace` e `compileSdkVersion 36`. Não precisa ser substituída hoje (risco desproporcional agora), mas deve permanecer encapsulada atrás de serviços finos (e não vazada para a UI) para permitir migração futura limpa (ex.: Drift/SQLite).

---

## 4. Auditoria do Modelo de Dados, Migrações (`v1→v5`) e Backup

### 4.1. A Fratura Estrutural do Modelo Híbrido (`rootId` + Clonagem Diária)

A Fase 3 introduziu `rootId`, `occurrenceDate`, `plannedDate`, `dueDate`, `completedAt`, `archivedAt`, `isInboxTask`, `alarmIndependent` e `version` em `Task` (`lib/shared/models/task.dart:76-103`), mas manteve a **clonagem física diária (`_copyTask`)** de tarefas permanentes entre rotinas. Isso criou duas fontes de verdade conflitantes e produziu falhas concretas:

1. **Corrupção retroativa do histórico e limbo ao reabrir (`BUG-02`):** `_syncLinkedTasksInTxn` (`routine_service.dart:889-915`) marca **todas** as cópias antigas de mesmo `rootId` como `completed`, alterando retroativamente o `heatmapProvider` de dias anteriores. Pior: se o usuário reabrir/desfazer uma tarefa após a virada do dia (quando já existe rotina mais nova sem aquela cópia), todas as cópias ficam presas em `supersededRoutineTaskIds` (`core_providers.dart:184,231`; `alarm_reconciler.dart:70,121`) e **a obrigação desaparece permanentemente** do Radar, do Reconciler e das futuras rotinas.
2. **Perda de progresso parcial em Fim de Semana (`BUG-03`, `BUG-04`, `BUG-05`):**
   - `toggleSubtask` / `toggleMiniTask` não sincronizam progresso parcial da cópia de sábado/domingo de volta para a origem FDS → na segunda-feira o progresso parcial é perdido e volta zerado no sábado seguinte (gerando XP duplicado).
   - `moveWeekendTaskOut` (`routine_service.dart:2158-2168`) deleta a cópia de hoje sem mesclar subtarefas, sem cancelar alarmes e vazando `imageFileName` em disco.
   - `_copyTask` (`routine_service.dart:1750`) ainda sobrescreve cor `red`/`yellow` de tarefas FDS para `TaskColor.standard` na injeção de sábado.
   - `lastWeekendInjection` (`routine_service.dart:206-226`) bloqueia no domingo qualquer tarefa adicionada ao backlog FDS no sábado à tarde (fica invisível por 7 dias).
3. **Drift entre campos duplicados:** `scheduledDate` vs `dueDate` (`moveToWeekendBacklog` limpa `scheduledDate` mas esquece `dueDate` e `alarmIndependent`, gerando "fantasmas" no Radar — `routine_service.dart:2027-2041`); `hasImage` fica `true` quando `ImageService.copyImage` retorna `null` (`routine_service.dart:302-306`); `Task.version` só é incrementado em parte dos mutadores e ignorado em `undoCompletion`.
4. **Injeção de tarefas concluídas pré-v4 (contexto dos prints do Samsung):** a migração v4 (`migration_service.dart:290-292`) acertadamente evitou fusão heurística por título igual, atribuindo `rootId` distintos a clones antigos. O filtro `supersededRoutineTaskIds` resolveu os clones de rotinas antigas, mas qualquer clone duplicado que já havia sido propagado para dentro da `latestRoutine` continua aparecendo múltiplas vezes sem ferramenta assistida de limpeza (o usuário tem de excluir manualmente).

### 4.2. Auditoria das Migrações (`MigrationService` v1 → v5)

- **Pontos positivos:** backup pré-migração best-effort, idempotência geral, v5 adicionada para sanear `BlueHabit`s reativados indevidamente pela antiga regra `group.any` da v3.
- **Falhas identificadas (`lib/core/database/migration_service.dart`):**
  1. `run()` executa v2→v5 em 4 transações separadas e engole exceções (`L58-61`); em falha recorrente grava snapshots infinitos em `migration_backups/` sem rotação/limite.
  2. `_migrateToV2` (`L140`) cria autorreferência `t.weekendOriginId = origin?.id ?? t.id` quando a origem foi apagada (quebrando `moveWeekendTaskOut`).
  3. `_migrateToV4` (`L342-349`) propaga conclusão `origin → copy`, mas **não** `copy → origin` (deixando tarefas FDS concluídas na v1.0 ainda ativas no backlog).
  4. `_migrateToV5` (`L373-402`) desativa erroneamente um `BlueHabit` intencionalmente reativado pelo usuário se ainda não houver nova ocorrência `Task` criada após a reativação (não compara `habit.updatedAt` com `latest.createdAt`).

### 4.3. Auditoria do Backup e Restauração (`BackupService`)

- **P1 — Zero backup de anexos de imagem (`backup_service.dart:38, 340-369`):** apenas o nome do arquivo (`imageFileName`) é serializado no JSON; os arquivos em `task_images/` nunca são exportados nem validados no restore. Restaurar em outro aparelho ou após reinstalação perde 100% das fotos e deixa `hasImage: true` quebrado.
- **P1 — `userProfile: null` inutiliza o app (`L413, 446`):** se o JSON tiver `userProfile: null`, a tabela é limpa sem recriar o singleton `id=1`, fazendo `createRoutine()` lançar exceção.
- **P1 — Sonecas antigas sobrevivem ao restore (`L498`):** `AlarmReconciler` preserva propositalmente slots 3 e `400M+`, então sonecas do banco anterior continuam tocando após restaurar outro backup.
- **P1 — Erros silenciados como "cancelado" (`L520-522`):** `importBackupFromFile` captura qualquer `FormatException`/`TypeError` e retorna `false` (idêntico a cancelar o `FilePicker`), sem mensagem de erro ao usuário.
- **P2 — Export não-atômico (`L340-369`):** 6 queries fora de `isar.txn(...)` podem capturar estado inconsistente se houver escrita concorrente em background; `imageFileName` importado não é sanitizado contra path traversal (`../`).

---

## 5. Auditoria Profunda de Alarmes, Notificações, Isolates e Android

### 5.1. Falhas Críticas Comprovadas no Código (Incluindo Fonte Java do Plugin v21)

1. **`P0-1` — TT-03 morto em produção por falta de `ActionBroadcastReceiver`:**
   - `alarm_service.dart:581-600, 653-666` define `showsUserInterface: false, cancelNotification: true` para *"✓ Concluir"*, *"Adiar"* e *"Silenciar"*.
   - Verificado diretamente em `flutter_local_notifications-21.0.0/.../FlutterLocalNotificationsPlugin.java:311-340` e `README.md:380`: ações `showsUserInterface: false` disparam broadcast explícito para `com.dexterous.flutterlocalnotifications.ActionBroadcastReceiver`, que **não** existe no manifest do plugin nem em `android/app/src/main/AndroidManifest.xml:43-52`.
2. **`P0-2` — Congelamento permanente na Splash Screen (`lib/main.dart:19, 29-32`):**
   - `AlarmReconciler.reconcile()` roda antes de `runApp()` sem `try/catch` e agenda `planningReminder` (ativo por padrão em `UserProfile`) com `AndroidScheduleMode.exactAllowWhileIdle`.
   - Verificado em `FlutterLocalNotificationsPlugin.java:761-778`: em Android 12 (onde `USE_EXACT_ALARM` não existe) ou quando permissão exata é negada/revogada, ou ao atingir o limite de 500 alarmes da Samsung (`SecurityException`), `zonedSchedule` lança exceção antes de `FlutterNativeSplash.remove()` ser chamado.
3. **`P1-3` — Overflow de inteiro 32-bit em `FlutterLocalNotificationsPlugin.java:303` (`id * 16`):**
   - O plugin calcula `int requestCode = notificationDetails.id * 16` (estouro em `id >= 134.217.728`).
   - Todos os IDs de hábitos azuis (`300.000.000+` em `alarm_service.dart:255`) e sonecas de hábito (`400.000.000+` em `alarm_service.dart:162`) estouram `int` 32-bit, causando colisões de `PendingIntent` de ações entre notificações.
   - Além disso, `N-20` **não foi corrigido**: `alarm_service.dart:518` ainda usa `safeId % 200000` (o comentário na L514 mente dizendo `2000000`).
4. **`P1-1` — Concorrência sem mutex no `AlarmReconciler` + corrida em `SharedPreferences`:**
   - Múltiplos gatilhos simultâneos (`main.dart`, `MainWrapper`, `RoutineScreen`, `RoutineService`, `WorkManager`) intercalam a etapa 7 (cancelamento de órfãos), podendo uma execução desatualizada apagar alarmes recém-agendados por outra.
5. **`P1-2` — Tríplice falha nas sonecas:**
   - `AlarmReconciler` → `scheduleAlarm` → `cancelAlarm(0..3)` **destrói sonecas ativas (slot 3)** de tarefas cujo `alarmTime` é futuro.
   - Adiar o aviso das 8h de tarefa vermelha (`complete_task_<id>`) chama `cancelAlarm(task.id)` (`notification_service.dart:179`) e **apaga o alarme individual posterior da própria tarefa vermelha**.
   - `habitSnoozeId` (`400M+`) **nunca é cancelado em lugar nenhum do código** (nem ao concluir, nem ao excluir hábito, nem no backup restore).
6. **`P1-4` & `P1-5` — Background isolate & Silenciar:**
   - `action_dismiss_alarm` (`notification_service.dart:89-91`) só cancela o disparo atual, deixando repetições `+5/+10 min` armadas.
   - `handleNotificationAction` (`L114-130, 193-195`) abre/fecha Isar sem lock/refcount em engine background reutilizada (`ActionBroadcastReceiver.java:33`) → corrida de `IsarError` sob dois toques próximos; `registerNotificationRefreshPort` + `MainWrapper` invalidam todos os providers **em dobro**; `callbackDispatcher` não usa `try/finally` para `isar.close()`.
7. **`P1-6` & `P1-7` — Silêncio quebrado no Android 8+ e furos de `quietHours`:**
   - Canais `tasktasker_routine` e `task_red_alert` são criados com `playSound: true`; no Android 8+, passar `playSound: false` sem `silent: true` ou canal silencioso dedicado é ignorado pelo SO.
   - `quietHours` é ignorado para `BlueHabit` (`alarm_reconciler.dart:193`) e para todas as chamadas diretas em `RoutineService`; no WorkManager (`notification_service.dart:256-260`), `start == end` silencia 24h/dia (contradizendo `AlarmReconciler`).
8. **`P1-8`, `P1-9`, `P1-10`, `P1-11` — Outros bugs confirmados:**
   - `BlueHabit.alarmRepeat` é ignorado em `refreshHabitAlarmsForHabit` (`alarm_service.dart:330-344`), e `dummyTask.alarmTime` fica `null` deixando `"Horário: "` vazio na notificação.
   - `N-15` regrediu: `notification_service.dart:231-234` faz `return true` antes de reagendar `weekly_summary_task` quando `notifEnabled == false`, matando a cadeia semanal permanentemente.
   - WorkManager `callbackDispatcher` viola `TT-06` (notifica em rotina `prepared`) e viola `N-06` (conta `DivisionType.tomorrow` em `totalRemaining`), e `createRoutine(autoPrepare: true)` apaga o alarme de hoje de hábitos azuis (`includeToday: false`).
   - Mudança de fuso horário não atualiza `tz.local`, e `today.add(Duration(days: d))` / `today.add(Duration(hours: 23, minutes: 59))` quebram em dias de DST (23h/25h) e no minuto `23:59:01..59`.
   - `AlarmService` usa `exactAllowWhileIdle` (sujeito ao throttle de ~9 min do Doze sobre repetições `+5 min`) em vez de `AndroidScheduleMode.alarmClock` para despertadores `alarmFullScreen`.

---

## 6. Auditoria de Fluxo Diário, Carga Cognitiva e UI/UX (12 Temas)

### 6.1. Problemas Críticos de Interface e Temas

- **Contraste WCAG sistematicamente quebrado (`P0-5` + `P2`):**
  - `app_theme.dart:15-17` usa `computeLuminance() > 0.5` em vez do limiar WCAG `> 0.179`, falhando AA em 8/12 temas.
  - 10+ telas sobrescrevem `foregroundColor`/`color` com `Colors.white` literal (`settings_screen.dart:946`, `alarm_sheet.dart:664`, `alarm_ringing_screen.dart:285`, `focus_screen.dart:289,437`, `weekly_summary_screen.dart:280`, `task_settings_sheet.dart:259`, `blue_tasks_manager_screen.dart:606`, `task_card.dart:851`, `weekend_drawer_sheet.dart:117,1516`), gerando **1.00:1 invisível** no `Slate Monochrome` e `<1.7:1` em Matrix, Glassmorphism, Sakura, Dracula, Ocean e Synthwave.
  - `routine_screen.dart:178` usa `AppTextStyles.titleLarge` com cor fixa `0xFFF0F0F0` (branco-no-branco nos temas claros); `xp_bar.dart:167` usa `theme.textPrimary` sobre `Colors.black87` (preto-no-preto nos temas claros).
  - `textMuted` falha WCAG AA (`<4.5:1`) em **11/12 temas** (`matrix` 1.68:1, `cyberpunkDark` 1.72:1, `dracula` 1.79:1). `.toDark()` nunca clareia `primary`/`accent` de temas claros.
- **Aero Glassmorphic ilegível (`P0-6`):** `surface: 0x1AFFFFFF` em modais sem `BackdropFilter` (incluindo `BlurConfirmDialog` sem blur).
- **Erros graves de interação e ciclo de vida na UI:**
  - `RoutineCard` de hoje sem `onTap` (`P0-7`).
  - `LongPressDraggable(delay: 300ms)` (`division_section.dart:231`) atropela `onLongPress` (500ms) do `TaskCard` (`task_card.dart:481`) → **`TaskSettingsSheet` e `TaskStatsScreen` são inacessíveis para tarefas brancas, amarelas e vermelhas**.
  - `SettingsScreen` (`L67-72, 400-417`) pode **apagar todos os nomes de rotina/divisões para `""`** se o usuário salvar com `Personalização de Nomes` recolhida ou antes de `userProfileProvider` carregar.
  - `MainWrapper._checkActiveAlarm` (`L108-125`) expulsa o usuário de qualquer tela (`Settings`, `Focus`, `TaskTree`) para a `RoutineScreen` a cada `resumed` enquanto qualquer alarme não-fullscreen permanecer na bandeja.
  - `FocusScreen` sem `PopScope` (gesto Voltar mata o timer ativo) e **sem `zonedSchedule` para `_endTime`** (bloquear a tela silencia o fim do Pomodoro!).
  - `AlarmSheet` dispara a tela de configurações de `fullScreenIntent` do Android **em todo salvamento** (`L154-156`) e `AlarmRingingScreen` ignora `defaultSnoozeMinutes` (fixo em 5m).
  - 10 pontos de `setState()` após `await` sem `if (!mounted)` (`settings_screen.dart:239`, `task_tree_screen.dart:143,164,225,251,269`, `task_card.dart:275,289,360,629`) e overflow em `_EditHabitModal`/`AlarmSheet`/`AlarmRingingScreen`.
  - Alvos de toque muito abaixo de 48dp (17–26dp em `weekend_drawer_sheet.dart`, `task_tree_screen.dart`, `blue_tasks_manager_screen.dart`, `home_screen.dart` Inbox).
  - `SplashScreen` (`splash_screen.dart:118-135, 159`) impõe **850ms de atraso artificial + 800ms de transição** a cada abertura mesmo após o Isar já estar aberto em `main.dart`.

### 6.2. Carga Cognitiva e Sobreposição de Fluxos (Rotina Acadêmica / Estágio / Pessoal)

Hoje o usuário administra **5 contêineres sobrepostos** (Inbox na Home, Rotina de Hoje, Radar, Daily Review Sheet, Gaveta de Fim de Semana) + **3 atalhos redundantes** para o `XpDashboardScreen` na Home (badge Streak, ícone Estrela, barra de XP) + 2 telas de métricas sobrepostas (`AnalyticsScreen` e `WeeklySummaryScreen`).
- **Ações de alto atrito identificadas:** reagendar prazo de tarefa atrasada no Radar (exige 6–7 toques saindo do Radar porque o Radar não tem reagendamento de data), criar novo hábito azul (7–8 toques porque `BlueTasksManagerScreen` não tem botão `+ Novo Hábito`), descobrir ações do `TaskCard` (6 ícones sem rótulo escondidos atrás de swipe lateral + long-press morto), concluir tarefa vermelha futura antecipadamente (bloqueada por cadeado em `task_card.dart:81-84`), e falta de botão **Desfazer** na Inbox, Daily Review e Gaveta FDS.

---

## 7. Resumo da Auditoria do Mascote `V00-B` e Gamificação

*(Detalhamento completo com tabela das 51 animações em [AUDITORIA_MASCOTE_V00B.md](./AUDITORIA_MASCOTE_V00B.md).)*

- **Identidade visual `V00-B`:** preservada com excelente carisma e nitidez. **Porém** a escala atual no Dashboard (`size: 128` com borda `2px` + padding `3%`) desenha o sprite `64×64` em `116.32px` (**`1.8175×` não-inteiro**), e `FocusScreen` (`48px = 0.75×`) / `WeeklySummaryScreen` (`45.88px = 0.717×`) reduzem abaixo de `1×` com `FilterQuality.none`, descartando 25–28% das linhas/colunas de pixels. Ajustar o círculo do Dashboard para `132px` externos (`128px` internos = **`2.0×` inteiro exato**, +21% área, margem de segurança `5.12px` no ápice do salto) e `64px` internos (`1.0×`) nos compactos resolve nitidez e presença simultaneamente.
- **Alcançabilidade real:** apenas **32 / 51 (62,7%)** das animações são alcançáveis em produção; **19 / 51 (37,3%) estão mortas** (`B03..B07`, `C02` por string `'hábito'` inexistente, `C05`, `C06`/`C08` por `notifyOverdueAttention` nunca chamado, `D02`, `E04`, `E05` por `notifyRoutineStarted` nunca chamado, e 7 transições `T01, T02, T04 [quebrada no dispose], T05, T07, T08, T09`), desperdiçando **84 / 287 tiles (`~1,25 MiB` VRAM)**.
- **Defeitos críticos de runtime do mascote:** os 2 soft-locks `P0` (`e03_write` e `f05_dance`), rebuild integral da `XpDashboardScreen` 4–13×/s (`xp_dashboard_screen.dart:29`), `MascotSettings` sem persistência (reseta a cada abertura), dessincronia `mascotReduceMotionProvider` × `mascotSettingsProvider`, risco de velocidade `2×` com 2 instâncias globais, duplo Zzz sobreposto no sono (`D03–D05`), e `HomeScreen` disparando saudação sem mascote montado + carregando `4.50 MiB` da spritesheet no boot só por causa do ícone `pixel_flame`.
- **Gamificação:** hierarquia de XP invertida (`MiniTask = +5 XP` > `Subtask = +3 XP`!), 5 vetores de XP farming infinito (`BUG-06`), rebaixamento punitivo de nível ao excluir subtarefa concluída, `FocusScreen` dando `+8 XP` fixo para 15m ou 60m, `TaskStatsScreen` zerando streak toda manhã e `HeatMap` ignorando cores 2–4 por usar `ColorMode.opacity`.

---

## 8. Desempenho, Memória, Bateria, Armazenamento, Segurança e CI/CD

### 8.1. Desempenho, Memória, Bateria e Armazenamento

| Área | Evidência Medida / Comprovada | Severidade |
|---|---|---:|
| **Rebuilds na Dashboard** | `xp_dashboard_screen.dart:29` observa `mascotStateMachineProvider` inteiro → 4–13 full rebuilds/s (incluindo `HeatMap` e `ListView`). | **P1** |
| **Varredura `O(N×M)` no Isar** | `radarProvider` e `AlarmReconciler` carregam 100% do histórico de rotinas a cada evento (`1.460` link loads após 1 ano). | **P1** |
| **Bateria — `ParticlesBackground`** | `particles_background.dart:25,30-32,197-200`: loop contínuo 60fps ignorando `MediaQuery.disableAnimations` e `mascotSettings.isStatic`, vazando `ui.Paragraph`s sem `.dispose()` e chamando `GoogleFonts.shareTechMono()` dentro de `paint()`. | **P2** |
| **Memória Skia — `ShareExportService`** | `share_export_service.dart:484-530`: PNG 900×4200 (~15 MB RGBA) nunca chama `.dispose()` em `ui.Image`, `ui.Picture` nem nos 3 `TextPainter`s. | **P1** |
| **RAM no Boot — `MascotAssetCache`** | `HomeScreen` monta `pixel_flame` (13 KiB) e dispara decodificação imediata dos `4.50 MiB` do mascote; `_decodeImage` não dá `codec.dispose()`. | **P2** |
| **Peso desnecessário no APK** | `assets/images/app_icon_processed.png` (`708,6 KiB`, **0 referências**), `app_icon.png` (`980,6 KiB`), `lottie` e `camera` (0 imports) + `google_fonts/` (`4,05 MiB`, 41 arquivos). | **P2** |
| **Armazenamento local** | `migration_backups/` sem rotação; `tasktasker_*` acumulam em temp dir; `deleteWeekendTask` e `moveWeekendTaskOut` vazam imagens em `task_images/`. | **P2** |

### 8.2. Segurança, Privacidade e CI/CD

- **Offline-first comprovado:** `AndroidManifest.xml` de release **não possui `INTERNET`**, zero telemetria, zero `debugPrint` vazando títulos de tarefas.
- **P1 — Privacidade em tela bloqueada:** `android:showWhenLocked="true"` e `android:turnScreenOn="true"` estáticos em `MainActivity` (`AndroidManifest.xml:28-29`) permitem navegar por todas as tarefas, fotos e exportar backups sem desbloquear o celular quando um alarme dispara.
- **P1 — Assinatura de release com `debug.keystore`:** `android/app/build.gradle.kts:38` assina `--release` com a chave de debug local (incompatível entre máquinas e CI, quebrando upgrade in-place se instalado via GitHub Actions).
- **P2 — `android:allowBackup` implícito (`true`):** permite backup não criptografado via nuvem/ADB de fotos, Isar e cache de alarmes do plugin.
- **P2 — CI (`.github/workflows/build_apk.yml`):** falta `permissions: contents: read`, actions sem pin por SHA, `pip install Pillow` sem versão, `sed` frágil alterando `compileSdk` só no CI (drift local vs CI), e ausência de `res/raw/keep.xml` para R8.

---

## 9. Auditoria Crítica dos 100 Testes e da Documentação

### 9.1. Por que "100 / 100 Passando" Gerou Falsa Segurança

A revisão integral dos 21 arquivos de teste (`test/`) revelou **15 testes fracos, tautológicos ou com nomes enganosos**, incluindo:
- `test/weekend_and_blue_habits_test.dart:72-86`: define uma closure local `notifId(...)` dentro do próprio teste e testa a closure local — nunca chama `AlarmService`!
- `test/widget_test.dart:7-30`: testa `expect(color, isNotNull)` em campos `Color` não-anuláveis e afirma "high-contrast" sem calcular contraste.
- `test/tt03_notification_completion_test.dart:34-86`: nunca chama `handleNotificationAction` nem `notificationTapBackground`, e testa comportamento obsoleto (`createIfMissing: true`).
- `test/fase4_alarms_reconciler_notifications_test.dart:97-145`: título promete testar *"Silenciar"*, mas nunca invoca `action_dismiss_alarm`.
- `test/fase3_identity_migration_completion_test.dart:192-213`: título promete `isInboxTask`, `lifecycleState` e lembretes no backup v4, mas não popula nem valida nenhum dos três.
- `test/mascot_v00b_behavior_test.dart`: teste de swipe "sem conflitar com scroll vertical" **não tem widget scrollável** (`L242-270`); teste do Debug Lab só checa título da AppBar (`L272-284`); teste de `T03/T04` roda só unitário e perdeu o bug real de `T04` em `SapoMascotWidget`.
- `test/helpers/test_env.dart:51-123`: `FakeAndroidNotificationsPlugin` descarta `scheduleMode`/`matchDateTimeComponents`, aceita datas passadas sem lançar erro, não valida ações nem simula `exact_alarms_not_permitted`, e inicializa `schemaVersion = 3` (atual é `5`).

### 9.2. Documentação Desatualizada ou Ativamente Perigosa

- **Perigo ativo — `.agents/skills/tasktasker-pixel-art/SKILL.md` (`L12-45`):** ainda manda agentes usarem o design **rejeitado v1.1** (*"nunca `#000000` uniforme"*, `generate_mascot_art.py`, `export_assets.py`). Seguir a própria skill hoje **sobrescreveria o Sapinho `V00-B` aprovado**!
- **Docs v1.1 obsoletos sem aviso:** `docs/art/MASCOT_DESIGN.md`, `docs/art/ANIMATION_CATALOG.md` e `docs/art/PIXEL_ART_PIPELINE.md` contradizem `V00_B_IDENTITY_MANUAL.md` e o atlas runtime real.
- **`README.md` (`L1-17`):** ainda é o boilerplate padrão `"A new Flutter project"` e não existe `AGENTS.md`.
- **Inexatidões factuais nos relatórios recentes:** `PHASE4_INTEGRATION_REPORT.md` afirma que `T05` e `T04` rodam em produção (ambas inalcançáveis) e cita 87+13 testes (na verdade 78 operacionais + 9 mascote antigos + 13 novos); `IMPLEMENTACAO_FASES_3_A_7.md` para no Schema v4 (atual é v5) e omite `camera`/`lottie`/`app_icon_processed.png` ainda empacotados.

---

## 10. Síntese das Próximas Decisões

Antes de qualquer alteração de código, recomenda-se analisar:
1. **[MATRIZ_DE_REGRESSAO.md](./MATRIZ_DE_REGRESSAO.md)** — para revisar o status atualizado de cada item `TT`, `N`, `R` e `V3`.
2. **[AUDITORIA_MASCOTE_V00B.md](./AUDITORIA_MASCOTE_V00B.md)** — para aprovar os ajustes de escala inteira (`2.0×` / `1.0×`), correção dos 2 soft-locks e decisão sobre as 19 animações inalcançáveis (ligar em contextos reais vs podar redundantes).
3. **[PESQUISA_FUNCIONALIDADES.md](./PESQUISA_FUNCIONALIDADES.md)** — para decidir quais recursos nativos Android offline (`home_widget`, `receive_sharing_intent`, Quick Add) e qual caminho da Fase 9 (ChatGPT Plus + MCP) fazem sentido para o seu uso pessoal.
4. **[BACKLOG_EVOLUCAO.md](./BACKLOG_EVOLUCAO.md)** e **[ROADMAP_V3.md](./ROADMAP_V3.md)** — para escolher entre as **Alternativas A, B (Recomendada) ou C** antes de autorizar qualquer intervenção em produção.
