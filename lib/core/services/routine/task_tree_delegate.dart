import 'package:isar/isar.dart';

import '../../../shared/models/mini_task.dart';
import '../../../shared/models/subtask.dart';
import '../../../shared/models/task.dart';
import '../xp_service.dart';
import 'calendar_sync_delegate.dart';

/// Delegado coeso responsável por mutações estruturais na árvore de tarefas
/// (TaskTree: subtarefas e mini-tarefas), garantindo transações atômicas,
/// releitura fresca por `Id`, incremento de `version` e estorno exato de XP.
class TaskTreeDelegate {
  final Isar _isar;
  final XpService _xp;
  final DateTime Function() _clock;

  TaskTreeDelegate(this._isar, this._xp, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  Future<Task?> renameSubtask(int taskId, int subIndex, String newText) async {
    final trimmed = newText.trim();
    if (trimmed.isEmpty) return null;
    Task? updated;
    await _isar.writeTxn(() async {
      final fresh = await _isar.tasks.get(taskId);
      if (fresh == null || subIndex < 0 || subIndex >= fresh.subtasks.length) {
        return;
      }
      final subs = List<Subtask>.from(fresh.subtasks);
      subs[subIndex].text = trimmed;
      fresh.subtasks = subs;
      fresh.version++;
      await _isar.tasks.put(fresh);
      await CalendarSyncDelegate.markModifiedByRootIdInTxn(_isar, fresh.rootId, _clock());
      updated = fresh;
    });
    return updated;
  }

  Future<Task?> renameMiniTask(
    int taskId,
    int subIndex,
    int miniIndex,
    String newText,
  ) async {
    final trimmed = newText.trim();
    if (trimmed.isEmpty) return null;
    Task? updated;
    await _isar.writeTxn(() async {
      final fresh = await _isar.tasks.get(taskId);
      if (fresh == null || subIndex < 0 || subIndex >= fresh.subtasks.length) {
        return;
      }
      final minis = List<MiniTask>.from(fresh.subtasks[subIndex].miniTasks);
      if (miniIndex < 0 || miniIndex >= minis.length) return;
      minis[miniIndex].text = trimmed;
      final subs = List<Subtask>.from(fresh.subtasks);
      subs[subIndex].miniTasks = minis;
      fresh.subtasks = subs;
      fresh.version++;
      await _isar.tasks.put(fresh);
      await CalendarSyncDelegate.markModifiedByRootIdInTxn(_isar, fresh.rootId, _clock());
      updated = fresh;
    });
    return updated;
  }

  Future<Task?> addSubtask(int taskId, String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;
    Task? updated;
    await _isar.writeTxn(() async {
      final fresh = await _isar.tasks.get(taskId);
      if (fresh == null) return;
      final sub = Subtask()
        ..text = trimmed
        ..createdAt = _clock()
        ..sortOrder = fresh.subtasks.length;
      fresh.subtasks = [...fresh.subtasks, sub];
      fresh.hasSubtasks = true;
      fresh.version++;
      await _isar.tasks.put(fresh);
      await CalendarSyncDelegate.markModifiedByRootIdInTxn(_isar, fresh.rootId, _clock());
      updated = fresh;
    });
    return updated;
  }

  Future<Task?> addMiniTask(int taskId, int subIndex, String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;
    Task? updated;
    await _isar.writeTxn(() async {
      final fresh = await _isar.tasks.get(taskId);
      if (fresh == null || subIndex < 0 || subIndex >= fresh.subtasks.length) {
        return;
      }
      final subs = List<Subtask>.from(fresh.subtasks);
      final sub = subs[subIndex];
      final mini = MiniTask()
        ..text = trimmed
        ..sortOrder = sub.miniTasks.length;
      sub.miniTasks = [...sub.miniTasks, mini];
      fresh.subtasks = subs;
      fresh.version++;
      await _isar.tasks.put(fresh);
      await CalendarSyncDelegate.markModifiedByRootIdInTxn(_isar, fresh.rootId, _clock());
      updated = fresh;
    });
    return updated;
  }

  Future<Task?> deleteSubtask(int taskId, int subIndex) async {
    Task? updated;
    await _isar.writeTxn(() async {
      final fresh = await _isar.tasks.get(taskId);
      if (fresh == null || subIndex < 0 || subIndex >= fresh.subtasks.length) {
        return;
      }
      final subs = List<Subtask>.from(fresh.subtasks);
      final removed = subs.removeAt(subIndex);

      int xpToDeduct = 0;
      if (removed.isCompleted) xpToDeduct += 3;
      for (final mini in removed.miniTasks) {
        if (mini.isCompleted) xpToDeduct += 5;
      }

      for (int i = 0; i < subs.length; i++) {
        subs[i].sortOrder = i;
      }
      fresh.subtasks = subs;
      fresh.hasSubtasks = subs.isNotEmpty;
      fresh.version++;
      await _isar.tasks.put(fresh);
      await CalendarSyncDelegate.markModifiedByRootIdInTxn(_isar, fresh.rootId, _clock());

      if (xpToDeduct > 0) {
        await _xp.applyXpInTxn(
          -xpToDeduct,
          'Subtask deletada (${removed.text})',
        );
      }
      updated = fresh;
    });
    return updated;
  }

  Future<Task?> deleteMiniTask(int taskId, int subIndex, int miniIndex) async {
    Task? updated;
    await _isar.writeTxn(() async {
      final fresh = await _isar.tasks.get(taskId);
      if (fresh == null || subIndex < 0 || subIndex >= fresh.subtasks.length) {
        return;
      }
      final subs = List<Subtask>.from(fresh.subtasks);
      final sub = subs[subIndex];
      final minis = List<MiniTask>.from(sub.miniTasks);
      if (miniIndex < 0 || miniIndex >= minis.length) return;
      final removed = minis.removeAt(miniIndex);
      for (int i = 0; i < minis.length; i++) {
        minis[i].sortOrder = i;
      }
      sub.miniTasks = minis;
      fresh.subtasks = subs;
      fresh.version++;
      await _isar.tasks.put(fresh);
      await CalendarSyncDelegate.markModifiedByRootIdInTxn(_isar, fresh.rootId, _clock());

      if (removed.isCompleted) {
        await _xp.applyXpInTxn(
          -5,
          'MiniTask deletada (${removed.text})',
        );
      }
      updated = fresh;
    });
    return updated;
  }

  Future<Task?> reorderSubtasks(int taskId, int oldIndex, int newIndex) async {
    Task? updated;
    await _isar.writeTxn(() async {
      final fresh = await _isar.tasks.get(taskId);
      if (fresh == null ||
          oldIndex < 0 ||
          oldIndex >= fresh.subtasks.length ||
          newIndex < 0 ||
          newIndex >= fresh.subtasks.length) {
        return;
      }
      final subs = List<Subtask>.from(fresh.subtasks);
      final moved = subs.removeAt(oldIndex);
      subs.insert(newIndex, moved);
      for (int i = 0; i < subs.length; i++) {
        subs[i].sortOrder = i;
      }
      fresh.subtasks = subs;
      fresh.version++;
      await _isar.tasks.put(fresh);
      await CalendarSyncDelegate.markModifiedByRootIdInTxn(_isar, fresh.rootId, _clock());
      updated = fresh;
    });
    return updated;
  }
}
