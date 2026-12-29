import 'package:calendar_bridge/calendar_bridge.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:task_tasker/core/services/calendar/calendar_event_parser.dart';
import 'package:task_tasker/shared/models/enums.dart';

void main() {
  final refToday = DateTime(2026, 12, 29);

  group('CalendarEventParser — Protocolo TaskTasker V2 e Fallbacks', () {
    test('interpreta payload V2 real homologado no ChatGPT Plus com 100% da hierarquia', () {
      final startLocal = DateTime(2026, 12, 29, 21, 30);
      const description = '!cor:amarela !tela-cheia !repetir\n\n'
          '!nota: Levar calculadora científica e tabela impressa.\n\n'
          '!sub: Resolver lista de exercícios\n\n'
          '!mini: Questões 1 a 5\n\n'
          '!mini: Questões 6 a 10\n\n'
          '!sub: Revisar formulário\n\n'
          '!mini: Revisar unidades SI';

      final raw = DeviceCalendarEvent(
        localEventId: '10',
        calendarId: '2',
        syncId: '89fd1c35236e456a81b181da9ed2a8f7',
        uid2445: '89fd1c35236e456a81b181da9ed2a8f7@google.com',
        title: 'Protocolo exclamacao',
        description: description,
        dtStartMs: startLocal.millisecondsSinceEpoch,
        colorKey: '5',
      );

      final parsed = CalendarEventParser.parse(
        raw,
        referenceToday: refToday,
        calendarGlobalScope: 'synthetic_cal@group.calendar.google.com',
      );

      expect(parsed, isNotNull);
      expect(
        parsed!.externalKey,
        'gcal:synthetic_cal@group.calendar.google.com:89fd1c35236e456a81b181da9ed2a8f7',
      );
      expect(parsed.cleanTitle, 'Protocolo exclamacao');
      expect(parsed.color, TaskColor.yellow);
      expect(parsed.targetDivision, DivisionType.night);
      expect(parsed.alarmTime, DateTime(2026, 12, 29, 21, 30));
      expect(parsed.alarmFullScreen, isTrue);
      expect(parsed.alarmRepeat, isTrue);
      expect(parsed.alarmIndependent, isTrue);

      // Nota livre no topo (sortOrder 0) + 2 subtarefas com suas respectivas mini-tarefas
      expect(parsed.subtasks.length, 3);
      expect(parsed.subtasks[0].isNote, isTrue);
      expect(
        parsed.subtasks[0].text,
        '📝 Levar calculadora científica e tabela impressa.',
      );
      expect(parsed.subtasks[1].text, 'Resolver lista de exercícios');
      expect(
        parsed.subtasks[1].miniTasks.map((m) => m.text).toList(),
        ['Questões 1 a 5', 'Questões 6 a 10'],
      );
      expect(parsed.subtasks[2].text, 'Revisar formulário');
      expect(
        parsed.subtasks[2].miniTasks.map((m) => m.text).toList(),
        ['Revisar unidades SI'],
      );
    });

    test('preserva hierarquia V2 mesmo se todas as quebras de linha colapsarem em uma única linha', () {
      final startLocal = DateTime(2026, 12, 29, 14, 0);
      const collapsed =
          '!cor:vermelha !sem-alarme !nota: Entregar no portal até 14h. !sub: Gerar PDF !mini: Conferir capa !mini: Conferir sumário !sub: Anexar arquivo';

      final raw = DeviceCalendarEvent(
        localEventId: '11',
        calendarId: '2',
        syncId: 'evt_collapsed',
        title: 'Relatório Final',
        description: collapsed,
        dtStartMs: startLocal.millisecondsSinceEpoch,
      );

      final parsed = CalendarEventParser.parse(raw, referenceToday: refToday)!;
      expect(parsed.color, TaskColor.red);
      expect(parsed.targetDivision, DivisionType.afternoon);
      expect(parsed.alarmTime, isNull);
      expect(parsed.subtasks.length, 3);
      expect(parsed.subtasks[0].text, '📝 Entregar no portal até 14h.');
      expect(parsed.subtasks[1].miniTasks.length, 2);
      expect(parsed.subtasks[2].text, 'Anexar arquivo');
    });

    test('evento all-day em UTC 00:00 preserva o dia civil exato em UTC-3 e aceita !alarme:09:30', () {
      // Android CalendarContract grava all-day sempre em 00:00 UTC
      final utcMidnight = DateTime.utc(2026, 12, 30, 0, 0);
      final raw = DeviceCalendarEvent(
        localEventId: '12',
        calendarId: '2',
        syncId: '1a0aee37a96c4064b1325f66c38bd1a1',
        title: 'Validar dia inteiro',
        description: '!cor:branca !alarme:09:30\n\n!nota: Testar evento all-day na Manhã.',
        dtStartMs: utcMidnight.millisecondsSinceEpoch,
        allDay: true,
        colorKey: '8',
      );

      final parsed = CalendarEventParser.parse(raw, referenceToday: refToday)!;
      expect(parsed.eventDate, DateTime(2026, 12, 30));
      expect(parsed.color, TaskColor.standard);
      expect(parsed.targetDivision, DivisionType.morning);
      expect(parsed.alarmTime, DateTime(2026, 12, 30, 9, 30));
      expect(parsed.subtasks.single.text, '📝 Testar evento all-day na Manhã.');
    });

    test('interpreta RRULE semanal com BYDAY e UNTIL inclusivo convertido para limite exclusivo', () {
      final startLocal = DateTime(2026, 12, 29, 7, 0);
      final raw = DeviceCalendarEvent(
        localEventId: '13',
        calendarId: '2',
        syncId: '77f4207feadc4c6da7f54e36441345a1',
        title: 'Treino de corrida',
        description: '!cor:azul !sem-alarme',
        dtStartMs: startLocal.millisecondsSinceEpoch,
        rrule: 'RRULE:FREQ=WEEKLY;BYDAY=MO,WE,FR;UNTIL=20270131T235959Z',
        colorKey: '9',
      );

      final parsed = CalendarEventParser.parse(raw, referenceToday: refToday)!;
      expect(parsed.color, TaskColor.blue);
      expect(parsed.targetDivision, DivisionType.morning);
      expect(parsed.alarmTime, isNull);
      expect(parsed.rruleSpec, isNotNull);
      expect(parsed.rruleSpec!.frequency, FrequencyType.custom);
      expect(parsed.rruleSpec!.frequencyDays, [1, 3, 5]);
      // UNTIL=2027-01-31 inclusivo -> exclusivo 2027-02-01 para BlueCadence
      expect(parsed.rruleSpec!.recurrenceEndDateExclusive, DateTime(2027, 2, 1));
    });

    test('suporta fallback de HTML do Google Calendar (<h1>yellow</h1> e checkboxes escapados)', () {
      final startLocal = DateTime(2026, 12, 29, 10, 0);
      const htmlDesc =
          '<h1>yellow</h1><p>Observação livre no HTML. \\- [ ] Subtarefa A \\- [ ] Subtarefa B</p>';

      final raw = DeviceCalendarEvent(
        localEventId: '14',
        calendarId: '2',
        syncId: 'html_fallback_1',
        title: '[AMARELA] Tarefa via Web',
        description: htmlDesc,
        dtStartMs: startLocal.millisecondsSinceEpoch,
      );

      final parsed = CalendarEventParser.parse(raw, referenceToday: refToday)!;
      expect(parsed.cleanTitle, 'Tarefa via Web');
      expect(parsed.color, TaskColor.yellow);
      expect(parsed.subtasks.length, 3);
      expect(parsed.subtasks[0].text, '📝 Observação livre no HTML.');
      expect(parsed.subtasks[1].text, 'Subtarefa A');
      expect(parsed.subtasks[2].text, 'Subtarefa B');
    });

    test('suporta fallback de payload JSON estruturado e roteamentos @fds / @inbox', () {
      final startLocal = DateTime(2026, 12, 29, 16, 0);
      const jsonDesc = '''
      {
        "version": 1,
        "type": "yellow",
        "alarm": "16:45",
        "note": "Separar ferramentas",
        "subtasks": [
          {
            "title": "Desmontar painel",
            "children": [{"title": "Guardar parafusos"}]
          }
        ]
      }
      ''';

      final raw = DeviceCalendarEvent(
        localEventId: '15',
        calendarId: '2',
        syncId: 'json_fallback_1',
        title: 'Manutenção',
        description: jsonDesc,
        dtStartMs: startLocal.millisecondsSinceEpoch,
      );

      final parsed = CalendarEventParser.parse(raw, referenceToday: refToday)!;
      expect(parsed.color, TaskColor.yellow);
      expect(parsed.alarmTime, DateTime(2026, 12, 29, 16, 45));
      expect(parsed.subtasks.length, 2);
      expect(parsed.subtasks[0].text, '📝 Separar ferramentas');
      expect(parsed.subtasks[1].text, 'Desmontar painel');
      expect(parsed.subtasks[1].miniTasks.single.text, 'Guardar parafusos');

      final fdsEvent = DeviceCalendarEvent(
        localEventId: '16',
        calendarId: '2',
        syncId: 'fds_1',
        title: 'Organizar armário',
        description: '!cor:branca @fds',
        dtStartMs: startLocal.millisecondsSinceEpoch,
      );
      final parsedFds = CalendarEventParser.parse(fdsEvent, referenceToday: refToday)!;
      expect(parsedFds.destination, CalendarImportDestination.weekend);
    });
  });
}
