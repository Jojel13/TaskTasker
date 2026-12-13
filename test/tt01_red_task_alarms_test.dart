import 'package:flutter_test/flutter_test.dart';

import 'package:task_tasker/core/services/alarm_service.dart';
import 'package:task_tasker/core/services/routine_service.dart';
import 'package:task_tasker/shared/models/enums.dart';

import 'helpers/test_env.dart';

/// Testes de caracterização do TT-01 (Alarmes individuais de tarefas vermelhas).
/// Documentam o comportamento ATUAL do código (antes da Fase 4).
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

  group('TT-01 · Caracterização de alarmes em tarefa vermelha futura', () {
    test('setTaskRed + setAlarm agenda ambos os slots (alarme individual e aviso das 8h) para a data futura', () async {
      final svc = makeService();
      final r1 = await svc.createRoutine();
      final morning = (await svc.loadDays(r1)).firstWhere((d) => d.division == DivisionType.morning);
      final task = await svc.addTask(morning.id, 'Entregar TCC');

      final futureDate = DateTime(2026, 12, 10); // Quinta-feira
      await svc.setTaskRed(task, futureDate);
      await svc.setAlarm(task, DateTime(2026, 12, 10, 15, 30));

      // Verifica que ambos os agendamentos existem para 10/12
      final scheduledForTask = env.fakeNotifs.activeScheduled.values
          .where((c) => c.payload == 'complete_task_${task.id}')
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

    test('[REPRODUZ BUG TT-01] criar rotina antes da data futura desloca alarmTime da tarefa vermelha para a data da nova rotina', () async {
      final svcDay1 = makeService();
      final r1 = await svcDay1.createRoutine();
      final morning = (await svcDay1.loadDays(r1)).firstWhere((d) => d.division == DivisionType.morning);
      final task = await svcDay1.addTask(morning.id, 'Prova final');

      final futureDate = DateTime(2026, 12, 10);
      await svcDay1.setTaskRed(task, futureDate);
      await svcDay1.setAlarm(task, DateTime(2026, 12, 10, 15, 30));

      // Dia seguinte (08/12) ainda ANTES da data agendada (10/12)
      currentNow = DateTime(2026, 12, 8, 9, 0);
      final svcDay2 = makeService();
      final r2 = await svcDay2.createRoutine();
      final r2Tasks = (await svcDay2.loadDays(r2)).expand((d) => d.tasks).toList();
      final copiedRed = r2Tasks.firstWhere((t) => t.color == TaskColor.red);

      // Data agendada (scheduledDate) é preservada...
      expect(copiedRed.scheduledDate, DateTime(2026, 12, 10));

      // ...MAS o bug em _copyTask sobrescreve alarmTime para 08/12 (hoje) em vez de 10/12!
      expect(copiedRed.alarmTime, DateTime(2026, 12, 8, 15, 30),
          reason: 'Caracterização TT-01: _copyTask deslocou alarmTime de 10/12 para 08/12.');

      // O alarme original de 10/12 15:30 foi cancelado e substituído por 08/12 15:30!
      final scheduledForCopy = env.fakeNotifs.activeScheduled.values
          .where((c) => c.payload == 'complete_task_${copiedRed.id}')
          .toList();
      expect(
        scheduledForCopy.any((c) => c.scheduledDate.day == 10 && c.scheduledDate.hour == 15),
        isFalse,
        reason: 'Caracterização TT-01: alarme original em 10/12 15:30 foi perdido ao criar rotina de 08/12.',
      );

      // Concluir cancela os agendamentos da cópia atual
      await svcDay2.completeTask(copiedRed.id);
      final afterComplete = env.fakeNotifs.activeScheduled.values
          .where((c) => c.payload == 'complete_task_${copiedRed.id}')
          .toList();
      expect(afterComplete, isEmpty);
    });
  });
}
