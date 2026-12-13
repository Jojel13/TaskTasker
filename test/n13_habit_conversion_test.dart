import 'package:flutter_test/flutter_test.dart';
import 'package:isar/isar.dart';

import 'package:task_tasker/core/services/alarm_service.dart';
import 'package:task_tasker/core/services/routine_service.dart';
import 'package:task_tasker/shared/models/blue_habit.dart';
import 'package:task_tasker/shared/models/enums.dart';
import 'package:task_tasker/shared/models/task.dart';

import 'helpers/test_env.dart';

void main() {
  late TestEnv env;
  late DateTime currentNow;

  RoutineService makeService() => RoutineService(env.isar, clock: () => currentNow);

  setUp(() async {
    currentNow = DateTime(2026, 12, 7, 8, 0); // Segunda
    AlarmService.clock = () => currentNow;
    env = await TestEnv.create();
  });

  tearDown(() async {
    AlarmService.clock = DateTime.now;
    await env.dispose();
  });

  group('N-13 · Sincronização em renomeação, conversão e desativação de hábitos azuis', () {
    test('renameTask em tarefa azul atualiza BlueHabit e alarmes, preservando texto histórico de dias anteriores', () async {
      final svc = makeService();
      final r1 = await svc.createRoutine();
      final m1 = (await svc.loadDays(r1)).firstWhere((d) => d.division == DivisionType.morning);
      final day1Task = await svc.addTask(m1.id, 'Treinar 20min');
      await svc.cycleColor(day1Task); // vira azul e cria BlueHabit
      await svc.setAlarm(day1Task, DateTime(2026, 12, 7, 18, 0));
      await svc.completeTask(day1Task.id);
      final habitId = day1Task.habitId!;

      // Dia 2: gera nova ocorrência e o usuário renomeia
      currentNow = DateTime(2026, 12, 8, 8, 0);
      final svc2 = makeService();
      final r2 = await svc2.createRoutine();
      final day2Task = (await svc2.loadDays(r2))
          .expand((d) => d.tasks)
          .firstWhere((t) => t.habitId == habitId);

      await svc2.renameTask(day2Task.id, 'Treinar 45min');

      // 1. BlueHabit atualizado
      final habit = await env.isar.blueHabits.filter().habitIdEqualTo(habitId).findFirst();
      expect(habit!.text, 'Treinar 45min');

      // 2. Histórico do Dia 1 preservado intacto!
      final historicalDay1 = await env.isar.tasks.get(day1Task.id);
      expect(historicalDay1!.text, 'Treinar 20min');

      // 3. Alarmes atualizados com o novo título
      final scheduledTitles = env.fakeNotifs.activeScheduled.values.map((c) => c.title).toList();
      expect(scheduledTitles.every((t) => t!.contains('Treinar 45min')), isTrue);

      // 4. Dia 3 nasce com o novo nome
      currentNow = DateTime(2026, 12, 9, 8, 0);
      final r3 = await makeService().createRoutine();
      final day3Task = (await makeService().loadDays(r3))
          .expand((d) => d.tasks)
          .firstWhere((t) => t.habitId == habitId);
      expect(day3Task.text, 'Treinar 45min');
    });

    test('setTaskRed em tarefa azul desativa BlueHabit, cancela alarmes de hábito e impede geração futura', () async {
      final svc = makeService();
      final r1 = await svc.createRoutine();
      final m1 = (await svc.loadDays(r1)).firstWhere((d) => d.division == DivisionType.morning);
      final task = await svc.addTask(m1.id, 'Revisar contrato');
      await svc.cycleColor(task); // azul
      await svc.setAlarm(task, DateTime(2026, 12, 7, 14, 0));
      final oldHabitId = task.habitId!;

      // Converte em vermelha para 12/12
      await svc.setTaskRed(task, DateTime(2026, 12, 12));

      final habit = await env.isar.blueHabits.filter().habitIdEqualTo(oldHabitId).findFirst();
      expect(habit!.isActive, isFalse);
      expect(task.color, TaskColor.red);
      expect(task.habitId, isNull);

      // Nenhum alarme de hábito deve restar ativo
      expect(
        env.fakeNotifs.activeScheduled.values.where((c) => c.payload == AlarmService.habitPayload(oldHabitId)),
        isEmpty,
      );

      // Dia seguinte: propaga apenas a vermelha, sem clonar hábito azul fantasma
      currentNow = DateTime(2026, 12, 8, 8, 0);
      final r2 = await makeService().createRoutine();
      final r2Tasks = (await makeService().loadDays(r2)).expand((d) => d.tasks).toList();
      expect(r2Tasks.where((t) => t.color == TaskColor.blue), isEmpty);
      expect(r2Tasks.where((t) => t.color == TaskColor.red && t.text == 'Revisar contrato').length, 1);
    });

    test('moveToWeekendBacklog em tarefa azul desativa BlueHabit, cancela alarmes e move limpa ao backlog FDS', () async {
      final svc = makeService();
      final r1 = await svc.createRoutine();
      final m1 = (await svc.loadDays(r1)).firstWhere((d) => d.division == DivisionType.morning);
      final task = await svc.addTask(m1.id, 'Arrumar garagem');
      await svc.cycleColor(task); // azul
      await svc.setAlarm(task, DateTime(2026, 12, 7, 16, 0));
      final oldHabitId = task.habitId!;

      await svc.moveToWeekendBacklog(task.id);

      final habit = await env.isar.blueHabits.filter().habitIdEqualTo(oldHabitId).findFirst();
      expect(habit!.isActive, isFalse);

      final backlog = await svc.getWeekendBacklogTasks();
      expect(backlog.length, 1);
      expect(backlog.first.id, task.id);
      expect(backlog.first.color, TaskColor.standard);
      expect(backlog.first.habitId, isNull);
      expect(env.fakeNotifs.activeScheduled, isEmpty);

      // Dia seguinte (terça): não renasce como hábito azul
      currentNow = DateTime(2026, 12, 8, 8, 0);
      final r2 = await makeService().createRoutine();
      final r2Tasks = (await makeService().loadDays(r2)).expand((d) => d.tasks).toList();
      expect(r2Tasks, isEmpty);
    });

    test('terminateBlueHabitFromToday preserva ocorrência concluída no passado e encerra geração/alarmes futuros', () async {
      final svc = makeService();
      final r1 = await svc.createRoutine();
      final m1 = (await svc.loadDays(r1)).firstWhere((d) => d.division == DivisionType.morning);
      final day1Task = await svc.addTask(m1.id, 'Caminhar');
      await svc.cycleColor(day1Task);
      await svc.setAlarm(day1Task, DateTime(2026, 12, 7, 17, 0));
      await svc.completeTask(day1Task.id);
      final habitId = day1Task.habitId!;

      // Dia 2: ocorrência ativa; usuário encerra o hábito permanentemente
      currentNow = DateTime(2026, 12, 8, 8, 0);
      final svc2 = makeService();
      final r2 = await svc2.createRoutine();
      await svc2.terminateBlueHabitFromToday(habitId);

      // Dia 1 concluído continua intacto no histórico
      final past = await env.isar.tasks.get(day1Task.id);
      expect(past, isNotNull);
      expect(past!.status, TaskStatus.completed);

      // Dia 2 pendente foi removido e todos os alarmes cancelados
      final r2Tasks = (await svc2.loadDays(r2)).expand((d) => d.tasks).toList();
      expect(r2Tasks.where((t) => t.habitId == habitId), isEmpty);
      expect(env.fakeNotifs.activeScheduled, isEmpty);

      // Dia 3 não gera nada
      currentNow = DateTime(2026, 12, 9, 8, 0);
      final r3 = await makeService().createRoutine();
      expect((await makeService().loadDays(r3)).expand((d) => d.tasks), isEmpty);
    });
  });
}
