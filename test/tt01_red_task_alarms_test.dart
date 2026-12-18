import 'package:flutter_test/flutter_test.dart';

import 'package:task_tasker/core/services/alarm_service.dart';
import 'package:task_tasker/core/services/routine_service.dart';
import 'package:task_tasker/shared/models/enums.dart';

import 'helpers/test_env.dart';

/// Testes de regressão do TT-01 (Alarmes individuais de tarefas vermelhas futuras).
void main() {
  late TestEnv env;
  late DateTime currentNow;

  RoutineService makeService() => RoutineService(env.isar, clock: () => currentNow);

  setUp(() async {
    currentNow = DateTime(2026, 12, 7, 8, 0); // Segunda-feira
    AlarmService.clock = () => currentNow;
    env = await TestEnv.create();
  });

  tearDown(() async {
    AlarmService.clock = DateTime.now;
    await env.dispose();
  });

  group('TT-01 · Regressão de alarmes em tarefa vermelha futura', () {
    test('setTaskRed + setAlarm agenda ambos os slots (alarme individual e aviso das 8h) para a data futura', () async {
      final svc = makeService();
      final r1 = await svc.createRoutine();
      final morning = (await svc.loadDays(r1)).firstWhere((d) => d.division == DivisionType.morning);
      final task = await svc.addTask(morning.id, 'Entregar TCC');

      final futureDate = DateTime(2026, 12, 10); // Quinta-feira
      await svc.setTaskRed(task, futureDate);
      await svc.setAlarm(task, DateTime(2026, 12, 10, 15, 30));

      final scheduledForTask = env.fakeNotifs.activeScheduled.values
          .where((c) =>
              c.payload == 'complete_task_${task.id}' ||
              c.payload == 'red_notice_${task.id}')
          .toList();
      expect(scheduledForTask.length, 2);
      expect(
        scheduledForTask.any((c) => c.scheduledDate.day == 10 && c.scheduledDate.hour == 15 && c.scheduledDate.minute == 30),
        isTrue,
      );
      expect(
        scheduledForTask.any((c) => c.scheduledDate.day == 10 && c.scheduledDate.hour == 8 && c.scheduledDate.minute == 0),
        isTrue,
      );
    });

    test('criar múltiplas rotinas antes da data futura PRESERVA alarmTime, dueDate, rootId e agendamento', () async {
      final svcDay1 = makeService();
      final r1 = await svcDay1.createRoutine();
      final morning = (await svcDay1.loadDays(r1)).firstWhere((d) => d.division == DivisionType.morning);
      final task = await svcDay1.addTask(morning.id, 'Prova final');
      final originalRootId = task.rootId;

      final futureDate = DateTime(2026, 12, 10);
      await svcDay1.setTaskRed(task, futureDate);
      await svcDay1.setAlarm(task, DateTime(2026, 12, 10, 15, 30));

      // Dia 2 (08/12) e Dia 3 (09/12) — ambos ANTES de 10/12
      currentNow = DateTime(2026, 12, 8, 9, 0);
      await makeService().createRoutine();

      currentNow = DateTime(2026, 12, 9, 9, 0);
      final svcDay3 = makeService();
      final r3 = await svcDay3.createRoutine();
      final r3Tasks = (await svcDay3.loadDays(r3)).expand((d) => d.tasks).toList();
      final copiedRed = r3Tasks.firstWhere((t) => t.color == TaskColor.red);

      // Identidade lógica, prazo e horário futuro exato permanecem intactos!
      expect(copiedRed.rootId, originalRootId);
      expect(copiedRed.scheduledDate, DateTime(2026, 12, 10));
      expect(copiedRed.dueDate, DateTime(2026, 12, 10));
      expect(copiedRed.alarmTime, DateTime(2026, 12, 10, 15, 30));
      expect(copiedRed.alarmIndependent, isTrue);

      // Apenas a cópia vigente tem o alarme futuro agendado (zero duplicatas!)
      final allFutureAlarms = env.fakeNotifs.activeScheduled.values
          .where((c) => c.scheduledDate.day == 10 && c.scheduledDate.hour == 15 && c.scheduledDate.minute == 30)
          .toList();
      expect(allFutureAlarms.length, 1);
      expect(allFutureAlarms.first.payload, 'complete_task_${copiedRed.id}');

      // Concluir cancela os agendamentos associados
      await svcDay3.completeTask(copiedRed.id);
      final afterComplete = env.fakeNotifs.activeScheduled.values
          .where((c) => c.payload == 'complete_task_${copiedRed.id}')
          .toList();
      expect(afterComplete, isEmpty);
    });
  });
}
