# TASKTASKER — BACKLOG PRIORIZADO DE EVOLUÇÃO (V3)

> **Atualização Pós-Implementação (`feat/v3-alternativa-b-estabilizacao`):** Os itens `P0` e `P1` dos Ciclos 1–3 foram entregues nos commits `972a746`, `8ca74b0`, `9d599e4`, `0e05002` e `57a6a7f`. Itens futuros de expansão offline (`home_widget`, `receive_sharing_intent`, importador JSON/Markdown ChatGPT e campo `awardedXp`) foram detalhados sem alterar código de produção em [`PLANEJAMENTO_CICLO5_EXPANSAO.md`](./PLANEJAMENTO_CICLO5_EXPANSAO.md).

**Data:** 16 de dezembro de 2026  
**Base:** `feat/sapinho-v00b-integracao` (`0ab0585`)

Este backlog separa explicitamente **Bugs Críticos (`P0`)**, **Bugs Altos (`P1`)**, **Bugs Médios & Dívida Técnica (`P2`)**, **Polimentos (`P3`)**, **Evoluções de UX/Mascote/Testes**, **Quick Wins** e **Itens Rejeitados / Adiados**.

---

## 1. Bugs Críticos (`P0` — Bloqueiam Confiabilidade Diária)

| ID | Categoria | Localização (`arquivo:linha`) | Evidência & Causa Raiz | Consequência Real | Correção Concreta | Critério de Aceitação |
|---|---|---|---|---|---|---|
| **V3-P0-01** | Bug Android / Regressão TT-03 | `android/app/src/main/AndroidManifest.xml:43-52` × `alarm_service.dart:581-600` | `ActionBroadcastReceiver` não declarado no manifest embora os 3 botões inline usem `showsUserInterface: false`. | Tocar *"✓ Concluir"*, *"Adiar"* ou *"Silenciar"* na notificação Android não faz nada e mantém alarme tocando. | Registrar `<receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ActionBroadcastReceiver" />`. | Teste de manifest + homologação física no Samsung: concluir, adiar e silenciar funcionam em background/lockscreen. |
| **V3-P0-02** | Bug Boot / Crash | `lib/main.dart:19, 29-32` + `alarm_reconciler.dart:200-211` + `alarm_service.dart:119, 392` | `AlarmReconciler.reconcile()` roda antes de `runApp()` sem `try/catch` e sem fallback de `exactAllowWhileIdle`. | Freeze infinito na splash screen em Android 12/permissão revogada/limite 500 alarmes Samsung. | Envolver inicialização de notificações/reconcile em `try/catch` (ou post-frame); adicionar fallback para `inexactAllowWhileIdle` em `ExactAlarmPermissionException`. | Teste simulando `PlatformException(exact_alarms_not_permitted)` comprova boot normal + fallback inexact. |
| **V3-P0-03** | Bug Mascote | `mascot_atlas.json` (`e03_write`) + `mascot_state_controller.dart:337-349, 554-558, 845-855` | `e03_write` tem `loop: true` e `notifyTaskCreated()` o aciona no mascote global; Passo 6 + `returnStateAfterReaction` prendem o estado. | Após capturar item na Inbox, Sapinho trava escrevendo para sempre e fala só de Modo Foco. | Usar `e05_organize_tasks` (`loop: false`) em `notifyTaskCreated()` e só restaurar postura em `category == 'persistent'`. | Teste: `notifyTaskCreated()` → avança 3000ms → retorna a `idle` e permite sono/toque. |
| **V3-P0-04** | Bug Mascote | `mascot_atlas.json` (`f05_dance`) + `mascot_state_controller.dart:461-475, 845-872, 1091-1092` | `f05_dance` tem `loop: true` (bloqueia saída `T10`) e `isRoutine100` dispara em qualquer `amount >= 25` (toda tarefa vermelha = 30 XP). | Concluir 1 tarefa vermelha dispara *"100% feito!"* e trava o Sapinho dançando infinitamente. | Definir `f05_dance.loop = false`, executar Passo 7 (`T10`) antes do Passo 6 e disparar `isMajorMilestone` apenas em 100% real ou marco de Streak. | Teste: concluir tarefa vermelha (`30 XP`) dispara `f04_task_complete` (não `f05_dance`); `f05_dance` encerra via `t10_celebrate_to_idle` → `idle`. |
| **V3-P0-05** | Bug UI / Regressão N-18 | `app_theme.dart:15-17`, `routine_screen.dart:178`, `xp_bar.dart:167`, + 10 telas com `Colors.white` fixo | `computeLuminance() > 0.5` em vez de `0.179`; `Colors.white` hardcoded sobre `primary`/`accent`/`taskRed`/`taskBlue`/`surface`. | Botões invisíveis `1.00:1` no `Slate Monochrome`, título invisível na `RoutineScreen` em temas claros, Level-Up preto-no-preto em temas claros. | Criar `AppThemeData.onColor(Color bg)` (`> 0.179`), corrigir `app_theme.dart`, `routine_screen.dart:178`, `xp_bar.dart:167` e substituir `Colors.white` fixos. | Teste automatizado WCAG verifica contraste `>= 4.5:1` nos 12 temas (dark + `toLight()`) e botões primários. |
| **V3-P0-06** | Bug UI / Tema | `theme_config.dart:409-411, 773-775`, `blur_confirm_dialog.dart:32`, sheets | `Aero Glassmorphic` usa `surface: 0x1AFFFFFF` (10% alpha) diretamente em modais sem `BackdropFilter`. | Modais, diálogos e bottom bar ficam 90% transparentes e ilegíveis no tema `Aero Glassmorphic`. | Tornar `surface` opaco (ou adicionar `modalSurface` opaco) e aplicar `BackdropFilter` real em `BlurConfirmDialog` e cards glass. | Inspeção visual / widget test confirma opacidade `== 1.0` em containers de modais no tema Glassmorphism. |
| **V3-P0-07** | Bug UX | `lib/features/home/widgets/routine_card.dart:126-212` | `GestureDetector` do card de hoje só liga `onLongPress` (sem `onTap`). | Tocar no card principal de hoje na Home não abre a rotina. | Ligar `onTap: widget.onTap` no corpo do card de hoje. | Widget test tocando no texto/corpo do card de hoje abre `RoutineScreen`. |

---

## 2. Bugs Altos e Regressões (`P1` — Integridade, Alarmes, Dados, Segurança e Desempenho)

### 2.1. Alarmes, Notificações & Isolates
- **V3-P1-01 — Overflow 32-bit Java `id * 16` + N-20 (`alarm_service.dart:162, 255, 518`):** Remapear todas as faixas para `< 134.000.000` (ex.: tasks `100k..99.9M`, hábitos `100M..115.9M`, soneca hábito `120M..120.9M`). *Aceite:* teste confirma `id * 16 <= 2147483647` e 0 colisões em todas as faixas.
- **V3-P1-02 — Mutex no `AlarmReconciler` + lock/refcount em `handleNotificationAction` (`alarm_reconciler.dart:40`, `notification_service.dart:39-42, 114-195, 213-344`):** Serializar reconciliação (fila + dirty flag), pular reconcile do WorkManager se main isolate estiver ativo, adicionar lock em `handleNotificationAction`, `try/finally` em `callbackDispatcher` para `isar.close()`, e remover invalidação dupla de providers. *Aceite:* teste de concorrência (`Future.wait`) confirma 0 órfãos falsos e 0 `IsarError`.
- **V3-P1-03 — Tríplice falha de Sonecas + `action_dismiss_alarm` (`alarm_service.dart:101, 161, 192`, `notification_service.dart:89-91, 179`, `alarm_reconciler.dart:145, 228`, `backup_service.dart:498`):** Criar `cancelAlarmSlotsOnly(0..2)` para `scheduleAlarm`, cancelar apenas `notificationId` ao adiar aviso das 8h, criar `cancelHabitSnooze` chamado em conclusão/exclusão/restore, e em `action_dismiss_alarm` cancelar repetições `+5/+10m`. *Aceite:* testes reais cobrindo todas as 4 cenas.
- **V3-P1-04 — Canais silenciosos Android 8+ e `QuietHoursHelper` único (`alarm_service.dart:381, 426, 647`, `alarm_reconciler.dart:193`, `notification_service.dart:256-260`, `routine_service.dart:336..1862`):** Usar `silent: !soundEnabled` (ou canais silenciosos dedicados) em `tasktasker_routine`/`task_red_alert`; aplicar `QuietHoursHelper` em hábitos azuis, WorkManager (`start == end => false`) e remover agendamentos diretos que furam TT-06 em `RoutineService` (delegando ao `AlarmReconciler`). *Aceite:* testes verificam silêncio em todas as categorias.
- **V3-P1-05 — Regressão N-15 (`notification_service.dart:231-249, 619-630`, `settings_screen.dart:198`):** Mover `if (task == "weekly_summary_task")` acima do early-return de `!profile.notifEnabled`, reagendar ao reativar em Settings e proteger `calculateDelayUntilNextMonday9AM` contra `08:59:59`. *Aceite:* teste unitário prova continuidade com `notifEnabled = false → true`.
- **V3-P1-06 — `BlueHabit.alarmRepeat`, `dummyTask.alarmTime` vazio e TT-06 no `autoPrepare` (`alarm_service.dart:330-344`, `routine_service.dart:342, 1669`):** Preencher `dummyTask.alarmTime = habit.alarmTime`, suportar `alarmRepeat` (com teto de orçamento <450 alarmes Samsung) ou desativar toggle para hábitos, e corrigir `includeToday: autoPrepare` em `createRoutine`.
- **V3-P1-07 — Timezone / DST (`alarm_service.dart:30, 274, 311, 363, 411`, `alarm_reconciler.dart:61`, `core_providers.dart:93, 276`, `routine_service.dart:210, 393`):** Atualizar `tz.local` no `reconcile()`, trocar `add(Duration(days: d))` por `DateTime(y, m, d + offset)`, usar `23:59:59.999` e `DateTime.utc` para `daysOverdue`.

### 2.2. Dados, Backup, XP e Fim de Semana
- **V3-P1-08 — Backup de anexos de imagem + robustez de restore (`backup_service.dart:38, 340-523`):** Empacotar imagens (`task_images/`) em ZIP ou mapa Base64 no backup, validar `hasImage` no restore, recriar `UserProfile()` se `null`, cancelar sonecas pré-restore, envolver export em `isar.txn`, sanitizar `imageFileName` contra `../`, e retornar `BackupImportResult` tipado (diferenciando erro de cancelamento).
- **V3-P1-09 — Corrupção de histórico e limbo em reabertura pós-meia-noite (`routine_service.dart:886-915, 489-552` × `core_providers.dart:180-231`):** Não mutar status de snapshots históricos congelados em `_syncLinkedTasksInTxn`; ao reabrir tarefa de rotina anterior quando já existe rotina mais nova, promovê-la para hoje ou Inbox; corrigir `radarProvider` + `AlarmReconciler` para não fazer scan `O(N×M)` de toda a história (limitar a última rotina + tarefas soltas/indexadas).
- **V3-P1-10 — Fim de Semana (Progresso parcial, Sábado à tarde e Cor apagada) (`routine_service.dart:172-226, 581-715, 1750, 2027-2187`):** Sincronizar subtarefas cópia ↔ origem, remover bloqueio cego de `lastWeekendInjection`, preservar cor `red`/`yellow` em `_copyTask:1750`, mesclar/cancelar alarmes/deletar imagem em `moveWeekendTaskOut`, e limpar `dueDate`/`alarmIndependent` em `moveToWeekendBacklog`.
- **V3-P1-11 — Fechar 5 vetores de XP farming + hierarquia MiniTask/Subtask (`xp_service.dart:12-21, 58`, `routine_service.dart:313..2140`):** Bloquear troca de cor em concluída, criar `totalEarnedXp(Task)` atômico para deleções/reaberturas, corrigir `MiniTask (1 XP) < Subtask (2 XP)` com teto por tarefa, escalar XP do Foco por duração, e evitar rebaixamento punitivo de nível em limpezas.
- **V3-P1-12 — Mutações com entidade `Task` obsoleta + `createRoutine` abortando streak (`routine_service.dart:329-350, 1081-1555`):** Refatorar mutadores para aceitar `Id` e reler dentro de uma única `writeTxn` (junto com `BlueHabit`); envolver alarmes pós-commit de `createRoutine` em `try/catch` para nunca pular `_checkAndFinalizeStreak`; corrigir `copy.hasImage = copy.imageFileName != null`; validar `BlueHabit.isActive` em `DivisionType.tomorrow`.
- **V3-P1-13 — `ShareExportService` PDF/PNG (`share_export_service.dart:114-530`, `share_export_sheet.dart:170-173`, `routine_export_widget.dart:27-34`):** Ordenar por `sortOrder`, aplicar `clipRect` + aviso de truncamento + `.dispose()` em `ui.Image`/`ui.Picture`/`TextPainter`, word-wrap de título/linhas e normalização NFC no PDF, propagar modo privacidade para `onExportPng` e excluir `tomorrow` do `RoutineExportWidget`.

### 2.3. UI, Mascote, Segurança e Desempenho
- **V3-P1-14 — Desempenho da Dashboard + Persistência e Escala do Mascote (`xp_dashboard_screen.dart:29`, `mascot_settings.dart:64-91`, `sapo_mascot_widget.dart:89-138, 313-336`, `mascot_state_controller.dart:1055-1057, 1090-1100`):** `.select` na Dashboard, persistir `MascotSettings` no `UserProfile`, unificar `mascotReduceMotionProvider`, corrigir `T04`, corrigir gatilho `'blue)'` para `C02`, escalar para `132px` (`2.0×`) / `64px` (`1.0×`), remover Zzz duplo.
- **V3-P1-15 — Bugs Críticos de UI (`settings_screen.dart:67-72, 400-417`, `division_section.dart:231` vs `task_card.dart:481`, `main_wrapper.dart:108-125`, `focus_screen.dart:72-80, 195`, `alarm_sheet.dart:154-175`, `alarm_ringing_screen.dart:96, 265`, `blue_tasks_manager_screen.dart:448`, + 10 `setState` sem `mounted`):**
  - Carregar `SettingsScreen` direto do Isar com `maintainState: true` para nunca zerar nomes.
  - Desbloquear `TaskSettingsSheet`/`TaskStatsScreen` (menu explícito ou `TaskDetailSheet` no toque do card).
  - Restringir `_checkActiveAlarm` apenas a `alarmFullScreen`.
  - Adicionar `PopScope` + `zonedSchedule` de conclusão na `FocusScreen`.
  - Parar de abrir tela de `fullScreenIntent` em todo save do `AlarmSheet`, usar `defaultSnoozeMinutes` no `AlarmRingingScreen`, adicionar `SingleChildScrollView` em `_EditHabitModal`/`AlarmSheet`, e blindar todos os 10 `setState` pós-`await`.
- **V3-P1-16 — Segurança & Privacidade Android (`AndroidManifest.xml:28-29`, `build.gradle.kts:34-40`):** Remover `showWhenLocked`/`turnScreenOn` estáticos de `MainActivity` (ativar dinamicamente só na `AlarmRingingScreen`), configurar `signingConfig` real de release (via keystore privada local / secrets no CI) e adicionar `android:allowBackup="false"`.
- **V3-P1-17 — Governança de Docs (`SKILL.md`, `docs/art/*`, `README.md`):** Atualizar imediatamente `.agents/skills/tasktasker-pixel-art/SKILL.md` e `PIXEL_ART_PIPELINE.md` para `V00-B` (`#000000`, `export_runtime_v00b.py`) antes de qualquer outra edição artística.

---

## 3. Dívida Técnica, Melhorias `P2`/`P3` e Qualidade de Testes/CI

- **V3-P2-01 — Decomposição incremental do `RoutineService` (2.189 LOC):** extrair `RoutineLifecycleService`, `TaskCommandService`, `BlueHabitService` e `BacklogService`, e mover os 7 `writeTxn` de `TaskTreeScreen` e `_WeekendEditSheet` para a camada de serviço.
- **V3-P2-02 — Higiene de APK e Dependências (`N-19`):** remover `lottie`, `camera`, `clipboard`, apagar `assets/images/app_icon_processed.png` (`708 KiB`), comprimir `app_icon.png` (`980 KiB` → ~`60 KiB`), fixar `compileSdk = 36` no `build.gradle.kts`, adicionar `res/raw/keep.xml` e endurecer `.github/workflows/build_apk.yml` (`permissions`, SHAs, `concurrency`).
- **V3-P2-03 — Bateria e Memória (`ParticlesBackground`, `MascotAssetCache`, `SplashScreen`):** pausar `ParticlesBackground` em modo estático/reduce-motion e dar `.dispose()` no `_glyphCache`; separar `loadEffects()` de `loadMascot()`, limpar `_pendingBundle` em erro e dar `codec.dispose()`; reduzir delay fake da `SplashScreen` (`850ms → 0–150ms`).
- **V3-P2-04 — Correções de Métricas & Acessibilidade:** corrigir N-06 em `WeeklySummaryScreen`/`AnalyticsScreen`/`NotificationService`, corrigir `HeatMap` (`ColorMode.color` + tooltip com `X/Y`), `TaskStatsScreen` (usar `rootId`/`habitId` + streak não zerar de manhã), aumentar alvos de toque `<48dp`, adicionar `dateProvider` no `radarProvider`/`HomeScreen`/`RoutineScreen`, corrigir `MascotDebugLabScreen` telemetria ao vivo, e ligar as 7 animações úteis mortas (`C02`, `C06`+`C08`, `E05`, `T04`, `T05`, `B03`).
- **V3-P2-05 — Reforma da Suíte de Testes:** reescrever os 15 testes fracos/tautológicos (`widget_test.dart`, `weekend_and_blue_habits_test.dart:72`, `tt03_notification_completion_test.dart`, etc.), endurecer `FakeAndroidNotificationsPlugin` (datas passadas, `scheduleMode`, `exact_alarms_not_permitted`, ações) e adicionar testes P0 de manifest, backup com imagens reais, contraste WCAG 12×2 temas, soft-locks do mascote e concorrência de `AlarmReconciler`.
- **V3-P3-01 — Polimentos menores:** corrigir `habit_id.dart:12` (`N-21`), remover `"(TT-02)"` da UI, expor toggle `planningReminderSound`, corrigir `MigrationService` (`_migrateToV2` self-ref, `_migrateToV4` copy→origin, `_migrateToV5` reativação, rotação de 3 snapshots), remover cadeado de conclusão antecipada em vermelhas futuras, limpar temp files antigos.

---

## 4. Matriz de Decisão Multicritério (Top 12 Iniciativas)

*Escala 1–5 (5 = melhor: maior impacto, menor risco, menor esforço, custo zero, maior ganho de manutenção, maior redução de carga cognitiva).*

| Iniciativa | Impacto Diário | Baixo Risco | Baixo Esforço | Custo R\$ 0 | Manutenib. | Menor Carga Cogn. | Média | Prioridade |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| **1. Patch P0 (Manifest TT-03 + Splash + 2 Soft-locks Mascote + Contraste/Glass + Card Hoje)** | 5 | 5 | 5 | 5 | 4 | 5 | **4,83** | **IMEDIATA** |
| **2. Endurecimento de Alarmes (IDs `<134M`, Mutex, Sonecas, Canais Silenciosos, N-15, DST)** | 5 | 4 | 4 | 5 | 5 | 4 | **4,50** | **ALTA** |
| **3. Estabilização Mascote + Escala `2×/1×` + Persistência + `.select` Dashboard + `SKILL.md`** | 4 | 5 | 5 | 5 | 5 | 4 | **4,67** | **ALTA** |
| **4. Backup com Imagens + Correção FDS/Reabertura/XP + `SettingsScreen` + `FocusScreen`** | 5 | 4 | 4 | 5 | 4 | 4 | **4,33** | **ALTA** |
| **5. Quick Wins UX (Reagendar no Radar, `+ Novo Hábito`, `TaskDetailSheet`, Undo global, sem Splash fake)** | 5 | 4 | 4 | 5 | 4 | 5 | **4,50** | **ALTA** |
| **6. Reforma de Testes Anti-Regressão + Segurança (`showWhenLocked`, assinatura, CI, APK slim)** | 4 | 5 | 4 | 5 | 5 | 3 | **4,33** | **ALTA** |
| **7. Decomposição incremental do `RoutineService` + eliminar scan `O(N×M)`** | 4 | 3 | 3 | 5 | 5 | 3 | **3,83** | **MÉDIA** |
| **8. Widget Tela Inicial Android (`home_widget`) + `receive_sharing_intent`** | 5 | 3 | 3 | 5 | 4 | 5 | **4,17** | **MÉDIA-ALTA** |
| **9. Importador Offline de Plano JSON do ChatGPT (Nível 1 IA)** | 4 | 5 | 4 | 5 | 4 | 4 | **4,33** | **MÉDIA** |
| **10. Quick Add Regex PT-BR + Modo Semana de Prova** | 4 | 4 | 4 | 5 | 4 | 5 | **4,33** | **MÉDIA** |
| **11. Fase 9 — Custom MCP Server (Cloudflare Workers + D1 + OAuth + Sync)** | 4 | 2 | 1 | 5 | 2 | 4 | **3,00** | **FUTURA** |
| **12. Migrar Isar 3 → Drift/SQLite agora** | 2 | 1 | 1 | 5 | 4 | 2 | **2,50** | **ADIAR** |

---

## 5. Quick Wins (Alto Impacto / Baixo Esforço — < 1 Dia Total)

1. Declarar `ActionBroadcastReceiver` no `AndroidManifest.xml` (1 linha → revive TT-03 inteiro no Android!).
2. Corrigir `e03_write` (`notifyTaskCreated → e05_organize_tasks`) e `f05_dance.loop = false` + filtro `amount >= 25` (elimina 2 soft-locks P0!).
3. Trocar `ref.watch(mascotStateMachineProvider)` por `.select` na `XpDashboardScreen` (elimina 4–13 rebuilds/s!).
4. Ligar `onTap: widget.onTap` no `RoutineCard` de hoje (1 linha!).
5. Corrigir `AppThemeData.onColor` (`> 0.179`) + `routine_screen.dart:178` + `xp_bar.dart:167` (fim de textos invisíveis!).
6. Envolver `AlarmReconciler.reconcile()` em `try/catch` no `main.dart` + fallback `inexactAllowWhileIdle` (fim do risco de freeze no splash!).
7. Mover `weekly_summary_task` acima do early-return em `notification_service.dart:231` (recupera N-15!).
8. Remover delay fake de 850ms da `SplashScreen` + remover `app_icon_processed.png` (`708 KiB`), `lottie` e `camera`.
9. Atualizar `.agents/skills/tasktasker-pixel-art/SKILL.md` para `V00-B` (evita sabotagem futura por agentes!).

---

## 6. Lista Explícita de "NÃO Implementar Agora" (Justificada)

| Item Rejeitado / Adiado | Motivo Técnico e de Produto |
|---|---|
| **Reescrita total do aplicativo ou troca de Isar 3 → Drift agora** | Custo altíssimo e risco desproporcional de regressão nos dados pessoais existentes; encapsular o Isar atrás dos serviços resolve a manutenibilidade sem reescrever. |
| **Backend/Sync em nuvem + Custom MCP Server antes do Hardening** | Sincronizar um modelo que ainda clona tarefas diariamente e tem bugs de soneca/reabertura amplificaria corrupção de dados; começar pelo importador JSON offline (Nível 1). |
| **API paga de OpenAI/LLM dentro do app** | Viola custo R\$ 0,00, exige `INTERNET` permanente e traz risco de chave em APK. |
| **Lojas de itens, moedas, energia ou punição de HP (estilo Habitica)** | Aumenta carga cognitiva e ansiedade em semanas de prova; contraria o propósito do app. |
| **Calendário mensal completo, Kanban, Gantt ou projetos multinível** | Transforma ferramenta pessoal ágil em burocracia de manutenção constante. |
| **Refazer novamente a arte do Sapinho ou criar dezenas de novas animações** | A `V00-B` já foi aprovada e 19/51 animações existentes sequer são usadas; primeiro corrigir soft-locks, escala inteira e fiação das animações úteis. |
