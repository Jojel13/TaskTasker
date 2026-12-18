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
    currentNow = DateTime(2026, 12, 7, 8, 0); // Segunda 08:00
    AlarmService.clock = () => currentNow;
    env = await TestEnv.create();
  });

  tearDown(() async {
    AlarmService.clock = DateTime.now;
    await env.dispose();
  });

  group('N-02 · Configuração, edição e cancelamento de alarmes de BlueHabit', () {
    test('setHabitAlarm sem rotina criada persiste no BlueHabit, agenda janela (incluindo hoje) e NÃO cria Task órfã', () async {
      final habit = BlueHabit()
        ..habitId = 'h-alarm-1'
        ..text = 'Tomar água'
        ..frequency = FrequencyType.daily
        ..targetDivision = DivisionType.morning
        ..isActive = true;
      await env.isar.writeTxn(() => env.isar.blueHabits.put(habit));

      final svc = makeService();
      await svc.setHabitAlarm(
        'h-alarm-1',
        DateTime(2026, 12, 7, 10, 15),
        repeat: true,
        fullScreen: true,
      );

      // Nenhuma Task órfã foi inserida no banco!
      final allTasks = await env.isar.tasks.where().findAll();
      expect(allTasks, isEmpty, reason: 'Editar alarme de BlueHabit não pode inserir Task transitória órfã.');

      final updated = await env.isar.blueHabits.filter().habitIdEqualTo('h-alarm-1').findFirst();
      expect(updated!.alarmTime?.hour, 10);
      expect(updated.alarmTime?.minute, 15);
      expect(updated.alarmRepeat, isTrue);
      expect(updated.alarmFullScreen, isTrue);

      // Com alarmRepeat=true: 3 disparos/dia (0, +5, +10m) x (hoje + 14 dias) = 45 agendamentos
      final habitNotifs = env.fakeNotifs.activeScheduled.values
          .where((c) => c.payload == AlarmService.habitPayload('h-alarm-1'))
          .toList();
      expect(habitNotifs.length, (AlarmService.habitWindowDays + 1) * 3);
    });

    test('setHabitAlarm com rotina de hoje aberta sincroniza ocorrência ativa sem duplicar alarme de hoje', () async {
      final habit = BlueHabit()
        ..habitId = 'h-alarm-2'
        ..text = 'Meditar'
        ..frequency = FrequencyType.daily
        ..targetDivision = DivisionType.morning
        ..isActive = true;
      await env.isar.writeTxn(() => env.isar.blueHabits.put(habit));

      final svc = makeService();
      final routine = await svc.createRoutine();
      final todayTask = (await svc.loadDays(routine))
          .expand((d) => d.tasks)
          .firstWhere((t) => t.habitId == 'h-alarm-2');
      expect(todayTask.alarmTime, isNull);

      // Configura alarme pelo gerenciador azul com rotina já aberta
      await svc.setHabitAlarm(
        'h-alarm-2',
        DateTime(2026, 12, 7, 11, 0),
        repeat: false,
        fullScreen: true,
      );

      // Apenas 1 Task existe no banco (a ocorrência real da rotina)
      final allTasks = await env.isar.tasks.where().findAll();
      expect(allTasks.length, 1);
      expect(allTasks.first.id, todayTask.id);
      expect(allTasks.first.alarmTime, DateTime(2026, 12, 7, 11, 0));
      expect(allTasks.first.alarmFullScreen, isTrue);

      // Para hoje (07/12), existe APENAS o alarme da Task real (sem duplicata de habit_alarm_ para hoje!)
      final todayScheduled = env.fakeNotifs.activeScheduled.values
          .where((c) => c.scheduledDate.year == 2026 && c.scheduledDate.month == 12 && c.scheduledDate.day == 7)
          .toList();
      expect(todayScheduled.length, 1);
      expect(todayScheduled.first.payload, 'complete_task_${todayTask.id}');

      // E para os dias futuros (+1..+habitWindowDays), existem os 14 pré-agendamentos do hábito
      final futureHabitScheduled = env.fakeNotifs.activeScheduled.values
          .where((c) => c.payload == AlarmService.habitPayload('h-alarm-2'))
          .toList();
      expect(futureHabitScheduled.length, AlarmService.habitWindowDays);
    });

    test('edição e clearHabitAlarm reagendam e cancelam tanto o BlueHabit quanto a ocorrência de hoje', () async {
      final habit = BlueHabit()
        ..habitId = 'h-alarm-3'
        ..text = 'Leitura'
        ..frequency = FrequencyType.daily
        ..targetDivision = DivisionType.night
        ..alarmTime = DateTime(2026, 12, 7, 20, 0)
        ..isActive = true;
      await env.isar.writeTxn(() => env.isar.blueHabits.put(habit));

      final svc = makeService();
      final routine = await svc.createRoutine();
      var todayTask = (await svc.loadDays(routine))
          .expand((d) => d.tasks)
          .firstWhere((t) => t.habitId == 'h-alarm-3');
      expect(todayTask.alarmTime?.hour, 20);

      // Edita para 21:30
      await svc.setHabitAlarm('h-alarm-3', DateTime(2026, 12, 7, 21, 30), repeat: true, fullScreen: false);
      todayTask = (await env.isar.tasks.get(todayTask.id))!;
      expect(todayTask.alarmTime?.hour, 21);
      expect(todayTask.alarmTime?.minute, 30);
      expect(todayTask.alarmRepeat, isTrue);

      // Remove o alarme
      await svc.clearHabitAlarm('h-alarm-3');

      final updatedHabit = await env.isar.blueHabits.filter().habitIdEqualTo('h-alarm-3').findFirst();
      todayTask = (await env.isar.tasks.get(todayTask.id))!;
      expect(updatedHabit!.alarmTime, isNull);
      expect(updatedHabit.alarmRepeat, isFalse);
      expect(todayTask.alarmTime, isNull);
      expect(todayTask.alarmRepeat, isFalse);
      expect(env.fakeNotifs.activeScheduled, isEmpty);
    });
  });
}
