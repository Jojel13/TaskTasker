import 'package:flutter/foundation.dart' show debugPrint;
import 'package:isar/isar.dart';
import '../../shared/models/blue_habit.dart';
import '../../shared/models/enums.dart';
import '../../shared/models/routine.dart';
import '../../shared/models/task.dart';
import '../../shared/models/user_profile.dart';
import 'alarm_service.dart';
import 'notification_service.dart';

/// Resultado estruturado de uma execução idempotente do [AlarmReconciler].
class AlarmReconcileReport {
  final int scheduledIndependentOrRed;
  final int scheduledRoutineTasks;
  final int scheduledHabits;
  final int scheduledPlanningReminders;
  final int scheduledEveningReviews;
  final int cancelledOrphans;

  const AlarmReconcileReport({
    required this.scheduledIndependentOrRed,
    required this.scheduledRoutineTasks,
    required this.scheduledHabits,
    required this.scheduledPlanningReminders,
    required this.scheduledEveningReviews,
    required this.cancelledOrphans,
  });
}

/// Serviço centralizado e idempotente de reconciliação de alarmes e lembretes (Fase 4).
///
/// Compara o estado persistido no Isar com os agendamentos pendentes do plugin,
/// aplicando regras explícitas por categoria (TT-01, TT-02, TT-06, N-01, N-20)
/// e cancelando APENAS agendamentos órfãos/inválidos — sem jamais usar `cancelAll()`.
class AlarmReconciler {
  AlarmReconciler._();

  static DateTime Function() clock = DateTime.now;

  static Future<AlarmReconcileReport> reconcile(Isar isar) async {
    final now = clock();
    final today = DateTime(now.year, now.month, now.day);
    final profile = await isar.userProfiles.get(1);
    final soundEnabled = profile?.alarmSoundEnabled ?? true;
    final notifEnabled = profile?.notifEnabled ?? true;

    final desiredIds = <int>{};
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
    final todayEnd = today.add(const Duration(hours: 23, minutes: 59));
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
    // Sempre ativos independentemente de existir rotina iniciada hoje.
    // Exclui snapshots congelados de rotinas anteriores à latestRoutine (clones pré-v4),
    // deduplica por rootId e exclui qualquer obrigação que já possua cópia concluída (R-11).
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

    final latestByRoot = <String, Task>{};
    final independentTasks = <Task>[];
    for (final t in allActiveTasks) {
      if (supersededRoutineTaskIds.contains(t.id)) continue;
      final isRedOrIndep = t.color == TaskColor.red || t.alarmIndependent;
      if (!isRedOrIndep) continue;
      if (t.color == TaskColor.blue) continue;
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
      if (t.hasAlarm && t.alarmTime!.isAfter(now)) {
        // R-12: alarmes críticos (vermelhas ou tela cheia) sempre preservam o som
        // configurado pelo usuário mesmo em horário de silêncio; independentes não-críticos
        // respeitam o horário de silêncio.
        final isCritical = t.color == TaskColor.red || t.alarmFullScreen;
        final effectiveSound = soundEnabled &&
            (isCritical || profile == null || !_isInQuietHours(profile, t.alarmTime!.hour));
        await AlarmService.scheduleAlarm(t, soundEnabled: effectiveSound);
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
    }

    // ── 3. Alarmes exclusivos da Rotina de Hoje (TT-06) ────────────────────
    // Só tocam se a rotina de hoje estiver INICIADA pelo usuário.
    if (todayRoutineStarted) {
      for (final t in allActiveTasks) {
        if (!todayRoutineTaskIds.contains(t.id)) continue;
        if (t.color == TaskColor.red || t.alarmIndependent) continue; // já tratados acima
        if (!t.hasAlarm || !t.alarmTime!.isAfter(now)) continue;

        final isCritical = t.alarmFullScreen;
        final effectiveSound = soundEnabled &&
            (isCritical || profile == null || !_isInQuietHours(profile, t.alarmTime!.hour));
        await AlarmService.scheduleAlarm(t, soundEnabled: effectiveSound);
        desiredIds.addAll(AlarmService.alarmSlotIdsForTask(t));
        countRoutineTasks++;
      }
    }

    // ── 4. Hábitos Azuis (janela rolante de 14 dias, respeitando cadência) ─
    final activeHabits = await isar.blueHabits
        .filter()
        .isActiveEqualTo(true)
        .findAll();

    for (final habit in activeHabits) {
      if (habit.alarmTime == null) continue;
      final includeToday = !(todayRoutineStarted && todayRoutineHabitIds.contains(habit.habitId));
      final scheduledIds = await AlarmService.refreshHabitAlarmsForHabit(
        habit,
        includeToday: includeToday,
        soundEnabled: soundEnabled,
      );
      desiredIds.addAll(scheduledIds);
      if (scheduledIds.isNotEmpty) countHabits++;
    }

    // ── 5. Lembrete de Planejamento Diário (TT-02 — independente de rotina) ─
    if (notifEnabled && profile != null && profile.planningReminderEnabled) {
      final ids = await AlarmService.schedulePlanningReminders(
        hour: profile.planningReminderHour,
        minute: profile.planningReminderMinute,
        weekdays: profile.planningReminderDays,
        soundEnabled: profile.planningReminderSound &&
            !_isInQuietHours(profile, profile.planningReminderHour),
        skipToday: todayRoutineReviewedOrStarted,
      );
      desiredIds.addAll(ids);
      countPlanning = ids.length;
    }

    // ── 6. Revisão Noturna Opcional (Fase 5) ───────────────────────────────
    if (notifEnabled && profile != null && profile.eveningReviewEnabled) {
      final ids = await AlarmService.scheduleEveningReviewReminders(
        hour: profile.eveningReviewHour,
        minute: profile.eveningReviewMinute,
        soundEnabled: profile.alarmSoundEnabled &&
            !_isInQuietHours(profile, profile.eveningReviewHour),
      );
      desiredIds.addAll(ids);
      countEvening = ids.length;
    }

    // ── 7. Cancelar APENAS agendamentos órfãos / obsoletos (sem cancelAll) ─
    int cancelledOrphans = 0;
    try {
      final pending = await NotificationService.instance.plugin.pendingNotificationRequests();
      for (final req in pending) {
        if (AlarmService.isManagedScheduleId(req.id) && !desiredIds.contains(req.id)) {
          await NotificationService.instance.plugin.cancel(id: req.id);
          cancelledOrphans++;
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
    );
  }

  static bool _isInQuietHours(UserProfile profile, int hour) {
    if (!profile.quietHoursEnabled) return false;
    final start = profile.quietHoursStartHour;
    final end = profile.quietHoursEndHour;
    if (start == end) return false;
    if (start < end) {
      return hour >= start && hour < end;
    }
    // Faixa cruzando meia-noite (ex.: 22h -> 07h)
    return hour >= start || hour < end;
  }
}
