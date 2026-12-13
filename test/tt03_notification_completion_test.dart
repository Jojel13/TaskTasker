import 'package:flutter_test/flutter_test.dart';

import 'package:task_tasker/core/services/alarm_service.dart';
import 'package:task_tasker/core/services/routine_service.dart';
import 'package:task_tasker/shared/models/blue_habit.dart';
import 'package:task_tasker/shared/models/enums.dart';
import 'package:task_tasker/shared/models/task.dart';
import 'package:task_tasker/shared/models/user_profile.dart';

import 'helpers/test_env.dart';

/// Testes de lógica para TT-03 (fluxo de conclusão disparado por ação de notificação).
/// NOTA: Estes testes validam APENAS a lógica de serviço/banco/alarmes no isolate de teste;
/// o comportamento em background isolate Android (DartPluginRegistrant, Doze, Samsung One UI)
/// NÃO é validado por testes unitários e exige validação em dispositivo físico.
void main() {
  late TestEnv env;
  late DateTime currentNow;

  RoutineService makeService() => RoutineService(env.isar, clock: () => currentNow);

  setUp(() async {
    currentNow = DateTime(2026, 12, 7, 8, 0);
    AlarmService.clock = () => currentNow;
    env = await TestEnv.create();
  });

  tearDown(() async {
    AlarmService.clock = DateTime.now;
    await env.dispose();
  });

  group('TT-03 · Lógica de conclusão via payload de notificação', () {
    test('payload complete_task_<id> conclui a tarefa, cancela alarmes e credita XP 1x', () async {
      final svc = makeService();
      final r = await svc.createRoutine();
      final morning = (await svc.loadDays(r)).firstWhere((d) => d.division == DivisionType.morning);
      final task = await svc.addTask(morning.id, 'Pagar boleto');
      await svc.setAlarm(task, DateTime(2026, 12, 7, 11, 0), repeat: true);

      // 3 slots (0, 1, 2) agendados
      expect(
        env.fakeNotifs.activeScheduled.values.where((c) => c.payload == 'complete_task_${task.id}').length,
        3,
      );

      // Simula o dispatch interno de notificationTapBackground para payload 'complete_task_<id>'
      final payload = 'complete_task_${task.id}';
      final parsedId = int.tryParse(payload.replaceFirst('complete_task_', ''));
      expect(parsedId, task.id);

      await svc.completeTask(parsedId!);

      final fresh = await env.isar.tasks.get(task.id);
      final profile = await env.isar.userProfiles.get(1);
      expect(fresh!.status, TaskStatus.completed);
      expect(profile!.totalXP, 10);
      expect(
        env.fakeNotifs.activeScheduled.values.where((c) => c.payload == 'complete_task_${task.id}'),
        isEmpty,
      );
    });

    test('payload habit_alarm_<habitId> sem rotina cria a rotina de hoje e conclui a ocorrência', () async {
      final habit = BlueHabit()
        ..habitId = 'habit-notif-1'
        ..text = 'Alongar'
        ..frequency = FrequencyType.daily
        ..targetDivision = DivisionType.morning
        ..alarmTime = DateTime(2026, 12, 7, 9, 0)
        ..isActive = true;
      await env.isar.writeTxn(() => env.isar.blueHabits.put(habit));

      final svc = makeService();
      expect(await svc.findTodayRoutine(), isNull);

      // Mesmo fluxo executado por notificationTapBackground para 'habit_alarm_<id>'
      final resolved = await svc.resolveHabitTaskForToday('habit-notif-1', createIfMissing: true);
      expect(resolved, isNotNull);
      await svc.completeTask(resolved!.id);

      final fresh = await env.isar.tasks.get(resolved.id);
      final profile = await env.isar.userProfiles.get(1);
      expect(fresh!.status, TaskStatus.completed);
      expect(profile!.totalXP, 15);
    });
  });
}
