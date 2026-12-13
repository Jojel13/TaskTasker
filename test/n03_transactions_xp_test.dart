import 'package:flutter_test/flutter_test.dart';
import 'package:isar/isar.dart';

import 'package:task_tasker/core/services/alarm_service.dart';
import 'package:task_tasker/core/services/routine_service.dart';
import 'package:task_tasker/core/services/xp_service.dart';
import 'package:task_tasker/shared/models/blue_habit.dart';
import 'package:task_tasker/shared/models/enums.dart';
import 'package:task_tasker/shared/models/mini_task.dart';
import 'package:task_tasker/shared/models/subtask.dart';
import 'package:task_tasker/shared/models/task.dart';
import 'package:task_tasker/shared/models/user_profile.dart';
import 'package:task_tasker/shared/models/xp_event.dart';

import 'helpers/test_env.dart';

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

  group('N-03 · Transações, atomicidade e consistência de XP', () {
    test('conclusão antecipada de hábito azul não dispara erro de writeTxn aninhado ao criar rotina', () async {
      final habit = BlueHabit()
        ..habitId = 'habit-early-1'
        ..text = 'Tomar vitamina'
        ..frequency = FrequencyType.daily
        ..targetDivision = DivisionType.morning
        ..isActive = true
        ..createdAt = DateTime(2026, 12, 6)
        ..updatedAt = DateTime(2026, 12, 6);

      await env.isar.writeTxn(() => env.isar.blueHabits.put(habit));

      final svc = makeService();
      // Usuário conclui antecipadamente via alarme antes da rotina existir
      await svc.markHabitCompletedEarly('habit-early-1');

      // Ao criar a rotina do dia, deve funcionar sem IsarError de transação aninhada
      final routine = await svc.createRoutine();
      final days = await svc.loadDays(routine);
      final blueTasks = days.expand((d) => d.tasks).where((t) => t.habitId == 'habit-early-1').toList();

      expect(blueTasks.length, 1);
      expect(blueTasks.first.status, TaskStatus.completed);

      final profile = await env.isar.userProfiles.get(1);
      expect(profile!.totalXP, equals(XpService.xpForAction(TaskColor.blue)));
    });

    test('conclusão simples, reabertura e desfazer mantêm status e XP consistentes', () async {
      final svc = makeService();
      final routine = await svc.createRoutine();
      final morning = (await svc.loadDays(routine)).firstWhere((d) => d.division == DivisionType.morning);
      final task = await svc.addTask(morning.id, 'Ler capítulo');

      // Concluir (+10 XP)
      await svc.completeTask(task.id);
      var profile = await env.isar.userProfiles.get(1);
      var fresh = await env.isar.tasks.get(task.id);
      expect(fresh!.status, TaskStatus.completed);
      expect(profile!.totalXP, 10);

      // Reabrir / desfazer (-10 XP)
      await svc.uncompleteTask(task.id);
      profile = await env.isar.userProfiles.get(1);
      fresh = await env.isar.tasks.get(task.id);
      expect(fresh!.status, TaskStatus.active);
      expect(fresh.completedOnDate, isNull);
      expect(profile!.totalXP, 0);
    });

    test('conclusão em cascata de subtarefas e mini-tasks credita e estorna XP exato', () async {
      final svc = makeService();
      final routine = await svc.createRoutine();
      final morning = (await svc.loadDays(routine)).firstWhere((d) => d.division == DivisionType.morning);
      final task = await svc.addTask(morning.id, 'Preparar apresentação');

      task.subtasks = [
        Subtask()
          ..text = 'Slides'
          ..createdAt = currentNow
          ..miniTasks = [
            MiniTask()..text = 'Capa',
            MiniTask()..text = 'Gráficos',
          ],
        Subtask()
          ..text = 'Ensaiar'
          ..createdAt = currentNow,
      ];
      task.hasSubtasks = true;
      await env.isar.writeTxn(() => env.isar.tasks.put(task));

      // 10 (task) + 2*3 (subtasks) + 2*5 (miniTasks) = 26 XP
      await svc.completeTask(task.id);
      var profile = await env.isar.userProfiles.get(1);
      var fresh = await env.isar.tasks.get(task.id);
      expect(profile!.totalXP, 26);
      expect(fresh!.subtasks.every((s) => s.isCompleted), isTrue);
      expect(fresh.subtasks.first.miniTasks.every((m) => m.isCompleted), isTrue);

      // Desmarcar estorna exatamente os 26 XP
      await svc.uncompleteTask(task.id);
      profile = await env.isar.userProfiles.get(1);
      fresh = await env.isar.tasks.get(task.id);
      expect(profile!.totalXP, 0);
      expect(fresh!.subtasks.every((s) => !s.isCompleted), isTrue);
      expect(fresh.subtasks.first.miniTasks.every((m) => !m.isCompleted), isTrue);
    });

    test('conclusão repetida sequencial e concorrente gera XP apenas 1 vez', () async {
      final svc = makeService();
      final routine = await svc.createRoutine();
      final morning = (await svc.loadDays(routine)).firstWhere((d) => d.division == DivisionType.morning);
      final task = await svc.addTask(morning.id, 'Enviar relatório');

      // Disparo concorrente (ex.: toque na UI + ação na notificação ao mesmo tempo)
      await Future.wait([
        svc.completeTask(task.id),
        svc.completeTask(task.id),
        svc.completeTask(task.id),
      ]);

      // Repetição sequencial adicional
      await svc.completeTask(task.id);

      final profile = await env.isar.userProfiles.get(1);
      final events = await env.isar.xPEvents.where().findAll();
      final fresh = await env.isar.tasks.get(task.id);

      expect(fresh!.status, TaskStatus.completed);
      expect(profile!.totalXP, 10, reason: 'Uma conclusão lógica deve gerar XP apenas 1 vez.');
      expect(events.length, 1);
    });

    test('XP nunca fica negativo após desmarcar/deletar com saldo zero', () async {
      final xp = XpService(env.isar);
      await xp.deductXp(50, 'Estorno com saldo zero');
      final profile = await env.isar.userProfiles.get(1);
      expect(profile!.totalXP, 0);
      expect(profile.currentLevel, 1);
    });
  });
}
