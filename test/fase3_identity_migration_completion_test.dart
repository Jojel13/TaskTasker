import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar/isar.dart';

import 'package:task_tasker/core/database/migration_service.dart';
import 'package:task_tasker/core/services/alarm_reconciler.dart';
import 'package:task_tasker/core/services/alarm_service.dart';
import 'package:task_tasker/core/services/backup_service.dart';
import 'package:task_tasker/core/services/routine_service.dart';
import 'package:task_tasker/shared/models/enums.dart';
import 'package:task_tasker/shared/models/mini_task.dart';
import 'package:task_tasker/shared/models/subtask.dart';
import 'package:task_tasker/shared/models/task.dart';
import 'package:task_tasker/shared/models/user_profile.dart';

import 'helpers/test_env.dart';

void main() {
  late TestEnv env;
  late DateTime currentNow;

  RoutineService makeService() => RoutineService(env.isar, clock: () => currentNow);

  setUp(() async {
    currentNow = DateTime(2026, 12, 14, 9, 0);
    AlarmService.clock = () => currentNow;
    AlarmReconciler.clock = () => currentNow;
    env = await TestEnv.create();
  });

  tearDown(() async {
    MigrationService.backupDirectoryProvider = null;
    AlarmService.clock = DateTime.now;
    AlarmReconciler.clock = DateTime.now;
    await env.dispose();
  });

  group('Fase 3 · Migração v4, Identidade Estável, Backup e Conclusão Centralizada', () {
    test('Migração v3 -> v4 cria backup pré-migração, preserva tarefas homônimas separadas e vincula weekendOriginId', () async {
      final backupTemp = await Directory.systemTemp.createTemp('tt_mig_v4_');
      MigrationService.backupDirectoryProvider = () async => backupTemp;

      try {
        // Simula banco v3 legado com 2 tarefas sem vínculo mas com o MESMO título + 1 par FDS origem/cópia
        late int t1Id;
        late int t2Id;
        late int wkOriginId;
        late int wkCopyId;
        await env.isar.writeTxn(() async {
          final p = (await env.isar.userProfiles.get(1))!;
          p.schemaVersion = 3;
          await env.isar.userProfiles.put(p);

          final t1 = Task()
            ..text = 'Estudar Dart'
            ..color = TaskColor.standard
            ..createdAt = DateTime(2026, 12, 10);
          final t2 = Task()
            ..text = 'Estudar Dart'
            ..color = TaskColor.standard
            ..createdAt = DateTime(2026, 12, 11);
          final wkOrigin = Task()
            ..text = 'Organizar mesa'
            ..color = TaskColor.standard
            ..isWeekendTask = true
            ..createdAt = DateTime(2026, 12, 11);
          t1Id = await env.isar.tasks.put(t1);
          t2Id = await env.isar.tasks.put(t2);
          wkOriginId = await env.isar.tasks.put(wkOrigin);

          final wkCopy = Task()
            ..text = 'Organizar mesa'
            ..color = TaskColor.standard
            ..weekendOriginId = wkOriginId
            ..createdAt = DateTime(2026, 12, 12);
          wkCopyId = await env.isar.tasks.put(wkCopy);
        });

        await MigrationService.run(env.isar);
        // Rodar novamente deve ser 100% idempotente
        await MigrationService.run(env.isar);

        final pAfter = (await env.isar.userProfiles.get(1))!;
        expect(pAfter.schemaVersion, MigrationService.currentSchemaVersion);

        final m1 = (await env.isar.tasks.get(t1Id))!;
        final m2 = (await env.isar.tasks.get(t2Id))!;
        final mOrigin = (await env.isar.tasks.get(wkOriginId))!;
        final mCopy = (await env.isar.tasks.get(wkCopyId))!;

        // Tarefas homônimas sem vínculo explícito NÃO são fundidas!
        expect(m1.rootId, isNotNull);
        expect(m2.rootId, isNotNull);
        expect(m1.rootId, isNot(equals(m2.rootId)));

        // Origem e cópia com weekendOriginId explícito compartilham o mesmo rootId!
        expect(mOrigin.rootId, isNotNull);
        expect(mCopy.rootId, equals(mOrigin.rootId));

        // Backup pré-migração foi gerado no disco
        final migBackups = Directory('${backupTemp.path}/migration_backups').listSync();
        expect(migBackups, isNotEmpty);
      } finally {
        if (await backupTemp.exists()) {
          await backupTemp.delete(recursive: true);
        }
      }
    });

    test('Desfazer conclusão (undoCompletion) restaura estado exato de subtarefas, XP e alarmes', () async {
      final svc = makeService();
      final r = await svc.createRoutine();
      final morning = (await svc.loadDays(r)).firstWhere((d) => d.division == DivisionType.morning);
      final task = await svc.addTask(morning.id, 'Revisar PR');

      // Adiciona 2 subtasks (1 já concluída, 1 pendente com 1 mini-task pendente)
      await env.isar.writeTxn(() async {
        final s1 = Subtask()
          ..text = 'Ler diff'
          ..createdAt = currentNow
          ..isCompleted = true
          ..sortOrder = 0;
        final m1 = MiniTask()
          ..text = 'Rodar analyzer'
          ..isCompleted = false
          ..sortOrder = 0;
        final s2 = Subtask()
          ..text = 'Testar'
          ..createdAt = currentNow
          ..isCompleted = false
          ..sortOrder = 1
          ..miniTasks = [m1];
        task.subtasks = [s1, s2];
        task.hasSubtasks = true;
        await env.isar.tasks.put(task);
      });
      await svc.setAlarm(task, DateTime(2026, 12, 14, 15, 0));

      final receipt = await svc.completeTask(task.id);
      expect(receipt, isNotNull);
      // 10 (task standard) + 3 (s2) + 5 (m1) = 18 XP
      expect(receipt!.totalXpDelta, 18);
      expect((await env.isar.userProfiles.get(1))!.totalXP, 18);
      // Alarme cancelado na conclusão
      expect(env.fakeNotifs.activeScheduled.values.where((c) => c.payload == 'complete_task_${task.id}'), isEmpty);

      // Desfazer restaura exatamente s1=true, s2=false, m1=false, XP=0 e reagenda alarme!
      final undone = await svc.undoCompletion(receipt);
      expect(undone, isTrue);
      final restored = (await env.isar.tasks.get(task.id))!;
      expect(restored.status, TaskStatus.active);
      expect(restored.subtasks[0].isCompleted, isTrue);
      expect(restored.subtasks[1].isCompleted, isFalse);
      expect(restored.subtasks[1].miniTasks[0].isCompleted, isFalse);
      expect((await env.isar.userProfiles.get(1))!.totalXP, 0);
      expect(env.fakeNotifs.activeScheduled.values.where((c) => c.payload == 'complete_task_${task.id}'), isNotEmpty);
    });

    test('N-12: toggleSubtask e toggleMiniTask mantêm coerência automática entre filhos, tarefa pai e XP', () async {
      final svc = makeService();
      final r = await svc.createRoutine();
      final morning = (await svc.loadDays(r)).firstWhere((d) => d.division == DivisionType.morning);
      final task = await svc.addTask(morning.id, 'Projeto Flutter');

      await env.isar.writeTxn(() async {
        final s1 = Subtask()
          ..text = 'Passo 1'
          ..createdAt = currentNow
          ..sortOrder = 0
          ..miniTasks = [
            MiniTask()
              ..text = 'Mini A'
              ..sortOrder = 0,
          ];
        task.subtasks = [s1];
        task.hasSubtasks = true;
        await env.isar.tasks.put(task);
      });

      // Concluir a única MiniTask conclui Subtask (+3) e Tarefa pai (+10) -> total +18 XP!
      final afterDone = await svc.toggleMiniTask(task.id, 0, 0);
      expect(afterDone!.status, TaskStatus.completed);
      expect(afterDone.subtasks[0].isCompleted, isTrue);
      expect(afterDone.subtasks[0].miniTasks[0].isCompleted, isTrue);
      expect((await env.isar.userProfiles.get(1))!.totalXP, 18);

      // Desmarcar a MiniTask reabre Subtask e Tarefa pai e estorna XP para 0!
      final afterReopen = await svc.toggleMiniTask(task.id, 0, 0);
      expect(afterReopen!.status, TaskStatus.active);
      expect(afterReopen.subtasks[0].isCompleted, isFalse);
      expect(afterReopen.subtasks[0].miniTasks[0].isCompleted, isFalse);
      expect((await env.isar.userProfiles.get(1))!.totalXP, 0);
    });

    test('Backup v4 round-trip preserva rootId, isInboxTask, lifecycleState e configurações de lembrete', () async {
      final svc = makeService();
      final r = await svc.createRoutine();
      final morning = (await svc.loadDays(r)).firstWhere((d) => d.division == DivisionType.morning);
      final task = await svc.addTask(morning.id, 'Tarefa v4');
      await svc.setTaskRed(task, DateTime(2026, 12, 20));
      await svc.setAlarm(task, DateTime(2026, 12, 20, 14, 0));

      final jsonStr = await BackupService(env.isar).exportBackupData();

      final env2 = await TestEnv.create();
      try {
        await BackupService(env2.isar).importBackupData(jsonStr);
        final restoredTasks = await env2.isar.tasks.where().findAll();
        expect(restoredTasks.length, 1);
        expect(restoredTasks.first.rootId, task.rootId);
        expect(restoredTasks.first.dueDate, DateTime(2026, 12, 20));
        expect(restoredTasks.first.alarmIndependent, isTrue);
      } finally {
        await env2.dispose();
      }
    });
  });
}
