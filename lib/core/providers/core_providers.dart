import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import '../database/isar_service.dart';
import '../services/routine_service.dart';
import '../services/routine/calendar_sync_delegate.dart';
import '../services/xp_service.dart';
import '../services/backup_service.dart';
import '../../shared/models/blue_habit.dart';
import '../../shared/models/calendar_import_record.dart';
import '../../shared/models/routine.dart';
import '../../shared/models/routine_day.dart';
import '../../shared/models/user_profile.dart';
import '../../shared/models/task.dart';
import '../../shared/models/enums.dart';
import '../../shared/models/xp_event.dart';
import '../theme/theme_config.dart';

// ── Boot Initialization State (Ciclo 1.2) ────────────────────────────────────
class BootInitializationState {
  final bool dbFatalError;
  final String? dbErrorMessage;
  final bool notificationsDegraded;
  final bool exactAlarmsFallbackActive;
  final String? warningMessage;

  const BootInitializationState({
    this.dbFatalError = false,
    this.dbErrorMessage,
    this.notificationsDegraded = false,
    this.exactAlarmsFallbackActive = false,
    this.warningMessage,
  });
}

final bootStateProvider = StateProvider<BootInitializationState>(
  (ref) => const BootInitializationState(),
);

// ── Core ─────────────────────────────────────────────────────────────────────
final isarProvider = Provider<Isar>((ref) => IsarService.instance);

final routineServiceProvider = Provider<RoutineService>(
  (ref) => RoutineService(ref.watch(isarProvider)),
);

final xpServiceProvider = Provider<XpService>(
  (ref) => XpService(ref.watch(isarProvider)),
);

final backupServiceProvider = Provider<BackupService>(
  (ref) => BackupService(ref.watch(isarProvider)),
);

// ── Routines ─────────────────────────────────────────────────────────────────
final allRoutinesProvider = StreamProvider<List<Routine>>((ref) {
  final isar = ref.watch(isarProvider);
  return isar.routines.where().sortByDateDesc().watch(fireImmediately: true);
});

class DateNotifier extends StateNotifier<DateTime> with WidgetsBindingObserver {
  Timer? _midnightTimer;

  DateNotifier() : super(_startOfDay()) {
    WidgetsBinding.instance.addObserver(this);
    _scheduleMidnightUpdate();
  }

  static DateTime _startOfDay() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  void _checkDate() {
    final current = _startOfDay();
    if (state != current) {
      state = current;
      _scheduleMidnightUpdate();
    }
  }

  void _scheduleMidnightUpdate() {
    _midnightTimer?.cancel();
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final duration = tomorrow.difference(now) + const Duration(seconds: 1);
    _midnightTimer = Timer(duration, _checkDate);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkDate();
    }
  }

  @override
  void dispose() {
    _midnightTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}

final dateProvider = StateNotifierProvider<DateNotifier, DateTime>((ref) => DateNotifier());

final todayRoutineProvider = StreamProvider<Routine?>((ref) async* {
  final isar = ref.watch(isarProvider);
  final today = ref.watch(dateProvider);
  final todayEnd = DateTime(today.year, today.month, today.day, 23, 59, 59, 999);

  await for (final _ in isar.routines.watchLazy(fireImmediately: true)) {
    final routine = await isar.routines
        .filter()
        .dateBetween(today, todayEnd)
        .findFirst();
    yield routine;
  }
});

// ── Routine Days ──────────────────────────────────────────────────────────────
final routineDaysProvider = FutureProvider.family<List<RoutineDay>, Id>((
  ref,
  routineId,
) async {
  // AVISO-03: ref.read dentro de FutureProvider para evitar re-execuções desnecessárias
  final isar = ref.read(isarProvider);
  final routine = await isar.routines.get(routineId);
  if (routine == null) return [];
  return ref.read(routineServiceProvider).loadDays(routine);
});

// ── User Profile ──────────────────────────────────────────────────────────────
final userProfileProvider = StreamProvider<UserProfile?>((ref) {
  final isar = ref.watch(isarProvider);
  return isar.userProfiles.watchObject(1, fireImmediately: true);
});

final currentThemeProvider = Provider<AppThemeData>((ref) {
  final themeTuple = ref.watch(
    userProfileProvider.select((async) {
      final p = async.valueOrNull;
      return (
        p?.appTheme ?? AppThemeType.cyberpunkDark,
        p?.useBrightnessOverride ?? false,
        p?.brightnessOverride ?? false,
      );
    }),
  );
  var theme = AppThemeData.fromType(themeTuple.$1);

  if (themeTuple.$2) {
    theme = themeTuple.$3 ? theme.toDark() : theme.toLight();
  }
  return theme;
});

// ── Radar (TT-08: independente da última rotina, deduplicado por rootId) ─────
enum RadarCategory {
  overdue,
  today,
  upcoming,
  importantNoDate,
}

class RadarTaskInfo {
  final Task task;
  final String divisionName;
  final RadarCategory category;
  final int daysOverdue;
  final Id? routineId;

  RadarTaskInfo({
    required this.task,
    required this.divisionName,
    this.category = RadarCategory.importantNoDate,
    this.daysOverdue = 0,
    this.routineId,
  });

  bool get isOverdue => category == RadarCategory.overdue;
  bool get isCriticalOverdue => isOverdue && task.color == TaskColor.red;
}

final radarProvider = StreamProvider<List<RadarTaskInfo>>((ref) {
  final isar = ref.watch(isarProvider);
  final today = ref.watch(dateProvider);

  // BUG-03: usar StreamController broadcast + flag de versão para cancelar queries antigas
  final controller = StreamController<List<RadarTaskInfo>>.broadcast();
  int queryVersion = 0;

  Future<void> runQuery() async {
    final myVersion = ++queryVersion;
    try {

      // Mapeia taskId -> (divisionName, routineId) e identifica snapshots históricos
      // de rotinas anteriores à rotina mais recente (latestRoutine).
      // Rotinas antigas são snapshots congelados: qualquer tarefa vermelha/amarela que
      // continuava pendente foi propagada para latestRoutine; as que não estão lá foram
      // concluídas ou removidas depois (evita ressuscitar clones pré-v4 com rootIds distintos).
      final taskContext = <Id, ({String label, Id routineId, DateTime routineDate})>{};
      final routines = await isar.routines.where().sortByDateDesc().findAll();
      final Id? latestRoutineId = routines.isNotEmpty ? routines.first.id : null;
      final latestRoutineTaskIds = <Id>{};
      final supersededRoutineTaskIds = <Id>{};
      for (final r in routines) {
        if (myVersion != queryVersion || controller.isClosed) return;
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
            taskContext.putIfAbsent(
              t.id,
              () => (label: day.customName, routineId: r.id, routineDate: r.date),
            );
          }
        }
      }

      // R-11: excluir qualquer obrigação lógica (não-azul) que já possua cópia concluída
      final completedTasks = await isar.tasks
          .filter()
          .statusEqualTo(TaskStatus.completed)
          .findAll();
      final completedRootIds = <String>{};
      for (final ct in completedTasks) {
        if (ct.color != TaskColor.blue && ct.rootId != null && ct.rootId!.isNotEmpty) {
          completedRootIds.add(ct.rootId!);
        }
      }

      // Consulta tasks ativas não arquivadas (latestRoutine + tarefas independentes/inbox/weekend)
      final allActive = await isar.tasks
          .filter()
          .statusEqualTo(TaskStatus.active)
          .and()
          .archivedAtIsNull()
          .findAll();
      if (myVersion != queryVersion || controller.isClosed) return;

      // Deduplica por rootId (mantém a cópia mais recente para evitar duplicatas entre rotinas)
      final byIdentity = <String, Task>{};
      for (final t in allActive) {
        // Hábitos azuis possuem tela própria ("Tasks Azuis") e ocorrências diárias independentes;
        // nunca devem aparecer como cards avulsos/atrasados no Radar.
        if (t.color == TaskColor.blue) {
          continue;
        }
        if (supersededRoutineTaskIds.contains(t.id)) {
          continue;
        }
        if (t.rootId != null && completedRootIds.contains(t.rootId!)) {
          continue;
        }
        final isRelevant = t.color == TaskColor.red ||
            t.color == TaskColor.yellow ||
            t.dueDate != null ||
            t.scheduledDate != null;
        if (!isRelevant) continue;

        final key = (t.rootId != null && t.rootId!.isNotEmpty)
            ? t.rootId!
            : 'task_${t.id}';
        final existing = byIdentity[key];
        if (existing == null ||
            t.createdAt.isAfter(existing.createdAt) ||
            (t.createdAt.isAtSameMomentAs(existing.createdAt) && t.id > existing.id)) {
          byIdentity[key] = t;
        }
      }

      final tasksList = <RadarTaskInfo>[];
      for (final t in byIdentity.values) {
        final ctx = taskContext[t.id];
        final String label;
        if (t.isWeekendTask) {
          label = 'Fim de Semana';
        } else if (t.isInboxTask) {
          label = 'Caixa de Entrada';
        } else if (ctx != null) {
          label = ctx.label;
        } else {
          label = 'Independente';
        }

        final rawDate = t.dueDate ?? t.scheduledDate;
        RadarCategory category;
        int daysOverdue = 0;

        if (rawDate != null) {
          final targetDay = DateTime(rawDate.year, rawDate.month, rawDate.day);
          if (targetDay.isBefore(today)) {
            category = RadarCategory.overdue;
            daysOverdue = today.difference(targetDay).inDays;
          } else if (targetDay.isAtSameMomentAs(today)) {
            category = RadarCategory.today;
          } else {
            category = RadarCategory.upcoming;
          }
        } else {
          category = RadarCategory.importantNoDate;
        }

        tasksList.add(RadarTaskInfo(
          task: t,
          divisionName: label,
          category: category,
          daysOverdue: daysOverdue,
          routineId: ctx?.routineId,
        ));
      }

      // Ordenação determinística: Atrasadas (vermelhas primeiro, maior atraso) -> Hoje -> Próximas -> Sem data
      tasksList.sort((a, b) {
        final catCmp = a.category.index.compareTo(b.category.index);
        if (catCmp != 0) return catCmp;
        final aRed = a.task.color == TaskColor.red ? 0 : 1;
        final bRed = b.task.color == TaskColor.red ? 0 : 1;
        if (aRed != bRed) return aRed.compareTo(bRed);
        if (a.category == RadarCategory.overdue) {
          return b.daysOverdue.compareTo(a.daysOverdue);
        }
        final aDate = a.task.dueDate ?? a.task.scheduledDate ?? a.task.createdAt;
        final bDate = b.task.dueDate ?? b.task.scheduledDate ?? b.task.createdAt;
        return aDate.compareTo(bDate);
      });

      if (myVersion == queryVersion && !controller.isClosed) {
        controller.add(tasksList);
      }
    } catch (e) {
      if (myVersion == queryVersion && !controller.isClosed) {
        controller.addError(e);
      }
    }
  }

  Timer? debounce;
  void scheduleQuery() {
    debounce?.cancel();
    debounce = Timer(const Duration(milliseconds: 120), runQuery);
  }

  final subTasks = isar.tasks.watchLazy().listen((_) => scheduleQuery());
  final subRoutines = isar.routines.watchLazy().listen((_) => scheduleQuery());

  // Gatilho inicial
  runQuery();

  ref.onDispose(() {
    debounce?.cancel();
    subTasks.cancel();
    subRoutines.cancel();
    controller.close();
  });

  return controller.stream;
});

// ── Dashboard Heatmap ────────────────────────────────────────────────────────
final heatmapProvider = FutureProvider<Map<DateTime, int>>((ref) async {
  final isar = ref.watch(isarProvider);
  
  // Limitar histórico para os últimos 180 dias para performance
  final now = DateTime.now();
  final limitDate = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 180));
  
  final routines = await isar.routines.filter().dateGreaterThan(limitDate).findAll();
  Map<DateTime, int> dataset = {};

  for (final r in routines) {
    await r.days.load();
    int completed = 0;
    int total = 0;
    for (final day in r.days) {
      // N-06: tarefas da divisão "Para Amanhã" pertencem ao planejamento de amanhã,
      // não devem inflar o denominador de produtividade do dia atual.
      if (day.division == DivisionType.tomorrow) continue;
      await day.tasks.load();
      for (final t in day.tasks) {
        total++;
        if (t.status == TaskStatus.completed) completed++;
      }
    }

    if (total > 0 && completed > 0) {
      final percentage = completed / total;
      int weight = 1;
      if (percentage >= 0.75) {
        weight = 4;
      } else if (percentage >= 0.50) {
        weight = 3;
      } else if (percentage >= 0.25) {
        weight = 2;
      }
      
      final date = DateTime(r.date.year, r.date.month, r.date.day);
      // Se já houver rotina neste dia, mantém a que teve mais tasks (ou funde)
      // Aqui vamos manter o maior peso
      if (!dataset.containsKey(date) || weight > dataset[date]!) {
        dataset[date] = weight;
      }
    }
  }
  return dataset;
});

// ── Recent XP Events ──────────────────────────────────────────────────────────
final recentXpEventsProvider = StreamProvider<List<XPEvent>>((ref) {
  final isar = ref.watch(isarProvider);
  return isar.xPEvents.where().sortByEarnedAtDesc().limit(5).watch(fireImmediately: true);
});

// ── Drag & Drop auto-scroll State ─────────────────────────────────────────────
final isDraggingTaskProvider = StateProvider<bool>((ref) => false);

// ── Collapsed Routine Divisions (TT-14) ──────────────────────────────────────
final collapsedDivisionsProvider = StateProvider<Set<DivisionType>>((ref) => {});

// ── Weekend Backlog Tasks Provider ───────────────────────────────────────────
final weekendTasksProvider = StreamProvider<List<Task>>((ref) async* {
  final isar = ref.watch(isarProvider);
  final routineService = ref.watch(routineServiceProvider);
  await for (final _ in isar.tasks.watchLazy(fireImmediately: true)) {
    yield await routineService.getWeekendBacklogTasks();
  }
});

// ── Completed Weekend Tasks Provider (TT-05 / TT-11 histórico) ───────────────
final completedWeekendTasksProvider = StreamProvider<List<Task>>((ref) async* {
  final isar = ref.watch(isarProvider);
  final routineService = ref.watch(routineServiceProvider);
  await for (final _ in isar.tasks.watchLazy(fireImmediately: true)) {
    yield await routineService.getCompletedWeekendTasks();
  }
});

// ── Permanent Inbox Tasks Provider (Fase 5 — Seção 17) ───────────────────────
final inboxTasksProvider = StreamProvider<List<Task>>((ref) async* {
  final isar = ref.watch(isarProvider);
  final routineService = ref.watch(routineServiceProvider);
  await for (final _ in isar.tasks.watchLazy(fireImmediately: true)) {
    yield await routineService.getInboxTasks();
  }
});

// ── Blue Habits Provider ──────────────────────────────────────────────────────
final blueHabitsProvider = StreamProvider<List<BlueHabit>>((ref) async* {
  final isar = ref.watch(isarProvider);
  final routineService = ref.watch(routineServiceProvider);
  await for (final _ in isar.blueHabits.watchLazy(fireImmediately: true)) {
    yield await routineService.getAllActiveBlueHabits();
  }
});

// ── Calendar Bridge Providers (Ponte ChatGPT Plus ↔ Google Calendar) ──────────
final isCalendarSyncingProvider = StateProvider<bool>((ref) => false);

final pendingDeferredWhiteTasksProvider =
    StreamProvider<List<CalendarImportRecord>>((ref) async* {
  final isar = ref.watch(isarProvider);
  await for (final _ in isar.calendarImportRecords.watchLazy(fireImmediately: true)) {
    yield await CalendarSyncDelegate.getPendingDeferredWhiteRecords(isar);
  }
});

/// Invalida todos os providers de dados persistidos após operações globais como
/// restauração de backup, garantindo sincronização imediata de toda a interface.
void invalidateAllCoreDataProviders(void Function(ProviderOrFamily) invalidate) {
  invalidate(userProfileProvider);
  invalidate(allRoutinesProvider);
  invalidate(todayRoutineProvider);
  invalidate(routineDaysProvider);
  invalidate(radarProvider);
  invalidate(blueHabitsProvider);
  invalidate(pendingDeferredWhiteTasksProvider);
  invalidate(weekendTasksProvider);
  invalidate(completedWeekendTasksProvider);
  invalidate(inboxTasksProvider);
  invalidate(heatmapProvider);
  invalidate(recentXpEventsProvider);
}



