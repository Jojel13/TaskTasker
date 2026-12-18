import 'dart:async';
import 'dart:isolate';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:task_tasker/core/services/notification_service.dart';
import 'package:task_tasker/core/services/routine_service.dart';
import 'package:task_tasker/shared/models/enums.dart';
import 'package:task_tasker/shared/models/user_profile.dart';

import 'helpers/test_env.dart';

void _workerSendRefresh(SendPort port) {
  port.send('refresh');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late TestEnv env;
  late DateTime currentNow;

  setUp(() async {
    currentNow = DateTime(2026, 12, 18, 9, 0);
    env = await TestEnv.create();
  });

  tearDown(() async {
    unregisterNotificationRefreshPort();
    await env.dispose();
  });

  test('Isolate.spawn real entrega sinal cross-isolate via registerNotificationRefreshPort', () async {
    final completer = Completer<void>();
    void listener() {
      if (!completer.isCompleted) completer.complete();
    }

    notificationDataRefreshNotifier.addListener(listener);
    registerNotificationRefreshPort(() {});

    try {
      final port = IsolateNameServer.lookupPortByName(kNotificationRefreshPortName);
      expect(port, isNotNull);

      final before = notificationDataRefreshNotifier.value;
      await Isolate.spawn(_workerSendRefresh, port!);
      await completer.future.timeout(const Duration(seconds: 5));
      expect(notificationDataRefreshNotifier.value, greaterThan(before));
    } finally {
      notificationDataRefreshNotifier.removeListener(listener);
    }
  });

  test('TaskTreeDelegate via RoutineService adiciona, renomeia, reordena e estorna XP ao deletar subtarefa/mini-task', () async {
    final svc = RoutineService(env.isar, clock: () => currentNow);
    final r = await svc.createRoutine();
    final morning = (await svc.loadDays(r)).firstWhere((d) => d.division == DivisionType.morning);
    final task = await svc.addTask(morning.id, 'Estudo completo');

    await svc.addSubtask(task.id, 'Capítulo 1');
    await svc.addSubtask(task.id, 'Capítulo 2');
    await svc.addMiniTask(task.id, 0, 'Resumo rápido');

    var fresh = (await svc.renameSubtask(task.id, 0, 'Cap. 1 Revisado'))!;
    expect(fresh.subtasks[0].text, 'Cap. 1 Revisado');
    fresh = (await svc.renameMiniTask(task.id, 0, 0, 'Mapa mental'))!;
    expect(fresh.subtasks[0].miniTasks[0].text, 'Mapa mental');

    fresh = (await svc.reorderSubtasks(task.id, 1, 0))!;
    expect(fresh.subtasks[0].text, 'Capítulo 2');
    expect(fresh.subtasks[1].text, 'Cap. 1 Revisado');

    // Conclui mini-task (5) + auto-completa subtask 1 (3) = 8 XP
    await svc.toggleMiniTask(task.id, 1, 0);
    // Deleta subtask 1 -> deve estornar os 8 XP dentro da mesma writeTxn
    fresh = (await svc.deleteSubtask(task.id, 1))!;
    expect(fresh.subtasks, hasLength(1));
    expect(fresh.hasSubtasks, isTrue);
    expect(await env.isar.userProfiles.get(1), isNotNull);
    final profile = (await env.isar.userProfiles.get(1))!;
    expect(profile.totalXP, 0);
  });
}
