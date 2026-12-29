# Ponte Local ChatGPT Plus ↔ Google Calendar ↔ TaskTasker (Protocolo V2)

Documentação técnica e operacional da integração **zero-token (R$ 0,00)** entre o **ChatGPT Plus** e o **TaskTasker** utilizando uma agenda secundária dedicada (`TaskTasker`) no Google Calendar e leitura local via `Android CalendarContract`.

## 1. Arquitetura e Garantias de Privacidade

- **Sem chave de API paga, sem servidor próprio e sem login OAuth no app:** o ChatGPT Plus grava eventos na agenda secundária `TaskTasker` pelo conector nativo do Google Calendar; o Android sincroniza a conta em segundo plano e o plugin local `packages/calendar_bridge` lê o `CalendarContract` com **somente `android.permission.READ_CALENDAR`**.
- **Sem `WRITE_CALENDAR` e sem `INTERNET` no APK:** o aplicativo mantém seu funcionamento 100% offline-first.
- **Proteção estrita da agenda principal:** agendas com `isPrimary == true` são bloqueadas tanto no seletor das Configurações quanto no motor `CalendarSyncDelegate`.
- **Suporte em UI e Background (`WorkManager`):** por ser registrado como `FlutterPlugin` no `GeneratedPluginRegistrant`, a leitura e o agendamento de alarmes funcionam ao abrir o app, ao retomar para primeiro plano (`resumed`, throttle de 30s), pelo botão rápido `↻` e pelo `WorkManager` em segundo plano.

## 2. Protocolo TaskTasker V2 (Prefixos `!`)

Homologado empiricamente contra a conversão Markdown/HTML do conector Google Calendar no ChatGPT Plus com 100% de fidelidade literal:

```text
!cor:amarela !tela-cheia !repetir

!nota: Observação livre que vira subtarefa "📝" no topo.

!sub: Subtarefa 1

!mini: Mini-tarefa 1.1

!sub: Subtarefa 2
```

### Regras de Interpretação (`CalendarEventParser`)

1. **Cor / Tipo (`TaskColor`):**
   - `!cor:branca` / `color_id: "8"` (ou evento único de hoje sem cor) → `TaskColor.standard`
   - `!cor:amarela` / `color_id: "5"` → `TaskColor.yellow`
   - `!cor:vermelha` / `color_id: "11"` (ou evento único em data futura sem cor) → `TaskColor.red`
   - `!cor:azul` / `color_id: "9"` / presença de `RRULE` → `TaskColor.blue` (`BlueHabit`)
2. **Roteamento Direto de Divisão:**
   - `00:00–11:59` ou evento *Dia Inteiro* (`ALL_DAY == 1`, interpretado em UTC para preservar o dia civil exato) → **Manhã**
   - `12:00–17:59` → **Tarde**
   - `18:00–23:59` → **Noite**
   - Destinos especiais opcionais: `@amanha`, `@fds` (Fim de Semana) e `@inbox` (Caixa de Entrada).
3. **Alarme Individual:**
   - Eventos com hora ativam alarme independente (`alarmIndependent = true`) automaticamente no horário inicial.
   - `!sem-alarme`: usa o horário apenas para posicionar na divisão, sem agendar alarme.
   - `!alarme:HH:MM`: define alarme pontual em eventos de dia inteiro.
   - `!tela-cheia`: ativa despertador fullscreen (`AlarmRingingScreen`).
   - `!repetir`: ativa 3 disparos com intervalo de 5 minutos.
4. **Hierarquia e Notas:**
   - `!nota:` (ou texto livre fora de tags) gera uma `Subtask` `"📝 ..."` em `sortOrder = 0`.
   - `!sub:` cria uma `Subtask` (nível 2) e `!mini:` anexa uma `MiniTask` (nível 3) à última `!sub:` declarada, mesmo se quebras de linha forem colapsadas.
   - Fallbacks suportados: JSON estruturado (`"version": 1`) e HTML/checkboxes Markdown.

## 3. Soberania Local (*Import-Once + Tombstone*) e Tasks Brancas Futuras

A coleção Isar `CalendarImportRecord` (`Schema v6`, incluída nos backups `.JSON` e `.ZIP` `version: 6`) governa o ciclo de vida de cada `externalKey`:

- **Exclusão (`deleteTask`, `deleteWeekendTask`, `terminateBlueHabitFromToday`) e `DESFAZER`:** gravam `userDeleted = true` (*tombstone* permanente). O evento jamais é reimportado.
- **Edição ou conclusão local:** gravam `locallyModified = true`. Alterações posteriores no Google Calendar nunca sobrescrevem o estado local; apenas entidades ainda intocadas localmente aceitam `update_event` remoto.
- **Tasks `!cor:branca` agendadas para dias futuros:** ficam armazenadas em `deferredUntilDate` com alarme de segurança (`125_000_000..127_700_002` no `AlarmReconciler`), mantendo a rotina atual limpa e materializando automaticamente na divisão correta somente no dia programado (sem repetir no dia seguinte).
