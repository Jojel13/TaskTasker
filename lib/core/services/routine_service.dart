import 'package:flutter/foundation.dart' show debugPrint;
import 'package:isar/isar.dart';
import 'package:uuid/uuid.dart';
import '../../shared/models/blue_habit.dart';
import '../../shared/models/routine.dart';
import '../../shared/models/routine_day.dart';
import '../../shared/models/task.dart';
import '../../shared/models/subtask.dart';
import '../../shared/models/mini_task.dart';
import '../../shared/models/user_profile.dart';
import '../../shared/models/enums.dart';
import 'xp_service.dart';
import 'image_service.dart';
import 'alarm_reconciler.dart';
import 'alarm_service.dart';
import 'notification_service.dart';
import '../utils/blue_cadence.dart';
import '../utils/habit_id.dart';
import 'routine/calendar_sync_delegate.dart';
import 'routine/task_tree_delegate.dart';

/// Recibo imutável de conclusão de tarefa usado para suportar "Desfazer"
/// de forma atômica, preservando XP, subtarefas, versão e alarmes.
class TaskCompletionReceipt {
  final int taskId;
  final int expectedVersion;
  final List<int> syncedTaskIds;
  final int totalXpDelta;
  final List<bool> previousSubtaskStates;
  final List<List<bool>> previousMiniTaskStates;

  const TaskCompletionReceipt({
    required this.taskId,
    this.expectedVersion = 0,
    required this.syncedTaskIds,
    required this.totalXpDelta,
    required this.previousSubtaskStates,
    required this.previousMiniTaskStates,
  });
}

class RoutineService {
  static const Uuid _uuid = Uuid();
  final Isar _isar;
  final XpService _xp;
  late final TaskTreeDelegate _tree = TaskTreeDelegate(_isar, _xp, clock: _clock);
  final DateTime Function() _clock;

  RoutineService(this._isar, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now,
        _xp = XpService(_isar, clock: clock);

  /// Soma o XP total associado ao estado atual de uma tarefa (pai + subtarefas + mini-tasks concluídas).
  static int calculateEarnedXp(Task task) {
    int total = 0;
    if (task.status == TaskStatus.completed) {
      total += XpService.xpForAction(task.color);
    }
    for (final s in task.subtasks) {
      if (s.isCompleted) total += XpService.xpForAction(task.color, isSubtask: true);
      for (final m in s.miniTasks) {
        if (m.isCompleted) total += XpService.xpForAction(task.color, isMiniTask: true);
      }
    }
    return total;
  }

  DateTime _today() {
    final n = _clock();
    return DateTime(n.year, n.month, n.day);
  }

  String _divisionName(DivisionType d, UserProfile p) => switch (d) {
    DivisionType.morning   => p.divisionMorningName,
    DivisionType.afternoon => p.divisionAfternoonName,
    DivisionType.night     => p.divisionNightName,
    DivisionType.tomorrow  => p.divisionTomorrowName,
  };

  // ── Queries ──────────────────────────────────────────────────
  Future<Routine?> findTodayRoutine() async {
    final today = _today();
    final todayEnd = DateTime(today.year, today.month, today.day, 23, 59, 59, 999);
    return _isar.routines
        .where()
        .filter()
        .dateBetween(today, todayEnd)
        .findFirst();
  }


  Future<List<Routine>> allRoutines() =>
      _isar.routines.where().sortByDateDesc().findAll();

  Future<List<RoutineDay>> loadDays(Routine routine) async {
    await routine.days.load();
    final days = routine.days.toList()
      ..sort((a, b) => a.division.index.compareTo(b.division.index));
    for (final d in days) {
      await d.tasks.load();
    }
    return days;
  }

  static bool _isCreating = false;

  // ── Criar / Preparar rotina ──────────────────────────────────
  /// Garante que a rotina de hoje exista de forma idempotente ao abrir/retomar o app
  /// sem criar registros fictícios para dias passados não abertos (Fase 5 — Seção 14).
  /// Quando criada automaticamente, inicia em [RoutineLifecycleState.prepared]
  /// (`autoPrepared = true`), de modo que alarmes exclusivos de rotina NÃO tocam
  /// até o usuário revisar/iniciar o dia (TT-06).
  Future<Routine> ensureTodayRoutinePrepared() {
    return createRoutine(autoPrepare: true);
  }

  /// Atualiza o estado do ciclo de vida da rotina (`prepared` -> `reviewed` -> `started` -> `closed`).
  Future<void> setRoutineLifecycle(Id routineId, RoutineLifecycleState nextState) async {
    await _isar.writeTxn(() async {
      final r = await _isar.routines.get(routineId);
      if (r == null) return;
      if (r.lifecycleState == nextState) return;
      r.lifecycleState = nextState;
      await _isar.routines.put(r);
    });
  }

  /// Cria a rotina de hoje (ou promove uma rotina `prepared` existente para `started`
  /// quando chamada explicitamente pelo usuário).
  Future<Routine> createRoutine({bool autoPrepare = false}) async {
    while (_isCreating) {
      await Future.delayed(const Duration(milliseconds: 50));
    }
    _isCreating = true;
    try {
      final existing = await findTodayRoutine();
      if (existing != null) {
        if (!autoPrepare && existing.lifecycleState == RoutineLifecycleState.prepared) {
          await setRoutineLifecycle(existing.id, RoutineLifecycleState.started);
          existing.lifecycleState = RoutineLifecycleState.started;
          // R-03: ao promover prepared -> started, reconcilia imediatamente os alarmes da rotina
          try {
            await AlarmReconciler.reconcile(_isar);
          } catch (e) {
            debugPrint('createRoutine promote reconcile warning: $e');
          }
        }
        return existing;
      }

    // ── Ler profile ANTES da transação (nunca criar vazio) ──────
    final profile = await _isar.userProfiles.get(1);
    if (profile == null) {
      throw Exception('UserProfile não inicializado. Execute o setup do app.');
    }

    final pastRoutines = await _isar.routines.where().sortByDateDesc().findAll();
    final lastRoutine = pastRoutines.isNotEmpty ? pastRoutines.first : null;

    // Coletar dados fora da transaction (reads)
    Map<DivisionType, List<Task>> propagate = {
      DivisionType.morning: [],
      DivisionType.afternoon: [],
      DivisionType.night: [],
    };
    List<Task> tomorrowTasks = [];
    final Set<String> propagatedHabitIds = {};

    final today = _today();

    if (lastRoutine != null) {
      await lastRoutine.days.load();
      for (final day in lastRoutine.days) {
        await day.tasks.load();
        // Ordenar conforme o sortOrder definido pelo usuário via drag & drop
        final tasks = day.tasks.toList()
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
        
        if (day.division == DivisionType.tomorrow) {
          // Divisão "Para Amanhã" propaga independente da cor (se não concluída),
          // exceto hábitos azuis desativados/removidos do catálogo mestre.
          for (final t in tasks) {
            if (t.status != TaskStatus.completed) {
              if (t.color == TaskColor.blue) {
                if (t.habitId == null) continue;
                final habit = await _isar.blueHabits
                    .filter()
                    .habitIdEqualTo(t.habitId!)
                    .findFirst();
                if (habit == null || !habit.isActive) continue;
                propagatedHabitIds.add(t.habitId!);
              }
              tomorrowTasks.add(t);
            }
          }
        } else {
          // Preserva a sequência exata de tarefas amarelas, vermelhas e azuis elegíveis
          final eligible = <Task>[];
          for (final t in tasks) {
            if (t.isWeekendTask || t.weekendOriginId != null) {
              // Task de fim de semana (N-16 / TT-05 / TT-11):
              // Se hoje for domingo e não foi concluída no sábado, propaga para domingo!
              // Se foi concluída, não propaga (sai da lista ativa mantendo histórico).
              // Na segunda-feira ou outro dia útil, não propaga.
              if (today.weekday == DateTime.sunday && t.status != TaskStatus.completed) {
                eligible.add(t);
              }
              continue;
            }

            if (t.color == TaskColor.red) {
              // Vermelha não concluída propaga até ser feita; se a data já passou,
              // segue como "atrasada" (badge na UI) em vez de sumir.
              if (t.status == TaskStatus.completed) continue;
              if (t.scheduledDate == null && t.dueDate == null && !t.hasAlarm) continue;
              eligible.add(t);
            } else if (t.color == TaskColor.yellow) {
              if (t.completedOnDate == null) eligible.add(t);
            } else if (t.color == TaskColor.blue) {
              // Tarefas azuis não se propagam como clones de ontem;
              // elas são geradas diretamente do catálogo mestre BlueHabit
              // usando BlueCadence.isHabitEligibleOn (mesma regra dos alarmes).
              continue;
            }
          }
          propagate[day.division] = eligible;
        }
      }
    }

    // Coletar tasks de fim de semana se hoje for sábado ou domingo (BUG-04: sem bloqueio global lastWeekendInjection)
    final weekendTasksToInject = <Task>[];
    final Set<int> existingWeekendOriginIds = {};
    final Set<String> existingRootIds = {};
    for (final list in propagate.values) {
      for (final t in list) {
        if (t.weekendOriginId != null) existingWeekendOriginIds.add(t.weekendOriginId!);
        if (t.rootId != null && t.rootId!.isNotEmpty) existingRootIds.add(t.rootId!);
      }
    }
    for (final t in tomorrowTasks) {
      if (t.weekendOriginId != null) existingWeekendOriginIds.add(t.weekendOriginId!);
      if (t.rootId != null && t.rootId!.isNotEmpty) existingRootIds.add(t.rootId!);
    }
    bool didInjectWeekendTasks = false;
    if (today.weekday == DateTime.saturday || today.weekday == DateTime.sunday) {
      final backlog = await _isar.tasks
          .filter()
          .isWeekendTaskEqualTo(true)
          .weekendOriginIdIsNull()
          .statusEqualTo(TaskStatus.active)
          .archivedAtIsNull()
          .findAll();
      for (final origin in backlog) {
        final alreadyRepresented = existingWeekendOriginIds.contains(origin.id) ||
            (origin.rootId != null &&
                origin.rootId!.isNotEmpty &&
                existingRootIds.contains(origin.rootId!));
        if (!alreadyRepresented) {
          weekendTasksToInject.add(origin);
          didInjectWeekendTasks = true;
        }
      }
    }

    // Coletar outras tasks azuis elegíveis que não estavam na rotina de ontem (ex: cadências semanais)
    final blueTasksMap = await _getEligibleBlueTasks(today, propagatedHabitIds);

    // ── Copiar imagens fora da transação (Evitar I/O pesado no writeTxn)
    final Map<int, String?> copiedImages = {};
    for (final division in DivisionType.values) {
      final tasksToCopy = division == DivisionType.morning
          ? [
              ...(propagate[division] ?? []),
              ...(blueTasksMap[division] ?? []),
              ...tomorrowTasks,
              ...weekendTasksToInject,
            ]
          : [
              ...(propagate[division] ?? []),
              ...(blueTasksMap[division] ?? []),
            ];
      for (final t in tasksToCopy) {
        if (t.imageFileName != null && !copiedImages.containsKey(t.id)) {
          copiedImages[t.id] = await ImageService.copyImage(t.imageFileName!);
        }
      }
    }

    final List<Task> createdCopies = [];
    final List<int> sourceIds = [];

    bool abortedByConcurrentCreate = false;
    final todayEnd = DateTime(today.year, today.month, today.day, 23, 59, 59, 999);

    final routine = await _isar.writeTxn(() async {
      final doubleCheck = await _isar.routines
          .where()
          .filter()
          .dateBetween(today, todayEnd)
          .findFirst();
      if (doubleCheck != null) {
        abortedByConcurrentCreate = true;
        return doubleCheck;
      }

      if (didInjectWeekendTasks) {
        final freshProfile = await _isar.userProfiles.get(1);
        if (freshProfile != null) {
          freshProfile.lastWeekendInjection = today;
          await _isar.userProfiles.put(freshProfile);
        }
      }

      final r = Routine()
        ..name = profile.routineName
        ..date = today
        ..createdAt = _clock()
        ..lifecycleState = autoPrepare
            ? RoutineLifecycleState.prepared
            : RoutineLifecycleState.started
        ..autoPrepared = autoPrepare;
      await _isar.routines.put(r);

      for (final division in DivisionType.values) {
        final day = RoutineDay()
          ..division = division
          ..customName = _divisionName(division, profile);
        await _isar.routineDays.put(day);

        final tasks = division == DivisionType.morning
            ? [
                ...(propagate[division] ?? []),
                ...(blueTasksMap[division] ?? []),
                ...tomorrowTasks,
                ...weekendTasksToInject,
              ]
            : [
                ...(propagate[division] ?? []),
                ...(blueTasksMap[division] ?? []),
              ];

        // Normalização contínua do sortOrder para preservar drag & drop
        for (int i = 0; i < tasks.length; i++) {
          final src = tasks[i];
          final copy = _copyTask(src, src.color, today);
          copy.sortOrder = i;

          if (copiedImages.containsKey(src.id)) {
            copy.imageFileName = copiedImages[src.id];
          } else {
            copy.imageFileName = null;
          }
          copy.hasImage = copy.imageFileName != null;
          await _isar.tasks.put(copy);
          day.tasks.add(copy);
          createdCopies.add(copy);
          if (src.id != Isar.autoIncrement && src.id > 0) {
            sourceIds.add(src.id);
          }
          // Crédito de XP para conclusão antecipada ocorre 1× em markHabitCompletedEarly.
        }
        await day.tasks.save();
        r.days.add(day);
      }
      await r.days.save();
      return r;
    });

    if (abortedByConcurrentCreate) {
      for (final img in copiedImages.values) {
        if (img != null) {
          await ImageService.deleteImage(img);
        }
      }
      return routine;
    }

    // Alarmes migram da task de origem (rotina anterior) para a cópia de hoje.
    // TT-06: em rotina apenas preparada (autoPrepare), só agenda alarmes independentes/vermelhas!
    try {
      final soundEnabled = profile.alarmSoundEnabled;
      for (final id in sourceIds) {
        await AlarmService.cancelAllForTask(id);
      }
      for (final copy in createdCopies) {
        final allowRoutineAlarm = !autoPrepare || copy.alarmIndependent || copy.color == TaskColor.red;
        if (copy.hasAlarm && allowRoutineAlarm) {
          await AlarmService.scheduleAlarm(copy, soundEnabled: soundEnabled);
        }
        if (copy.color == TaskColor.red) {
          await AlarmService.scheduleRedTaskNotification(copy, soundEnabled: soundEnabled);
        }
      }
      await refreshAllHabitAlarms();
    } catch (e) {
      debugPrint('createRoutine alarm scheduling warning: $e');
    }

    if (!autoPrepare) {
      await _notifyPendingYellowTasks(routine, notifEnabled: profile.notifEnabled);
    }

    // ── Streak: verificar se o dia anterior teve tasks concluídas ─
    await _checkAndFinalizeStreak(profile, today);

    return routine;
    } finally {
      _isCreating = false;
    }
  }

  /// P5: Conta tasks amarelas propagadas e dispara notificação discreta se houver pendências.
  /// [notifEnabled] vem do UserProfile para respeitar preferência global de notificações.
  Future<void> _notifyPendingYellowTasks(Routine routine, {required bool notifEnabled}) async {
    try {
      final routineFromDb = await _isar.routines.get(routine.id);
      if (routineFromDb == null) return;
      await routineFromDb.days.load();
      int yellowCount = 0;
      for (final day in routineFromDb.days) {
        await day.tasks.load();
        for (final t in day.tasks) {
          if (t.color == TaskColor.yellow && t.status != TaskStatus.completed) {
            yellowCount++;
          }
        }
      }
      if (yellowCount > 0 && notifEnabled) {
        await NotificationService.instance.showTestNotification(
          id: 998,
          title: '📋 $yellowCount ${yellowCount == 1 ? 'tarefa pendente' : 'tarefas pendentes'} de ontem',
          body: yellowCount == 1
              ? 'Você tem 1 tarefa frequente pendente do dia anterior.'
              : 'Você tem $yellowCount tarefas frequentes pendentes do dia anterior.',
        );
      }
    } catch (e) {
      debugPrint('P5 _notifyPendingYellowTasks error: $e');
    }
  }

  /// Verifica e atualiza o streak com base em tasks concluídas.
  /// Critério: pelo menos 1 task concluída na rotina do dia anterior.
  Future<void> _checkAndFinalizeStreak(UserProfile profile, DateTime today) async {
    final updatedProfile = await _isar.userProfiles.get(1);
    if (updatedProfile == null) return;

    final yesterday = DateTime(today.year, today.month, today.day - 1);
    final yesterdayEnd = DateTime(yesterday.year, yesterday.month, yesterday.day, 23, 59, 59, 999);
    final lastDate = updatedProfile.lastRoutineDate;

    // Só atualiza se ainda não foi processado para hoje
    final lastDateNormalized = lastDate != null
        ? DateTime(lastDate.year, lastDate.month, lastDate.day)
        : null;
    if (lastDateNormalized == today) return; // já processado

    final yesterdayNormalized = yesterday;

    // Verificar se houve tasks concluídas ontem
    bool yesterdayHadCompletedTasks = false;
    if (lastDateNormalized == yesterdayNormalized) {
      final yesterdayRoutine = await _isar.routines
          .filter()
          .dateBetween(yesterday, yesterdayEnd)
          .findFirst();

      if (yesterdayRoutine != null) {
        await yesterdayRoutine.days.load();
        for (final day in yesterdayRoutine.days) {
          await day.tasks.load();
          if (day.tasks.any((t) => t.status == TaskStatus.completed)) {
            yesterdayHadCompletedTasks = true;
            break;
          }
        }
      } else {
        // Se a rotina de ontem não está no banco (ex: histórico limpo), mas o lastRoutineDate
        // confirma que o app foi aberto ontem e streak está ativo, mantém continuidade.
        yesterdayHadCompletedTasks = updatedProfile.streakDays > 0;
      }
    }

    final newStreakDays =
        (lastDateNormalized == yesterdayNormalized && yesterdayHadCompletedTasks)
            ? updatedProfile.streakDays + 1
            : 0;
    UserProfile? persistedProfile;
    await _isar.writeTxn(() async {
      final freshProfile = await _isar.userProfiles.get(1);
      if (freshProfile == null) return;
      freshProfile.streakDays = newStreakDays;
      if (freshProfile.streakDays > freshProfile.streakRecord) {
        freshProfile.streakRecord = freshProfile.streakDays;
      }
      freshProfile.lastRoutineDate = today;
      await _isar.userProfiles.put(freshProfile);
      persistedProfile = freshProfile;
    });

    if (persistedProfile != null) {
      await _xp.checkStreakBonus(persistedProfile!);
    }
  }

  // ── Task CRUD ────────────────────────────────────────────────
  Future<Task> addTask(Id dayId, String text) async {
    return await _isar.writeTxn(() async {
      final day = await _isar.routineDays.get(dayId);
      if (day == null) throw Exception('Day not found');
      await day.tasks.load();
      int maxSort = -1;
      for (final t in day.tasks) {
        if (t.sortOrder > maxSort) {
          maxSort = t.sortOrder;
        }
      }
      final task = Task()
        ..rootId = _uuid.v4()
        ..text = text
        ..createdAt = _clock()
        ..occurrenceDate = _today()
        ..plannedDate = _today()
        ..sortOrder = maxSort + 1
        ..color = TaskColor.standard
        ..status = TaskStatus.active;
      await _isar.tasks.put(task);
      day.tasks.add(task);
      await day.tasks.save();
      return task;
    });
  }

  /// Conclusão de task — ponto único e idempotente para UI, notificações, Foco e subtasks.
  /// Retorna um [TaskCompletionReceipt] quando houve transição real (para "Desfazer"),
  /// ou `null` se a tarefa já estava concluída (evitando XP duplicado e reabertura acidental).
  Future<TaskCompletionReceipt?> completeTask(int taskId) async {
    final result = await _setTaskCompletion(taskId, targetCompleted: true);
    return result.receipt;
  }

  /// Desmarcação de task — idempotente
  Future<void> uncompleteTask(int taskId) async {
    await _setTaskCompletion(taskId, targetCompleted: false);
  }

  /// Desfaz uma conclusão recente de forma atômica, restaurando exatamente o estado
  /// anterior de subtarefas/mini-tasks, estornando XP e reagendando alarmes válidos.
  Future<bool> undoCompletion(TaskCompletionReceipt receipt) async {
    Task? restoredTask;
    await _isar.writeTxn(() async {
      final task = await _isar.tasks.get(receipt.taskId);
      if (task == null || task.status != TaskStatus.completed) return;
      if (receipt.expectedVersion > 0 && task.version != receipt.expectedVersion) {
        return; // BUG-06b: receipt obsoleto após nova edição/conclusão
      }

      task.status = TaskStatus.active;
      task.completedOnDate = null;
      task.completedAt = null;
      task.archivedAt = null;
      task.version++;

      for (int i = 0; i < task.subtasks.length && i < receipt.previousSubtaskStates.length; i++) {
        final wasDone = receipt.previousSubtaskStates[i];
        task.subtasks[i].isCompleted = wasDone;
        if (!wasDone) task.subtasks[i].completedAt = null;
        if (i < receipt.previousMiniTaskStates.length) {
          final minis = task.subtasks[i].miniTasks;
          final prevMinis = receipt.previousMiniTaskStates[i];
          for (int j = 0; j < minis.length && j < prevMinis.length; j++) {
            minis[j].isCompleted = prevMinis[j];
            if (!prevMinis[j]) minis[j].completedAt = null;
          }
        }
      }
      await _isar.tasks.put(task);

      final historicalIds = await _getHistoricalOnlyTaskIdsInTxn();
      for (final otherId in receipt.syncedTaskIds) {
        if (otherId == task.id || historicalIds.contains(otherId)) continue;
        final other = await _isar.tasks.get(otherId);
        if (other != null && other.status == TaskStatus.completed) {
          other.status = TaskStatus.active;
          other.completedOnDate = null;
          other.completedAt = null;
          other.archivedAt = null;
          other.version++;
          await _isar.tasks.put(other);
        }
      }

      if (receipt.totalXpDelta != 0) {
        await _xp.applyXpInTxn(-receipt.totalXpDelta, 'Conclusão desfeita (${task.color.name})');
      }

      // R-04: se for hábito azul, limpar lastCompletedDate de hoje no catálogo BlueHabit
      if (task.color == TaskColor.blue && task.habitId != null) {
        final habit = await _isar.blueHabits
            .filter()
            .habitIdEqualTo(task.habitId!)
            .findFirst();
        if (habit != null && habit.lastCompletedDate != null) {
          final now = _clock();
          if (habit.lastCompletedDate!.year == now.year &&
              habit.lastCompletedDate!.month == now.month &&
              habit.lastCompletedDate!.day == now.day) {
            habit.lastCompletedDate = null;
            habit.updatedAt = now;
            await _isar.blueHabits.put(habit);
          }
        }
      }

      await _promoteReopenedPastTaskIfNeededInTxn(task, _clock());
      restoredTask = task;
    });

    if (restoredTask == null) return false;
    try {
      await AlarmReconciler.reconcile(_isar);
    } catch (e) {
      debugPrint('undoCompletion reconcile warning: $e');
    }
    return true;
  }

  /// Alterna uma subtarefa de forma centralizada e atômica (N-12), mantendo
  /// coerência entre progresso de subtarefas, status da tarefa principal e XP.
  Future<Task?> toggleSubtask(int taskId, int subtaskIndex) async {
    Task? updated;
    bool? parentCompletedNow;

    await _isar.writeTxn(() async {
      final task = await _isar.tasks.get(taskId);
      if (task == null || subtaskIndex < 0 || subtaskIndex >= task.subtasks.length) return;

      final sub = task.subtasks[subtaskIndex];
      final now = _clock();
      final targetSubDone = !sub.isCompleted;
      sub.isCompleted = targetSubDone;
      sub.completedAt = targetSubDone ? now : null;

      int xpDelta = targetSubDone ? 3 : -3;
      if (targetSubDone) {
        for (final m in sub.miniTasks) {
          if (!m.isCompleted) {
            m.isCompleted = true;
            m.completedAt = now;
            xpDelta += 5;
          }
        }
      } else {
        for (final m in sub.miniTasks) {
          if (m.isCompleted) {
            m.isCompleted = false;
            m.completedAt = null;
            xpDelta -= 5;
          }
        }
      }

      final allDone = task.subtasks.isNotEmpty && task.subtasks.every((s) => s.isCompleted);
      if (allDone && task.status != TaskStatus.completed) {
        task.status = TaskStatus.completed;
        task.completedOnDate = now;
        task.completedAt = now;
        if (task.isWeekendTask) task.archivedAt = now;
        xpDelta += XpService.xpForAction(task.color);
        parentCompletedNow = true;
        await _syncLinkedTasksInTxn(task, completed: true, now: now);
      } else if (!targetSubDone && task.status == TaskStatus.completed) {
        task.status = TaskStatus.active;
        task.completedOnDate = null;
        task.completedAt = null;
        task.archivedAt = null;
        xpDelta -= XpService.xpForAction(task.color);
        parentCompletedNow = false;
        await _syncLinkedTasksInTxn(task, completed: false, now: now);
      }

      task.version++;
      await _isar.tasks.put(task);
      await CalendarSyncDelegate.markTaskModifiedInTxn(_isar, task, now);
      await _syncWeekendSubtasksInTxn(task);
      if (parentCompletedNow != null && task.color == TaskColor.blue && task.habitId != null) {
        await _syncBlueHabitCompletionDateInTxn(task.habitId!, completed: parentCompletedNow!, now: now);
      }
      if (xpDelta != 0) {
        await _xp.applyXpInTxn(
          xpDelta,
          targetSubDone ? 'Subtarefa concluída' : 'Subtarefa reaberta',
        );
      }
      updated = task;
    });

    if (updated != null && parentCompletedNow != null) {
      await _syncAlarmsAfterCompletionChange(updated!, completed: parentCompletedNow!);
    }
    return updated;
  }

  /// Alterna uma MiniTask de forma centralizada e atômica (N-12), propagando
  /// conclusão/reabertura à subtarefa e à tarefa principal.
  Future<Task?> toggleMiniTask(int taskId, int subtaskIndex, int miniIndex) async {
    Task? updated;
    bool? parentCompletedNow;

    await _isar.writeTxn(() async {
      final task = await _isar.tasks.get(taskId);
      if (task == null || subtaskIndex < 0 || subtaskIndex >= task.subtasks.length) return;
      final sub = task.subtasks[subtaskIndex];
      if (miniIndex < 0 || miniIndex >= sub.miniTasks.length) return;

      final mini = sub.miniTasks[miniIndex];
      final now = _clock();
      final targetMiniDone = !mini.isCompleted;
      mini.isCompleted = targetMiniDone;
      mini.completedAt = targetMiniDone ? now : null;

      int xpDelta = targetMiniDone ? 5 : -5;

      final allMinisDone = sub.miniTasks.isNotEmpty && sub.miniTasks.every((m) => m.isCompleted);
      if (allMinisDone && !sub.isCompleted) {
        sub.isCompleted = true;
        sub.completedAt = now;
        xpDelta += 3;
      } else if (!targetMiniDone && sub.isCompleted) {
        sub.isCompleted = false;
        sub.completedAt = null;
        xpDelta -= 3;
      }

      final allSubsDone = task.subtasks.isNotEmpty && task.subtasks.every((s) => s.isCompleted);
      if (allSubsDone && task.status != TaskStatus.completed) {
        task.status = TaskStatus.completed;
        task.completedOnDate = now;
        task.completedAt = now;
        if (task.isWeekendTask) task.archivedAt = now;
        xpDelta += XpService.xpForAction(task.color);
        parentCompletedNow = true;
        await _syncLinkedTasksInTxn(task, completed: true, now: now);
      } else if (!targetMiniDone && task.status == TaskStatus.completed) {
        task.status = TaskStatus.active;
        task.completedOnDate = null;
        task.completedAt = null;
        task.archivedAt = null;
        xpDelta -= XpService.xpForAction(task.color);
        parentCompletedNow = false;
        await _syncLinkedTasksInTxn(task, completed: false, now: now);
      }

      task.version++;
      await _isar.tasks.put(task);
      await CalendarSyncDelegate.markTaskModifiedInTxn(_isar, task, now);
      await _syncWeekendSubtasksInTxn(task);
      if (parentCompletedNow != null && task.color == TaskColor.blue && task.habitId != null) {
        await _syncBlueHabitCompletionDateInTxn(task.habitId!, completed: parentCompletedNow!, now: now);
      }
      if (xpDelta != 0) {
        await _xp.applyXpInTxn(
          xpDelta,
          targetMiniDone ? 'Mini-tarefa concluída' : 'Mini-tarefa reaberta',
        );
      }
      updated = task;
    });

    if (updated != null && parentCompletedNow != null) {
      await _syncAlarmsAfterCompletionChange(updated!, completed: parentCompletedNow!);
    }
    return updated;
  }

  /// Deleta task e estorna atomicamente todo o XP (pai + subtarefas + mini-tasks).
  /// Se [endHabit] for true, desativa a recorrência do hábito em todas as cópias.
  Future<void> deleteTask(Id dayId, Id taskId, {bool endHabit = false}) async {
    final preTask = await _isar.tasks.get(taskId);
    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);

    if (preTask != null && preTask.color == TaskColor.blue) {
      if (endHabit && preTask.habitId != null) {
        await terminateBlueHabitFromToday(preTask.habitId!);
        return;
      } else if (preTask.habitId != null) {
        await AlarmService.cancelHabitAlarmForDay(preTask.habitId!, today);
      }
    }

    String? imageToDelete;
    bool deleted = false;

    await _isar.writeTxn(() async {
      final freshTask = await _isar.tasks.get(taskId);
      final day = await _isar.routineDays.get(dayId);
      if (day != null) {
        await day.tasks.load();
        day.tasks.removeWhere((t) => t.id == taskId);
        await day.tasks.save();
      }
      if (freshTask != null) {
        imageToDelete = freshTask.imageFileName;
        final earnedXp = calculateEarnedXp(freshTask);
        bool hasOtherCompletedSameRoot = false;
        if (earnedXp > 0 &&
            freshTask.color != TaskColor.blue &&
            freshTask.rootId != null &&
            freshTask.rootId!.isNotEmpty) {
          final others = await _isar.tasks
              .filter()
              .rootIdEqualTo(freshTask.rootId)
              .statusEqualTo(TaskStatus.completed)
              .findAll();
          hasOtherCompletedSameRoot = others.any((o) => o.id != freshTask.id);
        }
        if (earnedXp > 0 && !hasOtherCompletedSameRoot) {
          await _xp.applyXpInTxn(
            -earnedXp,
            'Task deletada (${freshTask.color.name})',
          );
        }
        await CalendarSyncDelegate.markDeletedByRootIdInTxn(_isar, freshTask.rootId, now);
        await _isar.tasks.delete(taskId);
        deleted = true;
      }
    });

    if (imageToDelete != null) {
      await _deleteImageIfUnreferenced(imageToDelete);
    }

    if (deleted) {
      await AlarmService.cancelAllForTask(taskId);
    }
  }

  Future<void> _deleteImageIfUnreferenced(String? fileName) async {
    if (fileName == null || fileName.isEmpty) return;
    final refs = await _isar.tasks.filter().imageFileNameEqualTo(fileName).count();
    if (refs == 0) {
      await ImageService.deleteImage(fileName);
    }
  }

  Future<void> moveTaskToDay(Id taskId, Id newDayId, {int? targetIndex}) async {
    await _isar.writeTxn(() async {
      final task = await _isar.tasks.get(taskId);
      if (task == null) return;

      // Atualizar divisão de preferência do hábito mestre se for tarefa azul
      if (task.color == TaskColor.blue && task.habitId != null) {
        final habit = await _isar.blueHabits.filter().habitIdEqualTo(task.habitId!).findFirst();
        final newDay = await _isar.routineDays.get(newDayId);
        if (habit != null && newDay != null && newDay.division != DivisionType.tomorrow) {
          habit.targetDivision = newDay.division;
          habit.updatedAt = DateTime.now();
          await _isar.blueHabits.put(habit);
        }
      }

      final oldDay = await _isar.routineDays.filter().tasks((q) => q.idEqualTo(taskId)).findFirst();
      if (oldDay != null) {
        if (oldDay.id == newDayId) return;
        await oldDay.tasks.load();
        oldDay.tasks.remove(task);
        await oldDay.tasks.save();
      }

      final newDay = await _isar.routineDays.get(newDayId);
      if (newDay != null) {
        await newDay.tasks.load();
        final existingTasks = newDay.tasks.toList()
          ..sort((a, b) => a.sortOrder != b.sortOrder
              ? a.sortOrder.compareTo(b.sortOrder)
              : a.createdAt.compareTo(b.createdAt));

        if (targetIndex != null && targetIndex >= 0 && targetIndex <= existingTasks.length) {
          existingTasks.insert(targetIndex, task);
        } else {
          existingTasks.add(task);
        }

        for (int i = 0; i < existingTasks.length; i++) {
          existingTasks[i].sortOrder = i;
        }
        await _isar.tasks.putAll(existingTasks);
        await CalendarSyncDelegate.markModifiedByRootIdInTxn(_isar, task.rootId, _clock());
        if (task.color == TaskColor.blue && task.habitId != null) {
          await CalendarSyncDelegate.markModifiedByHabitIdInTxn(_isar, task.habitId, _clock());
        }

        newDay.tasks.clear();
        newDay.tasks.addAll(existingTasks);
        await newDay.tasks.save();
      }
    });
  }

  Future<void> reorderTasks(Id dayId, int oldIndex, int newIndex) async {
    await _isar.writeTxn(() async {
      final day = await _isar.routineDays.get(dayId);
      if (day == null) return;
      await day.tasks.load();

      final tasks = day.tasks.toList()
        ..sort((a, b) => a.sortOrder != b.sortOrder
            ? a.sortOrder.compareTo(b.sortOrder)
            : a.createdAt.compareTo(b.createdAt));

      if (oldIndex < newIndex) newIndex -= 1;
      final task = tasks.removeAt(oldIndex);
      tasks.insert(newIndex, task);

      // A14: usar putAll para gravar N tasks em uma única operação
      for (int i = 0; i < tasks.length; i++) {
        tasks[i].sortOrder = i;
      }
      await _isar.tasks.putAll(tasks);
    });
  }

  Future<TaskCompletionReceipt?> toggleTask(Task task) async {
    final result = await _setTaskCompletion(task.id, targetCompleted: null);
    final updated = result.task;
    if (updated != null) {
      task.status = updated.status;
      task.completedOnDate = updated.completedOnDate;
      task.completedAt = updated.completedAt;
      task.archivedAt = updated.archivedAt;
      task.subtasks = updated.subtasks;
    }
    return result.receipt;
  }

  /// Retorna IDs de tarefas vinculadas EXCLUSIVAMENTE a rotinas anteriores a hoje,
  /// cujos snapshots históricos não devem ser reescritos retroativamente (BUG-02a).
  Future<Set<int>> _getHistoricalOnlyTaskIdsInTxn() async {
    final today = _today();
    final allRoutines = await _isar.routines.where().findAll();
    final historicalIds = <int>{};
    final activeRoutineTaskIds = <int>{};

    for (final r in allRoutines) {
      final rDate = DateTime(r.date.year, r.date.month, r.date.day);
      final isPast = rDate.isBefore(today);
      await r.days.load();
      for (final d in r.days) {
        await d.tasks.load();
        for (final t in d.tasks) {
          if (isPast) {
            historicalIds.add(t.id);
          } else {
            activeRoutineTaskIds.add(t.id);
          }
        }
      }
    }
    historicalIds.removeAll(activeRoutineTaskIds);
    return historicalIds;
  }

  Future<void> _syncBlueHabitCompletionDateInTxn(
    String habitId, {
    required bool completed,
    required DateTime now,
  }) async {
    final habit = await _isar.blueHabits.filter().habitIdEqualTo(habitId).findFirst();
    if (habit == null) return;
    final today = DateTime(now.year, now.month, now.day);
    if (completed) {
      habit.lastCompletedDate = today;
    } else if (habit.lastCompletedDate != null &&
        habit.lastCompletedDate!.year == today.year &&
        habit.lastCompletedDate!.month == today.month &&
        habit.lastCompletedDate!.day == today.day) {
      habit.lastCompletedDate = null;
    }
    habit.updatedAt = now;
    await _isar.blueHabits.put(habit);
  }

  List<Subtask> _cloneSubtasksDeep(List<Subtask> source) {
    return source
        .map(
          (s) => Subtask()
            ..text = s.text
            ..createdAt = s.createdAt
            ..sortOrder = s.sortOrder
            ..isCompleted = s.isCompleted
            ..completedAt = s.completedAt
            ..miniTasks = s.miniTasks
                .map(
                  (m) => MiniTask()
                    ..text = m.text
                    ..sortOrder = m.sortOrder
                    ..isCompleted = m.isCompleted
                    ..completedAt = m.completedAt,
                )
                .toList(),
        )
        .toList();
  }

  /// Sincroniza progresso parcial de subtarefas/mini-tasks entre a origem de FDS
  /// e cópias ativas (hoje/futuras), sem reescrever snapshots históricos passados (BUG-05).
  Future<void> _syncWeekendSubtasksInTxn(Task primary) async {
    final int? originId = primary.weekendOriginId ??
        (primary.isWeekendTask ? primary.id : null);
    if (originId == null) return;

    final historicalIds = await _getHistoricalOnlyTaskIdsInTxn();
    final targets = <Task>[];

    if (originId != primary.id) {
      final origin = await _isar.tasks.get(originId);
      if (origin != null) targets.add(origin);
    }
    final copies = await _isar.tasks
        .filter()
        .weekendOriginIdEqualTo(originId)
        .findAll();
    for (final copy in copies) {
      if (copy.id != primary.id && !historicalIds.contains(copy.id)) {
        targets.add(copy);
      }
    }

    for (final target in targets) {
      target.subtasks = _cloneSubtasksDeep(primary.subtasks);
      target.hasSubtasks = target.subtasks.isNotEmpty;
      target.version++;
      await _isar.tasks.put(target);
    }
  }

  /// Se uma tarefa não-azul pertencente apenas a uma rotina passada for reaberta hoje,
  /// promove uma cópia ativa na rotina de hoje (ou Inbox caso ainda não exista rotina hoje)
  /// evitando que desapareça no filtro de supersededRoutineTaskIds (BUG-02b).
  Future<void> _promoteReopenedPastTaskIfNeededInTxn(Task task, DateTime now) async {
    if (task.color == TaskColor.blue) return;
    if (task.isInboxTask) return;
    if (task.isWeekendTask && task.weekendOriginId == null) return;

    final historicalIds = await _getHistoricalOnlyTaskIdsInTxn();
    if (!historicalIds.contains(task.id)) return;

    final today = DateTime(now.year, now.month, now.day);
    final todayEnd = DateTime(today.year, today.month, today.day, 23, 59, 59, 999);
    final todayRoutine = await _isar.routines
        .filter()
        .dateBetween(today, todayEnd)
        .findFirst();

    if (todayRoutine != null) {
      await todayRoutine.days.load();
      for (final d in todayRoutine.days) {
        await d.tasks.load();
        if (d.tasks.any((t) =>
            t.rootId != null &&
            task.rootId != null &&
            t.rootId == task.rootId &&
            t.status == TaskStatus.active)) {
          return;
        }
      }
      RoutineDay? morning;
      for (final d in todayRoutine.days) {
        if (d.division == DivisionType.morning) {
          morning = d;
          break;
        }
      }
      morning ??= todayRoutine.days.isNotEmpty ? todayRoutine.days.first : null;
      if (morning != null) {
        await morning.tasks.load();
        int maxSort = -1;
        for (final t in morning.tasks) {
          if (t.sortOrder > maxSort) maxSort = t.sortOrder;
        }
        final promoted = _copyTask(task, task.color, today)
          ..status = TaskStatus.active
          ..completedAt = null
          ..completedOnDate = null
          ..archivedAt = null
          ..sortOrder = maxSort + 1
          ..imageFileName = task.imageFileName
          ..hasImage = task.imageFileName != null;
        await _isar.tasks.put(promoted);
        morning.tasks.add(promoted);
        await morning.tasks.save();
        return;
      }
    }

    // Sem rotina de hoje: disponibiliza uma cópia ativa na Caixa de Entrada (Inbox)
    final inboxCopy = _copyTask(task, task.color, today)
      ..isInboxTask = true
      ..isWeekendTask = false
      ..weekendOriginId = null
      ..status = TaskStatus.active
      ..completedAt = null
      ..completedOnDate = null
      ..archivedAt = null
      ..imageFileName = task.imageFileName
      ..hasImage = task.imageFileName != null;
    await _isar.tasks.put(inboxCopy);
  }

  /// Sincroniza dentro da mesma [writeTxn] todas as entidades ligadas à mesma
  /// obrigação lógica (origem/cópias de FDS e cópias permanentes com mesmo `rootId`)
  /// SEM duplicar XP e preservando snapshots históricos de rotinas passadas (BUG-02a).
  Future<List<int>> _syncLinkedTasksInTxn(
    Task primary, {
    required bool completed,
    required DateTime now,
  }) async {
    final syncedIds = <int>[primary.id];
    final toSync = <Task>[];

    // 1. Se for cópia de FDS, sincronizar a origem no backlog (marcando archivedAt ao concluir)
    if (primary.weekendOriginId != null) {
      final origin = await _isar.tasks.get(primary.weekendOriginId!);
      if (origin != null && origin.id != primary.id) {
        toSync.add(origin);
      }
      final siblings = await _isar.tasks
          .filter()
          .weekendOriginIdEqualTo(primary.weekendOriginId)
          .findAll();
      for (final sib in siblings) {
        if (sib.id != primary.id) toSync.add(sib);
      }
    }

    // 2. Se for origem no backlog de FDS, sincronizar quaisquer cópias em rotinas
    if (primary.isWeekendTask && primary.weekendOriginId == null) {
      final copies = await _isar.tasks
          .filter()
          .weekendOriginIdEqualTo(primary.id)
          .findAll();
      for (final copy in copies) {
        if (copy.id != primary.id) toSync.add(copy);
      }
    }

    // 3. Se for tarefa não-azul com rootId, sincronizar cópias da mesma obrigação lógica
    // (hábitos azuis são ocorrências diárias independentes e preservam histórico próprio).
    if (primary.rootId != null &&
        primary.rootId!.isNotEmpty &&
        primary.color != TaskColor.blue) {
      final sameRoot = await _isar.tasks
          .filter()
          .rootIdEqualTo(primary.rootId)
          .findAll();
      for (final other in sameRoot) {
        if (other.id != primary.id && !toSync.any((e) => e.id == other.id)) {
          toSync.add(other);
        }
      }
    }

    // Fast-path: evita carregar todo o histórico de rotinas quando não há cópias vinculadas
    if (toSync.isEmpty) return syncedIds;

    final historicalIds = await _getHistoricalOnlyTaskIdsInTxn();

    for (final other in toSync) {
      // BUG-02a: nunca reescreve snapshots pertencentes exclusivamente a dias passados
      if (historicalIds.contains(other.id)) continue;

      final otherCompleted = other.status == TaskStatus.completed;
      if (otherCompleted == completed &&
          (!completed || !other.isWeekendTask || other.archivedAt != null)) {
        continue;
      }
      other.status = completed ? TaskStatus.completed : TaskStatus.active;
      other.completedOnDate = completed ? now : null;
      other.completedAt = completed ? now : null;
      if (other.isWeekendTask && other.weekendOriginId == null) {
        other.archivedAt = completed ? now : null;
      }
      other.version++;
      await _isar.tasks.put(other);
      syncedIds.add(other.id);
    }

    return syncedIds;
  }

  Future<void> _syncAlarmsAfterCompletionChange(
    Task task, {
    required bool completed,
    List<int> syncedTaskIds = const [],
  }) async {
    if (completed) {
      final idsToCancel = <int>{task.id, ...syncedTaskIds};
      for (final id in idsToCancel) {
        await AlarmService.cancelAlarm(id);
        await AlarmService.cancelRedTaskNotification(id);
      }
      if (task.color == TaskColor.blue && task.habitId != null) {
        final now = _clock();
        await AlarmService.cancelHabitAlarmForDay(
          task.habitId!,
          DateTime(now.year, now.month, now.day),
        );
      }
    } else {
      try {
        await AlarmReconciler.reconcile(_isar);
      } catch (e) {
        debugPrint('_syncAlarmsAfterCompletionChange reconcile warning: $e');
      }
    }
  }

  /// Transição atômica e idempotente de conclusão + XP dentro de uma única [writeTxn].
  /// Quando [targetCompleted] é null, alterna o estado atual lido dentro da transação.
  Future<({Task? task, TaskCompletionReceipt? receipt})> _setTaskCompletion(
    int taskId, {
    required bool? targetCompleted,
  }) async {
    Task? updatedTask;
    bool? nowCompleted;
    TaskCompletionReceipt? receipt;
    List<int> syncedIds = const [];

    await _isar.writeTxn(() async {
      final task = await _isar.tasks.get(taskId);
      if (task == null) return;

      final isCurrentlyCompleted = task.status == TaskStatus.completed;
      final desired = targetCompleted ?? !isCurrentlyCompleted;
      if (desired == isCurrentlyCompleted) return; // idempotente sob concorrência

      final now = _clock();
      nowCompleted = desired;
      int subtasksXpDelta = 0;

      final prevSubs = task.subtasks.map((s) => s.isCompleted).toList(growable: false);
      final prevMinis = task.subtasks
          .map((s) => s.miniTasks.map((m) => m.isCompleted).toList(growable: false))
          .toList(growable: false);

      task.status = desired ? TaskStatus.completed : TaskStatus.active;
      task.completedOnDate = desired ? now : null;
      task.completedAt = desired ? now : null;
      if (task.isWeekendTask && task.weekendOriginId == null) {
        task.archivedAt = desired ? now : null;
      }
      task.version++;

      // Cascata em subtasks e mini-tasks
      if (desired) {
        for (final sub in task.subtasks) {
          if (!sub.isCompleted) {
            sub.isCompleted = true;
            sub.completedAt = now;
            subtasksXpDelta += 3;
          }
          for (final mini in sub.miniTasks) {
            if (!mini.isCompleted) {
              mini.isCompleted = true;
              mini.completedAt = now;
              subtasksXpDelta += 5;
            }
          }
        }
      } else {
        for (final sub in task.subtasks) {
          if (sub.isCompleted) {
            sub.isCompleted = false;
            sub.completedAt = null;
            subtasksXpDelta -= 3;
          }
          for (final mini in sub.miniTasks) {
            if (mini.isCompleted) {
              mini.isCompleted = false;
              mini.completedAt = null;
              subtasksXpDelta -= 5;
            }
          }
        }
      }

      await _isar.tasks.put(task);
      await CalendarSyncDelegate.markModifiedByRootIdInTxn(_isar, task.rootId, now);
      if (task.color == TaskColor.blue && task.habitId != null) {
        await CalendarSyncDelegate.markModifiedByHabitIdInTxn(_isar, task.habitId, now);
      }

      // Sincronização bidirecional de origem/cópias (FDS e rootId permanente) SEM duplicar XP
      syncedIds = await _syncLinkedTasksInTxn(task, completed: desired, now: now);

      // Se for hábito azul, atualizar lastCompletedDate no catálogo BlueHabit
      if (task.color == TaskColor.blue && task.habitId != null) {
        final habit = await _isar.blueHabits
            .filter()
            .habitIdEqualTo(task.habitId!)
            .findFirst();
        if (habit != null) {
          final today = DateTime(now.year, now.month, now.day);
          if (desired) {
            habit.lastCompletedDate = today;
          } else if (habit.lastCompletedDate != null &&
              habit.lastCompletedDate!.year == today.year &&
              habit.lastCompletedDate!.month == today.month &&
              habit.lastCompletedDate!.day == today.day) {
            habit.lastCompletedDate = null;
          }
          habit.updatedAt = now;
          await _isar.blueHabits.put(habit);
        }
      }

      final desc = '${desired ? "Task" : "Desmarcou task"} (${task.color.name})';
      final mainXp = XpService.xpForAction(task.color);
      final totalXpDelta = (desired ? mainXp : -mainXp) + subtasksXpDelta;
      await _xp.applyXpInTxn(desired ? mainXp : -mainXp, desc);
      if (subtasksXpDelta != 0) {
        await _xp.applyXpInTxn(
          subtasksXpDelta,
          desired ? 'Subtasks concluídas em cascata' : 'Subtasks desmarcadas em cascata',
        );
      }

      if (!desired) {
        await _promoteReopenedPastTaskIfNeededInTxn(task, now);
      }

      if (desired) {
        receipt = TaskCompletionReceipt(
          taskId: task.id,
          expectedVersion: task.version,
          syncedTaskIds: syncedIds,
          totalXpDelta: totalXpDelta,
          previousSubtaskStates: prevSubs,
          previousMiniTaskStates: prevMinis,
        );
      }
      updatedTask = task;
    });

    if (updatedTask == null || nowCompleted == null) {
      return (task: null, receipt: null);
    }

    await _syncAlarmsAfterCompletionChange(
      updatedTask!,
      completed: nowCompleted!,
      syncedTaskIds: syncedIds,
    );

    return (task: updatedTask, receipt: receipt);
  }

  /// Loop de cores: branco → azul → amarelo → branco.
  /// Vermelho NÃO faz parte do loop — é uma mecânica separada via calendário.
  Future<void> cycleColor(Task task) async {
    final fresh = await _isar.tasks.get(task.id);
    if (fresh == null || fresh.status == TaskStatus.completed) return; // BUG-06
    task.color = fresh.color;
    task.status = fresh.status;

    final next = switch (task.color) {
      TaskColor.standard => TaskColor.blue,
      TaskColor.blue     => TaskColor.yellow,
      TaskColor.yellow   => TaskColor.standard,
      TaskColor.red      => TaskColor.standard, // red → reset (nunca deve ocorrer via loop)
    };

    // Ao virar azul: atribuir habitId se não tiver e criar/reativar no catálogo BlueHabit
    if (next == TaskColor.blue) {
      task.habitId ??= HabitIdGenerator.generate();
      task.cadenceAnchor ??= _clock();
      task.isRecurrenceActive = true;
      task.recurrenceEndDate = null;

      final existingHabit = await _isar.blueHabits
          .filter()
          .habitIdEqualTo(task.habitId!)
          .findFirst();

      DivisionType targetDivision = DivisionType.morning;
      final parentDay = await _isar.routineDays
          .filter()
          .tasks((q) => q.idEqualTo(task.id))
          .findFirst();
      if (parentDay != null && parentDay.division != DivisionType.tomorrow) {
        targetDivision = parentDay.division;
      }

      if (existingHabit == null) {
        final newHabit = BlueHabit()
          ..habitId = task.habitId!
          ..text = task.text.trim()
          ..frequency = task.frequency
          ..frequencyDays = List<int>.from(task.frequencyDays)
          ..targetDivision = targetDivision
          ..alarmTime = task.alarmTime
          ..alarmRepeat = task.alarmRepeat
          ..alarmFullScreen = task.alarmFullScreen
          ..isActive = true
          ..cadenceAnchor = task.cadenceAnchor
          ..createdAt = _clock()
          ..updatedAt = _clock();
        await _isar.writeTxn(() => _isar.blueHabits.put(newHabit));
      } else {
        existingHabit.isActive = true;
        existingHabit.recurrenceEndDate = null;
        existingHabit.text = task.text.trim();
        existingHabit.targetDivision = targetDivision;
        existingHabit.updatedAt = _clock();
        await _isar.writeTxn(() => _isar.blueHabits.put(existingHabit));
      }
    }

    // Ao sair do azul: desativar no catálogo BlueHabit e limpar vínculo
    if (task.color == TaskColor.blue && next != TaskColor.blue) {
      final habitId = task.habitId;
      if (habitId != null) {
        await AlarmService.cancelHabitAlarms(habitId);
        final habit = await _isar.blueHabits
            .filter()
            .habitIdEqualTo(habitId)
            .findFirst();
        if (habit != null) {
          habit.isActive = false;
          habit.recurrenceEndDate = _clock();
          habit.updatedAt = _clock();
          await _isar.writeTxn(() async {
            await _isar.blueHabits.put(habit);
            await CalendarSyncDelegate.markDeletedByHabitIdInTxn(_isar, habitId, _clock());
          });
        }
      }
      task.habitId = null;
      task.cadenceAnchor = null;
      task.frequency = FrequencyType.daily;
      task.frequencyDays = [];
      task.isRecurrenceActive = true;
    }

    // Ao voltar para branco (ou entrar em azul), limpar data agendada/prazo residual
    if (next == TaskColor.standard || next == TaskColor.blue) {
      task.scheduledDate = null;
      task.dueDate = null;
      if (next == TaskColor.standard && task.hasAlarm) {
        await AlarmService.cancelAlarm(task.id);
        task.alarmTime = null;
        task.alarmRepeat = false;
      }
    }

    task.color = next;
    await _isar.writeTxn(() async {
      await _isar.tasks.put(task);
      await CalendarSyncDelegate.markModifiedByRootIdInTxn(_isar, task.rootId, _clock());
    });
  }

  /// Desvincula e desativa um [BlueHabit] quando sua tarefa atual deixa de ser azul
  /// (ex.: conversão para vermelha ou transferência para o fim de semana), preservando
  /// o histórico de ocorrências anteriores.
  Future<void> _detachAndDeactivateBlueHabit(Task task) async {
    if (task.color != TaskColor.blue) return;
    final oldHabitId = task.habitId;
    if (oldHabitId != null) {
      await AlarmService.cancelHabitAlarms(oldHabitId);
      final habit = await _isar.blueHabits.filter().habitIdEqualTo(oldHabitId).findFirst();
      if (habit != null) {
        final now = _clock();
        habit.isActive = false;
        habit.recurrenceEndDate = DateTime(now.year, now.month, now.day);
        habit.updatedAt = now;
        await _isar.writeTxn(() async {
          await _isar.blueHabits.put(habit);
          await CalendarSyncDelegate.markDeletedByHabitIdInTxn(_isar, oldHabitId, now);
        });
      }
    }
    task.habitId = null;
    task.cadenceAnchor = null;
    task.frequency = FrequencyType.daily;
    task.frequencyDays = [];
    task.recurrenceEndDate = null;
  }

  /// Define a task como vermelha com data agendada.
  /// Mecânica separada do loop de cores.
  Future<void> setTaskRed(Task task, DateTime scheduledDate) async {
    final fresh = await _isar.tasks.get(task.id);
    if (fresh == null || fresh.status == TaskStatus.completed) return; // BUG-06
    task.color = fresh.color;
    task.status = fresh.status;

    if (task.color == TaskColor.blue) {
      await _detachAndDeactivateBlueHabit(task);
    }
    task.color = TaskColor.red;
    task.scheduledDate = scheduledDate;
    task.dueDate = scheduledDate;
    if (task.hasAlarm) {
      task.alarmIndependent = true;
      // Ajustar data do alarme para a nova data agendada, mantendo o horário original
      final t = task.alarmTime!;
      task.alarmTime = DateTime(
        scheduledDate.year,
        scheduledDate.month,
        scheduledDate.day,
        t.hour,
        t.minute,
      );
    }
    // BUG-07: salvar no banco ANTES de agendar alarme para garantir consistência
    await _isar.writeTxn(() async {
      await _isar.tasks.put(task);
      await CalendarSyncDelegate.markModifiedByRootIdInTxn(_isar, task.rootId, _clock());
    });
    // Ler preferência de som do usuário antes de agendar
    final profile = await _isar.userProfiles.get(1);
    if (task.hasAlarm) {
      // Re-agendar alarme individual para a nova data
      await AlarmService.scheduleAlarm(task, soundEnabled: profile?.alarmSoundEnabled ?? true);
    }
    await AlarmService.scheduleRedTaskNotification(
      task,
      soundEnabled: profile?.alarmSoundEnabled ?? true,
    );
  }

  /// Remove o status vermelho, voltando para branco.
  Future<void> clearTaskRed(Task task) async {
    final fresh = await _isar.tasks.get(task.id);
    if (fresh == null || fresh.status == TaskStatus.completed) return; // BUG-06
    task.color = fresh.color;
    task.status = fresh.status;

    // BUG-12: cancelar também o alarme individual (slots 0-2) além do slot 9
    if (task.hasAlarm) {
      await AlarmService.cancelAlarm(task.id);
      task.alarmTime = null;
      task.alarmRepeat = false;
      task.alarmFullScreen = false;
    }
    task.color = TaskColor.standard;
    task.scheduledDate = null;
    task.dueDate = null;
    task.alarmIndependent = false;
    await _isar.writeTxn(() async {
      await _isar.tasks.put(task);
      await CalendarSyncDelegate.markModifiedByRootIdInTxn(_isar, task.rootId, _clock());
    });
    await AlarmService.cancelRedTaskNotification(task.id);
  }

  // ─── Alarme Individual (Fase 3) ──────────────────────────────────

  /// Define (ou atualiza) o alarme de uma task.
  /// [time] deve ser um DateTime com a data e hora exatas do alarme.
  /// [repeat] = true para repetir 3x a cada 5 min.
  /// [fullScreen] = true para habilitar modo alarme completo (tela cheia).
  Future<void> setAlarm(
    Task task,
    DateTime time, {
    bool repeat = false,
    bool fullScreen = false,
    bool? independent,
  }) async {
    task.alarmTime = time;
    task.alarmRepeat = repeat;
    task.alarmFullScreen = fullScreen;
    task.alarmIndependent = independent ?? (task.color == TaskColor.red || task.alarmIndependent);
    task.version++;
    await _isar.writeTxn(() async {
      await _isar.tasks.put(task);
      await CalendarSyncDelegate.markModifiedByRootIdInTxn(_isar, task.rootId, _clock());
      if (task.color == TaskColor.blue && task.habitId != null) {
        await CalendarSyncDelegate.markModifiedByHabitIdInTxn(_isar, task.habitId, _clock());
      }
    });

    final profile = await _isar.userProfiles.get(1);
    final soundEnabled = profile?.alarmSoundEnabled ?? true;

    // Resposta do usuário: vermelha toca as duas (alarme pontual + notificação das 8h)
    if (task.color == TaskColor.red) {
      await AlarmService.scheduleRedTaskNotification(task, soundEnabled: soundEnabled);
    }

    // Se for azul com hábito, sincronizar com BlueHabit mestre e re-agendar janela
    if (task.color == TaskColor.blue && task.habitId != null) {
      final habit = await _isar.blueHabits
          .filter()
          .habitIdEqualTo(task.habitId!)
          .findFirst();
      if (habit != null) {
        habit.alarmTime = time;
        habit.alarmRepeat = repeat;
        habit.alarmFullScreen = fullScreen;
        habit.updatedAt = DateTime.now();
        await _isar.writeTxn(() => _isar.blueHabits.put(habit));
        await AlarmService.refreshHabitAlarmsForHabit(
          habit,
          includeToday: false,
          soundEnabled: soundEnabled,
        );
      }
    }

    await AlarmService.scheduleAlarm(task, soundEnabled: soundEnabled);
  }

  /// Remove o alarme de uma task.
  Future<void> clearAlarm(Task task) async {
    await AlarmService.cancelAlarm(task.id);
    task.alarmTime = null;
    task.alarmRepeat = false;
    task.alarmFullScreen = false;
    await _isar.writeTxn(() async {
      await _isar.tasks.put(task);
      await CalendarSyncDelegate.markModifiedByRootIdInTxn(_isar, task.rootId, _clock());
      if (task.color == TaskColor.blue && task.habitId != null) {
        await CalendarSyncDelegate.markModifiedByHabitIdInTxn(_isar, task.habitId, _clock());
      }
    });

    // Se for azul com hábito, cancelar alarmes futuros e atualizar BlueHabit
    if (task.color == TaskColor.blue && task.habitId != null) {
      await AlarmService.cancelHabitAlarms(task.habitId!);
      final habit = await _isar.blueHabits
          .filter()
          .habitIdEqualTo(task.habitId!)
          .findFirst();
      if (habit != null) {
        habit.alarmTime = null;
        habit.alarmRepeat = false;
        habit.alarmFullScreen = false;
        habit.updatedAt = DateTime.now();
        await _isar.writeTxn(() => _isar.blueHabits.put(habit));
      }
    }

    // Se for vermelha, ao limpar o alarme individual devemos re-agendar a notificação padrão das 8h (slot 9)
    if (task.color == TaskColor.red) {
      final profile = await _isar.userProfiles.get(1);
      await AlarmService.scheduleRedTaskNotification(task, soundEnabled: profile?.alarmSoundEnabled ?? true);
    }
  }

  /// Configura ou atualiza o alarme diretamente no catálogo mestre [BlueHabit],
  /// sincronizando a ocorrência de hoje (se existir) sem criar [Task] transitória órfã.
  Future<void> setHabitAlarm(
    String habitId,
    DateTime time, {
    bool repeat = false,
    bool fullScreen = false,
  }) async {
    final habit = await _isar.blueHabits.filter().habitIdEqualTo(habitId).findFirst();
    if (habit == null) return;

    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);
    final normalizedTodayAlarm = DateTime(
      today.year,
      today.month,
      today.day,
      time.hour,
      time.minute,
    );

    habit.alarmTime = normalizedTodayAlarm;
    habit.alarmRepeat = repeat;
    habit.alarmFullScreen = fullScreen;
    habit.updatedAt = now;

    final todayTask = await resolveHabitTaskForToday(habitId, createIfMissing: false);

    await _isar.writeTxn(() async {
      await _isar.blueHabits.put(habit);
      await CalendarSyncDelegate.markModifiedByHabitIdInTxn(_isar, habitId, now);
      if (todayTask != null) {
        todayTask.alarmTime = normalizedTodayAlarm;
        todayTask.alarmRepeat = repeat;
        todayTask.alarmFullScreen = fullScreen;
        await _isar.tasks.put(todayTask);
      }
    });

    final profile = await _isar.userProfiles.get(1);
    final soundEnabled = profile?.alarmSoundEnabled ?? true;

    if (todayTask != null) {
      if (todayTask.status != TaskStatus.completed) {
        await AlarmService.scheduleAlarm(todayTask, soundEnabled: soundEnabled);
      } else {
        await AlarmService.cancelAlarm(todayTask.id);
      }
      await AlarmService.refreshHabitAlarmsForHabit(
        habit,
        includeToday: false,
        soundEnabled: soundEnabled,
      );
    } else {
      await AlarmService.refreshHabitAlarmsForHabit(
        habit,
        includeToday: true,
        soundEnabled: soundEnabled,
      );
    }
  }

  /// Remove o alarme diretamente de um [BlueHabit] e da ocorrência de hoje (se existir).
  Future<void> clearHabitAlarm(String habitId) async {
    final habit = await _isar.blueHabits.filter().habitIdEqualTo(habitId).findFirst();
    final todayTask = await resolveHabitTaskForToday(habitId, createIfMissing: false);

    if (todayTask != null) {
      await AlarmService.cancelAlarm(todayTask.id);
    }
    await AlarmService.cancelHabitAlarms(habitId);

    await _isar.writeTxn(() async {
      await CalendarSyncDelegate.markModifiedByHabitIdInTxn(_isar, habitId, _clock());
      if (habit != null) {
        habit.alarmTime = null;
        habit.alarmRepeat = false;
        habit.alarmFullScreen = false;
        habit.updatedAt = _clock();
        await _isar.blueHabits.put(habit);
      }
      if (todayTask != null) {
        todayTask.alarmTime = null;
        todayTask.alarmRepeat = false;
        todayTask.alarmFullScreen = false;
        await _isar.tasks.put(todayTask);
      }
    });
  }

  /// Renomeia a tarefa. Se for azul com hábito, atualiza o catálogo mestre [BlueHabit]
  /// e reagenda alarmes sem sobrescrever ocorrências de dias passados no histórico.
  Future<void> renameTask(int taskId, String newText) async {
    final trimmed = newText.trim();
    if (trimmed.isEmpty) return;

    Task? updatedTask;
    BlueHabit? updatedHabit;

    await _isar.writeTxn(() async {
      final task = await _isar.tasks.get(taskId);
      if (task == null) return;
      task.text = trimmed;
      await _isar.tasks.put(task);
      await CalendarSyncDelegate.markModifiedByRootIdInTxn(_isar, task.rootId, _clock());
      updatedTask = task;

      if (task.color == TaskColor.blue && task.habitId != null) {
        await CalendarSyncDelegate.markModifiedByHabitIdInTxn(_isar, task.habitId, _clock());
        final habit = await _isar.blueHabits
            .filter()
            .habitIdEqualTo(task.habitId!)
            .findFirst();
        if (habit != null) {
          habit.text = trimmed;
          habit.updatedAt = _clock();
          await _isar.blueHabits.put(habit);
          updatedHabit = habit;
        }
      }
    });

    if (updatedTask == null) return;
    final profile = await _isar.userProfiles.get(1);
    final soundEnabled = profile?.alarmSoundEnabled ?? true;

    if (updatedTask!.hasAlarm && updatedTask!.status != TaskStatus.completed) {
      await AlarmService.scheduleAlarm(updatedTask!, soundEnabled: soundEnabled);
    }
    if (updatedTask!.color == TaskColor.red && updatedTask!.status != TaskStatus.completed) {
      await AlarmService.scheduleRedTaskNotification(updatedTask!, soundEnabled: soundEnabled);
    }
    if (updatedHabit != null) {
      await AlarmService.refreshHabitAlarmsForHabit(
        updatedHabit!,
        includeToday: false,
        soundEnabled: soundEnabled,
      );
    }
  }

  /// Vincula imagem validada à tarefa e exclui o arquivo anterior SOMENTE após
  /// a persistência no banco ser concluída com sucesso (N-08).
  Future<void> attachTaskImage(int taskId, String fileName) async {
    final isValid = await ImageService.isValidStoredImage(fileName);
    if (!isValid) {
      throw StateError('Arquivo de imagem inválido ou ausente: $fileName');
    }

    String? oldFileNameToDelete;
    bool updated = false;

    await _isar.writeTxn(() async {
      final task = await _isar.tasks.get(taskId);
      if (task == null) return;
      if (task.imageFileName != null && task.imageFileName != fileName) {
        oldFileNameToDelete = task.imageFileName;
      }
      task.imageFileName = fileName;
      task.hasImage = true;
      await _isar.tasks.put(task);
      updated = true;
    });

    if (!updated) {
      // A tarefa não existia: remove o novo arquivo órfão
      await ImageService.deleteImage(fileName);
      return;
    }

    if (oldFileNameToDelete != null) {
      await _deleteImageIfUnreferenced(oldFileNameToDelete);
    }
  }

  /// Seleciona, valida e substitui o anexo de imagem de forma segura (N-08).
  /// Se o usuário cancelar ou ocorrer falha, a imagem anterior permanece intacta.
  Future<String?> replaceTaskImage(int taskId, {bool fromCamera = false}) async {
    final newFileName = await ImageService.pickAndSaveImage(
      taskId.toString(),
      fromCamera: fromCamera,
    );
    if (newFileName == null) return null;

    try {
      await attachTaskImage(taskId, newFileName);
      return newFileName;
    } catch (_) {
      await ImageService.deleteImage(newFileName);
      rethrow;
    }
  }

  /// Registra conclusão de foco Pomodoro com incremento seguro e XP atômico
  Future<void> recordFocusSession(int taskId) async {
    await _isar.writeTxn(() async {
      final fresh = await _isar.tasks.get(taskId);
      if (fresh == null) return;
      fresh.focusCount++;
      fresh.version++;
      await _isar.tasks.put(fresh);
      await _xp.applyXpInTxn(8, 'Sessão de foco concluída 🎯 (${fresh.text})');
    });
  }

  // ── TaskTree (delegado coeso em routine/task_tree_delegate.dart) ─────────
  Future<Task?> renameSubtask(int taskId, int subIndex, String newText) =>
      _tree.renameSubtask(taskId, subIndex, newText);

  Future<Task?> renameMiniTask(
    int taskId,
    int subIndex,
    int miniIndex,
    String newText,
  ) =>
      _tree.renameMiniTask(taskId, subIndex, miniIndex, newText);

  Future<Task?> addSubtask(int taskId, String text) =>
      _tree.addSubtask(taskId, text);

  Future<Task?> addMiniTask(int taskId, int subIndex, String text) =>
      _tree.addMiniTask(taskId, subIndex, text);

  Future<Task?> deleteSubtask(int taskId, int subIndex) =>
      _tree.deleteSubtask(taskId, subIndex);

  Future<Task?> deleteMiniTask(int taskId, int subIndex, int miniIndex) =>
      _tree.deleteMiniTask(taskId, subIndex, miniIndex);

  Future<Task?> reorderSubtasks(int taskId, int oldIndex, int newIndex) =>
      _tree.reorderSubtasks(taskId, oldIndex, newIndex);

  /// Atualiza tarefa do backlog de fim de semana
  Future<void> updateWeekendTask(
    int taskId,
    String text,
    List<String> subtaskTexts, {
    TaskColor? color,
    DateTime? dueDate,
    bool updateSchedule = false,
  }) async {
    await _isar.writeTxn(() async {
      final task = await _isar.tasks.get(taskId);
      if (task == null) return;
      task.text = text.trim();
      for (int i = 0; i < task.subtasks.length && i < subtaskTexts.length; i++) {
        final subText = subtaskTexts[i].trim();
        if (subText.isNotEmpty) {
          task.subtasks[i].text = subText;
        }
      }
      if (color != null) task.color = color;
      if (updateSchedule) {
        task.dueDate = dueDate;
        task.scheduledDate = dueDate;
      }
      task.version++;
      await _isar.tasks.put(task);
      await CalendarSyncDelegate.markModifiedByRootIdInTxn(_isar, task.rootId, _clock());
    });
  }

  Future<void> updateTaskSortOrder(List<Task> tasks) async {
    // A14: putAll é O(1) transação vs N puts individuais
    await _isar.writeTxn(() async {
      for (int i = 0; i < tasks.length; i++) {
        tasks[i].sortOrder = i;
      }
      await _isar.tasks.putAll(tasks);
    });
  }

  Future<void> deleteRoutine(Id routineId) async {
    final routine = await _isar.routines.get(routineId);
    if (routine == null) return;
    await routine.days.load();
    final dayIds = routine.days.map((d) => d.id).toList();
    final taskIds = <Id>[];
    final imagesToDelete = <String>[];
    final alarmsToCancel = <int>[];
    for (final day in routine.days) {
      await day.tasks.load();
      for (final t in day.tasks) {
        if (t.imageFileName != null) {
          imagesToDelete.add(t.imageFileName!);
        }
        if (t.hasAlarm || t.color == TaskColor.red) {
          alarmsToCancel.add(t.id);
        }
      }
      taskIds.addAll(day.tasks.map((t) => t.id));
    }
    await _isar.writeTxn(() async {
      await _isar.tasks.deleteAll(taskIds);
      await _isar.routineDays.deleteAll(dayIds);
      await _isar.routines.delete(routineId);
    });
    for (final taskId in alarmsToCancel) {
      await AlarmService.cancelAllForTask(taskId);
    }
    for (final image in imagesToDelete) {
      await _deleteImageIfUnreferenced(image);
    }
  }

  Future<void> deleteAllPastRoutines() async {
    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);
    final pastRoutines = await _isar.routines.filter().dateLessThan(today).findAll();
    for (final r in pastRoutines) {
      await deleteRoutine(r.id);
    }
  }

  // ── Helpers ──────────────────────────────────────────────────
  Future<Map<DivisionType, List<Task>>> _getEligibleBlueTasks(
    DateTime today,
    Set<String> alreadyPropagatedHabitIds,
  ) async {
    final Map<DivisionType, List<Task>> result = {
      DivisionType.morning: [],
      DivisionType.afternoon: [],
      DivisionType.night: [],
    };

    final activeHabits = await _isar.blueHabits
        .filter()
        .isActiveEqualTo(true)
        .findAll();

    if (activeHabits.isEmpty) return result;

    for (final habit in activeHabits) {
      if (alreadyPropagatedHabitIds.contains(habit.habitId)) {
        continue;
      }

      if (!BlueCadence.isHabitEligibleOn(habit, today)) continue;

      // Se o hábito foi concluído antes da rotina ser criada (Decisão D3):
      final wasCompletedToday = habit.lastCompletedDate != null &&
          habit.lastCompletedDate!.year == today.year &&
          habit.lastCompletedDate!.month == today.month &&
          habit.lastCompletedDate!.day == today.day;

      final task = Task()
        ..rootId = _uuid.v4()
        ..text = habit.text
        ..color = TaskColor.blue
        ..habitId = habit.habitId
        ..occurrenceDate = today
        ..plannedDate = today
        ..frequency = habit.frequency
        ..frequencyDays = List<int>.from(habit.frequencyDays)
        ..cadenceAnchor = habit.cadenceAnchor
        ..isRecurrenceActive = true
        ..alarmTime = habit.alarmTime != null
            ? DateTime(today.year, today.month, today.day, habit.alarmTime!.hour, habit.alarmTime!.minute)
            : null
        ..alarmRepeat = habit.alarmRepeat
        ..alarmFullScreen = habit.alarmFullScreen
        ..status = wasCompletedToday ? TaskStatus.completed : TaskStatus.active
        ..completedOnDate = wasCompletedToday ? today : null
        ..completedAt = wasCompletedToday ? today : null
        ..createdAt = _clock();

      final targetDivision = (habit.targetDivision == DivisionType.tomorrow)
          ? DivisionType.morning
          : habit.targetDivision;

      result[targetDivision]!.add(task);
    }

    return result;
  }

  /// Re-agenda alarmes para a janela de próximos dias de todos os hábitos azuis ativos
  Future<void> refreshAllHabitAlarms() async {
    final habits = await getAllActiveBlueHabits();
    final profile = await _isar.userProfiles.get(1);
    final soundEnabled = profile?.alarmSoundEnabled ?? true;
    for (final h in habits) {
      await AlarmService.refreshHabitAlarmsForHabit(
        h,
        includeToday: false, // rotina de hoje tem os alarmes das tasks de hoje
        soundEnabled: soundEnabled,
      );
    }
  }

  /// Localiza a task correspondente a um hábito na rotina de hoje
  Future<Task?> resolveHabitTaskForToday(String habitId, {bool createIfMissing = false}) async {
    final todayRoutine = await findTodayRoutine();
    if (todayRoutine != null) {
      await todayRoutine.days.load();
      for (final day in todayRoutine.days) {
        await day.tasks.load();
        for (final t in day.tasks) {
          if (t.habitId == habitId) return t;
        }
      }
    }
    if (createIfMissing) {
      final r = await createRoutine();
      await r.days.load();
      for (final day in r.days) {
        await day.tasks.load();
        for (final t in day.tasks) {
          if (t.habitId == habitId) return t;
        }
      }
    }
    return null;
  }

  Task _copyTask(Task src, TaskColor color, DateTime targetDate) {
    DateTime? newAlarmTime;
    bool newAlarmRepeat = src.alarmRepeat;

    if (src.alarmTime != null) {
      // TT-01: Tarefas vermelhas (ou alarmes independentes com data futura explícita)
      // DEVEM preservar sua data e horário originais ao propagar entre rotinas!
      final srcAlarmDay = DateTime(
        src.alarmTime!.year,
        src.alarmTime!.month,
        src.alarmTime!.day,
      );
      final targetDay = DateTime(targetDate.year, targetDate.month, targetDate.day);
      final preserveExplicitDate =
          color == TaskColor.red || src.alarmIndependent || srcAlarmDay.isAfter(targetDay);

      if (preserveExplicitDate) {
        newAlarmTime = src.alarmTime;
      } else {
        newAlarmTime = DateTime(
          targetDate.year,
          targetDate.month,
          targetDate.day,
          src.alarmTime!.hour,
          src.alarmTime!.minute,
        );
      }
    }

    final copiedSubtasks = _copySubtasks(src, color);

    TaskStatus newStatus = src.status == TaskStatus.completed
        ? TaskStatus.completed
        : TaskStatus.active;
    DateTime? newCompletedOnDate = src.completedOnDate;
    if (color == TaskColor.yellow &&
        copiedSubtasks.isNotEmpty &&
        copiedSubtasks.every((s) => s.isCompleted)) {
      newStatus = TaskStatus.completed;
      newCompletedOnDate = targetDate;
    }

    final copy = Task()
      ..rootId = color == TaskColor.blue ? _uuid.v4() : (src.rootId ?? _uuid.v4())
      ..text = src.text
      ..createdAt = src.createdAt
      ..occurrenceDate = targetDate
      ..plannedDate = color == TaskColor.red ? (src.plannedDate ?? src.scheduledDate) : targetDate
      ..dueDate = src.dueDate ?? src.scheduledDate
      ..sortOrder = src.sortOrder
      ..color = color
      ..status = newStatus
      ..scheduledDate = src.scheduledDate
      ..completedOnDate = newCompletedOnDate
      ..completedAt = newStatus == TaskStatus.completed ? (src.completedAt ?? newCompletedOnDate) : null
      ..imageFileName = src.imageFileName
      ..frequency = src.frequency
      ..frequencyDays = List<int>.from(src.frequencyDays)
      ..lastAppearedDate = src.lastAppearedDate
      ..isRecurrenceActive = src.isRecurrenceActive
      ..recurrenceEndDate = src.recurrenceEndDate
      ..isWeekendTask = false
      ..weekendOriginId = src.isWeekendTask ? (src.weekendOriginId ?? src.id) : src.weekendOriginId
      ..hasImage = src.hasImage
      ..hasSubtasks = src.hasSubtasks
      ..habitId = src.habitId
      ..cadenceAnchor = src.cadenceAnchor
      ..alarmTime = newAlarmTime
      ..alarmRepeat = newAlarmRepeat
      ..alarmFullScreen = src.alarmFullScreen
      ..alarmIndependent = src.alarmIndependent || color == TaskColor.red
      ..subtasks = copiedSubtasks;
    return copy;
  }

  List<Subtask> _copySubtasks(Task src, TaskColor color) {
    // R-01: apenas hábitos azuis resetam subtarefas em cada nova ocorrência;
    // tarefas permanentes (amarelas, vermelhas, fim de semana, para amanhã) preservam progresso parcial.
    final preserveProgress = color != TaskColor.blue;
    return src.subtasks.map((s) {
      final sub = Subtask()
        ..text = s.text
        ..createdAt = s.createdAt
        ..sortOrder = s.sortOrder
        ..isCompleted = preserveProgress ? s.isCompleted : false
        ..completedAt = preserveProgress ? s.completedAt : null
        ..miniTasks = s.miniTasks.map((m) {
          return MiniTask()
            ..text = m.text
            ..sortOrder = m.sortOrder
            ..isCompleted = preserveProgress ? m.isCompleted : false
            ..completedAt = preserveProgress ? m.completedAt : null;
        }).toList();
      return sub;
    }).toList();
  }

  // ── Gestão Semanal de Tasks Azuis (Catálogo BlueHabit) ──────
  /// Retorna a lista de hábitos azuis ativos a partir do catálogo mestre.
  Future<List<BlueHabit>> getAllActiveBlueHabits() async {
    final list = await _isar.blueHabits
        .filter()
        .isActiveEqualTo(true)
        .findAll();
    list.sort((a, b) => a.text.toLowerCase().compareTo(b.text.toLowerCase()));
    return list;
  }

  Future<void> updateBlueHabit({
    String? habitId,
    int? sampleTaskId,
    required String newText,
    required FrequencyType newFrequency,
    required List<int> newDays,
  }) async {
    String? targetHabitId = habitId;
    if (targetHabitId == null && sampleTaskId != null) {
      final sample = await _isar.tasks.get(sampleTaskId);
      targetHabitId = sample?.habitId;
    }
    if (targetHabitId == null) return;

    final habit = await _isar.blueHabits
        .filter()
        .habitIdEqualTo(targetHabitId)
        .findFirst();
    if (habit == null) return;

    habit.text = newText.trim();
    habit.frequency = newFrequency;
    habit.frequencyDays = List<int>.from(newDays);
    habit.updatedAt = _clock();

    await _isar.writeTxn(() async {
      await _isar.blueHabits.put(habit);
      await CalendarSyncDelegate.markModifiedByHabitIdInTxn(_isar, targetHabitId, _clock());
    });

    // Atualiza a tarefa de HOJE se ela existir na rotina de hoje e ainda não estiver concluída
    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);
    final todayRoutine = await _isar.routines
        .filter()
        .dateBetween(today, DateTime(today.year, today.month, today.day, 23, 59, 59, 999))
        .findFirst();

    final profile = await _isar.userProfiles.get(1);
    final soundEnabled = profile?.alarmSoundEnabled ?? true;

    bool hasTodayOccurrence = false;
    if (todayRoutine != null) {
      await todayRoutine.days.load();
      for (final day in todayRoutine.days) {
        await day.tasks.load();
        for (final t in day.tasks) {
          if (t.habitId == targetHabitId) {
            hasTodayOccurrence = true;
            if (t.status != TaskStatus.completed) {
              t.text = newText.trim();
              t.frequency = newFrequency;
              t.frequencyDays = List<int>.from(newDays);
              await _isar.writeTxn(() => _isar.tasks.put(t));
              if (t.hasAlarm) {
                await AlarmService.scheduleAlarm(t, soundEnabled: soundEnabled);
              }
            }
          }
        }
      }
    }

    await AlarmService.refreshHabitAlarmsForHabit(
      habit,
      includeToday: !hasTodayOccurrence,
      soundEnabled: soundEnabled,
    );
  }

  Future<void> terminateBlueHabitFromToday(dynamic habitIdentifier) async {
    String? targetHabitId;
    if (habitIdentifier is String) {
      targetHabitId = habitIdentifier;
    } else if (habitIdentifier is int) {
      final sample = await _isar.tasks.get(habitIdentifier);
      targetHabitId = sample?.habitId;
    }
    if (targetHabitId == null) return;

    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);

    final habit = await _isar.blueHabits
        .filter()
        .habitIdEqualTo(targetHabitId)
        .findFirst();
    await _isar.writeTxn(() async {
      if (habit != null) {
        habit.isActive = false;
        habit.recurrenceEndDate = today;
        habit.updatedAt = now;
        await _isar.blueHabits.put(habit);
      }
      await CalendarSyncDelegate.markDeletedByHabitIdInTxn(_isar, targetHabitId, now);
    });

    await AlarmService.cancelHabitAlarms(targetHabitId);

    // Remover da rotina de hoje se não concluída
    final todayRoutine = await _isar.routines
        .filter()
        .dateBetween(today, DateTime(today.year, today.month, today.day, 23, 59, 59, 999))
        .findFirst();
    if (todayRoutine != null) {
      await todayRoutine.days.load();
      for (final day in todayRoutine.days) {
        await day.tasks.load();
        final toRemove = day.tasks.where((t) {
          return t.habitId == targetHabitId &&
              t.color == TaskColor.blue &&
              t.status != TaskStatus.completed;
        }).toList();

        final imagesToRemove = <String>[];
        for (final rem in toRemove) {
          day.tasks.remove(rem);
          await AlarmService.cancelAllForTask(rem.id);
          if (rem.imageFileName != null) {
            imagesToRemove.add(rem.imageFileName!);
          }
        }
        if (toRemove.isNotEmpty) {
          await _isar.writeTxn(() async {
            await _isar.tasks.deleteAll(toRemove.map((t) => t.id).toList());
            await day.tasks.save();
          });
        }
        for (final img in imagesToRemove) {
          await _deleteImageIfUnreferenced(img);
        }
      }
    }
  }

  /// Conclui o hábito azul antecipadamente (via alarme matinal) antes da rotina
  /// do dia ter sido criada pelo usuário (Decisão D3), creditando XP exatamente 1×.
  Future<void> markHabitCompletedEarly(String habitId) async {
    final existingToday = await resolveHabitTaskForToday(habitId, createIfMissing: false);
    if (existingToday != null) {
      await completeTask(existingToday.id);
      return;
    }

    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);
    await _isar.writeTxn(() async {
      final habit = await _isar.blueHabits
          .filter()
          .habitIdEqualTo(habitId)
          .findFirst();
      if (habit == null) return;
      final alreadyDoneToday = habit.lastCompletedDate != null &&
          habit.lastCompletedDate!.year == today.year &&
          habit.lastCompletedDate!.month == today.month &&
          habit.lastCompletedDate!.day == today.day;
      if (alreadyDoneToday) return;

      habit.lastCompletedDate = today;
      habit.updatedAt = now;
      await _isar.blueHabits.put(habit);
      await _xp.applyXpInTxn(
        XpService.xpForAction(TaskColor.blue),
        'Task concluída via alarme (blue)',
      );
    });
    await AlarmService.cancelHabitAlarmForDay(habitId, today);
  }

  // ── Backlog de Tasks de Fim de Semana (Aba Escondida) ───────
  /// Retorna apenas as tarefas ATIVAS (pendentes e não arquivadas) do backlog de FDS (TT-05 / TT-11).
  Future<List<Task>> getWeekendBacklogTasks({bool includeCompleted = false}) async {
    if (includeCompleted) {
      return await _isar.tasks
          .filter()
          .isWeekendTaskEqualTo(true)
          .weekendOriginIdIsNull()
          .findAll();
    }
    return await _isar.tasks
        .filter()
        .isWeekendTaskEqualTo(true)
        .weekendOriginIdIsNull()
        .statusEqualTo(TaskStatus.active)
        .archivedAtIsNull()
        .findAll();
  }

  /// Retorna as tarefas de fim de semana concluídas/arquivadas (histórico preservado).
  Future<List<Task>> getCompletedWeekendTasks() async {
    final all = await _isar.tasks
        .filter()
        .isWeekendTaskEqualTo(true)
        .weekendOriginIdIsNull()
        .statusEqualTo(TaskStatus.completed)
        .findAll();
    all.sort((a, b) => (b.completedAt ?? b.createdAt).compareTo(a.completedAt ?? a.createdAt));
    return all;
  }

  Future<Task> addWeekendTask(String text) async {
    final task = Task()
      ..rootId = _uuid.v4()
      ..text = text.trim()
      ..createdAt = _clock()
      ..color = TaskColor.standard
      ..status = TaskStatus.active
      ..isWeekendTask = true;

    await _isar.writeTxn(() async {
      await _isar.tasks.put(task);
    });
    return task;
  }

  Future<void> moveToWeekendBacklog(int taskId) async {
    await AlarmService.cancelAllForTask(taskId);

    final preTask = await _isar.tasks.get(taskId);
    if (preTask == null) return;

    if (preTask.color == TaskColor.blue) {
      await _detachAndDeactivateBlueHabit(preTask);
    }

    await _isar.writeTxn(() async {
      final task = await _isar.tasks.get(taskId);
      if (task == null) return;

      final parentDay = await _isar.routineDays
          .filter()
          .tasks((q) => q.idEqualTo(taskId))
          .findFirst();

      if (parentDay != null) {
        await parentDay.tasks.load();
        parentDay.tasks.remove(task);
        await parentDay.tasks.save();
      }

      if (task.status == TaskStatus.completed) {
        final earned = calculateEarnedXp(task);
        if (earned > 0) {
          await _xp.applyXpInTxn(-earned, 'Tarefa concluída movida para Fim de Semana');
        }
        // Resetar progresso das subtarefas/mini-tasks cujo XP acabou de ser estornado
        for (final sub in task.subtasks) {
          sub.isCompleted = false;
          sub.completedAt = null;
          for (final mini in sub.miniTasks) {
            mini.isCompleted = false;
            mini.completedAt = null;
          }
        }
      }

      task.isWeekendTask = true;
      task.isInboxTask = false;
      task.weekendOriginId = null;
      task.color = TaskColor.standard;
      task.status = TaskStatus.active;
      task.scheduledDate = null;
      task.dueDate = null;
      task.completedAt = null;
      task.completedOnDate = null;
      task.archivedAt = null;
      task.alarmIndependent = false;
      task.habitId = null;
      task.cadenceAnchor = null;
      task.frequency = FrequencyType.daily;
      task.frequencyDays = [];
      task.recurrenceEndDate = null;
      task.alarmTime = null;
      task.alarmRepeat = false;
      task.alarmFullScreen = false;
      task.version++;
      await _isar.tasks.put(task);
      await CalendarSyncDelegate.markModifiedByRootIdInTxn(_isar, task.rootId, _clock());
    });
  }

  Future<void> deleteWeekendTask(int taskId) async {
    await AlarmService.cancelAllForTask(taskId);
    String? imageToDelete;
    await _isar.writeTxn(() async {
      final task = await _isar.tasks.get(taskId);
      if (task != null) {
        imageToDelete = task.imageFileName;
        final earned = calculateEarnedXp(task);
        bool hasOtherCompletedSameRoot = false;
        if (earned > 0 && task.rootId != null && task.rootId!.isNotEmpty) {
          final others = await _isar.tasks
              .filter()
              .rootIdEqualTo(task.rootId)
              .statusEqualTo(TaskStatus.completed)
              .findAll();
          hasOtherCompletedSameRoot = others.any((o) => o.id != task.id);
        }
        if (earned > 0 && !hasOtherCompletedSameRoot) {
          await _xp.applyXpInTxn(-earned, 'Tarefa de Fim de Semana deletada');
        }
        final parentDay = await _isar.routineDays
            .filter()
            .tasks((q) => q.idEqualTo(taskId))
            .findFirst();
        if (parentDay != null) {
          await parentDay.tasks.load();
          parentDay.tasks.remove(task);
          await parentDay.tasks.save();
        }
        await CalendarSyncDelegate.markDeletedByRootIdInTxn(_isar, task.rootId, _clock());
        await _isar.tasks.delete(taskId);
      }
    });
    if (imageToDelete != null) {
      final refs = await _isar.tasks.filter().imageFileNameEqualTo(imageToDelete).count();
      if (refs == 0) {
        await ImageService.deleteImage(imageToDelete!);
      }
    }
  }

  // ── Caixa de Entrada Permanente — Inbox (Fase 5 — Seção 17) ───────────────
  Future<List<Task>> getInboxTasks({bool includeCompleted = false}) async {
    final query = _isar.tasks.filter().isInboxTaskEqualTo(true);
    final list = includeCompleted
        ? await query.findAll()
        : await query.statusEqualTo(TaskStatus.active).archivedAtIsNull().findAll();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<Task> addInboxTask(
    String text, {
    TaskColor color = TaskColor.standard,
    DateTime? dueDate,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Texto da tarefa não pode ser vazio');
    }
    final now = _clock();
    final task = Task()
      ..rootId = _uuid.v4()
      ..text = trimmed
      ..createdAt = now
      ..color = color
      ..status = TaskStatus.active
      ..isInboxTask = true
      ..scheduledDate = dueDate
      ..dueDate = dueDate;
    await _isar.writeTxn(() => _isar.tasks.put(task));
    return task;
  }

  /// Exclui uma tarefa da Caixa de Entrada (Inbox), estornando XP se necessário
  /// e gravando tombstone na ponte do Google Calendar.
  Future<void> deleteInboxTask(int taskId) async {
    await AlarmService.cancelAllForTask(taskId);
    String? imageToDelete;
    await _isar.writeTxn(() async {
      final task = await _isar.tasks.get(taskId);
      if (task == null) return;
      imageToDelete = task.imageFileName;
      final earned = calculateEarnedXp(task);
      if (earned > 0) {
        await _xp.applyXpInTxn(-earned, 'Tarefa da Inbox deletada');
      }
      await CalendarSyncDelegate.markDeletedByRootIdInTxn(_isar, task.rootId, _clock());
      await _isar.tasks.delete(taskId);
    });
    await _deleteImageIfUnreferenced(imageToDelete);
  }

  /// Move uma tarefa da Inbox para uma divisão da rotina de hoje sem criar duplicata.
  Future<void> moveInboxTaskToToday(int taskId, DivisionType division) async {
    final routine = await ensureTodayRoutinePrepared();
    final days = await loadDays(routine);
    final targetDay = days.firstWhere((d) => d.division == division);
    final today = _today();

    await _isar.writeTxn(() async {
      final task = await _isar.tasks.get(taskId);
      if (task == null) return;
      await targetDay.tasks.load();
      int maxSort = -1;
      for (final t in targetDay.tasks) {
        if (t.sortOrder > maxSort) maxSort = t.sortOrder;
      }
      task.isInboxTask = false;
      task.isWeekendTask = false;
      task.weekendOriginId = null;
      task.occurrenceDate = today;
      task.plannedDate = today;
      task.sortOrder = maxSort + 1;
      task.version++;
      await _isar.tasks.put(task);
      await CalendarSyncDelegate.markModifiedByRootIdInTxn(_isar, task.rootId, _clock());
      targetDay.tasks.add(task);
      await targetDay.tasks.save();
    });
  }

  /// Move uma tarefa da aba de Fim de Semana para uma divisão da rotina de hoje
  /// ou para a Caixa de Entrada (TT-04 — preservando identidade, subtarefas e anexos!).
  Future<void> moveWeekendTaskOut(
    int taskId, {
    DivisionType? targetDivision,
    bool toInbox = false,
  }) async {
    final alarmsToCancel = <int>[];
    final imagesToMaybeDelete = <String>[];

    if (toInbox) {
      final todayRoutine = await findTodayRoutine();
      final days = todayRoutine != null ? await loadDays(todayRoutine) : <RoutineDay>[];
      await _isar.writeTxn(() async {
        final task = await _isar.tasks.get(taskId);
        if (task == null) return;
        for (final d in days) {
          await d.tasks.load();
          final dupes = d.tasks.where((t) => t.weekendOriginId == task.id).toList();
          for (final dupe in dupes) {
            if (dupe.subtasks.isNotEmpty) {
              task.subtasks = _cloneSubtasksDeep(dupe.subtasks);
              task.hasSubtasks = true;
            }
            if (dupe.imageFileName != null && dupe.imageFileName != task.imageFileName) {
              imagesToMaybeDelete.add(dupe.imageFileName!);
            }
            alarmsToCancel.add(dupe.id);
            d.tasks.remove(dupe);
            await _isar.tasks.delete(dupe.id);
          }
          if (dupes.isNotEmpty) await d.tasks.save();
        }
        task.isWeekendTask = false;
        task.weekendOriginId = null;
        task.isInboxTask = true;
        task.archivedAt = null;
        task.status = TaskStatus.active;
        task.version++;
        await _isar.tasks.put(task);
        await CalendarSyncDelegate.markTaskModifiedInTxn(_isar, task, _clock());
      });
      for (final id in alarmsToCancel) {
        await AlarmService.cancelAllForTask(id);
      }
      for (final img in imagesToMaybeDelete) {
        final refs = await _isar.tasks.filter().imageFileNameEqualTo(img).count();
        if (refs == 0) await ImageService.deleteImage(img);
      }
      return;
    }

    final division = targetDivision ?? DivisionType.morning;
    final routine = await ensureTodayRoutinePrepared();
    final days = await loadDays(routine);
    final targetDay = days.firstWhere((d) => d.division == division);
    final today = _today();

    await _isar.writeTxn(() async {
      final task = await _isar.tasks.get(taskId);
      if (task == null) return;

      // Mescla subtarefas/anexos e remove cópia duplicada na rotina de hoje caso já tenha sido injetada
      for (final d in days) {
        await d.tasks.load();
        final dupes = d.tasks.where((t) => t.weekendOriginId == task.id).toList();
        for (final dupe in dupes) {
          if (dupe.subtasks.isNotEmpty) {
            task.subtasks = _cloneSubtasksDeep(dupe.subtasks);
            task.hasSubtasks = true;
          }
          if (dupe.imageFileName != null && dupe.imageFileName != task.imageFileName) {
            imagesToMaybeDelete.add(dupe.imageFileName!);
          }
          alarmsToCancel.add(dupe.id);
          d.tasks.remove(dupe);
          await _isar.tasks.delete(dupe.id);
        }
        if (dupes.isNotEmpty) {
          await d.tasks.save();
        }
      }

      await targetDay.tasks.load();
      int maxSort = -1;
      for (final t in targetDay.tasks) {
        if (t.sortOrder > maxSort) maxSort = t.sortOrder;
      }

      task.isWeekendTask = false;
      task.weekendOriginId = null;
      task.isInboxTask = false;
      task.occurrenceDate = today;
      task.plannedDate = today;
      task.sortOrder = maxSort + 1;
      task.version++;
      await _isar.tasks.put(task);
      await CalendarSyncDelegate.markTaskModifiedInTxn(_isar, task, _clock());
      targetDay.tasks.add(task);
      await targetDay.tasks.save();
    });

    for (final id in alarmsToCancel) {
      await AlarmService.cancelAllForTask(id);
    }
    for (final img in imagesToMaybeDelete) {
      final refs = await _isar.tasks.filter().imageFileNameEqualTo(img).count();
      if (refs == 0) await ImageService.deleteImage(img);
    }
  }
}

