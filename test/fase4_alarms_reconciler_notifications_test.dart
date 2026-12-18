import 'package:flutter_test/flutter_test.dart';

import 'package:task_tasker/core/services/alarm_reconciler.dart';
import 'package:task_tasker/core/services/alarm_service.dart';
import 'package:task_tasker/core/services/notification_service.dart';
import 'package:task_tasker/core/services/routine_service.dart';
import 'package:task_tasker/shared/models/enums.dart';
import 'package:task_tasker/shared/models/routine.dart';
import 'package:task_tasker/shared/models/task.dart';
import 'package:task_tasker/shared/models/user_profile.dart';

import 'helpers/test_env.dart';

void main() {
  late TestEnv env;
  late DateTime currentNow;

  RoutineService makeService() => RoutineService(env.isar, clock: () => currentNow);

  setUp(() async {
    currentNow = DateTime(2026, 12, 14, 7, 0); // Segunda-feira 07:00
    AlarmService.clock = () => currentNow;
    AlarmReconciler.clock = () => currentNow;
    env = await TestEnv.create();
  });

  tearDown(() async {
    AlarmService.clock = DateTime.now;
    AlarmReconciler.clock = DateTime.now;
    await env.dispose();
  });

  group('Fase 4 · AlarmReconciler, TT-02, TT-03, TT-06 e N-20', () {
    test('TT-06: alarme de rotina não iniciada (prepared) NÃO dispara, mas tarefa vermelha independente SIM', () async {
      final svc = makeService();
      final r = await svc.createRoutine();
      // Simula rotina preparada automaticamente (não iniciada pelo usuário)
      await env.isar.writeTxn(() async {
        r.lifecycleState = RoutineLifecycleState.prepared;
        r.autoPrepared = true;
        await env.isar.routines.put(r);
      });

      final morning = (await svc.loadDays(r)).firstWhere((d) => d.division == DivisionType.morning);
      final routineOnlyTask = await svc.addTask(morning.id, 'Tarefa comum da rotina');
      await svc.setAlarm(routineOnlyTask, DateTime(2026, 12, 14, 10, 0), independent: false);

      final redTask = await svc.addTask(morning.id, 'Pagar boleto urgente');
      await svc.setTaskRed(redTask, DateTime(2026, 12, 14));
      await svc.setAlarm(redTask, DateTime(2026, 12, 14, 11, 0), independent: true);

      final report = await AlarmReconciler.reconcile(env.isar);
      expect(report.scheduledIndependentOrRed, 1);
      expect(report.scheduledRoutineTasks, 0);

      // Alarme da tarefa vermelha independente existe; o da tarefa de rotina não iniciada foi cancelado!
      final scheduledPayloads = env.fakeNotifs.activeScheduled.values.map((e) => e.payload).toSet();
      expect(scheduledPayloads.contains('complete_task_${redTask.id}'), isTrue);
      expect(scheduledPayloads.contains('complete_task_${routineOnlyTask.id}'), isFalse);

      // Quando o usuário INICIA a rotina, o alarme da tarefa comum passa a ser agendado
      await env.isar.writeTxn(() async {
        r.lifecycleState = RoutineLifecycleState.started;
        await env.isar.routines.put(r);
      });
      final reportStarted = await AlarmReconciler.reconcile(env.isar);
      expect(reportStarted.scheduledRoutineTasks, 1);
      expect(
        env.fakeNotifs.activeScheduled.values.any((e) => e.payload == 'complete_task_${routineOnlyTask.id}'),
        isTrue,
      );
    });

    test('TT-02: lembrete de planejamento agenda mesmo SEM rotina e pula hoje após revisão/início', () async {
      // Sem nenhuma rotina criada no banco
      final reportNoRoutine = await AlarmReconciler.reconcile(env.isar);
      expect(reportNoRoutine.scheduledPlanningReminders, 7);
      expect(
        env.fakeNotifs.activeScheduled.values.any(
          (e) => e.payload == 'open_today_routine' && e.scheduledDate.day == 14 && e.scheduledDate.hour == 8,
        ),
        isTrue,
      );

      // Usuário inicia a rotina de hoje -> lembrete de hoje é cancelado, próximos 6 dias mantidos!
      await makeService().createRoutine();
      final reportStarted = await AlarmReconciler.reconcile(env.isar);
      expect(reportStarted.scheduledPlanningReminders, 6);
      expect(
        env.fakeNotifs.activeScheduled.values.any(
          (e) => e.payload == 'open_today_routine' && e.scheduledDate.day == 14,
        ),
        isFalse,
      );
    });

    test('TT-03: ações inline Concluir, Adiar e Silenciar comportam-se corretamente e de forma idempotente', () async {
      final svc = makeService();
      final r = await svc.createRoutine();
      final morning = (await svc.loadDays(r)).firstWhere((d) => d.division == DivisionType.morning);
      final task = await svc.addTask(morning.id, 'Tomar remédio');
      await svc.setAlarm(task, DateTime(2026, 12, 14, 9, 0), repeat: true);

      // 1. Adiar (action_snooze_task): agenda soneca sem concluir a tarefa nem dar XP
      final snoozed = await handleNotificationAction(
        actionId: 'action_snooze_task',
        payload: 'complete_task_${task.id}',
        isarOverride: env.isar,
        clock: () => currentNow,
      );
      expect(snoozed, isTrue);
      expect((await env.isar.tasks.get(task.id))!.status, TaskStatus.active);
      expect((await env.isar.userProfiles.get(1))!.totalXP, 0);
      expect(
        env.fakeNotifs.activeScheduled.values.any((e) => e.title?.startsWith('⏰ Soneca:') ?? false),
        isTrue,
      );

      // 2. Concluir (action_complete_task): conclui, cancela alarmes, credita XP 1x e sinaliza UI
      final refreshBefore = notificationDataRefreshNotifier.value;
      final completed = await handleNotificationAction(
        actionId: 'action_complete_task',
        payload: 'complete_task_${task.id}',
        isarOverride: env.isar,
        clock: () => currentNow,
      );
      expect(completed, isTrue);
      expect((await env.isar.tasks.get(task.id))!.status, TaskStatus.completed);
      expect((await env.isar.userProfiles.get(1))!.totalXP, 10);
      expect(notificationDataRefreshNotifier.value, greaterThan(refreshBefore));
      expect(
        env.fakeNotifs.activeScheduled.values.where((e) => e.payload == 'complete_task_${task.id}'),
        isEmpty,
      );

      // 3. Clique duplicado em Concluir: estritamente idempotente (não reabre nem duplica XP!)
      await handleNotificationAction(
        actionId: 'action_complete_task',
        payload: 'complete_task_${task.id}',
        isarOverride: env.isar,
        clock: () => currentNow,
      );
      expect((await env.isar.tasks.get(task.id))!.status, TaskStatus.completed);
      expect((await env.isar.userProfiles.get(1))!.totalXP, 10);
    });

    test('AlarmReconciler remove alarmes órfãos preservando sonecas ativas e evita colisões (N-20)', () async {
      // Simula um alarme órfão de uma tarefa deletada (id=9999) + uma soneca ativa (slot 3 de task 50)
      final orphanTask = Task()
        ..id = 9999
        ..text = 'Tarefa deletada'
        ..color = TaskColor.standard
        ..alarmTime = DateTime(2026, 12, 14, 15, 0);
      await AlarmService.scheduleAlarm(orphanTask);

      final snoozeTask = Task()
        ..id = 50
        ..text = 'Soneca ativa'
        ..color = TaskColor.standard
        ..status = TaskStatus.active
        ..createdAt = currentNow;
      await env.isar.writeTxn(() => env.isar.tasks.put(snoozeTask));
      await AlarmService.scheduleSnooze(snoozeTask, 15);

      final report = await AlarmReconciler.reconcile(env.isar);
      expect(report.cancelledOrphans, greaterThanOrEqualTo(1));
      expect(
        env.fakeNotifs.activeScheduled.values.any((e) => e.payload == 'complete_task_9999'),
        isFalse,
      );
      // Soneca ativa preservada!
      expect(
        env.fakeNotifs.activeScheduled.values.any((e) => e.payload == 'complete_task_50'),
        isTrue,
      );
    });
  });
}
