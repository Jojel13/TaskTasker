# Auditoria Técnica Completa — TaskTasker (Flutter & Dart)

> **Escopo:** Leitura manual integral (100% das linhas) de todos os arquivos de código-fonte (`lib/**`), testes (`test/**`), configurações (`pubspec.yaml`, `analysis_options.yaml`), manifests/scripts nativos (`android/**`, `ios/**`) e pipeline CI/CD (`.github/workflows/build_apk.yml`). Nenhuma linha de código foi alterada nesta auditoria.

---

## 1. Visão Geral da Arquitetura & Scorecard

O **TaskTasker** é um aplicativo offline-first em Flutter + Riverpod + Isar voltado à gestão gamificada de rotinas diárias com sistema de cores semânticas (Branca/Padrão, Azul/Hábito Recorrente, Amarela/Pendente Propagável, Vermelha/Data Agendada), árvore em 3 níveis (`Task` → `Subtask` → `MiniTask`), backlog de fim de semana, Pomodoro, alarmes em tela cheia e 12 temas dinâmicos.

| Domínio Avaliado | Nota | Resumo Técnico |
| :--- | :---: | :--- |
| **Análise Estática (`flutter analyze`)** | **9.5/10** | Zero avisos no analisador atual, porém com lints relaxados e `experimental_member_use: ignore`. |
| **Modelagem & Banco Local (Isar + Migrações)** | **5.5/10** | Boa separação recente com `BlueHabit`, mas há transação aninhada (`writeTxn`), exclusão do catálogo no Backup e índice `replace: true` arriscado. |
| **Regras de Negócio & Propagação Diária** | **4.5/10** | Bugs críticos na geração de hábitos azuis diários, propagação Sábado→Domingo, contaminação pela divisão `"Para Amanhã"` e falhas de Horário de Verão (DST). |
| **Alarmes, Notificações & Background** | **5.0/10** | Crash garantido no boot em iOS, perda de repetição 3x em hábitos pré-agendados e `LateInitializationError` ao salvar alarme pelo gerenciador azul. |
| **Frontend, Temas & UX** | **6.5/10** | Visual rico e fluido, mas com botão "Tasks Azuis" inacessível quando o Radar está limpo, diálogo duplo de Level Up, contraste invisível no tema Monochrome e perda de imagem ao cancelar câmera. |
| **Build Nativo, Dependências & Testes** | **5.0/10** | 3 pacotes não usados (`camera`, `lottie`, `uuid`), assets órfãos (~1,7 MB), release assinado com chave debug, Gradle sem paralelismo e apenas 8 testes unitários básicos. |

---

## 2. Erros Críticos e Crashes Iminentes (Prioridade P0)

### P0-01 · Crash `LateInitializationError` e Tasks Órfãs ao Configurar Alarme de Hábito Azul
- **Arquivos:** `lib/features/routine/widgets/alarm_sheet.dart` (L31–L41) e `lib/core/services/routine_service.dart` (L764–L808)
- **Problema:** `AlarmSheet.showForHabit` instancia um `Task()` transitório sem inicializar `late DateTime createdAt` e com `id = Isar.autoIncrement` (`-9223372036854775808`). Ao salvar ou remover o alarme:
  1. `RoutineService.setAlarm` / `clearAlarm` executa `_isar.tasks.put(task)`, disparando imediatamente **`LateInitializationError: Field 'createdAt' has not been initialized`**.
  2. Mesmo com `createdAt`, gravar `transientTask` inseriria uma `Task` fantasma órfã no banco a cada edição de alarme no `BlueTasksManagerScreen` e agendaria alarme duplicado sem atualizar a task azul real da rotina de hoje.
  3. Em `clearAlarm`, `AlarmService.cancelAlarm(task.id)` calcula `taskId.abs()` sobre `-9223372036854775808` (`lib/core/services/alarm_service.dart` L344–L345), sofrendo **overflow de 64 bits**.
- **Ajuste Necessário:** Criar métodos dedicados `setHabitAlarm(BlueHabit habit, ...)` e `clearHabitAlarm(BlueHabit habit)` em `RoutineService`, atualizando `BlueHabit` + sincronizando (se existir) a task de hoje via `resolveHabitTaskForToday`.

### P0-02 · Hábitos Azuis Diários Desaparecem no Dia Seguinte (Efeito "Dia Sim, Dia Não" Acidental)
- **Arquivo:** `lib/core/services/routine_service.dart` (L133–L138 e L970–L973)
- **Problema:** Em `createRoutine()`, ao percorrer as divisões normais de ontem (`lastRoutine`), tasks azuis não são adicionadas em `eligible` (`continue`), mas seus IDs são adicionados em `propagatedHabitIds` (`L136`). Em seguida, `_getEligibleBlueTasks(today, propagatedHabitIds)` pula qualquer hábito presente em `alreadyPropagatedHabitIds` (`L971`). Resultado: todo hábito azul que apareceu ontem **deixa de ser gerado hoje**, voltando apenas no 3º dia. Apenas a divisão `DivisionType.tomorrow` (`L105–L107`) deveria registrar `propagatedHabitIds`.

### P0-03 · Crash por Transação Aninhada (`writeTxn` dentro de `writeTxn`) na Criação da Rotina
- **Arquivos:** `lib/core/services/routine_service.dart` (L196–L259) e `lib/core/services/xp_service.dart` (L45–L59)
- **Problema:** Dentro de `await _isar.writeTxn(...)` (`L196`), a linha `251` chama `await _xp.addXp(...)`, que abre **outro** `await _isar.writeTxn(...)`. O Isar lança exceção em transações de escrita aninhadas, abortando a criação da rotina se algum hábito tiver sido concluído antecipadamente.
- **Ajuste Necessário:** Acumular o XP fora/após o término da `writeTxn` principal.

### P0-04 · Perda Total de `BlueHabit` na Exportação/Importação de Backup JSON
- **Arquivos:** `lib/core/services/backup_service.dart` (L249–L385) e `lib/core/database/migration_service.dart` (L19–L23)
- **Problema:**
  1. `exportBackupData()` não exporta `isar.blueHabits`.
  2. `importBackupData()` não executa `await isar.blueHabits.clear()`, mantendo hábitos antigos misturados.
  3. Backups gerados na versão atual carregam `schemaVersion: 3`; ao importar em instalação limpa, `MigrationService.run` vê `3 >= 3` e não roda `_migrateToV3`, deixando `isar.blueHabits` completamente vazia.

### P0-05 · Crash no Boot em iOS (`NotificationService` + `Info.plist`)
- **Arquivos:** `lib/core/services/notification_service.dart` (L208–L221), `lib/main.dart` (L24) e `ios/Runner/Info.plist`
- **Problema:** `InitializationSettings` não define `iOS: DarwinInitializationSettings()`, lançando `ArgumentError` no boot em iOS. Além disso, `ios/Runner/Info.plist` não possui `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription` nem `BGTaskSchedulerPermittedIdentifiers`.

### P0-06 · Tasks de Fim de Semana Não Propagam de Sábado para Domingo
- **Arquivo:** `lib/core/services/routine_service.dart` (L114–L123 e L1090–L1091)
- **Problema:** `_copyTask` define `isWeekendTask = false` e `weekendOriginId = src.id` na cópia injetada no sábado. No domingo, `createRoutine()` testa `if (t.isWeekendTask)` (`L114`), que é sempre `false`, fazendo tarefas não concluídas no sábado desaparecerem no domingo. Deve-se checar `t.isWeekendTask || t.weekendOriginId != null` e preservar `weekendOriginId`.

### P0-07 · Botão "Tasks Azuis" Desaparece Quando o Radar Está Limpo
- **Arquivo:** `lib/features/radar/radar_screen.dart` (L68–L107)
- **Problema:** Quando `tasks.isEmpty` (sem tarefas amarelas ou vermelhas), `RadarScreen` exibe `_buildEmpty(theme)` ocultando todo o cabeçalho onde fica o único botão **Tasks Azuis** (`BlueTasksManagerScreen`) do aplicativo.

### P0-08 · Perda Irreversível de Imagem Anexada ao Cancelar Câmera/Galeria
- **Arquivo:** `lib/features/routine/widgets/task_card.dart` (L248–L262)
- **Problema:** `ImageService.deleteImage` é chamado **antes** de `ImageService.pickAndSaveImage`. Se o usuário cancelar a câmera ou galeria, a imagem anterior já foi apagada do armazenamento enquanto `task.imageFileName` segue preenchido no banco.

---

## 3. Bugs Funcionais e Pontos Ilógicos de Regra de Negócio (Prioridade P1)

- **P1-01 · Divisão `"Para Amanhã"` (`DivisionType.tomorrow`) tratada como tarefa do dia e falha:** Contabilizada indevidamente em `analytics_provider.dart` (L86–L103, gerando falhas falsas à meia-noite), `weekly_summary_screen.dart` (L110–L144, podendo eleger *"Amanhã"* como período mais produtivo), `core_providers.dart` (`heatmapProvider` L211–L218), `routine_export_widget.dart` (L27–L35) e `notification_service.dart` (L124–L146).
- **P1-02 · Quatro problemas no `FocusScreen` (`lib/features/focus/focus_screen.dart`):** (1) Ao terminar foco em task já concluída e tocar em *"Sim, Concluir"*, `toggleTask` (`L124`) **desmarca** a task e desconta XP; (2) `Timer.periodic` (`L44`) congela quando o celular bloqueia a tela; (3) falta `PopScope` (`L164`) para o gesto nativo de voltar; (4) o botão de foco aparece mesmo em rotinas antigas somente leitura (`task_card.dart` L285).
- **P1-03 · Diálogo duplo de `"LEVEL UP!"`:** `XpBar` (`lib/shared/widgets/xp_bar.dart` L23–L31) fica montada simultaneamente na `HomeScreen` e na `RoutineScreen`, disparando dois modais sobrepostos ao subir de nível.
- **P1-04 · Dessincronização Pai/Filho na `TaskTreeScreen` (`lib/features/routine/task_tree_screen.dart` L78–L144, L273):** Desmarcar subtask ou mini-task não reverte a auto-conclusão da subtask/task pai; `ValueKey('reorder_$index')` usa índice posicional em lista reordenável.
- **P1-05 · Vazamento de estado de `BlueHabit` (`lib/core/services/routine_service.dart`):** `renameTask` (`L834`) não atualiza `BlueHabit.text`; `setTaskRed` (`L715`) e `moveToWeekendBacklog` (`L1288`) sobre tasks azuis não desativam o `BlueHabit` nem cancelam alarmes futuros do hábito.
- **P1-06 · Nome da rotina não atualiza na rotina de hoje (`lib/features/home/settings_screen.dart` L127–L149):** `_saveSettings()` atualiza `day.customName`, mas não atualiza `todayRoutine.name`.
- **P1-07 · Alarmes pré-agendados de hábitos ignoram `alarmRepeat` e soneca (`lib/core/services/alarm_service.dart` L226–L271, `alarm_ringing_screen.dart` L93–L124):** `refreshHabitAlarmsForHabit` agenda apenas 1 disparo (sem +5/+10 min) e deixa o horário em branco no texto expandido; `AlarmRingingScreen` não cancela o alarme de hábito do dia nem preserva `habitPayload` na soneca.
- **P1-08 · Contradição em `isYesterday` (`lib/features/routine/widgets/task_card.dart` L81, L275, L397, L438):** Exibe rótulo de cor na rotina de ontem, mas bloqueia o toque por causa de `_isToggleLocked`; esconde checkbox no card, mas permite auto-concluir a task de ontem pela `TaskTreeScreen`.
- **P1-09 · Horário de Verão (DST) e atraso no Streak:** Uso de `.subtract(Duration(days: 1))` e `.difference().inDays` sobre `DateTime` local em `blue_cadence.dart` (L30, L48), `routine_service.dart` (L327), `weekly_summary_screen.dart` (L102) e `task_card.dart` (L951) desloca dias em mudanças de horário de verão; além disso, o streak permanece `0` durante todo o 1º dia de uso.
- **P1-10 · `TaskStatsScreen` zera streak se aberta antes da conclusão de hoje (`lib/features/routine/task_stats_screen.dart` L68–L111):** Quebra o loop de streak no índice `0` (hoje pendente) e agrupa apenas por texto em vez de `habitId`.
- **P1-11 · Empilhamento repetido de `RoutineScreen` (`lib/features/home/main_wrapper.dart` L38–L57, L80–L148):** `_checkActiveAlarm()` no `resumed` reabre `RoutineScreen` repetidamente se houver notificação não-fullscreen ativa na bandeja.
- **P1-12 · Quebra do agendamento semanal no `Workmanager` (`lib/core/services/notification_service.dart` L90–L108):** Retorno antecipado quando `!profile.notifEnabled` impede o reagendamento da próxima segunda-feira; notificação de resumo semanal (`id: 888`) não tem `payload` para abrir `WeeklySummaryScreen`.
- **P1-13 · Contraste e legibilidade de temas:** Botões brancos com texto branco no tema `Slate Monochrome` (`app_theme.dart` L118, L128); modais 90% transparentes sem blur no `Aero Glassmorphic` (`theme_config.dart` L373); fatias Standard e Blue com mesma cor no Donut Chart (`analytics_screen.dart` L90–L95); `SystemUiOverlayStyle` fixo escuro em `main.dart` (L34–L41).
- **P1-14 · Cache estagnado de imagem (`lib/core/services/image_service.dart` L25):** Nome fixo `img_$taskId.jpg` mantém imagem antiga no `ImageCache` ao substituir foto; `copy.hasImage` permanece `true` mesmo se `copyImage` retornar `null` (`routine_service.dart` L242, L1092).

---

## 4. Banco, Performance, Dependências, Nativo, CI/CD e Testes (P2 / P3)

- **Memória e Renderização:** `_glyphCache` em `particles_background.dart` (L25, L325) nunca descarta `ui.Paragraph.dispose()`; `SapoMascotWidget` (`sapo_mascot_widget.dart` L42) mantém `Timer.periodic` ativo continuamente e tem parâmetro morto `isHeader`; `app_icon.png` (1 MB) é renderizado em `110x110` sem `cacheWidth` na `SplashScreen`.
- **Web / Multiplataforma:** `HabitIdGenerator` (`habit_id.dart` L12) usa `1 << 32` (quebra em JS/Web, sendo que `uuid` já está instalado).
- **Esquema Isar:** `@enumerated` ordinal em `UserProfile.appTheme` (`user_profile.dart` L33); `@Index(unique: true, replace: true)` em `Routine.date` (`routine.dart` L15); `IsarService.close()` não reseta `_isInitialized` (`isar_service.dart` L65); `_migrateToV3` usa `group.any((t) => t.isRecurrenceActive)` podendo ressuscitar hábitos antigos (`migration_service.dart` L152).
- **Gráficos e UI Analítica:** `LineChart` com `maxX = 0` para 1 único registro (`analytics_screen.dart` L256); formatação `+-XP` para saldo negativo (`weekly_summary_screen.dart` L471); `HeatMap` com `ColorMode.opacity` anulando as 4 cores (`xp_dashboard_screen.dart` L179) e `heatmapProvider` não reativo.
- **Invalidação e Camadas:** `SettingsScreen` não invalida `radarProvider`, `blueHabitsProvider`, `weekendTasksProvider`, `routineDaysProvider` e `analyticsProvider` após importar backup; `TaskTreeScreen` e `SettingsScreen` gravam direto no Isar fora da camada de serviço; código morto em `markHabitCompletedEarly`, `refreshHabitAlarms(Task...)` e campos não usados de `UserProfile`.
- **Dependências e Assets sem uso:** Remover `camera`, `lottie` e `clipboard` (ou usar `uuid` no lugar de `HabitIdGenerator`), além dos arquivos órfãos `assets/images/app_icon_processed.png` (725 KB) e `assets/images/saposapinho.gif`.
- **Android / Google Play / Gradle / CI:**
  - `AndroidManifest.xml` declara `USE_EXACT_ALARM` (restrita pela Google Play) junto com `SCHEDULE_EXACT_ALARM` (`maxSdkVersion="32"`).
  - `android/app/build.gradle.kts` assina `release` com chave `debug` e sem minificação R8.
  - `android/gradle.properties` desativa daemon, paralelismo e compilação incremental do Kotlin.
  - `.github/workflows/build_apk.yml` não executa `flutter analyze` nem `flutter test` antes de gerar o APK, e depende de `sed` no `.pub-cache` devido à estagnação do `isar: ^3.1.0`.
  - Cobertura de testes atual cobre apenas 8 asserções simples de modelos/temas, sem testes de integração dos serviços críticos.

---

## 5. Ordem Recomendada de Execução dos Ajustes

1. **Fase 1 (Críticos P0):** Corrigir `AlarmSheet.showForHabit` / `RoutineService`, remover bloqueio de hábitos azuis diários em `propagatedHabitIds`, retirar `_xp.addXp` de dentro da `writeTxn`, corrigir propagação Sábado→Domingo (`weekendOriginId`), adicionar `BlueHabit` no `BackupService`, configurar `DarwinInitializationSettings` + `Info.plist` (iOS), proteger exclusão de imagem no `TaskCard` e fixar cabeçalho do `RadarScreen`.
2. **Fase 2 (Regras de Negócio P1):** Isolar `DivisionType.tomorrow` das métricas/notificações, migrar aritmética de datas para UTC/calendário, corrigir `FocusScreen`, `TaskTreeScreen`, `TaskStatsScreen`, `XpBar` (listener único), `MainWrapper` (anti-duplicação de rota) e contrastes de temas (`Monochrome` / `Glassmorphism` / Donut Chart).
3. **Fase 3 (Higiene Técnica, Build & Testes P2/P3):** Descartar `ui.Paragraph`, remover pacotes/assets mortos, adequar permissões Android para Google Play, configurar assinatura/R8 de release e criar suíte de testes para `RoutineService`, `MigrationService` e `BackupService`.
