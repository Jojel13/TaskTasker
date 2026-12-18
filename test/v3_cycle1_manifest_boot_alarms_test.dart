import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:task_tasker/core/services/alarm_reconciler.dart';
import 'package:task_tasker/core/services/alarm_service.dart';
import 'package:task_tasker/core/services/notification_service.dart';
import 'package:task_tasker/core/services/routine_service.dart';
import 'package:task_tasker/shared/models/blue_habit.dart';
import 'package:task_tasker/shared/models/enums.dart';
import 'package:task_tasker/shared/models/task.dart';
import 'package:task_tasker/shared/models/user_profile.dart';
import 'package:timezone/timezone.dart' as tz;

import 'helpers/test_env.dart';

class _StrictExactDeniedFakePlugin extends FakeAndroidNotificationsPlugin {
  bool throwOnExact = true;
  final List<AndroidScheduleMode> recordedModes = [];
  final List<bool?> recordedSilent = [];

  @override
  Future<bool?> canScheduleExactNotifications() async => !throwOnExact;

  @override
  Future<void> zonedSchedule({
    required int id,
    String? title,
    String? body,
    required tz.TZDateTime scheduledDate,
    AndroidNotificationDetails? notificationDetails,
    required AndroidScheduleMode scheduleMode,
    String? payload,
    DateTimeComponents? matchDateTimeComponents,
  }) async {
    recordedModes.add(scheduleMode);
    recordedSilent.add(notificationDetails?.silent);
    if (throwOnExact &&
        (scheduleMode == AndroidScheduleMode.exactAllowWhileIdle ||
            scheduleMode == AndroidScheduleMode.alarmClock ||
            scheduleMode == AndroidScheduleMode.exact)) {
      throw PlatformException(
        code: 'exact_alarms_not_permitted',
        message: 'Exact alarms are not permitted',
      );
    }
    await super.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduledDate,
      notificationDetails: notificationDetails,
      scheduleMode: scheduleMode,
      payload: payload,
      matchDateTimeComponents: matchDateTimeComponents,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Ciclo 1.1 — Contrato AndroidManifest.xml', () {
    test('declara ActionBroadcastReceiver, allowBackup=false, sem INTERNET e sem showWhenLocked estático', () {
      final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();

      expect(
        manifest.contains('com.dexterous.flutterlocalnotifications.ActionBroadcastReceiver'),
        isTrue,
        reason: 'Sem ActionBroadcastReceiver, botões inline (Concluir/Adiar/Silenciar) morrem no Android real.',
      );
      expect(
        manifest.contains('android:allowBackup="false"'),
        isTrue,
        reason: 'Impede backup ADB/nuvem não criptografado do banco Isar e fotos.',
      );
      expect(
        manifest.contains('android:showWhenLocked="true"'),
        isFalse,
        reason: 'showWhenLocked deve ser ativado dinamicamente apenas em AlarmRingingScreen.',
      );
      expect(
        manifest.contains('android.permission.INTERNET'),
        isFalse,
        reason: 'Build release permanece 100% offline sem permissão INTERNET.',
      );
    });
  });

  group('Ciclo 1.2 & 1.3 — IDs seguros 32-bit, Fallback inexato, Sonecas, Canais e N-15', () {
    late TestEnv env;
    late DateTime fixedNow;

    setUp(() async {
      fixedNow = DateTime(2026, 12, 18, 7, 30);
      AlarmService.clock = () => fixedNow;
      AlarmReconciler.clock = () => fixedNow;
      env = await TestEnv.create();
    });

    tearDown(() async {
      AlarmService.clock = DateTime.now;
      AlarmReconciler.clock = DateTime.now;
      await env.dispose();
    });

    test('nenhum ID de alarme, hábito ou soneca estoura Java int (id * 16 <= 2^31-1)', () async {
      const maxSafeJavaId = 2147483647 ~/ 16; // 134,217,727

      final taskHigh = Task()
        ..id = 9000000
        ..text = 'Task limite alto'
        ..color = TaskColor.red
        ..alarmTime = DateTime(2026, 12, 19, 10, 0)
        ..alarmRepeat = true;

      for (final id in [
        ...AlarmService.alarmSlotIdsForTask(taskHigh),
        AlarmService.redNoticeIdForTask(taskHigh.id),
        AlarmService.habitSnoozeId('habit-abc-123'),
        AlarmService.habitSnoozeId('habit-xyz-999'),
      ]) {
        expect(id, greaterThan(0));
        expect(
          id,
          lessThanOrEqualTo(maxSafeJavaId),
          reason: 'ID $id estoura int 32-bit quando o plugin Java calcula id * 16.',
        );
      }

      // Garante que pré-agendamento de hábito com repeat não usa 300M+
      final habit = BlueHabit()
        ..habitId = 'habit-id-overflow-check'
        ..text = 'Hidratação'
        ..frequency = FrequencyType.daily
        ..alarmTime = DateTime(2026, 12, 18, 9, 0)
        ..alarmRepeat = true
        ..isActive = true
        ..createdAt = fixedNow
        ..updatedAt = fixedNow;
      final habitIds = await AlarmService.refreshHabitAlarmsForHabit(
        habit,
        includeToday: true,
        soundEnabled: true,
      );
      expect(habitIds, isNotEmpty);
      for (final id in habitIds) {
        expect(id, lessThanOrEqualTo(maxSafeJavaId));
      }
    });

    test('BlueHabit.alarmRepeat=true agenda disparos extras +5/+10m e inclui horário no texto', () async {
      final habit = BlueHabit()
        ..habitId = 'habit-repeat-check'
        ..text = 'Remédio'
        ..frequency = FrequencyType.daily
        ..alarmTime = DateTime(2026, 12, 18, 9, 0)
        ..alarmRepeat = true
        ..isActive = true
        ..createdAt = fixedNow
        ..updatedAt = fixedNow;

      final ids = await AlarmService.refreshHabitAlarmsForHabit(
        habit,
        includeToday: true,
        soundEnabled: true,
      );

      // Hoje às 09:00 (+0, +5, +10) => 3 disparos somente para hoje
      final todayCalls = env.fakeNotifs.activeScheduled.values
          .where((c) =>
              c.payload == 'habit_alarm_habit-repeat-check' &&
              c.scheduledDate.year == 2026 &&
              c.scheduledDate.month == 12 &&
              c.scheduledDate.day == 18)
          .toList();
      expect(ids.length, greaterThanOrEqualTo(3));
      expect(todayCalls.length, 3);
      expect(todayCalls.first.details?.styleInformation, isA<BigTextStyleInformation>());
      final bigText = todayCalls.first.details!.styleInformation! as BigTextStyleInformation;
      expect(bigText.bigText, contains('09:00'));
    });

    test('action_dismiss_alarm cancela também repetições +5/+10m', () async {
      final svc = RoutineService(env.isar, clock: () => fixedNow);
      final routine = await svc.createRoutine();
      final morning = (await svc.loadDays(routine)).firstWhere((d) => d.division == DivisionType.morning);
      final task = await svc.addTask(morning.id, 'Estudar cálculo');
      await svc.setAlarm(task, DateTime(2026, 12, 18, 10, 0), repeat: true);

      final beforeCount = env.fakeNotifs.activeScheduled.values
          .where((c) => c.payload == 'complete_task_${task.id}')
          .length;
      expect(beforeCount, 3);

      await notificationTapBackground(NotificationResponse(
        notificationResponseType: NotificationResponseType.selectedNotificationAction,
        actionId: 'action_dismiss_alarm',
        id: AlarmService.alarmSlotIdsForTask(task).first,
        payload: 'complete_task_${task.id}',
      ));

      final afterCount = env.fakeNotifs.activeScheduled.values
          .where((c) => c.payload == 'complete_task_${task.id}')
          .length;
      expect(afterCount, 0, reason: 'Silenciar disparo 1/3 deve cancelar também 2/3 (+5m) e 3/3 (+10m).');
    });

    test('adiar aviso das 8h de tarefa vermelha NÃO apaga alarme individual das 14h', () async {
      final svc = RoutineService(env.isar, clock: () => fixedNow);
      final routine = await svc.createRoutine();
      final morning = (await svc.loadDays(routine)).firstWhere((d) => d.division == DivisionType.morning);
      final task = await svc.addTask(morning.id, 'Entrega TCC');
      await svc.setTaskRed(task, DateTime(2026, 12, 18));
      await svc.setAlarm(task, DateTime(2026, 12, 18, 14, 0), repeat: true);
      await AlarmReconciler.reconcile(env.isar);

      final redNoticeId = AlarmService.redNoticeIdForTask(task.id);
      final redCall = env.fakeNotifs.activeScheduled[redNoticeId];
      expect(redCall, isNotNull);

      await handleNotificationAction(
        actionId: 'action_snooze_task',
        payload: redCall!.payload!,
        notificationId: redNoticeId,
        isarOverride: env.isar,
        clock: () => fixedNow,
      );

      // Alarme das 14h (slots 0..2) deve permanecer agendado!
      for (final slotId in AlarmService.alarmSlotIdsForTask(task)) {
        expect(
          env.fakeNotifs.activeScheduled.containsKey(slotId),
          isTrue,
          reason: 'Adiar aviso das 8h não pode apagar o alarme individual das 14h.',
        );
      }
      // Soneca deve existir e aviso das 8h deve ter sido cancelado
      expect(env.fakeNotifs.activeScheduled.containsKey(redNoticeId), isFalse);
      final snoozeCalls = env.fakeNotifs.activeScheduled.values
          .where((c) => c.title?.startsWith('⏰ Soneca:') ?? false)
          .toList();
      expect(snoozeCalls, hasLength(1));

      // Reconcile subsequente deve preservar a soneca ativa enquanto a tarefa está pendente!
      await AlarmReconciler.reconcile(env.isar);
      expect(
        env.fakeNotifs.activeScheduled.values.where((c) => c.title?.startsWith('⏰ Soneca:') ?? false),
        hasLength(1),
        reason: 'AlarmReconciler não deve destruir slot 3 (soneca ativa).',
      );
    });

    test('concluir hábito azul cancela também a soneca dedicada do hábito', () async {
      final habit = BlueHabit()
        ..habitId = 'habit-snooze-cancel'
        ..text = 'Alongar'
        ..frequency = FrequencyType.daily
        ..alarmTime = DateTime(2026, 12, 18, 9, 0)
        ..isActive = true
        ..createdAt = fixedNow
        ..updatedAt = fixedNow;
      await env.isar.writeTxn(() => env.isar.blueHabits.put(habit));

      await AlarmService.scheduleHabitSnooze(
        habitId: habit.habitId,
        text: habit.text,
        minutes: 10,
      );
      expect(
        env.fakeNotifs.activeScheduled.containsKey(AlarmService.habitSnoozeId(habit.habitId)),
        isTrue,
      );

      await AlarmService.cancelHabitAlarmForDay(habit.habitId, fixedNow);
      expect(
        env.fakeNotifs.activeScheduled.containsKey(AlarmService.habitSnoozeId(habit.habitId)),
        isFalse,
        reason: 'Soneca de hábito deve ser cancelada quando o hábito do dia é concluído/cancelado.',
      );
    });

    test('reconcile concorrente (Future.wait) não cancela alarmes recém-agendados', () async {
      final svc = RoutineService(env.isar, clock: () => fixedNow);
      final routine = await svc.createRoutine();
      final morning = (await svc.loadDays(routine)).firstWhere((d) => d.division == DivisionType.morning);
      final task = await svc.addTask(morning.id, 'Reunião');
      await svc.setAlarm(task, DateTime(2026, 12, 18, 11, 0), repeat: false);

      await Future.wait([
        AlarmReconciler.reconcile(env.isar),
        AlarmReconciler.reconcile(env.isar),
        AlarmReconciler.reconcile(env.isar),
      ]);

      expect(
        env.fakeNotifs.activeScheduled.containsKey(AlarmService.alarmSlotIdsForTask(task).first),
        isTrue,
      );
    });

    test('fallback inexato quando exact_alarms_not_permitted impede falha fatal e ativa flag', () async {
      final strictFake = _StrictExactDeniedFakePlugin();
      FlutterLocalNotificationsPlatform.instance = strictFake;

      await env.isar.writeTxn(() async {
        final p = (await env.isar.userProfiles.get(1))!;
        p.planningReminderEnabled = true;
        p.planningReminderHour = 8;
        p.planningReminderMinute = 0;
        await env.isar.userProfiles.put(p);
      });

      final report = await AlarmReconciler.reconcile(env.isar);
      expect(report.scheduledPlanningReminders, greaterThan(0));
      expect(AlarmService.usingInexactFallback, isTrue);
      expect(strictFake.recordedModes, contains(AndroidScheduleMode.inexactAllowWhileIdle));
    });

    test('quietHours usa canal silencioso/silent=true para lembretes comuns e hábitos não-fullscreen', () async {
      final strictFake = _StrictExactDeniedFakePlugin()..throwOnExact = false;
      FlutterLocalNotificationsPlatform.instance = strictFake;

      await env.isar.writeTxn(() async {
        final p = (await env.isar.userProfiles.get(1))!;
        p.quietHoursEnabled = true;
        p.quietHoursStartHour = 22;
        p.quietHoursEndHour = 9;
        p.planningReminderEnabled = true;
        p.planningReminderHour = 8;
        p.planningReminderMinute = 0;
        p.planningReminderSound = true;
        await env.isar.userProfiles.put(p);

        final habit = BlueHabit()
          ..habitId = 'habit-quiet'
          ..text = 'Leitura leve'
          ..frequency = FrequencyType.daily
          ..alarmTime = DateTime(2026, 12, 18, 23, 0)
          ..alarmFullScreen = false
          ..isActive = true
          ..createdAt = fixedNow
          ..updatedAt = fixedNow;
        await env.isar.blueHabits.put(habit);
      });

      await AlarmReconciler.reconcile(env.isar);

      final planningCall = env.fakeNotifs.activeScheduled.isNotEmpty
          ? null
          : strictFake.activeScheduled[AlarmService.planningReminderBaseId + fixedNow.weekday];
      expect(planningCall, isNotNull);
      expect(planningCall!.details?.silent, isTrue);
      expect(planningCall.details?.playSound, isFalse);

      final habitQuietCalls = strictFake.activeScheduled.values
          .where((c) => c.payload == 'habit_alarm_habit-quiet')
          .toList();
      expect(habitQuietCalls, isNotEmpty);
      expect(habitQuietCalls.every((c) => c.details?.playSound == false), isTrue);
    });

    test('calculateDelayUntilNextMonday9AM evita duplo disparo em segunda 08:59:59', () {
      final monJustBefore = DateTime(2026, 12, 21, 8, 59, 59); // Segunda
      final delay = calculateDelayUntilNextMonday9AM(monJustBefore);
      expect(delay.inMinutes, greaterThan(60), reason: 'Evita disparar duas vezes com 1s de intervalo.');
    });
  });
}
