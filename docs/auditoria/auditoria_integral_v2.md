# TaskTasker — Auditoria Integral v2 (somente diagnóstico)

> Nenhum arquivo de produção foi alterado. Referências `arquivo:linha` são do working copy atual (HEAD `9736599` + 12 arquivos modificados + `blue_habit.dart` não commitados). Nenhum `.dart` autoral mudou desde a minha leitura anterior (verificado por data de modificação).

## Legenda de evidência
- **[L]** comprovado por leitura de código (não executado)
- **[E]** executado: `flutter analyze` → 0 issues; `flutter test` → 8/8 passam (rodado em 05/12; código inalterado desde então)
- **[H]** hipótese a validar em dispositivo
- Nada aqui foi reproduzido em aparelho/emulador. **Não há evidência de execução de alarmes, notificações ou isolates em background.**

## Correções ao meu relatório anterior (`AUDITORIA_TECNICA.md`)
- O app é **Android pessoal**: itens de iOS (crash no boot, `Info.plist`) e de conformidade Google Play (`USE_EXACT_ALARM`) são **irrelevantes** e foram rebaixados a P3/descartados.
- Alguns itens que eu marquei P0 são na prática P1 (ex.: propagação sáb→dom). Os critérios abaixo substituem os anteriores.
- **Aquele relatório não foi commitado nem enviado por push** (o pedido anterior não foi concluído). Está como arquivo não rastreado na raiz. Não commitei porque o working tree tem 12 arquivos seus modificados que eu não deveria incluir sem sua autorização.

---

## A. Resumo executivo

**Estado geral:** app funcional e visualmente rico, mas com um **defeito estrutural de modelo**: tarefas só existem como linhas pertencentes a uma `RoutineDay` e são **clonadas a cada dia** na criação manual da rotina. Quase todos os problemas relatados (esquecer tarefas, alarmes estranhos, fim de semana, radar) derivam disso.

**Principais riscos**
1. Hábitos azuis sumindo em dias alternados enquanto seus alarmes pré-agendados continuam tocando (`routine_service.dart:133-137` × `:970-973`) [L].
2. Nenhum lembrete de “criar/abrir rotina” existe; o único check periódico só notifica se a rotina de hoje já existe (`notification_service.dart:115-187`) [L] — dependência circular confirmada.
3. Alarme de tarefa vermelha é cancelado/deslocado ao criar a rotina (ver TT-01) [L].
4. Perda de `BlueHabit` em backup/restauração; `writeTxn` aninhado; `LateInitializationError` ao editar alarme de hábito (ver E).
5. `google_fonts` sem fontes embutidas e **sem permissão INTERNET no manifest principal** → em release provavelmente cai para fonte padrão [L]+[H].

**Pontos fortes:** offline-first real, `flutter analyze` limpo, `MigrationService` versionado e idempotente, catálogo `BlueHabit` (boa direção), canais de notificação separados, `PopScope` na tela de alarme, anti-colisão de IDs de notificação, gamificação integrada.

**Confiança:** alta para lógica de dados/regras (leitura integral); **baixa/média** para comportamento em background no Samsung (nada testado).

## B. Inventário e cobertura

| Escopo | Situação |
|---|---|
| `lib/**/*.dart` autoral (~45 arquivos, `main.dart` ao `xp_bar.dart`) | **Lidos integralmente** |
| `lib/**/*.g.dart` (Isar gerado) | Não lidos (gerados) |
| `test/` (2 arquivos), `pubspec.*`, `analysis_options`, `android/**/*.kts`, `AndroidManifest.xml`, `MainActivity.kt`, workflow CI | Lidos integralmente |
| `android/**/res/*.xml`, ícones, ios/web/linux/macos/windows | Não lidos (irrelevantes/gerados) |
| `AGENTS.md` | **Não existe**; README tem 650 bytes (não lido a fundo) |
| Histórico Git | Apenas `git log` (8 commits, 24/08–10/10); não analisei diffs antigos |
| Design system “Kinetic Monolith” | **Não encontrado no código** (grep sem resultados). O tema real são 12 `AppThemeData` (`theme_config.dart`). Tratar a descrição histórica como desatualizada. |

Versões reais: Flutter 3.47.5, Riverpod 2.6.1, Isar 3.1.0+1 (abandonware), flutter_local_notifications 21.0.0, workmanager 0.9.0+3, timezone 0.11.0, AGP 8.11.1, Kotlin 2.2.20; `targetSdk` vem de `flutter.targetSdkVersion`.

**Limitações:** sem dispositivo; sem execução de testes de integração; pesquisa web resumida por buscador, não li as páginas oficiais da OpenAI diretamente (ver I).

## C. Arquitetura atual (como está, não como deveria)

```mermaid
flowchart TD
  main["main.dart: Isar.initialize → NotificationService.initialize (Workmanager) → AlarmService.initialize"]
  UI["Screens/Widgets (Riverpod ConsumerWidget)"]
  P["core_providers.dart (StreamProvider/FutureProvider)"]
  RS["RoutineService (~1300 linhas: CRUD, propagação, XP, alarmes, hábitos, backlog FDS)"]
  XP["XpService"]
  AS["AlarmService (estático)"]
  NS["NotificationService (singleton + callbacks top-level)"]
  BK["BackupService / MigrationService"]
  DB[("Isar: Routine, RoutineDay, Task, BlueHabit, UserProfile, XPEvent")]
  OS["Android: flutter_local_notifications (AlarmManager), WorkManager"]
  main --> DB
  UI --> P --> DB
  UI --> RS
  UI -. "escreve direto" .-> DB
  RS --> XP --> DB
  RS --> AS --> OS
  RS --> DB
  NS --> OS
  OS -- "tap/ação → isolate background" --> NS --> RS
  BK --> DB
```

- **Modelo:** `Routine(date único) → RoutineDay(division) → Task (IsarLinks)`; `Task` embute `Subtask → MiniTask`. `BlueHabit` é catálogo; instâncias azuis são clones por dia ligados por `habitId`. Backlog FDS = `Task` com `isWeekendTask && weekendOriginId == null`, fora de qualquer `RoutineDay`.
- **Estado:** `routineDaysProvider` e `heatmapProvider` são `FutureProvider` (não reativos); `userProfile`, `allRoutines`, `blueHabits`, `weekendTasks`, `radar` são streams. Mutações em Task não invalidam os FutureProviders automaticamente — cada widget chama `ref.invalidate` manualmente (frágil).
- **Ciclo de vida de uma tarefa:** criada em um dia → ao criar a rotina seguinte é **copiada** (nova linha, novo `id`) se amarela/vermelha/“para amanhã”; azuis são regeradas do catálogo; brancas morrem no dia. Não existe identidade estável entre cópias (exceto `habitId`/`weekendOriginId`).
- **Duplicação de lógica:** 3 caminhos de conclusão (`toggleTask` direto, `completeTask`, `TaskTreeScreen._toggleSubtask`→auto-complete); XP de subtarefa é creditado na UI (TaskTree) e no service (cascata), com regras diferentes.
- **Camadas violadas:** `TaskTreeScreen` e `SettingsScreen` escrevem direto no Isar.

## D. Auditoria TT-01 … TT-14

### TT-01 — Alarme em tarefa vermelha · **Parcialmente corrigido** (com bug confirmado)
- **Evidência:** `alarm_sheet.dart:131-138` usa `scheduledDate` como base; `routine_service.dart:764-799 setAlarm`; `alarm_service.dart:82-122 scheduleAlarm` agenda `zonedSchedule` absoluto → dispara sem rotina e sem app aberto [L][H boot]. Reboot: `ScheduledNotificationBootReceiver` + `RECEIVE_BOOT_COMPLETED` presentes (`AndroidManifest.xml:8,45-52`).
- **Bug [L]:** `createRoutine` copia a tarefa vermelha via `_copyTask` (`:1053-1061`) que reescreve `alarmTime` para **a data da nova rotina** + hora original, e `:264-266` cancela o alarme da origem. Se a rotina é criada antes da data agendada, o alarme do dia D é **cancelado** e substituído por um alarme “hoje às HH:mm” (ou nada, se já passou). Ou seja, abrir o app **destrói** o alarme correto.
- **Outros:** red só pode ser criada dentro de um `RoutineDay` (`addTask`), então depende de uma rotina existir *no momento da criação*. Se `exact alarms` for negado, `zonedSchedule` lança e `setAlarm` não trata.
- **Causa raiz:** alarme derivado da linha-cópia, não da entidade lógica; reagendamento por cópia.
- **Aceite:** alarme da vermelha dispara em D às HH:mm após N criações de rotina antes de D, após reboot e após swipe do app.
- **Testes:** unit de `_copyTask`+createRoutine com data futura; device: reboot e swipe-away.
- **Risco regressão:** médio (toca propagação).

### TT-02 — Lembrete para iniciar a rotina · **Funcionalidade ausente**
- `callbackDispatcher` só emite notificação `if (routine != null)` (`notification_service.dart:115-187`); sem rotina, silêncio. Os campos `notifMorningOffsetMin/...` existem em `UserProfile` e **nunca são usados**. Frequência é Workmanager periódico (mín. 15 min, sujeito a Doze/Samsung) [L][H].
- **Solução:** notificação diária por `zonedSchedule` recorrente (`matchDateTimeComponents`) em horário configurável, payload abre a visão do dia; cancelada/atualizada pela reconciliação quando a rotina do dia existe e há pendências resolvidas. Não depender de Workmanager.
- **Aceite:** notificação chega às 07:30 sem nunca ter criado rotina; tocar abre o dia. **Risco:** baixo.

### TT-03 — “Concluir” na notificação · **Inconclusivo (suspeitas fortes)**
Fluxo [L]: ação `action_complete_task` → `notificationTapBackground` (`notification_service.dart:26-72`) → abre Isar no isolate → `RoutineService.completeTask` → `toggleTask` → `AlarmService.cancelAlarm`.
- **S1 [H]:** o handler não chama `DartPluginRegistrant.ensureInitialized()` (grep sem resultado) nem `plugin.initialize` no isolate; `path_provider`/plugins podem lançar `MissingPluginException`, engolido pelo `catch` (`:65`) → falha silenciosa.
- **S2 [L]:** `routineDaysProvider`/`todayRoutineProvider` não observam `tasks`; o stream `todayRoutineProvider` só vê `routines`. Mesmo com sucesso, a UI aberta só atualiza se algo invalidar (**causa provável do “não confirma”**).
- **S3 [L]:** `completeTask` lê status fora da transação (`:407-409`) → duas ações simultâneas (notificação + toque) podem creditar XP duas vezes.
- **S4 [L]:** nenhuma confirmação visual (snackbar/“desfazer”) após concluir pela notificação; habit_alarm cria rotina silenciosamente (`resolveHabitTaskForToday(createIfMissing:true)`).
- **Aceite:** com app fechado/aberto: notificação some, som para, status persistido, XP +1×, UI aberta reflete em <1 s, segunda ação não duplica XP. **Testes:** unit de idempotência; device obrigatório.

### TT-04 — Drag & drop para tirar da aba FDS · **Funcionalidade ausente**
`_WeekendTaskCard` (`weekend_drawer_sheet.dart:551-708`) não é `Draggable`; só existe entrada (DragTarget `:60-116`). A gaveta é um bottom sheet modal, então arrastar para a tela atrás é inviável. **Recomendo botão/menu “Mover para hoje (divisão X)”** em vez de DnD. Regra: backlog (original) vira task normal do dia (limpa `isWeekendTask`), cancelando/ligando cópias existentes via `weekendOriginId` para evitar duplicata. **Risco:** médio (cópia já injetada no sábado).

### TT-05 — Concluída do FDS continua visível · **Problema confirmado**
`getWeekendBacklogTasks` (`routine_service.dart:1266-1272`) retorna **todos** os originais, sem filtro de status (comentário: “mantém concluídas riscadas”). Originais concluídos nunca são arquivados, resetados ou ocultados; também não são reinjetados (`:158-163` só `active`). Logo permanecem na gaveta indefinidamente, não só no dia seguinte.
- **Aceite:** concluída sai da lista ativa no ato (vai para seção “Concluídas” colapsada) e, por regra, arquiva após N dias sem apagar histórico (`completedOnDate` preservado).

### TT-06 — Alarmes de rotina não aberta · **Parcialmente tratado / diagnóstico**
- Alarmes de tarefas só são agendados para cópias existentes; sem rotina não há alarmes de tarefas comuns. Exceção intencional: **alarmes de hábito azul** pré-agendados em janela de 8 dias (`alarm_service.dart:166-271`) usando elegibilidade do `BlueHabit`.
- **Inconsistência [L] (provável origem do “toca indevidamente”):** a rotina exclui hábitos presentes em `propagatedHabitIds` (P0-02), mas o alarme pré-agendado usa só `isHabitEligibleOn` → **toca em dias em que a tarefa não aparece**.
- Outros: `FLAG_INSISTENT` (`alarm_service.dart:403-404`) faz o som repetir até a notificação ser removida; vermelha das 08:00 é `ongoing` no dia (`:461`) e não pode ser dispensada por swipe.
- A janela de hábitos só é renovada ao criar rotina/editar hábito/salvar configurações, **não** no boot/resume → após >8 dias sem abrir, param.
- **Não recomendo bloqueio global.** Regras na seção F.

### TT-07 — Edição no FDS · **Parcialmente implementado**
`_WeekendEditSheet` (`weekend_drawer_sheet.dart:711-891`) edita só título e **textos de subtarefas existentes** (`updateWeekendTask :885-898`, sem adicionar/remover). Sem alarme, anexo, data. O modelo `Task` não tem descrição/prioridade/prazo separados (ver G).

### TT-08 — Radar / vermelhas atrasadas · **Problema confirmado (UX) + 1 bug**
- Todas as vermelhas usam a mesma cor; atrasado vs futuro difere apenas por alpha do badge (`task_card.dart:943-980`) e texto “Atrasada há N dias” só com `showRadarInfo`. Sem ícone/forma distintos; gradiente de fundo mistura por proporção, não por severidade (`radar_screen.dart:28-65`).
- **Bug [L]:** o Radar lê `allRoutines().first` (a mais recente, `core_providers.dart:150-151`), não a de hoje; tocar num card navega para essa rotina, que se antiga abre **somente leitura** (`_isToday` false). E o card é `isReadOnly` (não conclui no radar).
- **Proposta:** seção “ATRASADAS” no topo (ícone ⚠ + rótulo + borda sólida), “Hoje”, “Próximas”; não depender só de cor; ação de concluir direto no radar.

### TT-09 — Compartilhamento · **Parcialmente existente**
Existe: imagem PNG da rotina inteira (`routine_screen.dart:36-69`, widget fora da tela em `left:-9999`) e backup JSON. **Ausente:** PDF, texto/Markdown, compartilhar tarefa individual ou TaskTree, JSON estruturado para IA. Recomendo `ExportService` único (Markdown + JSON, depois PDF opcional) usando `share_plus` já presente.

### TT-10 — TaskTree no FDS · **Funcionalidade ausente (reuso viável)**
Cartões FDS mostram subtarefas só leitura (`:672-703`). `TaskTreeScreen` aceita qualquer `Task`, porém muta o objeto recebido (`widget.task`) e invalida providers procurando a `RoutineDay` pai (`:27-36`) — para backlog não há pai (sem invalidação). Reutilizar exige extrair o `TaskTree` para widget com `taskId` + stream do Isar.

### TT-11 — Retirar concluídas durante o FDS · **Problema confirmado; mesma causa raiz do TT-05 + inconsistência extra**
- Origem×cópia são **duas linhas**: `toggleTask` na cópia sincroniza a origem (`:579-587`), mas concluir **na gaveta** (`toggleTask(t)` origem) **não** atualiza a cópia ativa do dia → pode concluir duas vezes e **creditar XP duas vezes** [L].
- Cópia sábado→domingo não propaga (`isWeekendTask` é false na cópia, `:114` × `:1090`); a origem permanece ativa e reaparece só no próximo sábado (a regra textual da gaveta, `:418`, é falsa).
- Usuário que não abre o app no fim de semana: **não há injeção** (só ocorre se hoje é sáb/dom, `:148`).
- **Comportamento ideal:** concluída sai da lista ativa imediatamente → seção “Concluídas” recolhida → arquivo após 7 dias; XP 1×; cancela alarmes.

### TT-12 — Espaço de rolagem · **Inconclusivo [H]**
`RoutineScreen`: `ListView` com `bottom: 32` (`routine_screen.dart:273`); `TaskTreeScreen`: `Column` com `ReorderableListView` (`bottom: 8`) + input fixo abaixo, dentro de `SafeArea`; não há barra flutuante nessas telas (ela só existe no `MainWrapper`). `HomeScreen` usa 120 (correto para a barra). O código não mostra sobreposição estrutural; a queixa provável é **conforto** (últimos itens colados à borda/gestos, `TaskInputField` expandido no fim de uma lista longa com teclado). Proposta: padding inferior dinâmico `viewPadding.bottom + viewInsets.bottom + altura do input + 24`, e `Scrollable.ensureVisible` ao focar. Validar em Samsung antes de mexer.

### TT-13 — Botões de edição na TaskTree · **Funcionalidade ausente**
Ações de subtarefa: apenas “+ Mini” e “Apagar” (`task_tree_screen.dart:654-681`); título da task e subtarefas **não são editáveis** na TaskTree (rename só no `TaskCard`, e subtarefas só na gaveta FDS). Proposta: ícone ✎ visível por nível reutilizando `_EditTaskDialog`; `RoutineService.renameSubtask/renameMini`; sem exigir gesto oculto. Edição de texto não afeta alarmes; mudança de data/horário deve passar por `AlarmReconciler`.

### TT-14 — Recolher divisões · **Funcionalidade ausente**
`DivisionSection` é `ConsumerWidget` sem estado; cabeçalho exibe `done/total` (`division_section.dart:59-94`). Implementar estado por divisão (provider efêmero; opcionalmente persistido no `UserProfile`), cabeçalho recolhido com contagem pendentes + selo ⚠ se houver vermelha/atrasada; recolher **não** altera lógica. Reaproveitar `AnimatedSize`; `ExpansionTile` não é usado na TaskTree (o card tem expansão própria).

### Causas compartilhadas
| Causa raiz | Itens |
|---|---|
| Tarefa = linha clonada por dia, sem identidade estável (origem×cópia) | TT-01, TT-05, TT-10, TT-11, P0-02 |
| Alarmes derivados de linhas e sem reconciliação central | TT-01, TT-03, TT-06 |
| Rotina como pré-requisito de existência/visibilidade | TT-02, TT-06, TT-08, cenário 30 |
| Providers não reativos + invalidação manual | TT-03, TT-10, TT-13 |
| Componentes duplicados (TaskTree, edição, conclusão) | TT-07, TT-10, TT-13 |

## E. Novos problemas (além dos 14)

| ID | P | Achado | Evidência | Teste |
|---|---|---|---|---|
| N-01 | P1 | Hábito azul diário aparece em dias alternados e alarme toca nos dias sem tarefa | `routine_service.dart:133-137`,`:970-973` [L] | unit createRoutine em 3 dias consecutivos |
| N-02 | P1 | Editar alarme de hábito no gerenciador azul: `Task` transitória sem `createdAt` → `LateInitializationError` e ID `Isar.autoIncrement` | `alarm_sheet.dart:31-41`, `routine_service.dart:768,807` [L] | unit/widget |
| N-03 | P1 | `addXp` abre `writeTxn` dentro de `writeTxn` | `routine_service.dart:196-253`, `xp_service.dart:51` [L] | unit com hábito concluído antecipado |
| N-04 | P1 | Backup omite `BlueHabit`; import não limpa a coleção; `schemaVersion 3` impede migração | `backup_service.dart:249-385` [L] | export→import em DB limpo |
| N-05 | P1 | Streak/rotinas usam `subtract(Duration(days))` e `difference().inDays` locais → falha em DST (BR não tem DST hoje; baixo risco real) | `routine_service.dart:327`, `blue_cadence.dart:30` [L] | rebaixado **P3** |
| N-06 | P1 | `Divisão "Para Amanhã"` conta como falha em Analytics/Resumo/Heatmap/export | `analytics_provider.dart:86-103` etc. [L] | unit |
| N-07 | P1 | `google_fonts` sem fontes empacotadas e sem `INTERNET` no manifest principal → fontes dos temas provavelmente ausentes em release | `AndroidManifest.xml`, `pubspec.yaml` [L]+[H] | APK release |
| N-08 | P2 | Imagem apagada antes de saber se o usuário escolheu outra | `task_card.dart:248-262` [L] | widget |
| N-09 | P2 | Botão “Tasks Azuis” só existe quando o Radar tem itens | `radar_screen.dart:68-107` [L] | widget |
| N-10 | P2 | Foco: concluir task já concluída a *desmarca* e remove XP; timer congela com tela bloqueada | `focus_screen.dart:121-124,44` [L]+[H] | unit/device |
| N-11 | P2 | Level-up duplicado (2 `XpBar` montadas) | `xp_bar.dart:23-31` [L] | widget |
| N-12 | P2 | TaskTree: desmarcar filho não reabre pai; XP de auto-conclusão fica | `task_tree_screen.dart:78-144` [L] | unit |
| N-13 | P2 | `renameTask` não atualiza `BlueHabit`; `setTaskRed`/`moveToWeekendBacklog` em azul não desativam o hábito | `routine_service.dart:715,834,1288` [L] | unit |
| N-14 | P2 | `MainWrapper` pode empilhar `RoutineScreen` a cada resume com alarme não-fullscreen na bandeja | `main_wrapper.dart:80-148` [L] | widget/device |
| N-15 | P2 | Cadeia do resumo semanal quebra se notificações desligadas na segunda 9h | `notification_service.dart:90-109` [L] | unit |
| N-16 | P2 | Weekend: sem injeção se o app não for aberto sáb/dom | `routine_service.dart:148` [L] | unit |
| N-17 | P2 | Nome da rotina não propaga para a rotina de hoje | `settings_screen.dart:127-149` [L] | widget |
| N-18 | P3 | Botões ilegíveis no tema Monochrome (branco/branco) | `app_theme.dart:115-130` [L] | golden |
| N-19 | P3 | Pacotes sem uso (`camera`,`lottie`,`uuid`,`clipboard`), assets órfãos (~730 KB), release assinado com debug, CI sem analyze/test | `pubspec.yaml`, `build_apk.yml` [L] | — |
| N-20 | P3 | `_notifId` usa `id % 200000`: colisões após ~200 mil linhas de Task (cresce 1 linha/clone/dia) | `alarm_service.dart:344` [L] | unit |
| N-21 | P3 | `HabitIdGenerator` usa `1<<32` (quebra em web) | `habit_id.dart:12` [L] | — |
| N-22 | P3 | `Isar 3.x` sem manutenção; CI faz `sed` no pub-cache | `build_apk.yml:38-46` [L] | — |

## F. Alarmes e notificações

```mermaid
sequenceDiagram
  participant U as Usuário
  participant UI as UI (AlarmSheet)
  participant RS as RoutineService
  participant DB as Isar
  participant AM as AlarmManager (FLN)
  participant BG as Isolate background
  U->>UI: define alarme
  UI->>RS: setAlarm
  RS->>DB: put(task)
  RS->>AM: zonedSchedule (slots 0-2, 3 soneca, 9 vermelha 8h)
  AM-->>U: dispara
  U->>AM: toca "Concluir"
  AM->>BG: notificationTapBackground
  BG->>DB: abre Isar, completeTask
  BG->>AM: cancel slots
  Note over BG,UI: UI aberta só atualiza se alguém invalidar providers
```

**Limites do Android (não prometer o impossível):** swipe-away normal → AlarmManager continua; processo morto → alarmes continuam; **Force Stop apaga todos** os alarmes até o app abrir; reboot → receptor do plugin reagenda os `zonedSchedule` (validar na One UI); otimização de bateria Samsung (“apps em suspensão”) pode atrasar Workmanager, não AlarmManager exato. Hábitos: janela de 8 dias exige renovação.

**Sem reconciliação:** não existe serviço que compare DB × agendamentos (`getPendingNotificationRequests` nunca é usado). Órfãos possíveis [L]: alarmes de hábito de janela quando o hábito é editado pelo caminho com LateInit (N-02), alarme da vermelha cancelado (TT-01), slots após troca de cor.

### Proposta: `AlarmReconciler` (único ponto de verdade)
Função pura `desired = f(tarefas ativas, hábitos ativos, perfil, agora)` → diff contra `getPendingNotificationRequests()` → cria/cancela. Idempotente. Disparos: boot do app, `resumed`, após qualquer mutação, após restore, e ação do usuário “Reagendar tudo”. Para sobrevivência após reboot depender do receptor do plugin + reconciliação na primeira abertura.

### Matriz (resumo)
| Tipo | Rotina existe? | Estado | Ação |
|---|---|---|---|
| Vermelha com alarme | irrelevante | ativa, futura | **Manter/criar** pelo `scheduledDate`, nunca reescrever por clone |
| Vermelha 08:00 aviso | irrelevante | ativa | Criar; não `ongoing`; cancelar ao concluir |
| Vermelha atrasada | irrelevante | ativa, vencida | Lembrete escalonado 1×/dia (09:00) até concluir; não alarme sonoro |
| Branca/amarela com alarme | sim, hoje | ativa | Criar; ao virar cópia **reagendar**, nunca cancelar sem recriar |
| Branca/amarela com alarme | não existe | — | Não criada (não há tarefa) |
| Hábito azul | não existe | elegível por cadência **e** coerente com a geração da rotina | Criar (mesma função de elegibilidade) |
| Qualquer | — | concluída/excluída/movida p/ FDS | Cancelar todos os slots |
| Qualquer | rotina antiga | data passada | Ignorar |
| FDS backlog | — | sem data | Sem alarme (ou alarme só ao mover para dia) |

**Tipos de notificação:** (1) crítico: canal alarme, insistente só se o usuário marcar; (2) lembrete: padrão; (3) planejamento diário: baixo, horário configurável; (4) atraso: 1 agrupado/dia; (5) resumo matinal agrupado; (6) rotina não iniciada = tipo 3; (7) revisão noturna; (8) recorrente = lembrete. **Ações:** Concluir (confirma com “Desfazer”), Adiar 10 min/1 h/amanhã, Abrir; Dispensar ≠ concluir (não altera status).

## G. Experiência de uso e carga cognitiva

**Resposta central:** sim, uma tarefa pode ficar invisível/sem alerta só porque a rotina não foi criada: a única fonte de verdade de “pendente” é a última rotina; o check periódico exige rotina de hoje; o Radar lê a rotina mais recente; o FDS só é injetado se a rotina for criada no sáb/dom.

**Cenários (resumo; falha atual → desejado):**
| # | Atual | Desejado |
|---|---|---|
| 1,2,30 | Nada acontece sem abrir/criar | Lembrete diário + visão do dia automática |
| 3,17 | Alarme só se agendado antes e não clonado (TT-01); sem escalonamento | Reconciliador + lembrete de atraso diário |
| 4,21 | Sem agrupamento nem limite | Agrupar, limite de repetições, horas de silêncio |
| 5,33 | Ignorar ≠ nada; adiar inexistente | Adiar/escalonar com limite |
| 7,34,35 | Conclui; UI pode não atualizar; sem desfazer | Feedback + “Desfazer” (reverter status/XP) |
| 10,11,12 | Hábitos param após 8 dias; reboot depende do plugin | Reconciliar no boot; `resumed` |
| 14,15,23-25 | Cópia/origem, XP duplo, gaveta permanente | Entidade única + seção concluídas |
| 20 | Rotina por data local: criar às 23:58 e o dia virar → `dateProvider` troca estado | Testar |
| 26,27 | Sem recolher; sem editar subtarefa | TT-13/14 |
| 28 | Prov. conforto de rolagem | TT-12 |
| 31 | Captura exige rotina→divisão→texto | Inbox |
| 32 | Radar só amarelas/vermelhas; sem “consulta” geral | Visão “Hoje/Atrasadas/Próximas” |

Cenários 6,8,9,13,16,18,19,22,29 estão cobertos pelas mesmas causas; 13: app 100% offline (OK).

**Cargas medidas por leitura:** registrar tarefa = abrir app → “+” (cria rotina) → rolar até divisão → “Adicionar” → digitar → enviar (**5–6 toques, e rotina obrigatória**); concluir = 1 toque (ok); reagendar vermelha = deslizar → calendário → confirmar (3); conhecer obrigações = Home + Radar + Rotina (3 telas).

**Rotina diária — avaliação das alternativas:** manter criação manual **como único mecanismo é a pior opção**. Melhor: **visão diária dinâmica sobre tarefas persistentes** (rotina vira organização temporal) com **materialização idempotente automática** na abertura/retomada e no `AlarmReconciler`, cobrindo dias pulados sem depender de meia-noite. Migração incremental possível: manter `Routine`/`RoutineDay` como estão, mas criá-las automaticamente (`ensureRoutinesUpTo(today)`) ao iniciar/`resumed`, e dar às cópias um `rootId` estável. Isso resolve a maior parte sem reescrita. Modelo ideal futuro: `Task` única com `plannedDate`, `dueDate`, `completedAt`, `archivedAt`, `rootId`.

**Inbox:** inexistente. Recomendo: 1 campo de captura rápida na Home (grava `Task` sem divisão), + compartilhar texto para o app (intent `SEND`). Widget de tela inicial e voz: opcionais (voz do teclado já resolve de graça). **Lembretes inteligentes locais:** viáveis sem IA; priorizar: planejamento diário, atrasadas 1×/dia, resumo matinal, silêncio noturno. Não tratar todas as pendências como urgentes: só vermelhas escalonam.

## H. Interface
- Funcionalidades escondidas em gestos: editar/anexar/foco/excluir só por *slide*; configurar frequência por toque longo; cor por toque no chip; DnD por long-press (descoberta baixa).
- Duplicações: três diálogos/sheets de edição; dois caminhos de conclusão; dois widgets de subtarefa (TaskTree × card).
- Radar: ver TT-08; Home: banner + XpBar + lista + barra (cabeçalho denso).
- Temas: Monochrome ilegível em botões; Glassmorphism com `surface` ~10% opaco sem blur nos modais; Donut com `standard`=`blue`; `SystemUiOverlayStyle` fixo escuro em temas claros.
- Acessibilidade: cor como único sinal em vários cards; áreas de toque 24–52 px (ok); sem `Semantics` além da barra inferior.
- Preservar identidade visual; **não** propor redesign.

## I. Integração com ChatGPT

**Fontes:** apenas resumos de busca (que citam páginas da OpenAI/terceiros por redirecionamento). **Não li as páginas oficiais e não verifiquei sua conta/região.** Tratar como pontos a validar em Configurações → Conectores/Modo desenvolvedor.

**O que parece disponível:** servidor **MCP remoto** (HTTPS) via *Developer Mode* no ChatGPT web, inclusive para Plus/Pro, com ferramentas de leitura **e escrita** (com confirmação do usuário); Apps SDK = MCP + UI; testar privado sem publicar. **Não confirmado:** uso no app Android após cadastro pela web; quotas; mudanças de nomenclatura (conectores→apps); EEA/UK têm restrições para apps.

**Consequência técnica:** o ChatGPT roda na nuvem → **precisa de um endpoint HTTPS público**; o Isar local não é alcançável. Logo exige sincronização para uma base remota. Não existe caminho “direto ao celular”.

| Opção | Escrita | Custo | Offline | Manutenção | Segurança | Certeza p/ Plus |
|---|---|---|---|---|---|---|
| A. MCP em Cloudflare Worker + Supabase/D1 + sync local-first | 5 | 4 | 4 | 2 | 3 | 3 |
| B. Export/Import JSON/Markdown (colar/anexar no ChatGPT; importar com prévia) | 1 | 5 | 5 | 5 | 5 | 5 |
| C. Google Tasks/Calendar | 2 | 5 | 3 | 3 | 3 | 2 |
| D. GPT personalizado + Actions + Worker | 4 | 5 | 4 | 2 | 3 | 3 |
| E. Intents/Deep links | 1 | 5 | 5 | 4 | 4 | 4 |

Pesos (subjetivos, meus): escrita 25, custo 20, offline 15, manutenção 15, segurança 10, certeza 15 → A 74%, D 73%, B 80%, E 72%, C 60%. **B lidera na soma, mas não cumpre o requisito central (agente que escreve)**, então uso **porta**: escrita ≥ 3 → A ≈ D. Sensibilidade: se o peso de manutenção subir para ≥ 30%, B/E ultrapassam A/D; se escrita ≥ 35%, A/D vencem folgado. Não escolhi pela fama: A e D são equivalentes em infraestrutura; **A (MCP)** é preferível porque conversa no ChatGPT sem criar GPT e reaproveita protocolo aberto. Limites: Supabase gratuito pausa projetos inativos e tem teto de armazenamento (verificar condições atuais); Workers têm cota diária gratuita; **autenticação**: sem OAuth o endpoint fica exposto — não aceitar “URL secreta” para escrita.

**Se nada atender sem custo/complexidade:** melhor solução parcial = **B** (exportação Markdown/JSON “para o ChatGPT” + importação de plano em JSON com prévia e confirmação). Zero infraestrutura, zero tokens, funciona offline.

**Recomendação por estágios:**
1. **Mínima:** `ExportService` (JSON schema versionado + Markdown) e `ImportService` com *diff* e confirmação; IDs estáveis.
2. **Intermediária:** UUIDs, `updatedAt`, `deletedAt`, outbox; sync para Supabase (RLS por usuário, chave anon no app, **nunca** service key).
3. **Evolutiva:** MCP no Worker com OAuth, ferramentas pequenas e idempotentes (`list_tasks`, `create_task`, `complete_task` com `idempotencyKey`), operações destrutivas exigem confirmação e ficam em log com desfazer; ESP32 consome a mesma API.
**Riscos específicos:** alterações remotas devem passar pelo mesmo `RoutineService`/reconciliador para não duplicar alarmes/XP; XP calculado só localmente e uma vez por `completedAt` transição.

## J. Arquitetura futura recomendada

```mermaid
flowchart TD
  UI[UI reutilizável: TaskTile, TaskTree, EditSheet, SectionHeader] --> UC[Casos de uso: TaskService]
  UC --> REPO[(Isar: Task estável + Subtask + BlueHabit + Event log)]
  UC --> REC[AlarmReconciler + NotificationPolicy]
  UC --> XP[XpLedger: 1 evento por transição de conclusão]
  REC --> OS[AlarmManager / canais / lembrete diário]
  BG[Handler de notificação] --> UC
  REPO <--> SYNC[Outbox + sync opcional]
  SYNC <--> CLOUD[(Supabase / D1)]
  CLOUD <--> MCP[MCP Worker → ChatGPT]
  UC --> EXP[ExportService MD/JSON/PDF]
```
Manter: Isar local, Riverpod, `BlueHabit`, `MigrationService`, canais, temas, gamificação, `RoutineScreen`/seções. Modificar: `RoutineService` (dividir), providers (tornar reativos a `tasks`). Centralizar: conclusão, alarmes, XP, elegibilidade de hábito (uma função usada pela rotina **e** pelos alarmes). Substituir (médio prazo): Isar 3.x.

## K. Backlog técnico
| Pri | Módulo | Item | Dep. | Esforço | Risco | Aceite |
|---|---|---|---|---|---|---|
| P1 | Rotina | N-01 elegibilidade única de hábito | — | S | M | 7 dias seguidos geram hábito diário todo dia; alarme só em dias com tarefa |
| P1 | Alarmes | TT-01 não reescrever/cancelar alarme da vermelha | — | S | M | alarme em D preservado |
| P1 | Notif | TT-02 lembrete diário recorrente | — | S | B | chega sem rotina |
| P1 | Conclusão | TT-03 handler idempotente + ensureInitialized + providers reativos + desfazer | — | M | M | critérios TT-03 |
| P1 | Dados | N-03, N-04, N-02 | — | M | M | testes unit |
| P1 | FDS | TT-05/11 + XP único + seção concluídas | modelo FDS | M | M | sai no ato |
| P1 | Alarmes | `AlarmReconciler` | acima | M | M | idempotente |
| P2 | UI | TT-04 (botão mover), TT-07, TT-10, TT-13, TT-14, TT-08, TT-12, N-06,08,09,10,11,12 | componentes | M | B/M | por item |
| P2 | Export | TT-09 | — | S/M | B | MD/JSON/PDF |
| P3 | Higiene | N-18..22, fontes/INTERNET | — | S | B | build release com fontes |
| Futuro | Sync/MCP | Seção I | UUIDs, reconciliador | L | M | idempotência |

## L. Roadmap (Fases 0 a 9 — revisado em 13/12/2026)

- **Fase 0 — Preservação do estado atual e documentação:** snapshot externo + branch `checkpoint/wip-bluehabit-2026-12-13`, separação entre WIP e relatórios em `docs/auditoria/`.
- **Fase 1 — Testes de caracterização e regressão + estabilização inicial:** infraestrutura Isar isolada + fakes de notificação + correções isoladas **N-04**, **N-03** e **N-01** + proposta de CI (`flutter analyze` e `flutter test` antes do APK).
- **Fase 2 — Integridade dos dados:** correção de N-02 (`AlarmSheet.showForHabit`), N-08 (deleção prematura de imagem), N-13 (troca de cor/destino de hábito azul) e invalidação completa de providers.
- **Fase 3 — Identidade e ciclo de vida das tarefas:** evolução incremental do modelo (diferenciando Tarefa Permanente, Rotina e Ocorrência Recorrente com `rootId`/UUID, `plannedDate`, `dueDate`, `completedAt`, `archivedAt`) com migração reversível (`schemaVersion 3 → 4`).
- **Fase 4 — Alarmes e notificações:** `AlarmReconciler` centralizado, preservação do alarme da tarefa vermelha (TT-01), correção/validação em dispositivo físico da ação "Concluir" em background (TT-03), alinhamento de TT-06.
- **Fase 5 — Planejamento diário automático e captura rápida:** lembrete diário independente de rotina (TT-02), materialização automática idempotente da visão do dia (**sem gerar retrospectivamente rotinas fictícias nem penalizar dias em que o usuário não abriu o app**) e Inbox de captura rápida.
- **Fase 6 — Fim de semana, TaskTree e edição:** unificação origem/cópia e arquivamento de concluídas (TT-05, TT-11), movimentação de saída do backlog (TT-04), edição completa no FDS (TT-07), reuso da TaskTree no FDS (TT-10), botões explícitos de edição na TaskTree (TT-13) e reversão de auto-conclusão (N-12).
- **Fase 7 — Radar, interface e carga cognitiva:** separação funcional de tarefas críticas atrasadas (TT-08a) e ajuste visual (TT-08b), botão "Tasks Azuis" sempre acessível (N-09), recolhimento de divisões (TT-14), ajuste de rolagem após validação em Samsung (TT-12), correção de `DivisionType.tomorrow` nas métricas (N-06), `XpBar` único (N-11) e contraste Monochrome (N-18).
- **Fase 8 — Mascote, pixel art e animações (trilha paralela independente):** evolução artística do mascote e micro-interações sem acoplar às regras de negócio.
- **Fase 9 — Exportação, importação e integração com ChatGPT:** `ExportService` (Markdown/JSON/PDF — TT-09), sincronização local-first opcional e integração MCP / ChatGPT Sites conforme validação de conta.

---

## O. Adendo de Revisão (13/12/2026)

### O.1 Classificações revisadas
- **N-04 → P0 (Crítico):** confirmado em teste de round-trip que `BlueHabit` era totalmente perdido e hábitos antigos do banco destino permaneciam misturados.
- **N-08 → P1 (Alto):** cancelar seleção de câmera/galeria destrói irreversivelmente o anexo existente em disco (`task_card.dart:249-251`).
- **TT-08 dividido em dois escopos:**
  - **TT-08a (Funcional — P1/P2):** invisibilidade relativa de tarefas vermelhas atrasadas (sem seção própria/ícone/ação direta) e navegação para rotina antiga em modo somente leitura quando não há rotina hoje.
  - **TT-08b (Estético — P3):** refinamento da transição de cores/degradê do fundo do Radar.
- **TT-06 — Status explícito:** **Problema confirmado (parcialmente mitigado para tarefas comuns, quebrado para hábitos azuis)**.
- **TT-12 — Status mantido:** **Inconclusivo** até validação visual e de teclado em dispositivo físico Samsung.

### O.2 Outras causas possíveis para alarmes indevidos de hábitos azuis (além de N-01)
1. **Divergência `propagatedHabitIds` × `isHabitEligibleOn` (N-01):** causa confirmada por teste; o alarme tocava nos dias ímpares em que a tarefa diária deixava de ser gerada.
2. **Falha silenciosa/crash ao editar ou remover alarme pelo gerenciador azul (N-02):** `AlarmSheet.showForHabit` cria `Task` transitória sem `createdAt` e com `id = Isar.autoIncrement`, deixando alarmes antigos ativos ou sem sincronizar com a tarefa de hoje.
3. **Troca de cor ou envio ao fim de semana sem encerrar o hábito (N-13):** `setTaskRed` e `moveToWeekendBacklog` em task azul não chamam `AlarmService.cancelHabitAlarms(habitId)` nem desativam `BlueHabit`, mantendo alarmes futuros do hábito.
4. **Ausência de `AlarmReconciler`:** sem reconciliação contra `pendingNotificationRequests()`, qualquer exceção intermediária deixa agendamentos órfãos no `AlarmManager`.
5. **Janela fixa de 8 dias sem renovação no boot/resume + `FLAG_INSISTENT`:** alarmes param após 8 dias sem abrir o app, e quando disparam insistem continuamente até remoção manual.

### O.3 Revisão do Modelo de Tarefas e Plano de Migração Incremental (sem execução nesta etapa)
Diferenciação conceitual alvo:
- **Tarefa Permanente:** obrigação única com identidade estável (`rootId`/UUID), independente da existência de rotina, contendo `plannedDate`, `dueDate`, `completedAt`, `archivedAt`. Não é clonada diariamente.
- **Rotina:** agrupamento/planejamento temporal de um dia (`date`), referenciando tarefas planejadas e ocorrências daquele dia (sem ser pré-requisito para a tarefa existir ou disparar alarme).
- **Ocorrência Recorrente:** instância diária vinculada a um `BlueHabit` (`habitId` + `occurrenceDate`), preservando histórico próprio de conclusão, subtarefas do dia e XP sem sobrescrever dias passados.

**Plano de migração compatível (`schemaVersion 3 → 4`) com rollback:**
1. Antes da migração, gerar snapshot JSON v3 automático em `appSupportDir/migrations/pre_v4_backup.json`.
2. Adicionar campos **aditivos e nullable** em `Task` (`rootId`, `plannedDate`, `dueDate`, `archivedAt`, `occurrenceDate`) mantendo `scheduledDate`, `completedOnDate`, `isWeekendTask` e `weekendOriginId` intactos durante a transição.
3. Backfill idempotente em `MigrationService._migrateToV4`: atribuir `rootId` compartilhado a cadeias existentes (mesmo `weekendOriginId` ou mesma vermelha/amarela propagada) e preencher `occurrenceDate` a partir da `Routine.date` pai.
4. **Rollback:** se falhar no meio, a transação Isar desfaz atomicamente; se precisar reverter após concluir, restaurar `pre_v4_backup.json` e manter compatibilidade de leitura nos campos v3.

### O.4 Atualização da Seção I — ChatGPT Sites e Plugins Pessoais
> **Limitação explícita:** As 4 URLs oficiais indicadas (`help.openai.com/en/articles/20001547`, `20001256`, `12584461` e `developers.openai.com/plugins/deploy/connect-chatgpt`) foram consultadas via resumos de busca (`search_web`); **não foi possível ler o HTML integral autenticado das páginas nem validar a conta/plano do usuário no Brasil**. Os pontos abaixo devem ser conferidos diretamente no painel do ChatGPT.

| Modalidade | Como funciona | Disponibilidade relatada | Leitura/Escrita & Privacidade | Adequação ao TaskTasker |
| :--- | :--- | :--- | :--- | :--- |
| **1. Plugin com MCP local** | Servidor MCP rodando na máquina local + túnel HTTPS (ngrok/Cloudflare Tunnel) | Developer Mode (web) | Leitura/escrita com confirmação; depende do PC ligado | **Baixa** para uso diário no Android |
| **2. Plugin hospedado em ChatGPT Sites** (`20001547`) | Um ChatGPT Site hospeda ferramentas MCP; o dono precisa **publicar o Site** para habilitar o plugin | ChatGPT Plus, Pro, Business e Enterprise (segundo resumo do artigo `20001547`) | Escopo configurável (leitura/escrita); ainda requer API/banco remoto externo (ex.: Supabase/Worker) para ler/gravar dados do TaskTasker; confirmar visibilidade/privacidade do Site publicado e funcionamento no app Android | **Promissora como camada de hospedagem MCP sem servidor próprio**, mas **não elimina** o banco remoto sincronizado com o app |
| **3. Servidor MCP externo direto** (`12584461`) | Endpoint HTTPS público próprio (Cloudflare Worker/Supabase Edge Function) conectado diretamente nas configurações do ChatGPT | Artigo `12584461` cita suporte oficial em Business/Enterprise/Edu na web (com limitações no mobile); uso em Plus depende de Developer Mode | Leitura/escrita com OAuth e confirmação de ações destrutivas; controle total de privacidade | **Mais robusta tecnicamente**, mas exige validar se Developer Mode/mobile está liberado na sua conta Plus |

**Conclusão prática (sem API paga de IA):** Nenhuma das 3 modalidades acessa o banco Isar local do celular diretamente. Todas usam sua assinatura ChatGPT (zero custo de tokens de API), mas exigem **ou** (a) sincronização local-first com banco remoto gratuito (Supabase/D1) + MCP (via ChatGPT Sites ou Worker), **ou** (b) contingência zero-infraestrutura via exportação/importação JSON/Markdown (TT-09).

### O.5 Proposta de CI (`.github/workflows/build_apk.yml`)
Antes da etapa `Compilar APK Release`, incluir:
```yaml
      - name: Analise estatica (Flutter Analyze)
        run: flutter analyze --no-fatal-infos

      - name: Executar testes automatizados e regressao
        run: flutter test --reporter expanded
```
Como `TestEnv` resolve `libisar.so` diretamente de `isar_flutter_libs` via `.dart_tool/package_config.json`, os testes de Isar isolados rodam nativamente no runner `ubuntu-latest` sem precisar baixar binários externos nem alterar assinaturas/certificados de release.


## M. Plano de testes
Antes/depois de cada etapa: `flutter analyze`, `flutter test`. Obrigatórios novos: (1) createRoutine 3 dias com hábito diário/alterno/custom; (2) vermelha com alarme futuro × N rotinas; (3) conclusão duas vezes/concorrente → XP 1×; (4) backup round-trip em DB limpo; (5) FDS sáb/dom/seg; (6) reconciliador vs. fake de plugin; (7) widget: rolagem com 50 itens + teclado; (8) seções recolhidas com vermelha. **Device (manual, não substituível):** swipe-away, force stop, reboot, Doze/bateria Samsung, ação “Concluir” em background, canal/som, fontes em release. “Concluído” = todos os critérios de aceite do item + testes verdes + sem regressão nos 8 existentes.

## N. Conclusão técnica
1. **Arquitetura adequada para evoluir?** Sim, incrementalmente; não recomendo reescrita. 2. **Prioritários:** `RoutineService` (propagação/hábitos/FDS), alarmes, conclusão. 3. **Causa estrutural dos alarmes:** alarmes derivados de linhas clonadas, sem reconciliação e com regra de elegibilidade duplicada. 4. **Por que esquece:** tudo depende de criar a rotina; sem ela não há lembrete nem visão. 5. **Rotina manual?** Manter como conceito/organização, **não** como pré-requisito; criação automática idempotente. 6. **Fluxo ideal:** lembrete matinal → visão do dia pronta → captura rápida → concluir (com desfazer) → revisão noturna curta. 7. **ChatGPT sem tokens:** MCP remoto (Developer Mode) sobre sync local-first; contingência: export/import MD/JSON. Ambos usam sua assinatura, não API paga; infraestrutura gratuita **a confirmar**. 8. **Indispensável:** N-01, TT-01, TT-02, TT-03, N-03/04, TT-05/11, reconciliador. 9. **Opcional:** PDF, widget, voz, MCP, tema/polimento. 10. **Preservar:** offline, Isar/dados, `BlueHabit`, gamificação, temas, migrações. 11. **Já corrigidos dos 14:** nenhum totalmente; TT-01 e TT-07 parciais; TT-03 inconclusivo; os demais ausentes/confirmados. 12. Ver “Causas compartilhadas”. 13. **Automatizáveis sem IA:** criação de rotina, lembrete diário, escalonamento de atrasadas, reagendamento, arquivamento de concluídas, reconciliação. 14. **Dias sem abrir:** não de forma confiável hoje (janela de hábitos 8 dias, sem lembrete, sem injeção FDS, sem reconciliação). 15. **Interface:** boa estética, mas esconde ações em gestos e faltam editar/recolher. 16. **Carga cognitiva desnecessária:** criar rotina manualmente; ter de lembrar de abrir o app; gestos ocultos. 17. **Maior benefício/menor esforço:** N-01 + TT-01 + lembrete diário (TT-02) + testes. 18. **Primeira intervenção:** criar a rede de testes (item 0) e corrigir N-01/N-03/N-04 numa só branch pequena.

---

## Atualização de Progresso — 13/12/2026 (Fase 2, Fase 8 Paralela de Arte e CI)

- **Fase 0 e Fase 1 (Publicadas no remoto):**
  - `checkpoint/wip-bluehabit-2026-12-13` (`25ce8f9`) e `fase1/testes-e-correcoes` (`8029d7a`) publicadas em `origin`.
  - Corrigidos e cobertos por testes de regressão: **N-04**, **N-03** e **N-01**.
- **Fase 2 — Integridade dos Dados (`fase2/integridade-dados`, publicada em `origin`):**
  - **N-02 (`de37345`):** `RoutineService.setHabitAlarm` / `clearHabitAlarm`, proteção contra overflow em `AlarmService._notifId` e `AlarmSheet` operando diretamente sobre `BlueHabit?` sem `Task` transitória incompleta (`test/n02_habit_alarm_test.dart`).
  - **N-08 (`84925a4`):** substituição segura de anexos com arquivo `.tmp` validado e exclusão do arquivo antigo apenas após commit no Isar (`test/n08_image_attachment_test.dart`).
  - **N-13 (`2ad95c3`):** sincronização de renomeação, conversão para vermelha, envio ao FDS e encerramento de hábitos azuis com cancelamento de alarmes e preservação do histórico (`test/n13_habit_conversion_test.dart`).
  - **Restauração de Backup (`0c89f5f`):** `invalidateAllCoreDataProviders` garantindo sincronização imediata de todos os providers após restore (`test/fase2_backup_providers_test.dart`).
- **Fase 8 Paralela — Mascote, Pixel Art, LibreSprite MCP, N-11 e CI (`art/mascote-e-libresprite-mcp`):**
  - **LibreSprite v1.3 + `libresprite-mcp` (`a22b964`):** instalado localmente em venv isolado, configurado via `stdio` no Antigravity e validado ponta a ponta (7 ferramentas MCP + CLI `--sheet`/`--data`).
  - **Evolução do Mascote "Sapinho":** 40 quadros (`64×64`) em 10 estados com durações variáveis, 5 camadas editáveis em `art_source/mascot/sapo_mascot.ase`, 4 microefeitos `16×16`, 2 iterações com revisão visual independente e legibilidade validada nos 12 temas `AppThemeData`.
  - **N-11 (Isolamento de Level-Up):** `LevelUpCelebrationGuard` + verificação `ModalRoute.of(context)?.isCurrent` impedindo diálogos duplicados de Level-Up quando `HomeScreen` e `RoutineScreen` estão ambos montados.
  - **Integração Contínua (`.github/workflows/build_apk.yml`):** adicionados gates de `flutter analyze`, `validate_assets.py` (sem LibreSprite no CI) e `flutter test` antes do `flutter build apk --release`.
  - **Próxima fase recomendada do roadmap:** **Fase 3 — Identidade e Ciclo de Vida das Tarefas** (evolução incremental de `Task` com `rootId`/`plannedDate`/`dueDate`/`completedAt` e eliminação das causas raiz de TT-01, TT-05 e TT-11).
