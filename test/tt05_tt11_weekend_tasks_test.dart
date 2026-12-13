import 'package:flutter_test/flutter_test.dart';

import 'package:task_tasker/core/services/alarm_service.dart';
import 'package:task_tasker/core/services/routine_service.dart';
import 'package:task_tasker/shared/models/enums.dart';
import 'package:task_tasker/shared/models/task.dart';
import 'package:task_tasker/shared/models/user_profile.dart';

import 'helpers/test_env.dart';

/// Testes de regressão de TT-05, TT-11 e N-16 (Tarefas de Fim de Semana).
void main() {
  late TestEnv env;
  late DateTime currentNow;

  RoutineService makeService() => RoutineService(env.isar, clock: () => currentNow);

  setUp(() async {
    currentNow = DateTime(2026, 12, 11, 10, 0); // Sexta-feira
    AlarmService.clock = () => currentNow;
    env = await TestEnv.create();
  });

  tearDown(() async {
    AlarmService.clock = DateTime.now;
    await env.dispose();
  });

  group('TT-05, TT-11 & N-16 · Regressão de Fim de Semana', () {
    test('tarefa concluída sai imediatamente da lista ativa e preserva histórico em getCompletedWeekendTasks', () async {
      final svc = makeService();
      final weekendTask = await svc.addWeekendTask('Lavar o carro');
      await svc.completeTask(weekendTask.id);

      // Dia seguinte (sábado)
      currentNow = DateTime(2026, 12, 12, 9, 0);
      final activeBacklog = await makeService().getWeekendBacklogTasks();
      final completedHistory = await makeService().getCompletedWeekendTasks();

      expect(activeBacklog.any((t) => t.id == weekendTask.id), isFalse);
      expect(completedHistory.any((t) => t.id == weekendTask.id && t.archivedAt != null), isTrue);
    });

    test('tarefa de fim de semana não concluída no sábado PROPAGA corretamente para o domingo (N-16)', () async {
      final svcFri = makeService();
      final origin = await svcFri.addWeekendTask('Arrumar armário');

      // Sábado 12/12: tarefa injetada na rotina da manhã
      currentNow = DateTime(2026, 12, 12, 9, 0);
      final svcSat = makeService();
      final rSat = await svcSat.createRoutine();
      final satTasks = (await svcSat.loadDays(rSat)).expand((d) => d.tasks).toList();
      final injected = satTasks.where((t) => t.text == 'Arrumar armário').toList();
      expect(injected.length, 1);
      expect(injected.first.weekendOriginId, origin.id);

      // Domingo 13/12: não concluída no sábado -> PROPAGA para o domingo mantendo vínculo!
      currentNow = DateTime(2026, 12, 13, 9, 0);
      final svcSun = makeService();
      final rSun = await svcSun.createRoutine();
      final sunTasks = (await svcSun.loadDays(rSun)).expand((d) => d.tasks).toList();
      final sunCopies = sunTasks.where((t) => t.text == 'Arrumar armário').toList();
      expect(sunCopies.length, 1);
      expect(sunCopies.first.weekendOriginId, origin.id);

      // Concluir no domingo sincroniza origem e sai do backlog ativo
      await svcSun.completeTask(sunCopies.first.id);
      expect((await svcSun.getWeekendBacklogTasks()).any((t) => t.id == origin.id), isFalse);

      // Segunda-feira 14/12: não propaga
      currentNow = DateTime(2026, 12, 14, 9, 0);
      final rMon = await makeService().createRoutine();
      final monTasks = (await makeService().loadDays(rMon)).expand((d) => d.tasks).toList();
      expect(monTasks.where((t) => t.text == 'Arrumar armário'), isEmpty);
    });

    test('concluir origem na aba FDS sincroniza cópia do sábado e credita XP estritamente 1x (TT-11)', () async {
      final svcFri = makeService();
      final origin = await svcFri.addWeekendTask('Limpar varanda');

      // Sábado 12/12: injetada na rotina
      currentNow = DateTime(2026, 12, 12, 9, 0);
      final svcSat = makeService();
      final rSat = await svcSat.createRoutine();
      final satCopy = (await svcSat.loadDays(rSat))
          .expand((d) => d.tasks)
          .firstWhere((t) => t.text == 'Limpar varanda');

      // Conclui a ORIGEM na gaveta FDS (+10 XP)
      await svcSat.completeTask(origin.id);

      // A cópia na rotina de sábado já foi sincronizada como COMPLETED!
      final freshCopy = await env.isar.tasks.get(satCopy.id);
      expect(freshCopy!.status, TaskStatus.completed);

      // Tentar concluir a cópia novamente é no-op idempotente (XP permanece 10!)
      await svcSat.completeTask(satCopy.id);
      final profile = await env.isar.userProfiles.get(1);
      expect(profile!.totalXP, 10);
    });

    test('concluir a cópia de sábado sincroniza a origem e não reinjeta na segunda-feira', () async {
      final svcFri = makeService();
      final origin = await svcFri.addWeekendTask('Cortar grama');

      // Sábado 12/12
      currentNow = DateTime(2026, 12, 12, 9, 0);
      final svcSat = makeService();
      final rSat = await svcSat.createRoutine();
      final satCopy = (await svcSat.loadDays(rSat))
          .expand((d) => d.tasks)
          .firstWhere((t) => t.text == 'Cortar grama');

      await svcSat.completeTask(satCopy.id);
      final updatedOrigin = await env.isar.tasks.get(origin.id);
      expect(updatedOrigin!.status, TaskStatus.completed);
      expect(updatedOrigin.archivedAt, isNotNull);

      // Segunda-feira 14/12: não propaga
      currentNow = DateTime(2026, 12, 14, 9, 0);
      final svcMon = makeService();
      final rMon = await svcMon.createRoutine();
      final monTasks = (await svcMon.loadDays(rMon)).expand((d) => d.tasks).toList();
      expect(monTasks.where((t) => t.text == 'Cortar grama'), isEmpty);
    });

    test('dias sem abertura no fim de semana não injetam backlog na segunda-feira', () async {
      final svcFri = makeService();
      await svcFri.addWeekendTask('Organizar livros');

      currentNow = DateTime(2026, 12, 14, 9, 0);
      final svcMon = makeService();
      final rMon = await svcMon.createRoutine();
      final monTasks = (await svcMon.loadDays(rMon)).expand((d) => d.tasks).toList();
      expect(monTasks.where((t) => t.text == 'Organizar livros'), isEmpty);
    });
  });
}
