import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import '../database/isar_service.dart';
import '../services/routine_service.dart';
import '../services/xp_service.dart';
import '../services/backup_service.dart';
import '../../shared/models/blue_habit.dart';
import '../../shared/models/routine.dart';
import '../../shared/models/routine_day.dart';
import '../../shared/models/user_profile.dart';
import '../../shared/models/task.dart';
import '../../shared/models/enums.dart';
import '../../shared/models/xp_event.dart';
import '../../shared/mascot/mascot_state_controller.dart';
import '../theme/theme_config.dart';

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
  
  await for (final _ in isar.routines.watchLazy(fireImmediately: true)) {
    final routine = await isar.routines
        .filter()
        .dateBetween(today, today.add(const Duration(hours: 23, minutes: 59)))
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
  final profileAsync = ref.watch(userProfileProvider);
  final profile = profileAsync.valueOrNull;
  final themeType = profile?.appTheme ?? AppThemeType.cyberpunkDark;
  var theme = AppThemeData.fromType(themeType);
  
  if (profile != null && profile.useBrightnessOverride) {
    if (profile.brightnessOverride) {
      theme = theme.toDark();
    } else {
      theme = theme.toLight();
    }
  }
  return theme;
});

// ── Radar ────────────────────────────────────────────────────────────────────
class RadarTaskInfo {
  final Task task;
  final String divisionName;

  RadarTaskInfo({required this.task, required this.divisionName});
}

final radarProvider = StreamProvider<List<RadarTaskInfo>>((ref) {
  final isar = ref.watch(isarProvider);

  // BUG-03: usar StreamController broadcast + flag de versão para cancelar queries antigas
  final controller = StreamController<List<RadarTaskInfo>>.broadcast();
  int queryVersion = 0;

  Future<void> runQuery() async {
    final myVersion = ++queryVersion;
    try {
      final routines = await ref.read(routineServiceProvider).allRoutines();
      final latestRoutine = routines.isNotEmpty ? routines.first : null;
      if (myVersion != queryVersion || controller.isClosed) return;
      if (latestRoutine == null) {
        if (!controller.isClosed) controller.add([]);
        return;
      }

      await latestRoutine.days.load();
      final tasksList = <RadarTaskInfo>[];
      for (final day in latestRoutine.days) {
        await day.tasks.load();
        final taskIds = day.tasks.map((t) => t.id).toList();
        final dbTasks = await isar.tasks.getAll(taskIds);
        for (final t in dbTasks) {
          if (t != null &&
              t.status == TaskStatus.active &&
              (t.color == TaskColor.yellow || t.color == TaskColor.red)) {
            tasksList.add(RadarTaskInfo(task: t, divisionName: day.customName));
          }
        }
      }
      if (myVersion == queryVersion && !controller.isClosed) {
        controller.add(tasksList);
      }
    } catch (e) {
      if (myVersion == queryVersion && !controller.isClosed) {
        controller.addError(e);
      }
    }
  }

  final subTasks = isar.tasks.watchLazy().listen((_) => runQuery());
  final subRoutines = isar.routines.watchLazy().listen((_) => runQuery());

  // Gatilho inicial
  runQuery();

  ref.onDispose(() {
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
      if (percentage >= 1.0) {
        weight = 4;
      } else if (percentage >= 0.75) {
        weight = 3;
      } else if (percentage >= 0.5) {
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

/// Invalida todos os providers de dados persistidos após operações globais como
/// restauração de backup, garantindo sincronização imediata de toda a interface.
void invalidateAllCoreDataProviders(void Function(ProviderOrFamily) invalidate) {
  invalidate(userProfileProvider);
  invalidate(allRoutinesProvider);
  invalidate(todayRoutineProvider);
  invalidate(routineDaysProvider);
  invalidate(radarProvider);
  invalidate(blueHabitsProvider);
  invalidate(weekendTasksProvider);
  invalidate(completedWeekendTasksProvider);
  invalidate(inboxTasksProvider);
  invalidate(heatmapProvider);
  invalidate(recentXpEventsProvider);
  invalidate(levelUpCelebrationGuardProvider);
}



