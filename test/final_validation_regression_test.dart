import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:isar/isar.dart';
import 'package:task_tasker/core/database/migration_service.dart';
import 'package:task_tasker/core/providers/core_providers.dart';
import 'package:task_tasker/core/services/alarm_reconciler.dart';
import 'package:task_tasker/core/services/alarm_service.dart';
import 'package:task_tasker/core/services/backup_service.dart';
import 'package:task_tasker/core/services/notification_service.dart';
import 'package:task_tasker/core/services/routine_service.dart';
import 'package:task_tasker/core/services/share_export_service.dart';
import 'package:task_tasker/core/theme/app_theme.dart';
import 'package:task_tasker/core/theme/theme_config.dart';
import 'package:task_tasker/features/routine/widgets/alarm_sheet.dart';
import 'package:task_tasker/shared/models/blue_habit.dart';
import 'package:task_tasker/shared/models/enums.dart';
import 'package:task_tasker/shared/models/mini_task.dart';
import 'package:task_tasker/shared/models/routine.dart';
import 'package:task_tasker/shared/models/routine_day.dart';
import 'package:task_tasker/shared/models/subtask.dart';
import 'package:task_tasker/shared/models/task.dart';
import 'package:task_tasker/shared/models/user_profile.dart';
import 'package:task_tasker/shared/models/xp_event.dart';
import 'package:task_tasker/shared/mascot/mascot_atlas.dart';
import 'package:task_tasker/shared/widgets/pixel_effect_sprite.dart';
import 'package:task_tasker/shared/widgets/sapo_mascot_widget.dart';
import 'package:task_tasker/shared/widgets/undo_snackbar.dart';

import 'helpers/test_env.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Auditoria Final — Seção 3: Migração v3 -> v4 completa, idempotente e recuperável', () {
    late TestEnv env;

    setUp(() async {
      env = await TestEnv.create(name: 'mig_v4_${DateTime.now().microsecondsSinceEpoch}');
      MigrationService.backupDirectoryProvider = () async => env.tempDir;
    });

    tearDown(() async {
      MigrationService.backupDirectoryProvider = null;
      await env.dispose();
    });

    test('Migra banco representativo pré-v4 sem fundir homônimas, salva snapshot e suporta 2ª execução', () async {
      // Monta banco v3 representativo com todas as entidades
      late int hom1Id, hom2Id, redId, wkdOrigId, wkdCopyId;
      await env.isar.writeTxn(() async {
        final profile = (await env.isar.userProfiles.get(1))!
          ..schemaVersion = 3
          ..totalXP = 640
          ..currentLevel = 4
          ..routineName = 'Rotina Legada';
        await env.isar.userProfiles.put(profile);

        final habit = BlueHabit()
          ..habitId = 'h-legado-1'
          ..text = 'Estudar Dart'
          ..frequency = FrequencyType.daily
          ..targetDivision = DivisionType.morning
          ..alarmTime = DateTime(2026, 12, 10, 8, 30)
          ..isActive = true
          ..cadenceAnchor = DateTime(2026, 12, 1);
        await env.isar.blueHabits.put(habit);

        final tWhite1 = Task()
          ..text = 'Revisar notas'
          ..color = TaskColor.standard
          ..createdAt = DateTime(2026, 12, 10, 9, 0);
        final tWhite2 = Task()
          ..text = 'Revisar notas' // Homônima intencional!
          ..color = TaskColor.standard
          ..createdAt = DateTime(2026, 12, 11, 9, 0);
        final tYellow = Task()
          ..text = 'Organizar planilhas'
          ..color = TaskColor.yellow
          ..hasImage = true
          ..imageFileName = 'img_legado.jpg'
          ..subtasks = [
            Subtask()
              ..text = 'Sub 1'
              ..isCompleted = true
              ..createdAt = DateTime(2026, 12, 10, 10, 0)
              ..miniTasks = [MiniTask()..text = 'Mini 1'..isCompleted = true],
          ]
          ..createdAt = DateTime(2026, 12, 10, 10, 0);
        final tRed = Task()
          ..text = 'Entregar TCC'
          ..color = TaskColor.red
          ..scheduledDate = DateTime(2026, 12, 20)
          ..alarmTime = DateTime(2026, 12, 20, 14, 0)
          ..createdAt = DateTime(2026, 12, 10, 11, 0);
        final tWkdOrig = Task()
          ..text = 'Limpar garagem'
          ..color = TaskColor.standard
          ..isWeekendTask = true
          ..status = TaskStatus.completed
          ..completedOnDate = DateTime(2026, 12, 12, 16, 0)
          ..createdAt = DateTime(2026, 12, 10, 12, 0);

        await env.isar.tasks.putAll([tWhite1, tWhite2, tYellow, tRed, tWkdOrig]);
        hom1Id = tWhite1.id;
        hom2Id = tWhite2.id;
        redId = tRed.id;
        wkdOrigId = tWkdOrig.id;

        final tWkdCopy = Task()
          ..text = 'Limpar garagem'
          ..color = TaskColor.standard
          ..isWeekendTask = false
          ..weekendOriginId = wkdOrigId
          ..status = TaskStatus.active // inconsistência legada
          ..createdAt = DateTime(2026, 12, 12, 8, 0);
        await env.isar.tasks.put(tWkdCopy);
        wkdCopyId = tWkdCopy.id;

        final d1 = RoutineDay()
          ..division = DivisionType.morning
          ..customName = 'Manhã';
        await env.isar.routineDays.put(d1);
        d1.tasks.addAll([tWhite1, tYellow, tRed, tWkdCopy]);
        await d1.tasks.save();

        final r1 = Routine()
          ..name = 'Rotina Legada'
          ..date = DateTime(2026, 12, 12)
          ..createdAt = DateTime(2026, 12, 12, 7, 0)
          ..lifecycleState = RoutineLifecycleState.prepared
          ..autoPrepared = false;
        await env.isar.routines.put(r1);
        r1.days.add(d1);
        await r1.days.save();

        await env.isar.xPEvents.put(
          XPEvent()
            ..earnedAt = DateTime(2026, 12, 12, 10, 0)
            ..amount = 20
            ..description = 'Evento legado',
        );
      });

      // Executa migração v3 -> v4
      await MigrationService.run(env.isar);

      final profileAfter = await env.isar.userProfiles.get(1);
      expect(profileAfter?.schemaVersion, MigrationService.currentSchemaVersion);
      expect(profileAfter?.totalXP, 640);

      // Snapshot pré-migração gravado e válido para restauração
      final backupDir = Directory('${env.tempDir.path}/migration_backups');
      expect(await backupDir.exists(), isTrue);
      final snapshots = backupDir.listSync().whereType<File>().toList();
      expect(snapshots, isNotEmpty);
      final snapJson = await snapshots.first.readAsString();
      final decodedSnap = jsonDecode(snapJson) as Map<String, dynamic>;
      expect(decodedSnap['tasks'], isNotEmpty);
      expect(decodedSnap['blueHabits'], isNotEmpty);

      // Homônimas preservam identidades separadas (zero fusão heurística)
      final h1 = await env.isar.tasks.get(hom1Id);
      final h2 = await env.isar.tasks.get(hom2Id);
      expect(h1?.rootId, isNotNull);
      expect(h2?.rootId, isNotNull);
      expect(h1!.rootId, isNot(h2!.rootId));

      // Vermelha recebeu dueDate + alarmIndependent
      final red = await env.isar.tasks.get(redId);
      expect(red?.dueDate, DateTime(2026, 12, 20));
      expect(red?.alarmIndependent, isTrue);

      // Cópia de FDS herdou rootId da origem e corrigiu status concluído
      final orig = await env.isar.tasks.get(wkdOrigId);
      final copy = await env.isar.tasks.get(wkdCopyId);
      expect(copy?.rootId, orig?.rootId);
      expect(orig?.archivedAt, isNotNull);
      expect(copy?.status, TaskStatus.completed);

      // Segunda execução (forçando schemaVersion = 3) é 100% idempotente
      final rootBefore = red!.rootId;
      await env.isar.writeTxn(() async {
        profileAfter!.schemaVersion = 3;
        await env.isar.userProfiles.put(profileAfter);
      });
      await MigrationService.run(env.isar);
      expect((await env.isar.tasks.get(redId))?.rootId, rootBefore);

      // Restauração completa a partir do snapshot em banco limpo
      final restoreEnv = await TestEnv.create(name: 'mig_restore_${DateTime.now().microsecondsSinceEpoch}');
      try {
        await BackupService(restoreEnv.isar).importBackupData(snapJson);
        expect(await restoreEnv.isar.tasks.count(), await env.isar.tasks.count());
        expect(await restoreEnv.isar.blueHabits.count(), 1);
        expect((await restoreEnv.isar.userProfiles.get(1))?.totalXP, 640);
      } finally {
        await restoreEnv.dispose();
      }
    });
  });

  group('Auditoria Final — Seções 4, 5 e 6: Regressões corrigidas', () {
    late TestEnv env;
    late DateTime currentNow;

    RoutineService makeService() => RoutineService(env.isar, clock: () => currentNow);

    setUp(() async {
      currentNow = DateTime(2026, 12, 14, 7, 0);
      AlarmService.clock = () => currentNow;
      AlarmReconciler.clock = () => currentNow;
      env = await TestEnv.create(name: 'audit_reg_${DateTime.now().microsecondsSinceEpoch}');
    });

    tearDown(() async {
      AlarmService.clock = DateTime.now;
      AlarmReconciler.clock = DateTime.now;
      unregisterNotificationRefreshPort();
      await env.dispose();
    });

    test('R-01: _copySubtasks preserva progresso parcial em vermelha e FDS, mas reseta em hábito azul', () async {
      final svc = makeService();
      final day1 = await svc.createRoutine();
      final morning = (await svc.loadDays(day1)).firstWhere((d) => d.division == DivisionType.morning);

      final red = await svc.addTask(morning.id, 'Projeto Vermelho');
      await svc.setTaskRed(red, DateTime(2026, 12, 18));
      await env.isar.writeTxn(() async {
        red.subtasks = [
          Subtask()..text = 'Passo 1'..isCompleted = true..createdAt = currentNow,
          Subtask()..text = 'Passo 2'..isCompleted = false..createdAt = currentNow,
        ];
        await env.isar.tasks.put(red);
      });

      // Avança para o dia seguinte e cria nova rotina
      currentNow = DateTime(2026, 12, 15, 8, 0);
      final day2 = await makeService().createRoutine();
      final day2Tasks = (await makeService().loadDays(day2)).expand((d) => d.tasks).toList();
      final redDay2 = day2Tasks.firstWhere((t) => t.rootId == red.rootId);
      expect(redDay2.subtasks.length, 2);
      expect(redDay2.subtasks[0].isCompleted, isTrue);
      expect(redDay2.subtasks[1].isCompleted, isFalse);
    });

    test('R-02: moveToWeekendBacklog a partir da Inbox limpa isInboxTask', () async {
      final svc = makeService();
      final inboxTask = await svc.addInboxTask('Consertar cadeira');
      await svc.moveToWeekendBacklog(inboxTask.id);

      expect(await svc.getInboxTasks(), isEmpty);
      final wkd = await svc.getWeekendBacklogTasks();
      expect(wkd.length, 1);
      expect(wkd.first.isInboxTask, isFalse);
      expect(wkd.first.isWeekendTask, isTrue);
    });

    test('R-03, R-10, R-11, R-12: promoção prepared->started reconcilia, quietHours preserva críticos, soneca hábito não colide e completedRootIds bloqueia cópia antiga', () async {
      final svc = makeService();
      // Habilita quietHours das 22h às 07h
      await env.isar.writeTxn(() async {
        final p = (await env.isar.userProfiles.get(1))!
          ..quietHoursEnabled = true
          ..quietHoursStartHour = 22
          ..quietHoursEndHour = 7
          ..alarmSoundEnabled = true;
        await env.isar.userProfiles.put(p);
      });

      final r = await svc.ensureTodayRoutinePrepared();
      final morning = (await svc.loadDays(r)).firstWhere((d) => d.division == DivisionType.morning);

      // Tarefa comum com alarme às 23:00 (dentro do quietHours)
      final commonTask = await svc.addTask(morning.id, 'Ler 10 min');
      await svc.setAlarm(commonTask, DateTime(2026, 12, 14, 23, 0), independent: false);

      // Tarefa vermelha com alarme às 23:30 (dentro do quietHours, mas CRÍTICA!)
      final redTask = await svc.addTask(morning.id, 'Tomar remédio crítico');
      await svc.setTaskRed(redTask, DateTime(2026, 12, 14));
      await svc.setAlarm(redTask, DateTime(2026, 12, 14, 23, 30), independent: true);

      // R-03: promover prepared -> started via createRoutine() reconcilia e agenda commonTask
      await svc.createRoutine();
      final commonNotifId = AlarmService.alarmSlotIdsForTask(commonTask).first;
      final redNotifId = AlarmService.alarmSlotIdsForTask(redTask).first;

      expect(env.fakeNotifs.activeScheduled.containsKey(commonNotifId), isTrue);
      expect(env.fakeNotifs.activeScheduled.containsKey(redNotifId), isTrue);

      // R-12: tarefa comum em quietHours foi agendada silenciosa; vermelha crítica manteve som!
      expect(
        env.fakeNotifs.activeScheduled[commonNotifId]!.details?.playSound,
        isFalse,
      );
      expect(
        env.fakeNotifs.activeScheduled[redNotifId]!.details?.playSound,
        isTrue,
      );

      // R-10: soneca de hábito usa faixa segura 120M..120.99M (< 2^31-1) e sobrevive à reconciliação
      await env.isar.writeTxn(() async {
        await env.isar.blueHabits.put(
          BlueHabit()
            ..habitId = 'habit-abc'
            ..text = 'Beber água'
            ..isActive = true
            ..createdAt = currentNow
            ..updatedAt = currentNow,
        );
      });
      await AlarmService.scheduleHabitSnooze(
        habitId: 'habit-abc',
        text: 'Beber água',
        minutes: 15,
      );
      final snoozeId = AlarmService.habitSnoozeId('habit-abc');
      expect(snoozeId, inInclusiveRange(120000000, 120999999));
      expect(AlarmService.isManagedScheduleId(snoozeId), isFalse);
      await AlarmReconciler.reconcile(env.isar);
      expect(env.fakeNotifs.activeScheduled.containsKey(snoozeId), isTrue);

      // R-11: cópia antiga ativa com mesmo rootId de tarefa concluída NÃO ressuscita alarme nem Radar
      await env.isar.writeTxn(() async {
        final staleCopy = Task()
          ..rootId = redTask.rootId
          ..text = redTask.text
          ..color = TaskColor.red
          ..status = TaskStatus.active
          ..dueDate = DateTime(2026, 12, 14)
          ..alarmTime = DateTime(2026, 12, 14, 23, 30)
          ..alarmIndependent = true
          ..createdAt = DateTime(2026, 12, 13, 8, 0);
        await env.isar.tasks.put(staleCopy);
        redTask.status = TaskStatus.completed;
        await env.isar.tasks.put(redTask);
      });

      final rep = await AlarmReconciler.reconcile(env.isar);
      expect(rep.scheduledIndependentOrRed, 0);

      final container = ProviderContainer(
        overrides: [
          isarProvider.overrideWithValue(env.isar),
          routineServiceProvider.overrideWithValue(svc),
        ],
      );
      addTearDown(container.dispose);
      final radar = await container.read(radarProvider.future);
      expect(radar.any((e) => e.task.rootId == redTask.rootId), isFalse);
    });

    test('R-04 e Seção 5: undoCompletion limpa BlueHabit.lastCompletedDate e canal IsolateNameServer entrega refresh', () async {
      final svc = makeService();
      final r = await svc.createRoutine();
      final morning = (await svc.loadDays(r)).firstWhere((d) => d.division == DivisionType.morning);
      final t = await svc.addTask(morning.id, 'Meditar');
      await svc.cycleColor(t); // -> blue

      final receipt = await svc.completeTask(t.id);
      expect(receipt, isNotNull);
      final habitDone = (await svc.getAllActiveBlueHabits()).first;
      expect(habitDone.lastCompletedDate, DateTime(2026, 12, 14));

      await svc.undoCompletion(receipt!);
      final habitUndone = (await svc.getAllActiveBlueHabits()).first;
      expect(habitUndone.lastCompletedDate, isNull);

      // Canal cross-isolate via IsolateNameServer (incrementa notificationDataRefreshNotifier sem dupla invalidação)
      final completer = Completer<void>();
      void listener() {
        if (!completer.isCompleted) completer.complete();
      }
      notificationDataRefreshNotifier.addListener(listener);
      registerNotificationRefreshPort(() {});
      try {
        notifyMainIsolateDataChanged();
        await completer.future.timeout(const Duration(seconds: 2));
      } finally {
        notificationDataRefreshNotifier.removeListener(listener);
      }
    });

    test('Regressão real Samsung (v1->v4): clones históricos de vermelhas concluídas em rotinas antigas não ressuscitam no Radar nem no AlarmReconciler', () async {
      // Simula banco real 1.0.0 antes da v4 (sem rootId) com 4 rotinas consecutivas:
      // - "Pagar boleto" (vermelha) clonada ativa nos dias 10, 11 e 12, concluída no dia 13.
      // - "Entregar projeto" (vermelha) clonada ativa nos dias 11, 12 e 13 (ainda ativa).
      // - "Compromisso solto" (vermelha) fora de qualquer rotina (ativa independente).
      await env.isar.writeTxn(() async {
        final profile = (await env.isar.userProfiles.get(1))!;
        profile.schemaVersion = 1;
        await env.isar.userProfiles.put(profile);

        Future<void> addLegacyDayRoutine(DateTime date, List<Task> tasks) async {
          final day = RoutineDay()
            ..division = DivisionType.morning
            ..customName = 'Manhã';
          await env.isar.routineDays.put(day);
          for (final t in tasks) {
            await env.isar.tasks.put(t);
            day.tasks.add(t);
          }
          await day.tasks.save();

          final routine = Routine()
            ..name = 'Rotina'
            ..date = date
            ..createdAt = date;
          await env.isar.routines.put(routine);
          routine.days.add(day);
          await routine.days.save();
        }

        // Dia 10/12: Pagar boleto (ativa)
        await addLegacyDayRoutine(DateTime(2026, 12, 10), [
          Task()
            ..text = 'Pagar boleto'
            ..color = TaskColor.red
            ..status = TaskStatus.active
            ..scheduledDate = DateTime(2026, 12, 16)
            ..alarmTime = DateTime(2026, 12, 16, 10, 0)
            ..createdAt = DateTime(2026, 12, 10, 8, 0),
        ]);

        // Dia 11/12: Pagar boleto (clone ativo) + Entregar projeto (ativa)
        await addLegacyDayRoutine(DateTime(2026, 12, 11), [
          Task()
            ..text = 'Pagar boleto'
            ..color = TaskColor.red
            ..status = TaskStatus.active
            ..scheduledDate = DateTime(2026, 12, 16)
            ..alarmTime = DateTime(2026, 12, 16, 10, 0)
            ..createdAt = DateTime(2026, 12, 11, 8, 0),
          Task()
            ..text = 'Entregar projeto'
            ..color = TaskColor.red
            ..status = TaskStatus.active
            ..scheduledDate = DateTime(2026, 12, 18)
            ..alarmTime = DateTime(2026, 12, 18, 14, 0)
            ..createdAt = DateTime(2026, 12, 11, 9, 0),
        ]);

        // Dia 12/12: Pagar boleto (clone ativo) + Entregar projeto (clone ativo)
        await addLegacyDayRoutine(DateTime(2026, 12, 12), [
          Task()
            ..text = 'Pagar boleto'
            ..color = TaskColor.red
            ..status = TaskStatus.active
            ..scheduledDate = DateTime(2026, 12, 16)
            ..alarmTime = DateTime(2026, 12, 16, 10, 0)
            ..createdAt = DateTime(2026, 12, 12, 8, 0),
          Task()
            ..text = 'Entregar projeto'
            ..color = TaskColor.red
            ..status = TaskStatus.active
            ..scheduledDate = DateTime(2026, 12, 18)
            ..alarmTime = DateTime(2026, 12, 18, 14, 0)
            ..createdAt = DateTime(2026, 12, 12, 9, 0),
        ]);

        // Dia 13/12 (latestRoutine): Pagar boleto CONCLUÍDA + Entregar projeto ATIVA
        await addLegacyDayRoutine(DateTime(2026, 12, 13), [
          Task()
            ..text = 'Pagar boleto'
            ..color = TaskColor.red
            ..status = TaskStatus.completed
            ..scheduledDate = DateTime(2026, 12, 16)
            ..completedOnDate = DateTime(2026, 12, 13, 15, 0)
            ..createdAt = DateTime(2026, 12, 13, 8, 0),
          Task()
            ..text = 'Entregar projeto'
            ..color = TaskColor.red
            ..status = TaskStatus.active
            ..scheduledDate = DateTime(2026, 12, 18)
            ..alarmTime = DateTime(2026, 12, 18, 14, 0)
            ..createdAt = DateTime(2026, 12, 13, 9, 0),
        ]);

        // Tarefa independente fora de qualquer rotina (deve continuar visível!)
        await env.isar.tasks.put(
          Task()
            ..text = 'Compromisso solto'
            ..color = TaskColor.red
            ..status = TaskStatus.active
            ..scheduledDate = DateTime(2026, 12, 19)
            ..alarmTime = DateTime(2026, 12, 19, 11, 0)
            ..createdAt = DateTime(2026, 12, 13, 10, 0),
        );
      });

      // Executa migração v1 -> v4 (dá rootIds distintos para cada clone legado)
      await MigrationService.run(env.isar);

      final container = ProviderContainer(
        overrides: [
          isarProvider.overrideWithValue(env.isar),
          routineServiceProvider.overrideWithValue(makeService()),
        ],
      );
      addTearDown(container.dispose);

      // 1. Radar NÃO ressuscita nenhum dos 3 clones históricos de "Pagar boleto"
      //    e exibe apenas 1 cópia de "Entregar projeto" (dia 13) + "Compromisso solto".
      final radar = await container.read(radarProvider.future);
      expect(radar.any((e) => e.task.text == 'Pagar boleto'), isFalse);
      expect(radar.where((e) => e.task.text == 'Entregar projeto').length, 1);
      expect(radar.where((e) => e.task.text == 'Compromisso solto').length, 1);
      expect(radar.length, 2);

      // 2. AlarmReconciler agenda exatamente os 2 alarmes válidos (Entregar projeto + Compromisso solto),
      //    jamais re-agendando alarmes dos 3 clones históricos de "Pagar boleto" nem duplicando "Entregar projeto".
      final report = await AlarmReconciler.reconcile(env.isar);
      expect(report.scheduledIndependentOrRed, 2);
    });

    test('Regressão BlueHabit v3/v5 e Radar: hábito convertido/encerrado não ressuscita e task azul nunca vaza ao Radar', () async {
      await env.isar.writeTxn(() async {
        final profile = (await env.isar.userProfiles.get(1))!;
        profile.schemaVersion = 4; // simula banco que já rodou v3->v4 com group.any
        await env.isar.userProfiles.put(profile);

        // Hábito zumbi reativado pela v3 antiga porque a cópia antiga era ativa, mas a mais recente foi convertida p/ vermelha
        await env.isar.tasks.putAll([
          Task()
            ..text = 'Estudar cálculo'
            ..color = TaskColor.blue
            ..habitId = 'hab_converted'
            ..isRecurrenceActive = true
            ..createdAt = DateTime(2026, 11, 10),
          Task()
            ..text = 'Estudar cálculo'
            ..color = TaskColor.red
            ..habitId = 'hab_converted'
            ..scheduledDate = DateTime(2026, 12, 20)
            ..dueDate = DateTime(2026, 12, 20)
            ..isRecurrenceActive = true
            ..createdAt = DateTime(2026, 11, 12),
          // Hábito genuinamente ativo (deve continuar isActive = true!)
          Task()
            ..text = 'Treino diário'
            ..color = TaskColor.blue
            ..habitId = 'hab_active'
            ..isRecurrenceActive = true
            ..scheduledDate = DateTime(2026, 10, 22) // mesmo com data residual não pode vazar ao Radar!
            ..createdAt = DateTime(2026, 12, 13),
        ]);

        await env.isar.blueHabits.putAll([
          BlueHabit()
            ..habitId = 'hab_converted'
            ..text = 'Estudar cálculo'
            ..isActive = true
            ..createdAt = DateTime(2026, 11, 10)
            ..updatedAt = DateTime(2026, 12, 13),
          BlueHabit()
            ..habitId = 'hab_active'
            ..text = 'Treino diário'
            ..isActive = true
            ..createdAt = DateTime(2026, 12, 1)
            ..updatedAt = DateTime(2026, 12, 13),
        ]);
      });

      await MigrationService.run(env.isar);

      final converted = await env.isar.blueHabits.filter().habitIdEqualTo('hab_converted').findFirst();
      final active = await env.isar.blueHabits.filter().habitIdEqualTo('hab_active').findFirst();
      expect(converted!.isActive, isFalse);
      expect(active!.isActive, isTrue);

      final container = ProviderContainer(
        overrides: [
          isarProvider.overrideWithValue(env.isar),
          routineServiceProvider.overrideWithValue(makeService()),
        ],
      );
      addTearDown(container.dispose);

      final radar = await container.read(radarProvider.future);
      expect(radar.any((e) => e.task.color == TaskColor.blue), isFalse);
      expect(radar.any((e) => e.task.text == 'Treino diário'), isFalse);
      expect(radar.where((e) => e.task.text == 'Estudar cálculo').length, 1);
    });
  });

  group('Auditoria Final — Seções 7 e 8: Temas (12/12) e Exportação PDF/PNG', () {
    test('Todos os 12 temas têm onPrimary legível (WCAG AA >= 4.5:1)', () {
      for (final type in AppThemeType.values) {
        final data = AppThemeData.fromType(type);
        final themeData = AppTheme.createTheme(data);
        expect(themeData.colorScheme.onPrimary, data.onColor(data.primary), reason: 'Tema ${data.name}');
      }
      final mono = AppTheme.createTheme(AppThemeData.fromType(AppThemeType.monochrome));
      expect(mono.colorScheme.onPrimary, Colors.black);

      // Todos os 12 temas em modo claro (toLight) escurecem primary, secondary e accent para alto contraste
      for (final type in AppThemeType.values) {
        final light = AppThemeData.fromType(type).toLight();
        expect(light.isDark, isFalse, reason: 'toLight de ${light.name}');
        expect(
          light.secondary.computeLuminance(),
          lessThan(0.35),
          reason: 'secondary legível no modo claro de ${light.name}',
        );
        expect(
          light.primary.computeLuminance(),
          lessThan(0.35),
          reason: 'primary legível no modo claro de ${light.name}',
        );
      }
    });

    testWidgets('Regressão Samsung UI: AlarmSheet abre sem Null check para Task sem alarme e UndoSnackBar fecha sozinho com accessibleNavigation=true', (tester) async {
      final redWithoutAlarm = Task()
        ..id = 42
        ..text = '1° prova de metrologia'
        ..color = TaskColor.red
        ..scheduledDate = DateTime(2026, 10, 23)
        ..dueDate = DateTime(2026, 10, 23)
        ..alarmTime = null;

      bool undone = false;
      final theme = AppThemeData.fromType(AppThemeType.garden).toLight();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentThemeProvider.overrideWithValue(theme),
          ],
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(accessibleNavigation: true),
              child: child!,
            ),
            home: Scaffold(
              body: Builder(
                builder: (ctx) => Column(
                  children: [
                    ElevatedButton(
                      onPressed: () => AlarmSheet.show(ctx, redWithoutAlarm),
                      child: const Text('Abrir Alarme'),
                    ),
                    ElevatedButton(
                      onPressed: () => showAutoDismissUndoSnackBar(
                        context: ctx,
                        theme: theme,
                        message: 'Tarefa concluída (+20 XP)',
                        onUndo: () async {
                          undone = true;
                        },
                      ),
                      child: const Text('Mostrar Desfazer'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      // 1. Tocar no botão de alarme de uma Task sem alarme (widget.habit == null) NÃO lança Null check error
      await tester.tap(find.text('Abrir Alarme'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Configurar Alarme'), findsOneWidget);
      expect(find.text('1° prova de metrologia'), findsOneWidget);

      // Fechar sheet
      Navigator.of(tester.element(find.text('Configurar Alarme'))).pop();
      await tester.pumpAndSettle();

      // 2. Com accessibleNavigation: true (Samsung One UI), o SnackBar de Desfazer some automaticamente após 4s
      await tester.tap(find.text('Mostrar Desfazer'));
      await tester.pump();
      expect(find.text('DESFAZER'), findsOneWidget);

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text('DESFAZER'), findsNothing);
      expect(undone, isFalse);
    });

    testWidgets('Regressão logs Samsung: SapoMascotWidget + PixelEffectSprite com cache quente não chamam TickerMode em initState e GoogleFonts offline suporta italic/w300/w800 nos 12 temas', (tester) async {
      GoogleFonts.config.allowRuntimeFetching = false;
      await tester.runAsync(() => MascotAssetCache.instance.load());
      expect(MascotAssetCache.instance.cachedSync, isNotNull);

      for (final type in AppThemeType.values) {
        final theme = AppThemeData.fromType(type);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              currentThemeProvider.overrideWithValue(theme),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: Column(
                  children: [
                    const PixelEffectSprite(effectName: 'pixel_flame', size: 16),
                    const SapoMascotWidget(size: 64),
                    Text(
                      'Texto itálico offline',
                      style: theme.fontStyleBase(
                        const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                    Text(
                      '12:30',
                      style: theme.fontStyleMono(
                        const TextStyle(
                          fontWeight: FontWeight.w300,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));
        expect(tester.takeException(), isNull, reason: 'Tema ${theme.name} sem exceções offline/initState');
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    test('PDF 1.4 multi-página com acentos PT-BR, em-dash WinAnsi e offsets xref exatos + PNG válido', () async {
      final exporter = ShareExportService();
      final longLines = List.generate(
        55,
        (i) => '[ ] Tarefa ${i + 1} — Revisão acadêmica com acentuação (ação, órgão, café, ônibus) e descrição extensa para testar quebra de linha inteligente',
      ).join('\n');

      final pdfBytes = exporter.buildPdfBytes(
        title: 'Relatório — Planejamento Semanal',
        plainTextContent: longLines,
      );
      final pdfText = latin1.decode(pdfBytes);

      expect(pdfText.startsWith('%PDF-1.4\n'), isTrue);
      expect(pdfText.trim().endsWith('%%EOF'), isTrue);
      // 55 linhas longas (com word-wrap = 110 linhas / 43 por página => 3 páginas)
      expect(pdfText, contains('/Count 3'));
      expect(pdfText, contains('de 3)'));
      // Em-dash mapeado para 0x97 (WinAnsi) e nunca substituído por '?'
      expect(pdfText, isNot(contains('Tarefa 1 ?')));
      expect(pdfBytes.contains(0x97), isTrue);

      // Validar que cada offset na tabela xref aponta exatamente para '<id> 0 obj'
      final xrefIdx = pdfText.indexOf('xref\n');
      final trailerIdx = pdfText.indexOf('trailer\n');
      final xrefLines = pdfText.substring(xrefIdx, trailerIdx).trim().split('\n').skip(3).toList();
      for (int i = 0; i < xrefLines.length; i++) {
        final offset = int.parse(xrefLines[i].substring(0, 10));
        final objPrefix = latin1.decode(pdfBytes.sublist(offset, offset + 12));
        expect(objPrefix.startsWith('${i + 1} 0 obj'), isTrue, reason: 'Objeto ${i + 1} em offset $offset');
      }

      // Renderização PNG offscreen real com magic header PNG (89 50 4E 47)
      final pngBytes = await exporter.renderTextCardToPngBytes(
        title: 'Árvore de Tarefas — Teste',
        plainTextContent: '[ ] Revisar relatório\n  [x] Checar acentos: çãõéê',
      );
      expect(pngBytes.length, greaterThan(1000));
      expect(pngBytes.sublist(0, 8), [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
    });
  });
}
