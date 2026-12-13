import 'package:flutter_test/flutter_test.dart';

import 'package:task_tasker/core/services/alarm_service.dart';
import 'package:task_tasker/core/services/routine_service.dart';
import 'package:task_tasker/shared/models/enums.dart';
import 'package:task_tasker/shared/models/task.dart';
import 'package:task_tasker/shared/models/user_profile.dart';

import 'helpers/test_env.dart';

/// Testes de caracterização dos itens TT-05 e TT-11 (Tarefas de Fim de Semana).
/// Documentam o comportamento ATUAL do código (antes da Fase 6).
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

  group('TT-05 & TT-11 · Caracterização do backlog e propagação de Fim de Semana', () {
    test('[REPRODUZ TT-05] tarefa concluída no backlog permanece na lista retornada por getWeekendBacklogTasks', () async {
      final svc = makeService();
      final weekendTask = await svc.addWeekendTask('Lavar o carro');
      await svc.completeTask(weekendTask.id);

      // Dia seguinte (sábado)
      currentNow = DateTime(2026, 12, 12, 9, 0);
      final backlog = await makeService().getWeekendBacklogTasks();

      // Caracterização TT-05: getWeekendBacklogTasks não filtra concluídas
      expect(backlog.any((t) => t.id == weekendTask.id && t.status == TaskStatus.completed), isTrue);
    });

    test('[REPRODUZ BUG SÁB→DOM] tarefa de fim de semana não concluída no sábado NÃO propaga para o domingo', () async {
      final svcFri = makeService();
      await svcFri.addWeekendTask('Arrumar armário');

      // Sábado 12/12: tarefa é injetada na rotina da manhã
      currentNow = DateTime(2026, 12, 12, 9, 0);
      final svcSat = makeService();
      final rSat = await svcSat.createRoutine();
      final satTasks = (await svcSat.loadDays(rSat)).expand((d) => d.tasks).toList();
      final injected = satTasks.where((t) => t.text == 'Arrumar armário').toList();
      expect(injected.length, 1);
      // Causa raiz: _copyTask definiu isWeekendTask = false (manteve apenas weekendOriginId)
      expect(injected.first.isWeekendTask, isFalse);
      expect(injected.first.weekendOriginId, isNotNull);

      // Domingo 13/12: não concluída no sábado -> deveria propagar, mas SOME!
      currentNow = DateTime(2026, 12, 13, 9, 0);
      final svcSun = makeService();
      final rSun = await svcSun.createRoutine();
      final sunTasks = (await svcSun.loadDays(rSun)).expand((d) => d.tasks).toList();
      expect(
        sunTasks.where((t) => t.text == 'Arrumar armário'),
        isEmpty,
        reason: 'Caracterização: cópia de sábado tem isWeekendTask=false, impedindo propagação para domingo.',
      );
    });

    test('[REPRODUZ TT-11 XP DUPLICADO] concluir origem na aba FDS não sincroniza cópia do sábado e permite XP duplo', () async {
      final svcFri = makeService();
      final origin = await svcFri.addWeekendTask('Limpar varanda');

      // Sábado 12/12: injetada na rotina
      currentNow = DateTime(2026, 12, 12, 9, 0);
      final svcSat = makeService();
      final rSat = await svcSat.createRoutine();
      final satCopy = (await svcSat.loadDays(rSat))
          .expand((d) => d.tasks)
          .firstWhere((t) => t.text == 'Limpar varanda');

      // Usuário conclui a ORIGEM na gaveta FDS (+10 XP)
      await svcSat.completeTask(origin.id);

      // A cópia na rotina de sábado continua ACTIVE!
      final freshCopy = await env.isar.tasks.get(satCopy.id);
      expect(freshCopy!.status, TaskStatus.active);

      // Usuário conclui também a cópia na rotina (+10 XP novamente -> 20 XP pela mesma obrigação!)
      await svcSat.completeTask(satCopy.id);
      final profile = await env.isar.userProfiles.get(1);
      expect(profile!.totalXP, 20,
          reason: 'Caracterização TT-11: concluir origem e cópia gera XP duplicado.');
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

      // Pula sábado e domingo; abre na segunda 14/12
      currentNow = DateTime(2026, 12, 14, 9, 0);
      final svcMon = makeService();
      final rMon = await svcMon.createRoutine();
      final monTasks = (await svcMon.loadDays(rMon)).expand((d) => d.tasks).toList();
      expect(monTasks.where((t) => t.text == 'Organizar livros'), isEmpty);
    });
  });
}
