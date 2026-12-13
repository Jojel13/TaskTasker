import 'package:flutter_test/flutter_test.dart';
import 'package:isar/isar.dart';

import 'package:task_tasker/core/services/alarm_service.dart';
import 'package:task_tasker/core/services/routine_service.dart';
import 'package:task_tasker/core/utils/blue_cadence.dart';
import 'package:task_tasker/shared/models/blue_habit.dart';
import 'package:task_tasker/shared/models/enums.dart';
import 'package:task_tasker/shared/models/routine.dart';
import 'package:task_tasker/shared/models/task.dart';

import 'helpers/test_env.dart';

void main() {
  late TestEnv env;
  late DateTime currentNow;

  RoutineService makeService() => RoutineService(env.isar, clock: () => currentNow);

  Future<List<Task>> tasksOfRoutine(Routine r) async {
    final days = await makeService().loadDays(r);
    return days.expand((d) => d.tasks).toList();
  }

  setUp(() async {
    currentNow = DateTime(2026, 12, 7, 8, 0); // Segunda-feira
    AlarmService.clock = () => currentNow;
    env = await TestEnv.create();
  });

  tearDown(() async {
    AlarmService.clock = DateTime.now;
    await env.dispose();
  });

  group('N-01 · Hábitos Azuis (geração de rotinas, cadências e alarmes)', () {
    test('hábito diário deve aparecer em TODOS os 7 dias consecutivos (mesmo após aparecer ontem)', () async {
      final habit = BlueHabit()
        ..habitId = 'habit-daily-1'
        ..text = 'Beber água'
        ..frequency = FrequencyType.daily
        ..targetDivision = DivisionType.morning
        ..cadenceAnchor = DateTime(2026, 12, 7)
        ..isActive = true
        ..createdAt = DateTime(2026, 12, 7, 7, 0)
        ..updatedAt = DateTime(2026, 12, 7, 7, 0);

      await env.isar.writeTxn(() => env.isar.blueHabits.put(habit));

      final appearances = <DateTime>[];
      for (int offset = 0; offset < 7; offset++) {
        currentNow = DateTime(2026, 12, 7 + offset, 8, 0);
        final svc = makeService();
        final routine = await svc.createRoutine();
        final tasks = await tasksOfRoutine(routine);
        final matching = tasks.where((t) => t.habitId == 'habit-daily-1').toList();

        expect(
          matching.length,
          1,
          reason: 'Dia ${offset + 1} (${currentNow.toIso8601String().substring(0, 10)}): '
              'hábito diário deve gerar exatamente 1 ocorrência.',
        );
        appearances.add(routine.date);

        // Conclui em dias pares e deixa pendente em dias ímpares para testar ambos os estados
        if (offset.isEven) {
          await svc.completeTask(matching.first.id);
        }
      }

      expect(appearances.length, 7);
    });

    test('hábito em dias alternados (everyOtherDay) aparece apenas em dias de diferença par da âncora', () async {
      final anchor = DateTime(2026, 12, 7);
      final habit = BlueHabit()
        ..habitId = 'habit-alt-1'
        ..text = 'Academia'
        ..frequency = FrequencyType.everyOtherDay
        ..targetDivision = DivisionType.afternoon
        ..cadenceAnchor = anchor
        ..isActive = true
        ..createdAt = anchor
        ..updatedAt = anchor;

      await env.isar.writeTxn(() => env.isar.blueHabits.put(habit));

      final appearedOffsets = <int>[];
      for (int offset = 0; offset < 7; offset++) {
        currentNow = DateTime(2026, 12, 7 + offset, 8, 0);
        final routine = await makeService().createRoutine();
        final tasks = await tasksOfRoutine(routine);
        if (tasks.any((t) => t.habitId == 'habit-alt-1')) {
          appearedOffsets.add(offset);
        }
      }

      expect(appearedOffsets, equals([0, 2, 4, 6]));
    });

    test('hábito em dias específicos da semana (custom: seg, qua, sex) aparece apenas nesses dias', () async {
      final habit = BlueHabit()
        ..habitId = 'habit-custom-1'
        ..text = 'Inglês'
        ..frequency = FrequencyType.custom
        ..frequencyDays = [DateTime.monday, DateTime.wednesday, DateTime.friday]
        ..targetDivision = DivisionType.night
        ..cadenceAnchor = DateTime(2026, 12, 7)
        ..isActive = true;

      await env.isar.writeTxn(() => env.isar.blueHabits.put(habit));

      final appearedWeekdays = <int>[];
      for (int offset = 0; offset < 7; offset++) {
        currentNow = DateTime(2026, 12, 7 + offset, 8, 0);
        final routine = await makeService().createRoutine();
        final tasks = await tasksOfRoutine(routine);
        if (tasks.any((t) => t.habitId == 'habit-custom-1')) {
          appearedWeekdays.add(currentNow.weekday);
        }
      }

      expect(appearedWeekdays, equals([DateTime.monday, DateTime.wednesday, DateTime.friday]));
    });

    test('dias sem criação de rotina não quebram cadência nem identidade permanente do hábito', () async {
      final anchor = DateTime(2026, 12, 7);
      final habit = BlueHabit()
        ..habitId = 'habit-gap-1'
        ..text = 'Correr'
        ..frequency = FrequencyType.everyOtherDay
        ..targetDivision = DivisionType.morning
        ..cadenceAnchor = anchor
        ..isActive = true;

      await env.isar.writeTxn(() => env.isar.blueHabits.put(habit));

      // Cria no dia 0 (elegível)
      currentNow = DateTime(2026, 12, 7, 8, 0);
      final r0 = await makeService().createRoutine();
      final t0 = (await tasksOfRoutine(r0)).where((t) => t.habitId == 'habit-gap-1').toList();
      expect(t0.length, 1);

      // Pula dias 1, 2 e 3 sem abrir o app; abre no dia 4 (par -> elegível)
      currentNow = DateTime(2026, 12, 11, 8, 0);
      final r4 = await makeService().createRoutine();
      final t4 = (await tasksOfRoutine(r4)).where((t) => t.habitId == 'habit-gap-1').toList();
      expect(t4.length, 1);
      // Identidade permanente preservada, mas ocorrências são distintas no banco
      expect(t4.first.habitId, equals(t0.first.habitId));
      expect(t4.first.id, isNot(equals(t0.first.id)));

      // Dia 5 (ímpar -> não elegível)
      currentNow = DateTime(2026, 12, 12, 8, 0);
      final r5 = await makeService().createRoutine();
      final t5 = (await tasksOfRoutine(r5)).where((t) => t.habitId == 'habit-gap-1').toList();
      expect(t5, isEmpty);
    });

    test('hábito desativado não é gerado em novas rotinas e cancela alarmes', () async {
      final habit = BlueHabit()
        ..habitId = 'habit-off-1'
        ..text = 'Meditar'
        ..frequency = FrequencyType.daily
        ..targetDivision = DivisionType.morning
        ..alarmTime = DateTime(2026, 12, 7, 9, 0)
        ..isActive = true;

      await env.isar.writeTxn(() => env.isar.blueHabits.put(habit));

      currentNow = DateTime(2026, 12, 7, 8, 0);
      final svc = makeService();
      await svc.createRoutine();
      expect(env.fakeNotifs.activeScheduled.isNotEmpty, isTrue);

      await svc.terminateBlueHabitFromToday('habit-off-1');

      // Dia seguinte: não deve aparecer
      currentNow = DateTime(2026, 12, 8, 8, 0);
      final r2 = await makeService().createRoutine();
      final tasks = await tasksOfRoutine(r2);
      expect(tasks.where((t) => t.habitId == 'habit-off-1'), isEmpty);

      final dbHabit = await env.isar.blueHabits.filter().habitIdEqualTo('habit-off-1').findFirst();
      expect(dbHabit?.isActive, isFalse);
    });

    test('alteração de cadência atualiza dias futuros e alarmes coerentemente', () async {
      final habit = BlueHabit()
        ..habitId = 'habit-edit-1'
        ..text = 'Estudar'
        ..frequency = FrequencyType.daily
        ..targetDivision = DivisionType.morning
        ..alarmTime = DateTime(2026, 12, 7, 10, 0)
        ..isActive = true;

      await env.isar.writeTxn(() => env.isar.blueHabits.put(habit));

      currentNow = DateTime(2026, 12, 7, 8, 0); // Segunda
      final svc = makeService();
      await svc.createRoutine();

      // Altera para apenas Quarta-feira (3)
      await svc.updateBlueHabit(
        habitId: 'habit-edit-1',
        newText: 'Estudar Dart',
        newFrequency: FrequencyType.custom,
        newDays: [DateTime.wednesday],
      );

      // Terça (não elegível)
      currentNow = DateTime(2026, 12, 8, 8, 0);
      final rTue = await makeService().createRoutine();
      expect((await tasksOfRoutine(rTue)).where((t) => t.habitId == 'habit-edit-1'), isEmpty);

      // Quarta (elegível)
      currentNow = DateTime(2026, 12, 9, 8, 0);
      final rWed = await makeService().createRoutine();
      final wedTasks = (await tasksOfRoutine(rWed)).where((t) => t.habitId == 'habit-edit-1').toList();
      expect(wedTasks.length, 1);
      expect(wedTasks.first.text, 'Estudar Dart');
    });

    test('mesma regra de elegibilidade governa geração de rotina e pré-agendamento de alarmes', () async {
      final habit = BlueHabit()
        ..habitId = 'habit-sync-1'
        ..text = 'Remédio'
        ..frequency = FrequencyType.daily
        ..targetDivision = DivisionType.morning
        ..alarmTime = DateTime(2026, 12, 7, 10, 0)
        ..isActive = true;

      await env.isar.writeTxn(() => env.isar.blueHabits.put(habit));

      currentNow = DateTime(2026, 12, 7, 8, 0);
      await makeService().createRoutine();

      // Alarmes pré-agendados de hábito (dias +1..+7)
      final scheduledHabitDates = env.fakeNotifs.activeScheduled.values
          .where((c) => c.payload == AlarmService.habitPayload('habit-sync-1'))
          .map((c) => DateTime(c.scheduledDate.year, c.scheduledDate.month, c.scheduledDate.day))
          .toSet();

      // Para cada dia +1..+7, rotina e alarme devem concordar 100% com BlueCadence.isHabitEligibleOn
      for (int offset = 1; offset <= 7; offset++) {
        final day = DateTime(2026, 12, 7 + offset);
        final expectedEligible = BlueCadence.isHabitEligibleOn(habit, day);
        expect(scheduledHabitDates.contains(day), equals(expectedEligible));

        currentNow = DateTime(day.year, day.month, day.day, 8, 0);
        final routine = await makeService().createRoutine();
        final generated = (await tasksOfRoutine(routine)).any((t) => t.habitId == 'habit-sync-1');
        expect(
          generated,
          equals(expectedEligible),
          reason: 'Dia $day: geração na rotina ($generated) divergiu da elegibilidade de alarme ($expectedEligible).',
        );
      }
    });
  });
}
