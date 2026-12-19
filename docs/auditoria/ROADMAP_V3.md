# TASKTASKER — ROADMAP V3, PLANO ANTI-REGRESSÃO E CHECKLIST DE HOMOLOGAÇÃO NO SAMSUNG

> **Atualização Pós-Implementação (`feat/v3-alternativa-b-estabilizacao`):** **Alternativa B Revisada** executada até o Ciclo 4 (build release + auditoria de manifesto/assinatura/CI) e planejamento do Ciclo 5 entregue em [`PLANEJAMENTO_CICLO5_EXPANSAO.md`](./PLANEJAMENTO_CICLO5_EXPANSAO.md). A homologação física no Samsung permanece pendente porque o aparelho não estava conectado via USB (`flutter devices` listou apenas Windows e Edge).

**Data:** 16 de dezembro de 2026  
**Branch de referência:** `feat/sapinho-v00b-integracao` (`0ab0585`)

---

## 1. Comparação das 3 Alternativas de Evolução

| Dimensão | Alternativa A — Conservadora *(Estabilização Cirúrgica)* | Alternativa B — Equilibrada *(Hardening + Refatoração Incremental + Quick Wins Android/UX)* **(RECOMENDADA)** | Alternativa C — Avançada *(Reestruturação de Dados + Ecossistema Android + ChatGPT Plus MCP)* |
|---|---|---|---|
| **Escopo** | Corrige exclusivamente os 7 `P0`, os `P1` críticos (alarmes, backup imagens, contraste, `Settings`, `Focus`, mascote), testes e `SKILL.md`. Zero funcionalidades novas. | Tudo da Alternativa A **+** decomposição incremental do `RoutineService`, fim do scan `O(N×M)`, melhorias de UX/carga cognitiva (Reagendar no Radar, `TaskDetailSheet`, `+ Novo Hábito`, Undo global), **Widget Android (`home_widget`) + Compartilhar para o App (`receive_sharing_intent`)** + **Importador JSON offline para ChatGPT Plus (Nível 1)**. | Tudo da Alternativa B **+** eliminação definitiva da clonagem diária (modelo relacional puro ou migração Isar → Drift) **+** backend gratuito Cloudflare Workers + D1 + OAuth 2.1 **+** Custom MCP Server (read/write) no ChatGPT Plus. |
| **Esforço Estimado** | **3 a 4 dias** (1 ciclo curto) | **10 a 14 dias** (4 ciclos independentes e entregáveis) | **4 a 6 semanas** (6+ ciclos + manutenção contínua de infraestrutura) |
| **Risco de Regressão** | **Muito Baixo** | **Baixo** (cada ciclo tem branch própria, testes rígidos e APK testável no Samsung) | **Alto** (migração de banco + sync offline-first + auth OAuth + dependência externa de Developer Mode da OpenAI) |
| **Custo Mensal** | **R\$ 0,00** | **R\$ 0,00** | **R\$ 0,00** *(Cloudflare Workers Free + D1 Free + ChatGPT Plus existente)*, porém com custo de tempo de manutenção de backend |
| **Ganho no Uso Diário** | Elimina bugs silenciosos e devolve 100% de confiança nos alarmes, temas e mascote. | **Máximo custo-benefício:** app rock-solid, metade dos toques nos fluxos diários, tarefas visíveis na tela inicial do Samsung e ponte prática com ChatGPT Plus sem nuvem. | Máxima automação conversacional via ChatGPT, mas com retorno marginal menor que o risco/manutenção para um único usuário pessoal. |
| **Veredito** | Boa se quiser congelar evolução já. | **MELHOR ESCOLHA PARA USO PESSOAL.** Entrega confiabilidade real primeiro e só depois soma recursos que reduzem esquecimento no celular. | Só considerar a etapa de nuvem/MCP **depois** de usar a Alternativa B por 30 dias no Samsung e sentir falta real de escrita remota via ChatGPT. |

---

## 2. Roadmap Recomendado (Alternativa B — 4 Ciclos Incrementais)

> **Regra de ouro:** nenhum ciclo seguinte começa antes do anterior passar em `flutter analyze`, suíte de testes endurecida, `validate_assets.py` e checklist de sanidade. `main` só recebe merge após homologação física no Samsung.

### Ciclo 1 — Hardening Crítico (`P0` + Alarmes + Segurança) · *2–3 dias*
*Branch sugerida:* `fix/v3-ciclo1-hardening-p0-alarmes`
1. **Android & Alarmes (`V3-P0-01`, `V3-P0-02`, `V3-P1-01..07`):**
   - Registrar `ActionBroadcastReceiver` no `AndroidManifest.xml`.
   - Proteger `main.dart` com `try/catch` + fallback `inexactAllowWhileIdle`.
   - Remapear IDs de alarme para `< 134.000.000` (corrige overflow `id * 16` + `N-20`).
   - Adicionar mutex no `AlarmReconciler`, lock/refcount em `handleNotificationAction` e `try/finally` em `callbackDispatcher`.
   - Corrigir tríplice falha de sonecas (`cancelAlarmSlotsOnly`, red 8h snooze, `cancelHabitSnooze`) e `action_dismiss_alarm` (+5/+10m).
   - Criar `QuietHoursHelper` único + `silent: !soundEnabled`/canais silenciosos Android 8+ + corrigir regressão `N-15` + DST/timezone + orçamento Samsung (<450 alarmes).
2. **Segurança & Release (`V3-P1-16`):**
   - Remover `showWhenLocked`/`turnScreenOn` estáticos de `MainActivity` (ativar via MethodChannel apenas em `AlarmRingingScreen`).
   - Definir `android:allowBackup="false"`, `compileSdk = 36` direto no `build.gradle.kts`, `res/raw/keep.xml` e `signingConfig` estável de release.
3. **Mascote Soft-Locks (`V3-P0-03`, `V3-P0-04`):**
   - Corrigir `e03_write` (`notifyTaskCreated → e05_organize_tasks`) e `f05_dance.loop = false` + gatilho real de `isMajorMilestone`.

### Ciclo 2 — Integridade de Dados, Backup, Temas e Mascote `V00-B` · *3–4 dias*
*Branch sugerida:* `fix/v3-ciclo2-dados-temas-mascote`
1. **Temas & Contraste (`V3-P0-05`, `V3-P0-06`, `V3-P0-07`):**
   - `AppThemeData.onColor` (`> 0.179`), substituir `Colors.white` fixos em todas as 10+ telas, corrigir `routine_screen.dart:178`, `xp_bar.dart:167`, `textMuted` nos 12 temas, `.toDark()` e opacidade/blur do `Aero Glassmorphic`.
   - Ligar `onTap` no `RoutineCard` de hoje.
2. **Dados, Backup & XP (`V3-P1-08..13`):**
   - Backup com arquivos de imagem reais (`task_images/`), `UserProfile()` fallback, cancelamento de sonecas pré-restore, `isar.txn` no export e `BackupImportResult`.
   - Corrigir `_syncLinkedTasksInTxn` (não corromper histórico), reabertura pós-meia-noite, progresso parcial FDS, `lastWeekendInjection`, cor FDS em `_copyTask`, `moveToWeekendBacklog`, 5 vetores de XP farming, hierarquia `MiniTask < Subtask`, e `ShareExportService` PDF/PNG (`.dispose()`, `clipRect`, `sortOrder`, privacidade).
3. **Mascote `V00-B` & Governança (`V3-P1-14`, `V3-P1-17`):**
   - `.select` na `XpDashboardScreen`, persistir `MascotSettings` no `UserProfile`, unificar `mascotReduceMotionProvider`, corrigir `T04`, `T05`, `C02` (`'blue)'`), `C06`+`C08`, escala inteira `2.0×`/`1.0×`, remover Zzz duplo, corrigir `MascotAssetCache` (separar `loadEffects` de `loadMascot`), `MascotDebugLabScreen` ao vivo e atualizar `SKILL.md` + `README.md`.

### Ciclo 3 — Ergonomia Diária, Arquitetura Limpa e Reforma de Testes · *3–4 dias*
*Branch sugerida:* `feat/v3-ciclo3-ux-arquitetura-testes`
1. **Consertar UI & Reduzir Carga Cognitiva (`V3-P1-15`, `V3-P2-01..04`):**
   - Corrigir `SettingsScreen` (load assíncrono + `maintainState: true`), 10 `setState` sem `mounted`, `MainWrapper._checkActiveAlarm`, `FocusScreen` (`PopScope` + `zonedSchedule` de conclusão + XP por duração), `AlarmSheet`, `AlarmRingingScreen` (`defaultSnoozeMinutes`), `_EditHabitModal` scroll e alvos de toque `>= 44–48dp`.
   - `TaskDetailSheet` unificada ao tocar no card (desbloqueia `TaskSettingsSheet`/`TaskStatsScreen` e elimina swipe secreto de 6 ícones); reagendamento de data 1-toque no Radar; `+ Novo Hábito` na `BlueTasksManagerScreen`; Undo em Inbox/DailyReview/FDS; remover atraso fake da `SplashScreen` e dependências/assets mortos (`lottie`, `camera`, `app_icon_processed.png`).
2. **Refatoração Incremental & Performance:**
   - Quebrar `RoutineService` (2.189 LOC) em 4 serviços coesos com assinaturas por `Id` e eliminar `writeTxn` diretos da UI.
   - Eliminar varredura `O(N×M)` em `radarProvider` e `AlarmReconciler`, pausar `ParticlesBackground` em reduce-motion e corrigir métricas `N-06` + `HeatMap`.
3. **Reforma da Suíte de Testes (`V3-P2-05`):** substituir os 15 testes fracos e cobrir todos os novos testes `P0`/`P1`.

### Ciclo 4 — Multiplicadores Offline de Produtividade (Android + Ponte ChatGPT Nível 1) · *3–4 dias*
*Branch sugerida:* `feat/v3-ciclo4-widget-share-chatgpt-offline`
1. **Widget de Tela Inicial Android (`home_widget`)** mostrando progresso de hoje + top 3 tarefas + captura rápida `+`.
2. **Receber Compartilhamento do Android (`receive_sharing_intent`)** para transformar textos/links do WhatsApp/Chrome em tarefas em 2 toques.
3. **Quick Add com Regex PT-BR local** (*"Prova sexta 08h !!"*) + botão **"Mover pendentes para Amanhã"** na Revisão do Dia + **Modo Semana de Prova**.
4. **Ponte ChatGPT Plus Offline (Nível 1):** importador de plano JSON (`tasktasker.export.v1` / tarefas + subtarefas geradas no ChatGPT Plus) com pré-visualização e confirmação antes de gravar no Isar — custo R\$ 0,00, zero nuvem, mantendo o app 100% offline.

---

## 3. Plano de Prevenção de Regressões (Como Tornar a Suíte Confiável de Verdade)

Os 7 `P0` encontrados nesta auditoria revelaram exatamente **por que** 100 testes verdes falharam em proteger o app. Regras permanentes recomendadas para a suíte:

1. **Teste de Contrato do `AndroidManifest.xml`:** parsear `android/app/src/main/AndroidManifest.xml` em teste unitário Dart validando presença obrigatória de `ActionBroadcastReceiver`, `ScheduledNotificationReceiver`, `ScheduledNotificationBootReceiver`, `allowBackup="false"`, ausência de `INTERNET` em release e ausência de `showWhenLocked="true"` estático em `MainActivity`.
2. **Endurecer `FakeAndroidNotificationsPlugin` (`test/helpers/test_env.dart`):**
   - Lançar `ArgumentError` para `scheduledDate` no passado (espelhando o plugin real).
   - Validar `id * 16 <= 2147483647` em toda chamada `zonedSchedule`/`show` (impede retorno do overflow Java!).
   - Persistir `scheduleMode`, `channelId`, `silent`, `playSound` e `actions`, e oferecer modo `simulateExactAlarmDenied = true`.
   - Usar `MigrationService.currentSchemaVersion` (`5`) em vez de `3` hardcoded.
3. **Proibir testes tautológicos:** substituir `widget_test.dart` por auditoria matemática de contraste WCAG 2.1 (`>= 4.5:1`) sobre os **12 temas × (dark + `toLight()`)**; substituir `weekend_and_blue_habits_test.dart:72` por teste real de `AlarmService`; substituir `tt03_notification_completion_test.dart` por chamadas reais a `notificationTapBackground` e `handleNotificationAction` (incluindo `action_dismiss_alarm` e `Isolate.spawn` real).
4. **Invariantes do Mascote no CI (`validate_assets.py` + `mascot_v00b_behavior_test.dart`):**
   - `validate_assets.py` deve falhar se qualquer estado com `category == "temporary"` tiver `loop == true` (teria barrado `P0-4` no ato!).
   - Teste parametrizado percorre todos os eventos públicos (`notifyTaskCreated`, `notifyTaskCompleted`, `notifyCelebration`, `triggerTap`, `triggerPet`) e afirma retorno garantido a `idle` dentro de `<= 10s` (teria barrado `P0-3` e `P0-4`!).
   - Widget test verifica `XpDashboardScreen` rebuild count `<= 2` durante 2s de animação (teria barrado o rebuild 4–13×/s!).
5. **Gate de Backup com Arquivos Reais:** teste round-trip obrigatoriamente cria arquivo JPEG real em `supportDir/task_images/`, exporta, limpa o diretório e o Isar, importa, e afirma `ImageService.isValidStoredImage(...) == true`.

---

## 4. Checklist de Homologação Física no Samsung (Validação Obrigatória em Hardware)

*Executar somente após aplicar ao menos o Ciclo 1 (e preferencialmente Ciclo 2), gerando APK assinado com a chave compatível (sem desinstalar o app existente; fazer backup JSON antes).*

| # | Teste no Samsung (Android Real / One UI) | Comportamento Esperado | Critério |
|---|---|---|---|
| **1** | **Upgrade in-place sobre instalação existente** | Instala sem pedir desinstalação; abre direto sem travar na splash; preserva rotinas, hábitos, XP, fotos e histórico. | `adb install -r` OK, 0 perda de dados |
| **2** | **TT-03 — Botão *"✓ Concluir"* na notificação (app em background e app fechado)** | Conclui tarefa no Isar, silencia alarme `FLAG_INSISTENT`, cancela repetições `+5/+10m`, credita XP 1× e atualiza a UI ao reabrir. | Testado em tarefa comum, vermelha e hábito azul |
| **3** | **TT-03 — Botões *"Adiar"* e *"Silenciar"* na notificação** | *"Adiar"* respeita `defaultSnoozeMinutes`, não apaga alarme posterior da vermelha; *"Silenciar"* cala som e cancela `+5/+10m` sem concluir a tarefa. | 0 re-disparos indevidos |
| **4** | **Tela bloqueada + Privacidade (`AlarmRingingScreen`)** | Alarme tela cheia acende a tela para `AlarmRingingScreen`; fechar ou tentar voltar exige desbloqueio do Samsung (não expõe lista de tarefas nem fotos). | Bloqueio intacto |
| **5** | **Horário de Silêncio (`quietHours`) + Modo Silencioso/DND** | Lembrete de planejamento/revisão/alarme comum dispara **sem som** no horário de silêncio; alarme crítico (vermelha / tela cheia) toca som de alarme. | Comprovado audivelmente |
| **6** | **Modo Foco com tela bloqueada (ex.: 15 min ou teste curto)** | Tela bloqueada durante contagem → notificação sonora dispara no fim do tempo; gesto Voltar do Samsung pede confirmação antes de abandonar. | Notificação no horário exato |
| **7** | **Bateria Samsung / One UI (Restrição de segundo plano)** | Verificar em *Configurações Android → Apps → TaskTasker → Bateria → Irrestrito* que `WorkManager` executa e renova hábitos azuis sem cair em *Deep Sleeping Apps*. | Sem queda silenciosa |
| **8** | **Teclado e Ergonomia (`TT-12`)** | Na `RoutineScreen`, `TaskTreeScreen`, `AlarmSheet` e `_EditHabitModal`, abrir teclado na última tarefa / campo inferior: zero overflow e último item clicável acima do teclado. | Sem RenderFlex overflow |
| **9** | **Temas (Dark + Light, `Slate Monochrome`, `Aero Glassmorphic`, `Dracula`)** | Todos os botões, títulos, SnackBars, diálogos de Level-Up e cards têm leitura nítida sem branco-no-branco nem transparência ilegível. | 12/12 temas legíveis |
| **10** | **Sapinho `V00-B` no Dashboard e Foco** | Nitidez pixel-perfect `2×`/`1×`, zero recorte nos saltos, gestos (toque, segurar, deslizar horizontal sem travar scroll vertical), captura na Inbox e conclusão de vermelha retornam normalmente ao repouso, e configurações do mascote persistem após fechar e reabrir o app. | 0 soft-locks, configurações salvas |
| **11** | **Backup & Restauração com Foto** | Anexar foto → exportar backup → editar/excluir tarefa → restaurar backup → foto, hábitos azuis, tarefas e XP reaparecem intactos; sonecas antigas não disparam. | Round-trip 100% íntegro |
| **12** | **Exportação real (PDF, PNG, JSON Privacidade)** | Abrir PDF exportado no leitor do Samsung (acentos, paginação, sem corte de título); abrir PNG com >20 tarefas (sem texto sobre o rodapé); conferir JSON sem títulos sensíveis no modo privacidade. | Arquivos legíveis em apps reais |
