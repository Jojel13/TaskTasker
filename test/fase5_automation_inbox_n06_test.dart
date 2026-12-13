import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar/isar.dart';

import 'package:task_tasker/core/providers/core_providers.dart';
import 'package:task_tasker/core/services/alarm_service.dart';
import 'package:task_tasker/core/services/routine_service.dart';
import 'package:task_tasker/features/analytics/analytics_provider.dart';
import 'package:task_tasker/shared/models/enums.dart';
import 'package:task_tasker/shared/models/routine.dart';
import 'package:task_tasker/shared/models/task.dart';

import 'helpers/test_env.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late TestEnv env;
  late DateTime currentNow;

  RoutineService makeService() => RoutineService(env.isar, clock: () => currentNow);

  setUp(() async {
    currentNow = DateTime(2026, 12, 14, 8, 30);
    AlarmService.clock = () => currentNow;
    env = await TestEnv.create();
  });

  tearDown(() async {
    AlarmService.clock = DateTime.now;
    await env.dispose();
  });

  group('Fase 5 · Rotina Automática, Inbox Permanente e N-06', () {
    test('ensureTodayRoutinePrepared é idempotente, inicia em prepared e não cria rotinas retrospectivas', () async {
      final svc = makeService();
      final r1 = await svc.ensureTodayRoutinePrepared();
      final r2 = await svc.ensureTodayRoutinePrepared();

      expect(r1.id, r2.id);
      expect(r1.autoPrepared, isTrue);
      expect(r1.lifecycleState, RoutineLifecycleState.prepared);

      // Pular 4 dias sem abrir o app e abrir no dia 18/12 -> apenas 2 rotinas existem (14 e 18), sem dias fictícios!
      currentNow = DateTime(2026, 12, 18, 9, 0);
      await makeService().ensureTodayRoutinePrepared();
      final allRoutines = await env.isar.routines.where().findAll();
      expect(allRoutines.length, 2);
      expect(allRoutines.map((r) => r.date.day).toSet(), {14, 18});

      // Chamar createRoutine() explicitamente promove prepared -> started
      final started = await makeService().createRoutine();
      expect(started.lifecycleState, RoutineLifecycleState.started);
    });

    test('Inbox captura tarefas sem rotina e transfere para Hoje preservando rootId sem duplicatas', () async {
      final svc = makeService();
      final inboxTask = await svc.addInboxTask('Comprar café');
      expect(inboxTask.isInboxTask, isTrue);
      expect(inboxTask.rootId, isNotNull);

      expect((await svc.getInboxTasks()).length, 1);

      // Move para Hoje (Tarde)
      await svc.moveInboxTaskToToday(inboxTask.id, DivisionType.afternoon);
      expect(await svc.getInboxTasks(), isEmpty);

      final todayRoutine = await svc.findTodayRoutine();
      expect(todayRoutine, isNotNull);
      final afternoon = (await svc.loadDays(todayRoutine!))
          .firstWhere((d) => d.division == DivisionType.afternoon);
      expect(afternoon.tasks.length, 1);
      expect(afternoon.tasks.first.id, inboxTask.id);
      expect(afternoon.tasks.first.rootId, inboxTask.rootId);
      expect(afternoon.tasks.first.isInboxTask, isFalse);

      // Total de tasks no banco permanece exatamente 1 (zero duplicatas)
      expect(await env.isar.tasks.count(), 1);
    });

    test('N-06: tarefas em Para Amanhã não reduzem produtividade do dia nem contam como falha', () async {
      // Dia passado (ontem) com 1 tarefa concluída de Manhã e 2 pendentes em Para Amanhã
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      currentNow = DateTime(yesterday.year, yesterday.month, yesterday.day, 9, 0);
      final svc = makeService();
      final r = await svc.createRoutine();
      final days = await svc.loadDays(r);
      final morning = days.firstWhere((d) => d.division == DivisionType.morning);
      final tomorrow = days.firstWhere((d) => d.division == DivisionType.tomorrow);

      final tMorning = await svc.addTask(morning.id, 'Feita de manhã');
      await svc.completeTask(tMorning.id);
      await svc.addTask(tomorrow.id, 'Planejada para amanhã 1');
      await svc.addTask(tomorrow.id, 'Planejada para amanhã 2');

      final container = ProviderContainer(
        overrides: [
          isarProvider.overrideWithValue(env.isar),
        ],
      );
      addTearDown(container.dispose);

      final analytics = await container.read(analyticsProvider.future);
      expect(analytics.totalTasksCompleted, 1);
      expect(analytics.totalTasksFailed, 0, reason: 'N-06: tarefas em Para Amanhã não podem contar como falha do dia.');

      final heatmap = await container.read(heatmapProvider.future);
      final normYesterday = DateTime(yesterday.year, yesterday.month, yesterday.day);
      expect(heatmap[normYesterday], 4, reason: '1/1 concluída nas divisões de hoje = 100% (peso 4).');
    });
  });
}
