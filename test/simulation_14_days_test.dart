import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:isar/isar.dart';
import 'package:task_tasker/core/services/alarm_reconciler.dart';
import 'package:task_tasker/core/services/alarm_service.dart';
import 'package:task_tasker/core/services/backup_service.dart';
import 'package:task_tasker/core/services/routine_service.dart';
import 'package:task_tasker/core/services/share_export_service.dart';
import 'package:task_tasker/shared/models/blue_habit.dart';
import 'package:task_tasker/shared/models/enums.dart';
import 'package:task_tasker/shared/models/mini_task.dart';
import 'package:task_tasker/shared/models/routine.dart';
import 'package:task_tasker/shared/models/subtask.dart';
import 'package:task_tasker/shared/models/task.dart';
import 'package:task_tasker/shared/models/user_profile.dart';

import 'helpers/test_env.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Simulacao integral de 14 dias: 0 tarefas perdidas, 0 XP duplicado, 0 rotinas ficticias e alarmes integros', () async {
    var currentNow = DateTime(2026, 12, 14, 7, 0); // Dia 1: Segunda-feira 07:00
    AlarmService.clock = () => currentNow;
    AlarmReconciler.clock = () => currentNow;

    final env = await TestEnv.create(name: 'sim14_${DateTime.now().microsecondsSinceEpoch}');
    RoutineService svc() => RoutineService(env.isar, clock: () => currentNow);

    try {
      // ── DIA 1 (Seg 14/12): Rotina automatica, TT-02, Inbox, Vermelha futura, Habito Azul, FDS ─
      final day1 = await svc().ensureTodayRoutinePrepared();
      expect(day1.lifecycleState, RoutineLifecycleState.prepared);
      expect(day1.autoPrepared, isTrue);

      // Reconciliacao agenda lembrete de planejamento TT-02 (08:00 > 07:00)
      final reportDay1 = await AlarmReconciler.reconcile(env.isar);
      expect(reportDay1.scheduledPlanningReminders, greaterThanOrEqualTo(1));

      // Captura rapida na Inbox sem rotina iniciada
      final inboxTask = await svc().addInboxTask('Enviar documentos da faculdade');
      expect(inboxTask.isInboxTask, isTrue);

      // Tarefa vermelha com alarme futuro independente (Sab 19/12 14:30)
      final day1Days = await svc().loadDays(day1);
      final day1Morning = day1Days.firstWhere((d) => d.division == DivisionType.morning);
      final futureRed = await svc().addTask(day1Morning.id, 'Apresentacao final');
      final futureAlarmTime = DateTime(2026, 12, 19, 14, 30);
      await svc().setTaskRed(futureRed, DateTime(2026, 12, 19));
      await svc().setAlarm(futureRed, futureAlarmTime, independent: true);

      await env.isar.writeTxn(() async {
        final sub = Subtask()
          ..text = 'Revisar slides'
          ..createdAt = currentNow
          ..miniTasks = [MiniTask()..text = 'Exportar PDF'];
        futureRed.subtasks = [sub];
        await env.isar.tasks.put(futureRed);
      });

      // Habito azul a cada 2 dias com alarme
      final habitTask = await svc().addTask(day1Morning.id, 'Correr 5km');
      await svc().cycleColor(habitTask); // standard -> blue
      final blueHabits = await svc().getAllActiveBlueHabits();
      expect(blueHabits.length, 1);
      await env.isar.writeTxn(() async {
        blueHabits.first.frequency = FrequencyType.everyOtherDay;
        await env.isar.blueHabits.put(blueHabits.first);
      });
      await svc().setHabitAlarm(
        blueHabits.first.habitId,
        DateTime(2026, 12, 14, 9, 0),
      );

      // Tres tarefas de fim de semana
      final wkd1 = await svc().addWeekendTask('Organizar garagem');
      final wkd2 = await svc().addWeekendTask('Consertar bicicleta');
      final wkd3 = await svc().addWeekendTask('Ler livro pendente');

      // ── DIAS 2 e 3 (Ter 15/12 e Qua 16/12): Usuario ESQUECE de abrir o app ─
      // Nenhuma rotina deve ser criada retrospectivamente!

      // ── DIA 4 (Qui 17/12): Usuario retorna apos 2 dias sem abrir o app ─
      currentNow = DateTime(2026, 12, 17, 9, 30);
      final day4 = await svc().ensureTodayRoutinePrepared();
      final allRoutinesDay4 = await env.isar.routines.where().findAll();
      expect(allRoutinesDay4.length, 2); // Apenas 14/12 e 17/12! Zero dias ficticios!
      expect(allRoutinesDay4.map((r) => r.date.day).toSet(), {14, 17});

      // Tarefa vermelha futura propagada preserva EXATAMENTE 19/12 14:30 (TT-01)!
      final day4Days = await svc().loadDays(day4);
      final redOnDay4 = day4Days
          .expand((d) => d.tasks)
          .firstWhere((t) => t.rootId == futureRed.rootId);
      expect(redOnDay4.alarmTime, futureAlarmTime);

      // Promove tarefa da Inbox para Hoje sem duplicar
      await svc().moveInboxTaskToToday(inboxTask.id, DivisionType.afternoon);
      expect(await svc().getInboxTasks(), isEmpty);

      // ── DIA 5 (Sex 18/12): Inicia rotina, conclusao idempotente, Undo, TT-09 ─
      currentNow = DateTime(2026, 12, 18, 10, 0);
      final day5 = await svc().createRoutine();
      expect(day5.lifecycleState, RoutineLifecycleState.started);

      final day5Days = await svc().loadDays(day5);
      final day5Afternoon = day5Days.firstWhere((d) => d.division == DivisionType.afternoon);
      final quickTask = await svc().addTask(day5Afternoon.id, 'Responder e-mail importante');

      final profileBefore = await env.isar.userProfiles.get(1);
      final xpBefore = profileBefore?.totalXP ?? 0;

      // Conclusao idempotente (2 chamadas seguidas -> XP creditado 1x)
      final receipt1 = await svc().completeTask(quickTask.id);
      final receipt2 = await svc().completeTask(quickTask.id);
      expect(receipt1, isNotNull);
      expect(receipt2, isNull);
      final xpAfterComplete = (await env.isar.userProfiles.get(1))!.totalXP;
      expect(xpAfterComplete, greaterThan(xpBefore));

      // Undo restaura XP e reabre tarefa
      final undone = await svc().undoCompletion(receipt1!);
      expect(undone, isTrue);
      expect((await env.isar.userProfiles.get(1))!.totalXP, xpBefore);

      // Conclui definitivamente
      await svc().completeTask(quickTask.id);

      // Exporta TaskTree em Texto, Markdown, JSON (privacidade) e PDF (TT-09)
      final exporter = ShareExportService();
      final redLatest = day5Days
          .expand((d) => d.tasks)
          .firstWhere((t) => t.rootId == futureRed.rootId);
      final pdf = exporter.buildPdfBytes(
        title: redLatest.text,
        plainTextContent: exporter.buildTaskText(redLatest),
      );
      expect(latin1.decode(pdf).startsWith('%PDF-1.4\n'), isTrue);

      // ── DIA 6 (Sab 19/12): FDS inicia, moveWeekendTaskOut (TT-04), conclui wkd1 (TT-11) e conclui Vermelha ─
      currentNow = DateTime(2026, 12, 19, 11, 0);
      final day6 = await svc().createRoutine();
      final day6Days = await svc().loadDays(day6);

      // Move wkd2 para Hoje (Tarde) (TT-04)
      await svc().moveWeekendTaskOut(wkd2.id, targetDivision: DivisionType.afternoon);

      // Conclui wkd1 na rotina de Sabado -> sai imediatamente da lista ativa de FDS (TT-11)
      final wkd1CopyOnSat = day6Days
          .expand((d) => d.tasks)
          .firstWhere((t) => t.weekendOriginId == wkd1.id);
      await svc().completeTask(wkd1CopyOnSat.id);

      final activeWkdSat = await svc().getWeekendBacklogTasks();
      expect(activeWkdSat.any((t) => t.id == wkd1.id), isFalse);
      expect(activeWkdSat.any((t) => t.id == wkd3.id), isTrue);

      final completedWkdSat = await svc().getCompletedWeekendTasks();
      expect(completedWkdSat.any((t) => t.id == wkd1.id), isTrue);

      // Conclui tarefa vermelha futura no dia dela (19/12) -> reconciliacao remove alarme
      final redOnSat = day6Days
          .expand((d) => d.tasks)
          .firstWhere((t) => t.rootId == futureRed.rootId);
      await svc().completeTask(redOnSat.id);
      await AlarmReconciler.reconcile(env.isar);
      final scheduledPayloads = env.fakeNotifs.activeScheduled.values.map((e) => e.payload).toSet();
      expect(scheduledPayloads.contains('complete_task_${redOnSat.id}'), isFalse);

      // ── DIA 7 (Dom 20/12): wkd1 NAO reaparece (TT-05/TT-11), wkd3 propaga Sab->Dom (N-16) ─
      currentNow = DateTime(2026, 12, 20, 10, 0);
      final day7 = await svc().createRoutine();
      final day7Tasks = (await svc().loadDays(day7)).expand((d) => d.tasks).toList();
      expect(day7Tasks.any((t) => t.weekendOriginId == wkd1.id), isFalse);
      expect(day7Tasks.any((t) => t.weekendOriginId == wkd3.id), isTrue);

      // ── DIA 8 (Seg 21/12): Transicao para segunda preserva historico de FDS ─
      currentNow = DateTime(2026, 12, 21, 8, 30);
      await svc().ensureTodayRoutinePrepared();
      expect((await svc().getCompletedWeekendTasks()).any((t) => t.id == wkd1.id), isTrue);

      // ── DIAS 9 a 14 (22/12 a 27/12): Progressao + Round-trip completo de Backup v4 ─
      for (int d = 22; d <= 27; d++) {
        currentNow = DateTime(2026, 12, d, 9, 0);
        if (d == 24) continue; // Simula mais 1 dia sem abrir o app
        await svc().ensureTodayRoutinePrepared();
      }

      // Exporta backup completo e restaura em banco limpo
      final backupSvc = BackupService(env.isar);
      final backupJson = await backupSvc.exportBackupData();
      final decoded = jsonDecode(backupJson) as Map<String, dynamic>;
      expect(decoded['version'], BackupService.currentBackupDataVersion);

      final env2 = await TestEnv.create(name: 'sim14_restore_${DateTime.now().microsecondsSinceEpoch}');
      try {
        final restoreSvc = BackupService(env2.isar);
        await restoreSvc.importBackupData(backupJson);

        expect(await env2.isar.routines.count(), await env.isar.routines.count());
        expect(await env2.isar.blueHabits.count(), await env.isar.blueHabits.count());
        expect(
          (await env2.isar.userProfiles.get(1))?.totalXP,
          (await env.isar.userProfiles.get(1))?.totalXP,
        );
      } finally {
        await env2.dispose();
      }
    } finally {
      AlarmService.clock = DateTime.now;
      AlarmReconciler.clock = DateTime.now;
      await env.dispose();
    }
  });
}
