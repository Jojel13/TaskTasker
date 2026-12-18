import 'package:flutter_test/flutter_test.dart';
import 'package:isar/isar.dart';
import 'package:task_tasker/core/providers/core_providers.dart';
import 'package:task_tasker/core/services/alarm_reconciler.dart';
import 'package:task_tasker/core/services/alarm_service.dart';
import 'package:task_tasker/core/services/routine_service.dart';
import 'package:task_tasker/shared/models/blue_habit.dart';
import 'package:task_tasker/shared/models/enums.dart';
import 'package:task_tasker/shared/models/mini_task.dart';
import 'package:task_tasker/shared/models/routine.dart';
import 'package:task_tasker/shared/models/subtask.dart';
import 'package:task_tasker/shared/models/task.dart';
import 'package:task_tasker/shared/models/user_profile.dart';
import 'package:task_tasker/shared/models/xp_event.dart';

import 'helpers/test_env.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late TestEnv env;
  late DateTime currentNow;

  RoutineService makeSvc() => RoutineService(env.isar, clock: () => currentNow);

  setUp(() async {
    currentNow = DateTime(2026, 12, 10, 9, 0); // Quinta
    AlarmService.clock = () => currentNow;
    AlarmReconciler.clock = () => currentNow;
    env = await TestEnv.create();
  });

  tearDown(() async {
    AlarmService.clock = DateTime.now;
    AlarmReconciler.clock = DateTime.now;
    await env.dispose();
  });

  test('BUG-02a: concluir tarefa propagada no Dia 3 NÃO reescreve status histórico do Dia 1', () async {
    final svc = makeSvc();
    final r1 = await svc.createRoutine();
    final m1 = (await svc.loadDays(r1)).firstWhere((d) => d.division == DivisionType.morning);
    final t1 = await svc.addTask(m1.id, 'Entregar relatório');
    await svc.setTaskRed(t1, DateTime(2026, 12, 15));

    currentNow = DateTime(2026, 12, 11, 9, 0); // Dia 2
    final r2 = await svc.createRoutine();
    final m2 = (await svc.loadDays(r2)).firstWhere((d) => d.division == DivisionType.morning);
    final t2 = m2.tasks.firstWhere((t) => t.rootId == t1.rootId);

    await svc.completeTask(t2.id);

    final day1Snapshot = await env.isar.tasks.get(t1.id);
    expect(
      day1Snapshot!.status,
      TaskStatus.active,
      reason: 'Snapshots históricos de dias anteriores não devem ser reescritos retroativamente.',
    );
    expect((await env.isar.tasks.get(t2.id))!.status, TaskStatus.completed);
  });

  test('BUG-02b: reabrir tarefa concluída após virada de dia promove cópia ativa para hoje', () async {
    final svc = makeSvc();
    final r1 = await svc.createRoutine();
    final m1 = (await svc.loadDays(r1)).firstWhere((d) => d.division == DivisionType.morning);
    final t1 = await svc.addTask(m1.id, 'Revisar contrato');
    await svc.setTaskRed(t1, DateTime(2026, 12, 15));
    await svc.completeTask(t1.id);

    // Dia seguinte já existe sem a tarefa concluída
    currentNow = DateTime(2026, 12, 11, 9, 0);
    final r2 = await svc.createRoutine();
    final beforeTasks = (await svc.loadDays(r2)).expand((d) => d.tasks).toList();
    expect(beforeTasks.where((t) => t.rootId == t1.rootId), isEmpty);

    // Reabre a tarefa do dia anterior
    await svc.uncompleteTask(t1.id);

    final afterTasks = (await svc.loadDays(r2)).expand((d) => d.tasks).toList();
    expect(
      afterTasks.where((t) => t.rootId == t1.rootId && t.status == TaskStatus.active),
      hasLength(1),
      reason: 'Reabrir tarefa após meia-noite não pode sumir em limbo de supersededRoutineTaskIds.',
    );
  });

  test('BUG-03 & BUG-04 & BUG-05: FDS preserva cor, injeta item adicionado sábado à tarde e sincroniza subtarefas parciais', () async {
    // Sábado manhã: cria rotina com backlog vazio
    currentNow = DateTime(2026, 12, 12, 9, 0); // Sábado
    final svc = makeSvc();
    await svc.createRoutine();

    // Sábado à tarde: adiciona tarefa FDS vermelha com 2 subtarefas
    currentNow = DateTime(2026, 12, 12, 15, 0);
    final origin = await svc.addWeekendTask('Preparar seminário');
    await svc.setTaskRed(origin, DateTime(2026, 12, 14));
    await env.isar.writeTxn(() async {
      final fresh = (await env.isar.tasks.get(origin.id))!;
      fresh.subtasks = [
        Subtask()..text = 'Slides'..createdAt = currentNow..sortOrder = 0,
        Subtask()..text = 'Resumo'..createdAt = currentNow..sortOrder = 1,
      ];
      fresh.hasSubtasks = true;
      await env.isar.tasks.put(fresh);
    });

    // Domingo: deve injetar item adicionado sábado à tarde PRESERVANDO cor red!
    currentNow = DateTime(2026, 12, 13, 9, 0); // Domingo
    final rSun = await svc.createRoutine();
    final sunTasks = (await svc.loadDays(rSun)).expand((d) => d.tasks).toList();
    final sunCopy = sunTasks.where((t) => t.weekendOriginId == origin.id).toList();
    expect(sunCopy, hasLength(1), reason: 'Item FDS criado sábado à tarde deve aparecer no domingo.');
    expect(sunCopy.first.color, TaskColor.red, reason: 'Não pode sobrescrever cor red/yellow para standard.');

    // Conclui 1/2 subtarefa na cópia de domingo -> deve sincronizar progresso parcial para a origem!
    await svc.toggleSubtask(sunCopy.first.id, 0);
    final freshOrigin = (await env.isar.tasks.get(origin.id))!;
    expect(freshOrigin.subtasks[0].isCompleted, isTrue);
    expect(freshOrigin.subtasks[1].isCompleted, isFalse);
  });

  test('BUG-06: bloqueia arbitragem de cor em tarefa concluída e estorna XP de subtarefas ao deletar', () async {
    final svc = makeSvc();
    final r = await svc.createRoutine();
    final m = (await svc.loadDays(r)).firstWhere((d) => d.division == DivisionType.morning);
    final t = await svc.addTask(m.id, 'Estudo dirigido');
    await env.isar.writeTxn(() async {
      t.subtasks = [
        Subtask()
          ..text = 'Parte 1'
          ..createdAt = currentNow
          ..sortOrder = 0
          ..miniTasks = [MiniTask()..text = 'Mini 1'..sortOrder = 0],
      ];
      t.hasSubtasks = true;
      await env.isar.tasks.put(t);
    });
    await svc.setTaskRed(t, DateTime(2026, 12, 15));
    await svc.completeTask(t.id);
    // 30 (red) + 3 (subtask) + 5 (mini) = 38 XP
    expect((await env.isar.userProfiles.get(1))!.totalXP, 38);

    // Tentar limpar cor vermelha ou ciclar cor de tarefa concluída NÃO pode alterar cor
    final doneTask = (await env.isar.tasks.get(t.id))!;
    await svc.clearTaskRed(doneTask);
    await svc.cycleColor(doneTask);
    expect((await env.isar.tasks.get(t.id))!.color, TaskColor.red);

    // Deletar deve estornar exatamente os 38 XP (tarefa + subtarefa + mini-task)
    await svc.deleteTask(m.id, t.id);
    expect((await env.isar.userProfiles.get(1))!.totalXP, 0);
  });

  test('BUG-06b: undoCompletion com receipt obsoleto (version divergente) é recusado', () async {
    final svc = makeSvc();
    final r = await svc.createRoutine();
    final m = (await svc.loadDays(r)).firstWhere((d) => d.division == DivisionType.morning);
    final t = await svc.addTask(m.id, 'Tarefa rápida');

    final receipt1 = await svc.completeTask(t.id);
    expect(receipt1, isNotNull);
    await svc.uncompleteTask(t.id);
    final receipt2 = await svc.completeTask(t.id);
    expect(receipt2, isNotNull);

    // Tentar desfazer receipt1 (antigo) deve falhar sem reabrir nem mexer no XP
    final staleUndone = await svc.undoCompletion(receipt1!);
    expect(staleUndone, isFalse);
    expect((await env.isar.tasks.get(t.id))!.status, TaskStatus.completed);
    expect((await env.isar.userProfiles.get(1))!.totalXP, 10);
  });

    test('BUG-09: moveToWeekendBacklog limpa dueDate e alarmIndependent', () async {
      final svc = makeSvc();
      final r = await svc.createRoutine();
      final m = (await svc.loadDays(r)).firstWhere((d) => d.division == DivisionType.morning);
      final t = await svc.addTask(m.id, 'Limpar garagem');
      await svc.setTaskRed(t, DateTime(2026, 12, 12));
      await svc.setAlarm(t, DateTime(2026, 12, 12, 10, 0), independent: true);

      final fresh = (await env.isar.tasks.get(t.id))!;
      expect(fresh.dueDate, isNotNull);
      expect(fresh.alarmIndependent, isTrue);

      await svc.moveToWeekendBacklog(fresh.id);
      final moved = (await env.isar.tasks.get(t.id))!;
      expect(moved.isWeekendTask, isTrue);
      expect(moved.dueDate, isNull);
      expect(moved.scheduledDate, isNull);
      expect(moved.alarmIndependent, isFalse);
    });

  test('markHabitCompletedEarly credita XP 1x imediatamente e deleteRoutine + recriar não duplica', () async {
    final habit = BlueHabit()
      ..habitId = 'h-early-idemp'
      ..text = 'Meditar'
      ..frequency = FrequencyType.daily
      ..targetDivision = DivisionType.morning
      ..isActive = true
      ..createdAt = currentNow
      ..updatedAt = currentNow;
    await env.isar.writeTxn(() => env.isar.blueHabits.put(habit));

    final svc = makeSvc();
    await svc.markHabitCompletedEarly(habit.habitId);
    expect((await env.isar.userProfiles.get(1))!.totalXP, 15);

    final r = await svc.createRoutine();
    expect((await env.isar.userProfiles.get(1))!.totalXP, 15);

    // Deletar rotina e recriar hoje não pode pagar +15 XP de novo
    await svc.deleteRoutine(r.id);
    await svc.createRoutine();
    expect((await env.isar.userProfiles.get(1))!.totalXP, 15);
  });

  test('BUG-02c: XpService grava delta efetivamente aplicado após clamp max(0)', () async {
    final svc = makeSvc();
    final r = await svc.createRoutine();
    final m = (await svc.loadDays(r)).firstWhere((d) => d.division == DivisionType.morning);
    final t = await svc.addTask(m.id, 'Teste clamp');
    await svc.completeTask(t.id);
    await env.isar.writeTxn(() async {
      final p = (await env.isar.userProfiles.get(1))!;
      p.totalXP = 4;
      await env.isar.userProfiles.put(p);
    });
    currentNow = currentNow.add(const Duration(seconds: 5));
    await svc.uncompleteTask(t.id);
    final events = await env.isar.xPEvents.where().sortByEarnedAtDesc().findAll();
    expect(events.first.amount, -4);
  });
}
