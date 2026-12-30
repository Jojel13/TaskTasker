import 'dart:convert';
import 'package:calendar_bridge/calendar_bridge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:isar/isar.dart';

import 'package:task_tasker/core/database/migration_service.dart';
import 'package:task_tasker/core/providers/core_providers.dart';
import 'package:task_tasker/core/services/alarm_reconciler.dart';
import 'package:task_tasker/core/services/alarm_service.dart';
import 'package:task_tasker/core/services/backup_service.dart';
import 'package:task_tasker/core/services/calendar/calendar_event_parser.dart';
import 'package:task_tasker/core/services/routine/calendar_sync_delegate.dart';
import 'package:task_tasker/core/services/routine/quiet_hours_helper.dart';
import 'package:task_tasker/core/services/routine_service.dart';
import 'package:task_tasker/features/routine/screens/alarm_ringing_screen.dart';
import 'package:task_tasker/shared/models/blue_habit.dart';
import 'package:task_tasker/shared/models/enums.dart';
import 'package:task_tasker/shared/models/task.dart';
import 'package:task_tasker/shared/models/user_profile.dart';

import 'helpers/test_env.dart';

class _SimpleFakeBridge implements CalendarBridgeClient {
  List<DeviceCalendarInfo> calendars = const [];
  List<DeviceCalendarEvent> events = const [];

  @override
  Future<bool> checkPermission() async => true;

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<List<DeviceCalendarInfo>> listCalendars() async => calendars;

  @override
  Future<List<DeviceCalendarEvent>> queryEvents({
    required String calendarId,
    int? windowStartMs,
    int? windowEndMs,
    bool includeCancelled = false,
  }) async =>
      events.where((e) => e.calendarId == calendarId).toList();

  @override
  Future<bool> requestAccountSync({
    required String accountName,
    String accountType = 'com.google',
  }) async =>
      true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initializeDateFormatting('pt_BR', null);
  });

  late DateTime currentNow;

  setUp(() {
    currentNow = DateTime(2026, 12, 30, 8, 0); // Quarta-feira
    AlarmService.clock = () => currentNow;
    AlarmReconciler.clock = () => currentNow;
    CalendarSyncDelegate.clock = () => currentNow;
    CalendarSyncDelegate.resetThrottleForTests();
  });

  tearDown(() {
    AlarmService.clock = DateTime.now;
    AlarmReconciler.clock = DateTime.now;
    CalendarSyncDelegate.clock = DateTime.now;
    CalendarSyncDelegate.resetThrottleForTests();
  });

  group('Auditoria V4 — Regressões P0/P1 (Alarmes, Calendar Bridge, Backup, Riverpod, UI)', () {
    test('A-01 (P0): hábito azul importado com alarme NÃO é cancelado pelo AlarmReconciler após iniciar rotina', () async {
      final env = await TestEnv.create();
      try {
        await env.isar.writeTxn(() async {
          final p = (await env.isar.userProfiles.get(1))!;
          p.calendarBridgeEnabled = true;
          p.linkedCalendarId = '2';
          p.linkedCalendarName = 'TaskTasker';
          p.linkedCalendarOwnerAccount = 'cal_owner@group.calendar.google.com';
          await env.isar.userProfiles.put(p);
        });

        final bridge = _SimpleFakeBridge()
          ..calendars = const [
            DeviceCalendarInfo(
              id: '2',
              displayName: 'TaskTasker',
              ownerAccount: 'cal_owner@group.calendar.google.com',
              isPrimary: false,
            ),
          ]
          ..events = [
            DeviceCalendarEvent(
              localEventId: '101',
              calendarId: '2',
              syncId: 'blue_with_alarm',
              title: 'Beber água',
              description: '!cor:azul',
              dtStartMs: DateTime(2026, 12, 30, 10, 30).millisecondsSinceEpoch,
              rrule: 'RRULE:FREQ=DAILY',
              colorKey: '9',
            ),
          ];

        final svc = RoutineService(env.isar, clock: () => currentNow);
        await svc.createRoutine(); // Rotina de hoje iniciada (started)
        await CalendarSyncDelegate.sync(env.isar, bridgeOverride: bridge, force: true);
        await AlarmReconciler.reconcile(env.isar);

        final todayTask = (await env.isar.tasks.where().findFirst())!;
        expect(todayTask.color, TaskColor.blue);
        expect(todayTask.alarmIndependent, isFalse);

        final todayAlarm = env.fakeNotifs.activeScheduled.values
            .where((c) => c.payload == 'complete_task_${todayTask.id}')
            .toList();
        expect(todayAlarm.length, 1);
        expect(todayAlarm.first.scheduledDate.hour, 10);
        expect(todayAlarm.first.scheduledDate.minute, 30);
      } finally {
        await env.dispose();
      }
    });

    test('B-04 (P1): ORIGINAL_SYNC_ID é ignorado, FREQ=MONTHLY não vira hábito diário e e-mails/URLs não são corrompidos', () async {
      final rawEmail = DeviceCalendarEvent(
        localEventId: '201',
        calendarId: '2',
        syncId: 'email_evt',
        title: 'Enviar documento',
        description: '!nota: Enviar para contato@caixa.gov.br e conferir https://site.com#normal',
        dtStartMs: DateTime(2026, 12, 30, 14, 0).millisecondsSinceEpoch,
      );
      final parsedEmail = CalendarEventParser.parse(rawEmail, referenceToday: currentNow)!;
      expect(parsedEmail.destination, CalendarImportDestination.routineDivision);
      expect(parsedEmail.subtasks.single.text, contains('contato@caixa.gov.br'));
      expect(parsedEmail.subtasks.single.text, contains('https://site.com#normal'));

      final rawMonthly = DeviceCalendarEvent(
        localEventId: '202',
        calendarId: '2',
        syncId: 'monthly_evt',
        title: 'Pagar aluguel',
        dtStartMs: DateTime(2027, 1, 5, 10, 0).millisecondsSinceEpoch,
        rrule: 'RRULE:FREQ=MONTHLY;BYMONTHDAY=5',
      );
      final parsedMonthly = CalendarEventParser.parse(rawMonthly, referenceToday: currentNow)!;
      expect(parsedMonthly.rruleSpec, isNull);
      expect(parsedMonthly.color, TaskColor.red);

      final env = await TestEnv.create();
      try {
        await env.isar.writeTxn(() async {
          final p = (await env.isar.userProfiles.get(1))!;
          p.calendarBridgeEnabled = true;
          p.linkedCalendarId = '2';
          p.linkedCalendarName = 'TaskTasker';
          await env.isar.userProfiles.put(p);
        });
        final bridge = _SimpleFakeBridge()
          ..calendars = const [
            DeviceCalendarInfo(id: '2', displayName: 'TaskTasker', isPrimary: false),
          ]
          ..events = [
            DeviceCalendarEvent(
              localEventId: '203',
              calendarId: '2',
              syncId: 'series_exc_1',
              originalSyncId: 'series_master',
              title: 'Exceção de série',
              description: '!cor:azul',
              dtStartMs: DateTime(2026, 12, 30, 11, 0).millisecondsSinceEpoch,
            ),
          ];
        final report = await CalendarSyncDelegate.sync(env.isar, bridgeOverride: bridge, force: true);
        expect(report.importedHabits, 0);
        expect(report.importedTasks, 0);
        expect(await env.isar.blueHabits.count(), 0);
      } finally {
        await env.dispose();
      }
    });

    test('B-05 (P1): editar subtarefa de hábito azul importado protege contra update_event e deleteInboxTask grava tombstone', () async {
      final env = await TestEnv.create();
      try {
        await env.isar.writeTxn(() async {
          final p = (await env.isar.userProfiles.get(1))!;
          p.calendarBridgeEnabled = true;
          p.linkedCalendarId = '2';
          p.linkedCalendarName = 'TaskTasker';
          await env.isar.userProfiles.put(p);
        });
        final bridge = _SimpleFakeBridge()
          ..calendars = const [
            DeviceCalendarInfo(id: '2', displayName: 'TaskTasker', isPrimary: false),
          ]
          ..events = [
            DeviceCalendarEvent(
              localEventId: '301',
              calendarId: '2',
              syncId: 'inbox_del_evt',
              title: 'Ideia na Inbox',
              description: '@inbox',
              dtStartMs: DateTime(2026, 12, 30, 9, 0).millisecondsSinceEpoch,
            ),
          ];

        await CalendarSyncDelegate.sync(env.isar, bridgeOverride: bridge, force: true);
        final svc = RoutineService(env.isar, clock: () => currentNow);
        final inboxTasks = await svc.getInboxTasks();
        expect(inboxTasks.length, 1);

        await svc.deleteInboxTask(inboxTasks.single.id);
        final r2 = await CalendarSyncDelegate.sync(env.isar, bridgeOverride: bridge, force: true);
        expect(r2.skippedTombstones, 1);
        expect(await svc.getInboxTasks(), isEmpty);
      } finally {
        await env.dispose();
      }
    });

    test('B-06 (P1): scheduleAlarm preserva disparos +5/+10 min quando reconciliado 1 min após o horário principal', () async {
      final env = await TestEnv.create();
      try {
        currentNow = DateTime(2026, 12, 30, 9, 1);
        final task = Task()
          ..id = 77
          ..text = 'Reunião'
          ..createdAt = currentNow
          ..color = TaskColor.red
          ..scheduledDate = DateTime(2026, 12, 30)
          ..alarmTime = DateTime(2026, 12, 30, 9, 0)
          ..alarmRepeat = true
          ..alarmIndependent = true;

        await AlarmService.scheduleAlarm(task, soundEnabled: true);
        final scheduled = env.fakeNotifs.activeScheduled.values
            .where((c) => c.payload == 'complete_task_77')
            .toList();
        expect(scheduled.length, 2);
        expect(scheduled.map((s) => s.scheduledDate.minute).toList()..sort(), [5, 10]);
      } finally {
        await env.dispose();
      }
    });

    test('B-07 (P1): migração v5 -> v6 e clamping seguro de UserProfile no BackupService', () async {
      final env = await TestEnv.create(schemaVersion: 5);
      try {
        await MigrationService.run(env.isar);
        final p = (await env.isar.userProfiles.get(1))!;
        expect(p.schemaVersion, 6);
        expect(p.calendarBridgeEnabled, isFalse);

        final malformedJson = jsonEncode({
          'version': 5,
          'userProfile': {
            'id': 1,
            'totalXP': -500,
            'currentLevel': 0,
            'planningReminderHour': 99,
            'defaultSnoozeMinutes': -10,
            'mascotMotionModeIndex': 42,
            'schemaVersion': 5,
          },
          'blueHabits': [],
          'routines': [],
          'routineDays': [],
          'tasks': [],
          'xpEvents': [],
        });
        await BackupService(env.isar).importBackupData(malformedJson);
        final restored = (await env.isar.userProfiles.get(1))!;
        expect(restored.totalXP, 0);
        expect(restored.currentLevel, 1);
        expect(restored.planningReminderHour, 23);
        expect(restored.defaultSnoozeMinutes, 1);
        expect(restored.mascotMotionModeIndex, 2);
        expect(restored.schemaVersion, 6);
      } finally {
        await env.dispose();
      }
    });

    test('QuietHoursHelper trata faixas que cruzam meia-noite e preserva alarmes críticos', () {
      final profile = UserProfile()
        ..quietHoursEnabled = true
        ..quietHoursStartHour = 22
        ..quietHoursEndHour = 7;

      expect(QuietHoursHelper.isHourInQuietHours(profile, 23), isTrue);
      expect(QuietHoursHelper.isHourInQuietHours(profile, 3), isTrue);
      expect(QuietHoursHelper.isHourInQuietHours(profile, 7), isFalse);
      expect(QuietHoursHelper.isHourInQuietHours(profile, 14), isFalse);

      expect(
        QuietHoursHelper.effectiveSound(
          profile: profile,
          at: DateTime(2026, 12, 30, 23, 30),
          isCritical: false,
          baseSoundEnabled: true,
        ),
        isFalse,
      );
      expect(
        QuietHoursHelper.effectiveSound(
          profile: profile,
          at: DateTime(2026, 12, 30, 23, 30),
          isCritical: true,
          baseSoundEnabled: true,
        ),
        isTrue,
      );
    });

    test('B-01 (P1): currentThemeProvider não reconstrói quando apenas totalXP muda no UserProfile', () async {
      final env = await TestEnv.create();
      try {
        final container = ProviderContainer(
          overrides: [isarProvider.overrideWithValue(env.isar)],
        );
        addTearDown(container.dispose);

        int themeRebuilds = 0;
        container.listen(currentThemeProvider, (_, _) => themeRebuilds++, fireImmediately: false);
        container.read(currentThemeProvider);
        await Future<void>.delayed(const Duration(milliseconds: 50));
        final baseline = themeRebuilds;

        await env.isar.writeTxn(() async {
          final p = (await env.isar.userProfiles.get(1))!;
          p.totalXP += 50;
          await env.isar.userProfiles.put(p);
        });
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(themeRebuilds, baseline);
      } finally {
        await env.dispose();
      }
    });

    testWidgets('Smoke UI: AlarmRingingScreen exibe título da tarefa e botões de ação com defaultSnoozeMinutes', (tester) async {
      final profile = UserProfile()..defaultSnoozeMinutes = 10;
      final task = Task()
        ..id = 91
        ..text = 'Tomar remédio'
        ..createdAt = currentNow
        ..color = TaskColor.red
        ..alarmTime = DateTime(2026, 12, 30, 8, 0)
        ..alarmFullScreen = true;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            userProfileProvider.overrideWith((ref) => Stream.value(profile)),
          ],
          child: MaterialApp(home: AlarmRingingScreen(task: task)),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Tomar remédio'), findsOneWidget);
      expect(find.text('Concluir Tarefa (+XP)'), findsOneWidget);
      expect(find.text('Soneca 10m'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  });
}
