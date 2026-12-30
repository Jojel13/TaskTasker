# TaskTasker — Registro Consolidado de Execução (Roadmap V3 — Alternativa B Revisada)

**Branch de auditoria publicada:** `docs/auditoria-integral-v3` (`0ade451`, sincronizada com `origin/docs/auditoria-integral-v3`)  
**Branch de implementação:** `feat/v3-alternativa-b-estabilizacao` (criada a partir de `0ade451`)  
**Regras respeitadas:** nenhum merge automático em `main`; nenhum force push; todas as 51 animações, arquivos `.ase` e recursos históricos `V00-B` integralmente preservados; código de produção do Ciclo 5 **não** alterado (somente planejamento).

---

## 1. Status Consolidado dos Ciclos

| Ciclo | Escopo | Status | Commits |
|---|---|---|---|
| Setup | Push `docs/auditoria-integral-v3` + criação de `feat/v3-alternativa-b-estabilizacao` | Concluído | `0ade451` |
| Ciclo 1.1–1.3 | `AndroidManifest.xml` (`ActionBroadcastReceiver`, `allowBackup="false"`), lockscreen dinâmica (`MethodChannel`), `keep.xml`, boot resiliente/`SplashScreen`, alarmes seguros 32-bit (`id * 16 <= 2^31 - 1`), fallback inexato honesto, sonecas, canais silenciosos, `QuietHoursHelper`, lock cross-isolate, `N-15`, DST | Concluído | `972a746` |
| Ciclo 1.4 | Backup completo `.zip` (manifesto + SHA-256 + `task_images/` + proteção Zip-Slip) + backup leve `.json` (`version: 5`) + remoção de `lottie`/`camera`/asset morto | Concluído | `8ca74b0` |
| Ciclo 1.5 | Imutabilidade histórica (`BUG-02a`), reabertura pós-meia-noite (`BUG-02b`), delta XP real pós-clamp (`BUG-02c`), FDS (`BUG-03`/`04`/`05`/`09`), anti-farming XP (`BUG-06`), `expectedVersion` no undo (`BUG-06b`), `markHabitCompletedEarly`, migrações v2–v5, exportação/PDF/PNG | Concluído | `9d599e4` |
| Ciclo 2.1–2.3 | Governança `V00-B` (`SKILL.md` e `docs/art/`), fim dos soft-locks (`f05_dance.loop=false`, `e03_write` com contrato temporário `8000ms`), gatilhos contextuais ricos, `MascotAssetCache.loadEffects()` (`~13 KiB`), persistência de `MascotSettings` no Isar + backup, `_MascotSpeechBubble` isolado com `.select`, `ParticlesBackground`, escala inteira `2.0×`/`1.0×` e **36/36 variantes de tema WCAG AA ≥ 4.5:1** | Concluído | `0e05002` |
| Ciclo 3.1–3.3 | `TaskTreeDelegate` sem `isar.writeTxn` na UI (8 chamadas removidas de `TaskTreeScreen` e `WeekendDrawerSheet`), UX (`RoutineCard`, `TaskCard` `⋮` + liberação de vermelha futura, `SettingsScreen` `maintainState: true` + switch de som + fallback Isar, `MainWrapper`, `FocusScreen` `PopScope` + notificação de fim, `AlarmSheet` scroll + aviso inexato, `BlueTasksManagerScreen` scroll, `RadarScreen` reagendamento 1-toque), `FakeAndroidNotificationsPlugin` endurecido e teste real com `Isolate.spawn` | Concluído | `57a6a7f`, `219a2ca` |
| Ciclo 4 | `validate_assets.py`, `flutter analyze`, `flutter test`, `flutter build apk --release`, inspeção do `AndroidManifest.xml` mesclado, verificação de assinatura `apksigner`, push e checagem de CI/dispositivo | Concluído (homologação física Samsung pendente) | — |
| Ciclo 5 | Planejamento técnico detalhado (`PLANEJAMENTO_CICLO5_EXPANSAO.md`) + atualização dos 5 documentos V3 e `README.md` | Concluído (somente planejamento) | — |
| **Calendar Bridge V2** | Ponte local ChatGPT Plus ↔ Google Calendar (`packages/calendar_bridge` somente-leitura `READ_CALENDAR`, `Schema v6`, backup `v6`, Protocolo V2 `!cor`/`!nota:`/`!sub:`/`!mini:`, Tombstone e fila de brancas futuras) | Concluído (`1.2.0+3`) | `70e8083`, `ab6e31e` |
| **Auditoria V4 — Ondas 1–5** | Correção dos 6 P0 (alarme hábito azul Calendar, lock sync, Kotlin permission/IO, refcount imagens, Heatmap, CI), Onda 2 (perf Riverpod/Isar, edge cases Calendar/Alarmes/WorkManager, proteção Zip-Bomb/clamping), Onda 3 (R8/`shrinkResources`, `--split-per-abi`, Gradle rápido, remoção `cupertino_icons`/`clipboard`), Onda 4 (leak `ParticlesBackground`, Inbox/Focus/Analytics/modalSurface, Sapinho `V00-B`), Onda 5 (`test/v4_audit_regressions_test.dart` + docs) | Concluído (`feat/roadmap-v4-ondas-1-a-5`) | `baff99a`, `26affa5`, `59cdfaf`, `585bebb` |

---

## 2. Evidências Objetivas de Verificação (Ciclos 1 a 4)

| Verificação | Resultado Comprovado |
|---|---|
| `validate_assets.py` | **PASSED** (`51` estados, `287` tiles únicos, `445` slots, `4,50 MiB` RGBA, `97,5 KiB` PNG, `f05_dance.loop == false`, zero caminhos pessoais) |
| `flutter analyze` | **`No issues found!`** (`0` erros, `0` warnings) |
| `flutter test` (suíte completa) | **132/132 aprovados** (incluindo `Isolate.spawn` real, `TaskTreeDelegate`, 36 variantes WCAG AA, TDD Ciclos 1.5, 2 e 3, migrações v1→v5, backup `.zip`/`.json` e simulação de 14 dias) |
| `flutter build apk --release` | **Sucesso** — `build/app/outputs/flutter-apk/app-release.apk` (`74.464.724` bytes / `71,0 MB`) |
| SHA-256 do APK | `877AB2E3AD2AB3D77F45A0B500C00DDB3943073244BEC708EF26A10DC752E6F0` |
| `apksigner verify --print-certs` | **Compatível com a instalação existente** — SHA-256: `7aa44c4fe830295460093e6a367d94649ffc68de1431ac6fea1ef5e708e68b57` (`CN=Android Debug`, fallback preservado quando `key.properties` ausente) |
| `AndroidManifest.xml` mesclado (release) | `android:allowBackup="false"`, `ActionBroadcastReceiver`, `ScheduledNotificationReceiver` e `ScheduledNotificationBootReceiver` presentes; zero `showWhenLocked`/`turnScreenOn` estáticos em `MainActivity` |
| `flutter devices` | Apenas `Windows` e `Edge` detectados (dispositivo Samsung **não** conectado via USB) |

---

## 3. Regressões Reais Detectadas e Corrigidas Durante os Testes

1. **`_migrateToV5` ignorando hábitos recém-criados pela v3:** a guarda `habit.updatedAt.isAfter(latest.createdAt)` impedia a v5 de sanear hábitos criados pela v3 com `DateTime.now()`. Removida em `lib/core/database/migration_service.dart`, restabelecendo a sanitização correta.
2. **Soft-lock em `e03_write` e `f05_dance`:** `f05_dance` tinha `loop: true` apesar de `category: "temporary"`; `e03_write` caía em `spec.nextState == 'e03_write'` ao finalizar. Corrigidos no manifesto/exportador/validador e no contrato `isTemporary` + teto `8000ms` da `MascotStateMachine`.
3. **Ordem de avaliação `Step 6` × `Step 7`:** `t10_celebrate_to_idle` agora executa antes do loop persistente.
4. **Soneca órfã e payload distinto para aviso das 8h:** `AlarmReconciler` passou a limpar sonecas de tarefas/hábitos inexistentes preservando as ativas; aviso das 8h de tarefas vermelhas usa `red_notice_<id>` para não conflitar com a soneca do alarme principal.
5. **Reconstrução de testes legados desatualizados:** atualizadas as expectativas de faixa de soneca de hábito (`400M+` → `120M..120.99M`), `alarmRepeat=true` em hábitos (`15` → `45` disparos), `red_notice_<id>`, `backup version` (`4` → `5`), `onColor(primary)` WCAG AA e `notificationDataRefreshNotifier` (sem dupla invalidação).

---

## 4. Checklist de Homologação Física Pendente no Samsung

> **Aviso de honestidade:** A validação física **não** foi realizada porque o smartphone Samsung não estava conectado via USB. Execute os passos abaixo ao conectar o aparelho:

1. **Backup de segurança antes de atualizar:** dentro do app atual, exportar um **Backup Completo `.ZIP`** (com anexos) ou `.JSON`.
2. **Atualização preservando dados (NUNCA desinstalar):**
   ```powershell
   flutter devices
   adb install -r build\app\outputs\flutter-apk\app-release.apk
   ```
3. **Verificações obrigatórias em uso real no aparelho:**
   - [ ] Abertura do app sem travar na Splash e sem perda de tarefas/rotinas/hábitos/XP/imagens.
   - [ ] Ações inline da notificação Android (**Concluir**, **Adiar**, **Silenciar**) com app aberto, minimizado, encerrado e tela bloqueada.
   - [ ] Alarme em tela cheia acendendo apenas quando `alarmFullScreen == true` e respeitando `defaultSnoozeMinutes`.
   - [ ] Aviso honesto no `AlarmSheet` caso permissão de alarmes exatos seja revogada no Android.
   - [ ] Criação e restauração do backup completo `.ZIP` (verificando preservação de imagens).
   - [ ] Tarefas vermelhas futuras: conclusão antecipada, reagendamento em 1 toque no Radar e preservação de data/alarme ao virar o dia.
   - [ ] Fim de semana: adição sábado à tarde, propagação para domingo mantendo cor e sincronização parcial de subtarefas.
   - [ ] Sapinho `V00-B`: ausência de travamento em `e03_write`/`f05_dance`, nitidez `2.0×`/`1.0×` e persistência das configurações do mascote ao reiniciar o app.
   - [ ] Temas claros, escuros e `Aero Glassmorphic` em legibilidade real de tela (incluindo modais e botões).
   - [ ] Exportação e abertura real de **PDF**, **PNG**, **Markdown**, **Texto** e **JSON** via menu nativo de compartilhamento.
   - [ ] Reinicialização do aparelho confirmando reagendamento automático dos alarmes.
