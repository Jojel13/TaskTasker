import 'package:calendar_bridge/calendar_bridge.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar/isar.dart';
import 'package:task_tasker/core/services/alarm_reconciler.dart';
import 'package:task_tasker/core/services/alarm_service.dart';
import 'package:task_tasker/core/services/backup_service.dart';
import 'package:task_tasker/core/services/image_service.dart';
import 'package:task_tasker/core/services/routine/calendar_sync_delegate.dart';
import 'package:task_tasker/core/services/routine_service.dart';
import 'package:task_tasker/shared/models/blue_habit.dart';
import 'package:task_tasker/shared/models/calendar_import_record.dart';
import 'package:task_tasker/shared/models/enums.dart';
import 'package:task_tasker/shared/models/task.dart';
import 'package:task_tasker/shared/models/user_profile.dart';

import 'helpers/test_env.dart';

class FakeCalendarBridgeClient implements CalendarBridgeClient {
  bool hasPermission = true;
  int syncRequests = 0;
  List<DeviceCalendarInfo> calendars = [];
  List<DeviceCalendarEvent> events = [];

  @override
  Future<bool> checkPermission() async => hasPermission;

  @override
  Future<bool> requestPermission() async => hasPermission;

  @override
  Future<List<DeviceCalendarInfo>> listCalendars() async => calendars;

  @override
  Future<List<DeviceCalendarEvent>> queryEvents({
    required String calendarId,
    int? windowStartMs,
    int? windowEndMs,
    bool includeCancelled = false,
  }) async {
    return events.where((e) => e.calendarId == calendarId).toList();
  }

  @override
  Future<bool> requestAccountSync({
    required String accountName,
    String accountType = 'com.google',
  }) async {
    syncRequests++;
    return true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const String globalOwner =
      '0000111122223333444455556666777788889999aaaabbbbccccddddeeeeffff@group.calendar.google.com';

  late DateTime currentNow;
  late FakeCalendarBridgeClient fakeBridge;

  setUp(() {
    currentNow = DateTime(2026, 12, 29, 8, 0); // Terça-feira
    AlarmService.clock = () => currentNow;
    AlarmReconciler.clock = () => currentNow;
    CalendarSyncDelegate.clock = () => currentNow;
    CalendarSyncDelegate.resetThrottleForTests();

    fakeBridge = FakeCalendarBridgeClient()
      ..calendars = const [
        DeviceCalendarInfo(
          id: '1',
          displayName: 'Agenda Pessoal',
          accountName: 'usuario@exemplo.com',
          ownerAccount: 'usuario@exemplo.com',
          isPrimary: true,
        ),
        DeviceCalendarInfo(
          id: '2',
          displayName: 'TaskTasker',
          accountName: 'usuario@exemplo.com',
          accountType: 'com.google',
          ownerAccount: globalOwner,
          isPrimary: false,
        ),
      ];
  });

  tearDown(() {
    AlarmService.clock = DateTime.now;
    AlarmReconciler.clock = DateTime.now;
    CalendarSyncDelegate.clock = DateTime.now;
    CalendarSyncDelegate.resetThrottleForTests();
    MethodChannelCalendarBridge.testOverride = null;
  });

  Future<void> enableSecondaryBridge(Isar isar, {String calId = '2'}) async {
    await isar.writeTxn(() async {
      final p = (await isar.userProfiles.get(1))!;
      p.calendarBridgeEnabled = true;
      p.linkedCalendarId = calId;
      p.linkedCalendarName = 'TaskTasker';
      p.linkedCalendarAccount = 'usuario@exemplo.com';
      p.linkedCalendarAccountType = 'com.google';
      p.linkedCalendarOwnerAccount = calId == '2' ? globalOwner : null;
      await isar.userProfiles.put(p);
    });
  }

  group('CalendarSyncDelegate — Roteamento, Soberania Local, Brancas Futuras e Backup v6', () {
    test('bloqueia estritamente tentativa de importar da agenda principal (isPrimary)', () async {
      final env = await TestEnv.create();
      try {
        await enableSecondaryBridge(env.isar, calId: '1');
        fakeBridge.events = [
          DeviceCalendarEvent(
            localEventId: '100',
            calendarId: '1',
            syncId: 'evt_primary',
            title: 'Compromisso pessoal',
            dtStartMs: DateTime(2026, 12, 29, 10, 0).millisecondsSinceEpoch,
          ),
        ];

        final report = await CalendarSyncDelegate.sync(
          env.isar,
          bridgeOverride: fakeBridge,
          force: true,
        );
        expect(report.primaryCalendarBlocked, isTrue);
        expect(await env.isar.tasks.count(), 0);
      } finally {
        await env.dispose();
      }
    });

    test('roteia direto para Manhã/Tarde/Noite com nota 📝, subtarefas e alarmes independentes', () async {
      final env = await TestEnv.create();
      try {
        await enableSecondaryBridge(env.isar);
        fakeBridge.events = [
          DeviceCalendarEvent(
            localEventId: '1',
            calendarId: '2',
            syncId: 'morn_1',
            title: 'Estudar Metrologia',
            description: '!cor:amarela\n\n!nota: Capítulo 4\n\n!sub: Ler resumo\n\n!mini: Páginas 10-20',
            dtStartMs: DateTime(2026, 12, 29, 9, 30).millisecondsSinceEpoch,
            colorKey: '5',
          ),
          DeviceCalendarEvent(
            localEventId: '2',
            calendarId: '2',
            syncId: 'aft_1',
            title: 'Enviar planilha',
            description: '!cor:branca !sem-alarme',
            dtStartMs: DateTime(2026, 12, 29, 14, 15).millisecondsSinceEpoch,
            colorKey: '8',
          ),
          DeviceCalendarEvent(
            localEventId: '3',
            calendarId: '2',
            syncId: 'night_red_1',
            title: 'Prova Final',
            description: '!cor:vermelha !tela-cheia !repetir',
            dtStartMs: DateTime(2027, 1, 5, 19, 0).millisecondsSinceEpoch,
            colorKey: '11',
          ),
        ];

        final report = await CalendarSyncDelegate.sync(
          env.isar,
          bridgeOverride: fakeBridge,
          force: true,
        );
        expect(report.importedTasks, 3);

        final svc = RoutineService(env.isar, clock: () => currentNow);
        final routine = (await svc.findTodayRoutine())!;
        final days = await svc.loadDays(routine);
        final morning = days.firstWhere((d) => d.division == DivisionType.morning);
        final afternoon = days.firstWhere((d) => d.division == DivisionType.afternoon);
        final night = days.firstWhere((d) => d.division == DivisionType.night);

        expect(morning.tasks.single.text, 'Estudar Metrologia');
        expect(morning.tasks.single.color, TaskColor.yellow);
        expect(morning.tasks.single.alarmIndependent, isTrue);
        expect(morning.tasks.single.subtasks.length, 2);
        expect(morning.tasks.single.subtasks[0].text, '📝 Capítulo 4');
        expect(morning.tasks.single.subtasks[1].miniTasks.single.text, 'Páginas 10-20');

        expect(afternoon.tasks.single.text, 'Enviar planilha');
        expect(afternoon.tasks.single.color, TaskColor.standard);
        expect(afternoon.tasks.single.alarmTime, isNull);

        expect(night.tasks.single.text, 'Prova Final');
        expect(night.tasks.single.color, TaskColor.red);
        expect(night.tasks.single.dueDate, DateTime(2027, 1, 5));
        expect(night.tasks.single.alarmTime, DateTime(2027, 1, 5, 19, 0));
        expect(night.tasks.single.alarmFullScreen, isTrue);
        expect(night.tasks.single.alarmRepeat, isTrue);

        // Alarmes independentes agendados mesmo com rotina em estado `prepared`!
        expect(env.fakeNotifs.activeScheduled.isNotEmpty, isTrue);
      } finally {
        await env.dispose();
      }
    });

    test('soberania local: deleteTask grava tombstone permanente e edições locais vencem update_event', () async {
      final env = await TestEnv.create();
      try {
        await enableSecondaryBridge(env.isar);
        fakeBridge.events = [
          DeviceCalendarEvent(
            localEventId: '10',
            calendarId: '2',
            syncId: 'sync_del_1',
            title: 'Tarefa para apagar',
            description: '!cor:amarela',
            dtStartMs: DateTime(2026, 12, 29, 10, 0).millisecondsSinceEpoch,
          ),
          DeviceCalendarEvent(
            localEventId: '11',
            calendarId: '2',
            syncId: 'sync_upd_1',
            title: 'Tarefa editável',
            description: '!cor:amarela\n\n!sub: Etapa 1',
            dtStartMs: DateTime(2026, 12, 29, 11, 0).millisecondsSinceEpoch,
          ),
        ];

        await CalendarSyncDelegate.sync(env.isar, bridgeOverride: fakeBridge, force: true);

        // 1. Antes de mexer localmente, um update_event no ChatGPT atualiza a tarefa intocada
        fakeBridge.events = [
          fakeBridge.events[0],
          DeviceCalendarEvent(
            localEventId: '11',
            calendarId: '2',
            syncId: 'sync_upd_1',
            title: 'Tarefa editável',
            description: '!cor:amarela\n\n!sub: Etapa 1\n\n!mini: Nova mini via GPT',
            dtStartMs: DateTime(2026, 12, 29, 15, 0).millisecondsSinceEpoch,
          ),
        ];

        final updReport = await CalendarSyncDelegate.sync(
          env.isar,
          bridgeOverride: fakeBridge,
          force: true,
        );
        expect(updReport.updatedEntities, 1);

        final svc = RoutineService(env.isar, clock: () => currentNow);
        final routine = (await svc.findTodayRoutine())!;
        final days = await svc.loadDays(routine);
        final morning = days.firstWhere((d) => d.division == DivisionType.morning);
        final afternoon = days.firstWhere((d) => d.division == DivisionType.afternoon);

        // Moveu de 11h (Manhã) para 15h (Tarde) com a nova mini-tarefa
        final movedTask = afternoon.tasks.single;
        expect(movedTask.subtasks.single.miniTasks.single.text, 'Nova mini via GPT');

        // 2. Agora o usuário APAGA a primeira tarefa e RENOMEIA a segunda no TaskTasker
        final toDelete = morning.tasks.single;
        await svc.deleteTask(morning.id, toDelete.id);
        await svc.renameTask(movedTask.id, 'Meu título local soberano');

        // 3. Mesmo o evento continuando no Google Calendar (e até mudando lá), NUNCA ressuscita nem sobrescreve!
        fakeBridge.events = [
          fakeBridge.events[0],
          DeviceCalendarEvent(
            localEventId: '11',
            calendarId: '2',
            syncId: 'sync_upd_1',
            title: 'Título remoto que deve ser ignorado',
            description: '!cor:amarela',
            dtStartMs: DateTime(2026, 12, 29, 16, 0).millisecondsSinceEpoch,
          ),
        ];

        final afterLocalReport = await CalendarSyncDelegate.sync(
          env.isar,
          bridgeOverride: fakeBridge,
          force: true,
        );
        expect(afterLocalReport.skippedTombstones, 1);
        expect(afterLocalReport.skippedLocallyModified, 1);
        expect(afterLocalReport.importedTasks, 0);

        final refreshedTask = (await env.isar.tasks.get(movedTask.id))!;
        expect(refreshedTask.text, 'Meu título local soberano');
      } finally {
        await env.dispose();
      }
    });

    test('task #branca futura fica na fila diferida com alarme seguro e só materializa no dia D (sem repetir depois)', () async {
      final env = await TestEnv.create();
      try {
        await enableSecondaryBridge(env.isar);
        fakeBridge.events = [
          DeviceCalendarEvent(
            localEventId: '20',
            calendarId: '2',
            syncId: 'future_white_1',
            title: 'Ligar para secretaria',
            description: '!cor:branca\n\n!nota: Pedir histórico carimbado',
            dtStartMs: DateTime(2026, 12, 31, 15, 0).millisecondsSinceEpoch,
            colorKey: '8',
          ),
        ];

        // Terça 29/12: não deve entrar na rotina de hoje, mas deve agendar alarme de segurança
        final r1 = await CalendarSyncDelegate.sync(
          env.isar,
          bridgeOverride: fakeBridge,
          force: true,
        );
        expect(r1.importedTasks, 0);
        expect(r1.deferredFutureWhiteTasks, 1);
        expect(await env.isar.tasks.count(), 0);
        expect(
          env.fakeNotifs.activeScheduled.keys.any((id) => id >= 125000000 && id < 128000000),
          isTrue,
        );

        // Quinta 31/12 (Dia D): materializa automaticamente na Tarde!
        currentNow = DateTime(2026, 12, 31, 8, 30);
        final svc = RoutineService(env.isar, clock: () => currentNow);
        await svc.ensureTodayRoutinePrepared();
        final r2 = await CalendarSyncDelegate.sync(
          env.isar,
          bridgeOverride: fakeBridge,
          force: true,
        );
        expect(r2.materializedDeferredTasks, 1);

        final thuRoutine = (await svc.findTodayRoutine())!;
        final thuDays = await svc.loadDays(thuRoutine);
        final thuAfternoon = thuDays.firstWhere((d) => d.division == DivisionType.afternoon);
        expect(thuAfternoon.tasks.single.text, 'Ligar para secretaria');
        expect(thuAfternoon.tasks.single.color, TaskColor.standard);
        expect(thuAfternoon.tasks.single.subtasks.single.text, '📝 Pedir histórico carimbado');
        // Alarme provisório 125M+ foi substituído pelo alarme real da Task
        expect(
          env.fakeNotifs.activeScheduled.keys.any((id) => id >= 125000000 && id < 128000000),
          isFalse,
        );

        // Sexta 01/01: mesmo não concluída na quinta, como é Task Branca NÃO se repete na sexta!
        currentNow = DateTime(2027, 1, 1, 9, 0);
        final friRoutine = await svc.ensureTodayRoutinePrepared();
        await CalendarSyncDelegate.sync(env.isar, bridgeOverride: fakeBridge, force: true);
        final friDays = await svc.loadDays(friRoutine);
        final friAllTasks = friDays.expand((d) => d.tasks).toList();
        expect(friAllTasks, isEmpty);
      } finally {
        await env.dispose();
      }
    });

    test('Evento D (RRULE seg/qua/sex criado na terça): não injeta na terça, injeta na quarta e respeita encerramento', () async {
      final env = await TestEnv.create();
      try {
        await enableSecondaryBridge(env.isar);
        fakeBridge.events = [
          DeviceCalendarEvent(
            localEventId: '30',
            calendarId: '2',
            syncId: 'habit_mowefr',
            title: 'Corrida matinal',
            description: '!cor:azul',
            dtStartMs: DateTime(2026, 12, 29, 7, 0).millisecondsSinceEpoch, // Terça
            rrule: 'RRULE:FREQ=WEEKLY;BYDAY=MO,WE,FR',
            colorKey: '9',
          ),
        ];

        // Terça 29/12: cadastra BlueHabit, mas NÃO injeta ocorrência na rotina de terça
        final rTue = await CalendarSyncDelegate.sync(
          env.isar,
          bridgeOverride: fakeBridge,
          force: true,
        );
        expect(rTue.importedHabits, 1);
        expect(await env.isar.blueHabits.count(), 1);
        expect(await env.isar.tasks.count(), 0);

        // Quarta 30/12: rotina de quarta recebe a ocorrência azul automaticamente
        currentNow = DateTime(2026, 12, 30, 7, 5);
        final svc = RoutineService(env.isar, clock: () => currentNow);
        final wedRoutine = await svc.ensureTodayRoutinePrepared();
        final wedDays = await svc.loadDays(wedRoutine);
        final wedMorning = wedDays.firstWhere((d) => d.division == DivisionType.morning);
        expect(wedMorning.tasks.single.text, 'Corrida matinal');
        expect(wedMorning.tasks.single.color, TaskColor.blue);

        // Encerrar o hábito grava tombstone e impede que o RRULE do Calendar o recrie
        final habit = (await env.isar.blueHabits.where().findFirst())!;
        await svc.terminateBlueHabitFromToday(habit.habitId);

        final rAfterEnd = await CalendarSyncDelegate.sync(
          env.isar,
          bridgeOverride: fakeBridge,
          force: true,
        );
        expect(rAfterEnd.skippedTombstones, 1);
        expect((await env.isar.blueHabits.where().findFirst())!.isActive, isFalse);
      } finally {
        await env.dispose();
      }
    });

    test('Backup v6 (.ZIP) preserva tombstones e faz rebind automático por ownerAccount sem duplicar', () async {
      final env1 = await TestEnv.create();
      final env2 = await TestEnv.create();
      final prevProvider = ImageService.supportDirProvider;
      try {
        ImageService.supportDirProvider = () async => env1.tempDir;
        await enableSecondaryBridge(env1.isar);
        fakeBridge.events = [
          DeviceCalendarEvent(
            localEventId: '40',
            calendarId: '2',
            syncId: 'portable_evt_1',
            title: 'Tarefa portátil',
            description: '!cor:amarela',
            dtStartMs: DateTime(2026, 12, 29, 10, 0).millisecondsSinceEpoch,
          ),
        ];

        await CalendarSyncDelegate.sync(env1.isar, bridgeOverride: fakeBridge, force: true);
        expect(await env1.isar.calendarImportRecords.count(), 1);

        final zipBytes = await BackupService(env1.isar).exportCompleteBackupBytes();
        ImageService.supportDirProvider = () async => env2.tempDir;
        final restoreRes = await BackupService(env2.isar).importCompleteBackupBytes(zipBytes);
        expect(restoreRes.isSuccess, isTrue);

        // Simula outro celular onde o Android atribuiu CALENDAR_ID = '99' para a mesma agenda TaskTasker
        final newPhoneBridge = FakeCalendarBridgeClient()
          ..calendars = const [
            DeviceCalendarInfo(
              id: '99',
              displayName: 'TaskTasker',
              accountName: 'usuario@exemplo.com',
              accountType: 'com.google',
              ownerAccount: globalOwner,
              isPrimary: false,
            ),
          ]
          ..events = [
            DeviceCalendarEvent(
              localEventId: '888',
              calendarId: '99',
              syncId: 'portable_evt_1',
              title: 'Tarefa portátil',
              description: '!cor:amarela',
              dtStartMs: DateTime(2026, 12, 29, 10, 0).millisecondsSinceEpoch,
            ),
          ];

        final syncOnNewPhone = await CalendarSyncDelegate.sync(
          env2.isar,
          bridgeOverride: newPhoneBridge,
          force: true,
        );
        expect(syncOnNewPhone.importedTasks, 0);
        expect(syncOnNewPhone.skippedUnchanged, 1);
        expect((await env2.isar.userProfiles.get(1))!.linkedCalendarId, '99');
      } finally {
        ImageService.supportDirProvider = prevProvider;
        await env1.dispose();
        await env2.dispose();
      }
    });
  });
}
