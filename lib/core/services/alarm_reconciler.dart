import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:isar/isar.dart';
import '../../shared/models/blue_habit.dart';
import '../../shared/models/calendar_import_record.dart';
import '../../shared/models/enums.dart';
import '../../shared/models/routine.dart';
import '../../shared/models/task.dart';
import '../../shared/models/user_profile.dart';
import 'alarm_service.dart';
import 'calendar/calendar_event_parser.dart';
import 'notification_service.dart';
import 'permission_service.dart';
import 'routine/quiet_hours_helper.dart';

/// Resultado estruturado de uma execução idempotente do [AlarmReconciler].
class AlarmReconcileReport {
  final int scheduledIndependentOrRed;
  final int scheduledRoutineTasks;
  final int scheduledHabits;
  final int scheduledPlanningReminders;
  final int scheduledEveningReviews;
  final int cancelledOrphans;
  final int effectiveHabitWindowDays;
  final bool usedInexactFallback;

  const AlarmReconcileReport({
    required this.scheduledIndependentOrRed,
    required this.scheduledRoutineTasks,
    required this.scheduledHabits,
    required this.scheduledPlanningReminders,
    required this.scheduledEveningReviews,
    required this.cancelledOrphans,
    this.effectiveHabitWindowDays = AlarmService.habitWindowDays,
    this.usedInexactFallback = false,
  });
}

/// Serviço centralizado e idempotente de reconciliação de alarmes e lembretes.
///
/// Proteções adicionadas no Ciclo 1 V3:
/// - Single-flight em memória (`_activeRun` + `_rerunPending`) para evitar que duas
///   reconciliações simultâneas intercalem a limpeza de órfãos;
/// - Lockfile cross-isolate (`tasktasker_alarm_reconcile.lock`) no diretório do Isar;
/// - Orçamento dinâmico abaixo do teto Samsung One UI (500 alarmes);
/// - Limpeza segura de sonecas órfãs (tarefas concluídas/excluídas ou hábitos inativos);
/// - Atualização de `tz.local`, `DateTime(y, m, d, 23, 59, 59, 999)` (DST-safe) e
///   `QuietHoursHelper` compartilhado em todas as categorias.
class AlarmReconciler {
  AlarmReconciler._();

  static DateTime Function() clock = DateTime.now;
  static const int maxManagedAlarmBudget = 380;

  static Future<AlarmReconcileReport>? _activeRun;
  static bool _rerunPending = false;
  static Isar? _pendingIsar;

  static Future<AlarmReconcileReport> reconcile(Isar isar) {
    if (_activeRun != null) {
      _rerunPending = true;
      _pendingIsar = isar;
      return _activeRun!;
    }
    final completer = _runSerialized(isar);
    _activeRun = completer;
    return completer;
  }

  static Future<AlarmReconcileReport> _runSerialized(Isar initialIsar) async {
    try {
      var target = initialIsar;
      late AlarmReconcileReport lastReport;
      do {
        _rerunPending = false;
        _pendingIsar = null;
        lastReport = await _withCrossIsolateLock(target, () => _reconcileInternal(target));
        if (_rerunPending && _pendingIsar != null && _pendingIsar!.isOpen) {
          target = _pendingIsar!;
        } else {
          break;
        }
      } while (true);
      return lastReport;
    } finally {
      _activeRun = null;
    }
  }

  static Future<AlarmReconcileReport> _withCrossIsolateLock(
    Isar isar,
    Future<AlarmReconcileReport> Function() body,
  ) async {
    RandomAccessFile? raf;
    try {
      final dirPath = isar.directory;
      if (dirPath != null && dirPath.isNotEmpty) {
        final lockFile = File('$dirPath/tasktasker_alarm_reconcile.lock');
        raf = await lockFile.open(mode: FileMode.write);
        await raf.lock(FileLock.blockingExclusive);
      }
    } catch (_) {
      // Fallback gracioso em plataformas/FS sem file-lock (single-flight em memória continua ativo)
      raf = null;
    }
    try {
      return await body();
    } finally {
      if (raf != null) {
        try {
          await raf.unlock();
        } catch (_) {}
        try {
          await raf.close();
        } catch (_) {}
      }
    }
  }

  static Future<AlarmReconcileReport> _reconcileInternal(Isar isar) async {
    await AlarmService.refreshLocalTimezone();
    try {
      AlarmService.usingInexactFallback =
          !(await PermissionService.canScheduleExactAlarms());
    } catch (_) {}
    final now = clock();
    final today = DateTime(now.year, now.month, now.day);
    final todayEnd = DateTime(today.year, today.month, today.day, 23, 59, 59, 999);
    final profile = await isar.userProfiles.get(1);
    final soundEnabled = profile?.alarmSoundEnabled ?? true;
    final notifEnabled = profile?.notifEnabled ?? true;

    final desiredIds = <int>{};
    final activeSnoozeTaskIds = <int>{};
    final activeSnoozeHabitIds = <String>{};
    int countIndependentOrRed = 0;
    int countRoutineTasks = 0;
    int countHabits = 0;
    int countPlanning = 0;
    int countEvening = 0;

    // ── 1. Descobrir rotina de hoje e snapshots históricos superados ───────
    final allRoutines = await isar.routines.where().sortByDateDesc().findAll();
    final Id? latestRoutineId = allRoutines.isNotEmpty ? allRoutines.first.id : null;
    final latestRoutineTaskIds = <Id>{};
    final supersededRoutineTaskIds = <Id>{};

    Routine? todayRoutine;
    final todayRoutineTaskIds = <int>{};
    final todayRoutineHabitIds = <String>{};

    for (final r in allRoutines) {
      final isToday = !r.date.isBefore(today) && !r.date.isAfter(todayEnd);
      if (todayRoutine == null && isToday) {
        todayRoutine = r;
      }
      final isSuperseded = latestRoutineId != null && r.id != latestRoutineId;
      await r.days.load();
      for (final day in r.days) {
        await day.tasks.load();
        for (final t in day.tasks) {
          if (!isSuperseded) {
            latestRoutineTaskIds.add(t.id);
          } else if (!latestRoutineTaskIds.contains(t.id)) {
            supersededRoutineTaskIds.add(t.id);
          }
          if (todayRoutine != null && r.id == todayRoutine.id) {
            todayRoutineTaskIds.add(t.id);
            if (t.color == TaskColor.blue && t.habitId != null) {
              todayRoutineHabitIds.add(t.habitId!);
            }
          }
        }
      }
    }

    final bool todayRoutineStarted = todayRoutine != null &&
        todayRoutine.lifecycleState == RoutineLifecycleState.started;
    final bool todayRoutineReviewedOrStarted = todayRoutine != null &&
        (todayRoutine.lifecycleState == RoutineLifecycleState.reviewed ||
            todayRoutine.lifecycleState == RoutineLifecycleState.started ||
            todayRoutine.lifecycleState == RoutineLifecycleState.closed);

    // ── 2. Tarefas Vermelhas e Alarmes Independentes (TT-01 / TT-06) ───────
    final completedNonBlue = await isar.tasks
        .filter()
        .statusEqualTo(TaskStatus.completed)
        .findAll();
    final completedRootIds = <String>{};
    for (final t in completedNonBlue) {
      if (t.color != TaskColor.blue && t.rootId != null && t.rootId!.isNotEmpty) {
        completedRootIds.add(t.rootId!);
      }
    }

    final allActiveTasks = await isar.tasks
        .filter()
        .statusEqualTo(TaskStatus.active)
        .archivedAtIsNull()
        .findAll();

    for (final t in allActiveTasks) {
      activeSnoozeTaskIds.add(t.id);
    }

    final latestByRoot = <String, Task>{};
    final independentTasks = <Task>[];
    for (final t in allActiveTasks) {
      if (supersededRoutineTaskIds.contains(t.id)) continue;
      final isRedOrIndep = t.color == TaskColor.red || t.alarmIndependent;
      if (!isRedOrIndep || t.color == TaskColor.blue) continue;
      if (t.rootId != null && t.rootId!.isNotEmpty) {
        if (completedRootIds.contains(t.rootId!)) continue;
        final existing = latestByRoot[t.rootId!];
        if (existing == null || t.id > existing.id) {
          latestByRoot[t.rootId!] = t;
        }
      } else {
        independentTasks.add(t);
      }
    }
    independentTasks.addAll(latestByRoot.values);

    for (final t in independentTasks) {
      try {
        final lastShotAt = t.hasAlarm
            ? (t.alarmRepeat ? t.alarmTime!.add(const Duration(minutes: 10)) : t.alarmTime!)
            : null;
        if (lastShotAt != null && lastShotAt.isAfter(now)) {
          await AlarmService.scheduleAlarm(
            t,
            soundEnabled: soundEnabled,
            profile: profile,
          );
          desiredIds.addAll(AlarmService.alarmSlotIdsForTask(t));
          countIndependentOrRed++;
        }
        if (t.color == TaskColor.red && t.scheduledDate != null) {
          final redNoticeAt = DateTime(
            t.scheduledDate!.year,
            t.scheduledDate!.month,
            t.scheduledDate!.day,
            8,
            0,
          );
          if (redNoticeAt.isAfter(now)) {
            await AlarmService.scheduleRedTaskNotification(t, soundEnabled: soundEnabled);
            desiredIds.add(AlarmService.redNoticeIdForTask(t.id));
          }
        }
      } catch (e) {
        debugPrint('AlarmReconciler independent task error (id=${t.id}): $e');
      }
    }

    // ── 3. Alarmes exclusivos da Rotina de Hoje (TT-06) ────────────────────
    if (todayRoutineStarted) {
      for (final t in allActiveTasks) {
        if (!todayRoutineTaskIds.contains(t.id)) continue;
        if (t.color == TaskColor.red || (t.alarmIndependent && t.color != TaskColor.blue)) continue;
        final lastShotAt = t.hasAlarm
            ? (t.alarmRepeat ? t.alarmTime!.add(const Duration(minutes: 10)) : t.alarmTime!)
            : null;
        if (lastShotAt == null || !lastShotAt.isAfter(now)) continue;

        try {
          await AlarmService.scheduleAlarm(
            t,
            soundEnabled: soundEnabled,
            profile: profile,
          );
          desiredIds.addAll(AlarmService.alarmSlotIdsForTask(t));
          countRoutineTasks++;
        } catch (e) {
          debugPrint('AlarmReconciler routine task error (id=${t.id}): $e');
        }
      }
    }

    // ── 4. Hábitos Azuis (janela dinâmica dentro do orçamento Samsung) ─────
    final activeHabits = await isar.blueHabits
        .filter()
        .isActiveEqualTo(true)
        .findAll();

    for (final h in activeHabits) {
      final completedToday = h.lastCompletedDate != null &&
          h.lastCompletedDate!.year == today.year &&
          h.lastCompletedDate!.month == today.month &&
          h.lastCompletedDate!.day == today.day;
      if (!completedToday) {
        activeSnoozeHabitIds.add(h.habitId);
      }
    }

    final habitsWithAlarm = activeHabits.where((h) => h.alarmTime != null).toList();
    final avgShotsPerDay = habitsWithAlarm.isEmpty
        ? 1
        : habitsWithAlarm.map((h) => h.alarmRepeat ? 3 : 1).reduce((a, b) => a + b);
    final remainingBudget = (maxManagedAlarmBudget - desiredIds.length - 16).clamp(1, maxManagedAlarmBudget);
    final effectiveWindowDays = habitsWithAlarm.isEmpty
        ? AlarmService.habitWindowDays
        : (remainingBudget ~/ avgShotsPerDay).clamp(1, AlarmService.habitWindowDays);

    for (final habit in habitsWithAlarm) {
      try {
        final includeToday = !(todayRoutineStarted && todayRoutineHabitIds.contains(habit.habitId));
        final scheduledIds = await AlarmService.refreshHabitAlarmsForHabit(
          habit,
          includeToday: includeToday,
          soundEnabled: soundEnabled,
          profile: profile,
          windowDays: effectiveWindowDays,
        );
        desiredIds.addAll(scheduledIds);
        if (scheduledIds.isNotEmpty) countHabits++;
      } catch (e) {
        debugPrint('AlarmReconciler habit error (id=${habit.habitId}): $e');
      }
    }

    // ── 5. Lembrete de Planejamento Diário (TT-02 — independente de rotina) ─
    if (notifEnabled && profile != null && profile.planningReminderEnabled) {
      try {
        final planningAt = DateTime(
          today.year,
          today.month,
          today.day,
          profile.planningReminderHour,
          profile.planningReminderMinute,
        );
        final ids = await AlarmService.schedulePlanningReminders(
          hour: profile.planningReminderHour,
          minute: profile.planningReminderMinute,
          weekdays: profile.planningReminderDays,
          soundEnabled: QuietHoursHelper.effectiveSound(
            profile: profile,
            at: planningAt,
            isCritical: false,
            baseSoundEnabled: profile.planningReminderSound,
          ),
          skipToday: todayRoutineReviewedOrStarted,
        );
        desiredIds.addAll(ids);
        countPlanning = ids.length;
      } catch (e) {
        debugPrint('AlarmReconciler planning reminder error: $e');
      }
    }

    // ── 6. Revisão Noturna Opcional ────────────────────────────────────────
    if (notifEnabled && profile != null && profile.eveningReviewEnabled) {
      try {
        final eveningAt = DateTime(
          today.year,
          today.month,
          today.day,
          profile.eveningReviewHour,
          profile.eveningReviewMinute,
        );
        final ids = await AlarmService.scheduleEveningReviewReminders(
          hour: profile.eveningReviewHour,
          minute: profile.eveningReviewMinute,
          soundEnabled: QuietHoursHelper.effectiveSound(
            profile: profile,
            at: eveningAt,
            isCritical: false,
            baseSoundEnabled: profile.alarmSoundEnabled,
          ),
        );
        desiredIds.addAll(ids);
        countEvening = ids.length;
      } catch (e) {
        debugPrint('AlarmReconciler evening review error: $e');
      }
    }

    // ── 6.5. Tarefas `#branca` futuras diferidas da agenda com alarme ──────
    try {
      final deferredRecords = await isar.calendarImportRecords
          .filter()
          .userDeletedEqualTo(false)
          .and()
          .deferredUntilDateIsNotNull()
          .findAll();
      for (final rec in deferredRecords) {
        if (rec.deferredPayloadJson == null) continue;
        final map = jsonDecode(rec.deferredPayloadJson!) as Map<String, dynamic>;
        final parsed = ParsedCalendarEvent.fromDeferredJson(map);
        if (parsed.alarmTime != null && parsed.alarmTime!.isAfter(now)) {
          final ids = await AlarmService.scheduleDeferredWhiteTaskAlarm(
            recordId: rec.id,
            title: parsed.cleanTitle,
            alarmTime: parsed.alarmTime!,
            alarmRepeat: parsed.alarmRepeat,
            alarmFullScreen: parsed.alarmFullScreen,
            soundEnabled: soundEnabled,
            profile: profile,
          );
          desiredIds.addAll(ids);
          if (ids.isNotEmpty) countIndependentOrRed++;
        }
      }
    } catch (e) {
      debugPrint('AlarmReconciler deferred calendar white alarm error: $e');
    }

    // ── 7. Cancelar APENAS órfãos, IDs legados e sonecas inválidas ─────────
    int cancelledOrphans = 0;
    try {
      final pending = await NotificationService.instance.plugin.pendingNotificationRequests();
      for (final req in pending) {
        if (AlarmService.isManagedScheduleId(req.id) && !desiredIds.contains(req.id)) {
          await NotificationService.instance.plugin.cancel(id: req.id);
          cancelledOrphans++;
          continue;
        }
        if (AlarmService.isSnoozeId(req.id)) {
          final payload = req.payload ?? '';
          bool keep = false;
          if (payload.startsWith('complete_task_') || payload.startsWith('red_notice_')) {
            final tid = int.tryParse(
              payload.replaceFirst('complete_task_', '').replaceFirst('red_notice_', ''),
            );
            keep = tid != null && activeSnoozeTaskIds.contains(tid);
          } else if (payload.startsWith('habit_alarm_')) {
            final hid = payload.replaceFirst('habit_alarm_', '');
            keep = activeSnoozeHabitIds.contains(hid);
          }
          if (!keep) {
            await NotificationService.instance.plugin.cancel(id: req.id);
            cancelledOrphans++;
          }
        }
      }
    } catch (e) {
      debugPrint('AlarmReconciler orphan cleanup skipped: $e');
    }

    return AlarmReconcileReport(
      scheduledIndependentOrRed: countIndependentOrRed,
      scheduledRoutineTasks: countRoutineTasks,
      scheduledHabits: countHabits,
      scheduledPlanningReminders: countPlanning,
      scheduledEveningReviews: countEvening,
      cancelledOrphans: cancelledOrphans,
      effectiveHabitWindowDays: effectiveWindowDays,
      usedInexactFallback: AlarmService.usingInexactFallback,
    );
  }
}
