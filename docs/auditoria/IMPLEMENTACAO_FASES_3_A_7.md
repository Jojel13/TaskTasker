# TASKTASKER — REGISTRO FINAL DE IMPLEMENTAÇÃO DAS FASES 3, 4, 5, 6 E 7

**Branch de trabalho:** `feat/fases-3-a-7-estabilizacao-operacional` (originada de `art/mascote-e-libresprite-mcp` @ `07264d2`)  
**Preservação:** `main` (`9736599`) intacta; `checkpoint/wip-bluehabit-2026-12-13`, `fase1/testes-e-correcoes`, `fase2/integridade-dados` e `art/mascote-e-libresprite-mcp` preservadas.

---

## 1. Resumo das Entregas por Fase

### Fase 3 — Identidade e Ciclo de Vida das Tarefas
- **Commits:** `40dc29a`, `3427ca7`, `cb81992`
- **Modelo (Schema v4):** `rootId`, `occurrenceDate`, `plannedDate`, `dueDate`, `completedAt`, `archivedAt`, `isInboxTask`, `alarmIndependent`, `version` em `Task`; `lifecycleState` (`prepared`, `reviewed`, `started`, `closed`) e `autoPrepared` em `Routine`; configurações TT-02 / revisão noturna / silêncio / soneca em `UserProfile`.
- **Migração v4 idempotente:** `MigrationService` cria snapshot pré-migração, preserva tarefas homônimas sem fusão heurística arriscada e vincula `weekendOriginId` -> `rootId` compartilhado.
- **Backup v4:** retrocompatível com backups v1, v2 e v3, preservando todos os campos novos.
- **Conclusão centralizada e idempotente:** `RoutineService.completeTask`, `uncompleteTask`, `undoCompletion`, `toggleSubtask` e `toggleMiniTask` eliminam XP duplicado, corrigem **N-10** (`FocusScreen` com relógio de parede `_endTime` + `WidgetsBindingObserver`) e **N-12** (propagação atômica MiniTask -> Subtask -> Task pai).

### Fase 4 — Alarmes e Notificações
- **Commit:** `6d7a535`
- **TT-01:** `_copyTask` preserva `alarmTime` original de tarefas vermelhas/independentes/futuras através de múltiplas rotinas.
- **TT-03:** `notificationTapBackground` inicializa `WidgetsFlutterBinding` + `DartPluginRegistrant` + plugin em background, cancela a notificação tocando, credita XP 1x via `completeTask` e sinaliza atualização de UI em foreground (`notificationDataRefreshNotifier`), com ações inline **Concluir**, **Adiar** e **Silenciar**.
- **TT-06:** `AlarmReconciler` diferencia alarmes dependentes de rotina (só agendam se `lifecycleState == started`) de alarmes independentes/vermelhos e hábitos azuis.
- **AlarmReconciler + N-14 + N-15 + N-20:** reconciliação idempotente sem `cancelAll()` cego, janela de 14 dias para hábitos azuis, horários de silêncio, faixas de ID sem colisão (N-20), `Workmanager.ExistingWorkPolicy.replace` (N-15) e prevenção de empilhamento de `RoutineScreen` (N-14).

### Fase 5 — Automatização das Rotinas e Prevenção de Esquecimentos
- **Commit:** `0af06e8`
- **Rotina diária automática:** `ensureTodayRoutinePrepared()` cria a rotina do dia de forma idempotente em estado `prepared` (`autoPrepared: true`), sem criar rotinas retrospectivas nem penalizar dias sem abertura.
- **TT-02:** Lembrete diário de planejamento independente de rotina existente, configurável na `SettingsScreen` (horário, dias da semana, ativação, revisão noturna opcional, horário de silêncio e soneca).
- **Caixa de Entrada (Inbox) + Revisão do Dia:** captura rápida na `HomeScreen` (`addInboxTask` -> `moveInboxTaskToToday`) e `DailyReviewSheet`.
- **N-06 & N-17:** divisão `DivisionType.tomorrow` excluída do denominador de produtividade do dia atual; `todayRoutine.name` sincronizado ao salvar configurações.

### Fase 6 — Fim de Semana, TaskTree e Edição
- **Commit:** `e167912`
- **TT-04:** ação explícita **"Mover para..."** (`moveWeekendTaskOut`) transfere tarefas de Fim de Semana para Hoje (Manhã/Tarde/Noite) ou Caixa de Entrada preservando `rootId` e subtarefas sem duplicatas.
- **TT-05, TT-11 & N-16:** tarefas concluídas saem imediatamente da lista ativa de FDS para a seção recolhível **"Concluídas (N)"**, com sincronização bidirecional origem ↔ cópia, XP único e propagação sábado -> domingo para pendências.
- **TT-07 & TT-10:** edição completa no `WeekendDrawerSheet` (reutilizando `TaskTreeScreen`, `AlarmSheet` e `replaceTaskImage`) e `TaskTreeScreen` operando sem depender de `RoutineDay`.
- **TT-13:** botões explícitos de edição para Tarefa Principal, Subtarefas e MiniTasks na `TaskTreeScreen`.
- **TT-12:** padding inferior dinâmico (`viewInsets.bottom + viewPadding.bottom + margem`), `ScrollViewKeyboardDismissBehavior.onDrag` e `ReorderableDelayedDragStartListener` em `RoutineScreen` e `TaskTreeScreen`.
- **TT-14:** divisões da rotina expansíveis/recolhíveis individualmente e via botão Recolher/Expandir Todas na AppBar, exibindo contadores de pendências e alertas de tarefas vermelhas/atrasadas quando recolhidas.

### Fase 7 — Radar, Compartilhamento e Demais Achados
- **Commit:** `29aaf7b`
- **TT-08 & N-09:** `radarProvider` consulta todas as tarefas ativas relevantes independentemente da última rotina criada, deduplica por `rootId`, agrupa em **Atrasadas / Hoje / Próximas / Importantes sem data**, destaca vermelhas atrasadas com múltiplos sinais (borda 2px + ícone + badge `CRÍTICA · ATRASADA Xd` + contraste), permite concluir/desfazer, reagendar e abrir `TaskTreeScreen` direto, e mantém o botão **Tasks Azuis** sempre visível mesmo com Radar vazio (N-09).
- **TT-09:** `ShareExportService` + `ShareExportSheet` unificados suportando **Texto**, **Markdown**, **JSON estruturado (`tasktasker.export.v1`, pronto para futura integração ChatGPT e com modo privacidade)**, **PDF 1.4 offline** e **Imagem PNG** em `TaskTreeScreen`, `RoutineScreen` e `WeekendDrawerSheet`.
- **N-07:** `AppTextStyles` convertido para `const TextStyle` sem requisições HTTP duplicadas no `GoogleFonts` (elimina falhas offline em builds release sem permissão `INTERNET`).
- **N-18:** contraste do tema `Slate Monochrome` elevado para WCAG AA+ (`textMuted >= 4.5:1`, `taskRed >= 10:1`).
- **N-19, N-21 & N-22:** auditados e documentados no relatório final.

---

## 2. Validação Executada

- `flutter analyze`: **0 problemas**.
- `flutter test`: **76 / 76 testes aprovados** (incluindo `test/simulation_14_days_test.dart` simulando 14 dias completos de uso).
- `validate_assets.py`: **PASSED** (todos os `.ase`, spritesheets, atlas JSON, paletas e entradas `pubspec.yaml` válidos).
- **Preservação do Android:** `applicationId = "com.tasktasker.task_tasker"` e `signingConfig` preservados intactos em `android/app/build.gradle.kts`.
