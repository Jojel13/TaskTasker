import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:isar/isar.dart';
import '../../core/providers/core_providers.dart';
import '../../core/theme/theme_config.dart';
import '../../core/theme/app_text_styles.dart';
import '../../shared/models/task.dart';
import '../../shared/models/subtask.dart';
import '../../shared/models/mini_task.dart';
import '../../shared/models/enums.dart';
import '../../shared/models/routine_day.dart';
import '../../shared/models/routine.dart';
import 'widgets/task_input_field.dart';
import '../../shared/widgets/share_export_sheet.dart';

class TaskTreeScreen extends ConsumerStatefulWidget {
  final Task task;
  final bool isReadOnly;
  const TaskTreeScreen({super.key, required this.task, this.isReadOnly = false});

  @override
  ConsumerState<TaskTreeScreen> createState() => _TaskTreeScreenState();
}

class _TaskTreeScreenState extends ConsumerState<TaskTreeScreen> {

  Future<void> _invalidateProviders() async {
    final isar = ref.read(isarProvider);
    final day = await isar.routineDays.filter().tasks((q) => q.idEqualTo(widget.task.id)).findFirst();
    if (day != null) {
      final routine = await isar.routines.filter().days((q) => q.idEqualTo(day.id)).findFirst();
      if (routine != null) {
        ref.invalidate(routineDaysProvider(routine.id));
      }
    }
    // TT-10: suporta TaskTree para tarefas de Fim de Semana, Inbox e Radar sem depender de RoutineDay
    ref.invalidate(weekendTasksProvider);
    ref.invalidate(completedWeekendTasksProvider);
    ref.invalidate(inboxTasksProvider);
    ref.invalidate(radarProvider);
  }

  Future<void> _editMainTaskTitle(AppThemeData theme) async {
    final ctrl = TextEditingController(text: widget.task.text);
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.surface,
        title: Text('Editar Tarefa', style: theme.fontStyleBase(TextStyle(color: theme.textPrimary))),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: theme.fontStyleBase(TextStyle(color: theme.textPrimary)),
          decoration: const InputDecoration(hintText: 'Título da tarefa'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('Salvar')),
        ],
      ),
    );
    ctrl.dispose();
    if (updated == null || updated.isEmpty) return;
    await ref.read(routineServiceProvider).renameTask(widget.task.id, updated);
    widget.task.text = updated;
    await _invalidateProviders();
    if (mounted) setState(() {});
  }

  Future<void> _editSubtaskTitle(int index, AppThemeData theme) async {
    final sub = widget.task.subtasks[index];
    final ctrl = TextEditingController(text: sub.text);
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.surface,
        title: Text('Editar Subtarefa', style: theme.fontStyleBase(TextStyle(color: theme.textPrimary))),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: theme.fontStyleBase(TextStyle(color: theme.textPrimary)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('Salvar')),
        ],
      ),
    );
    ctrl.dispose();
    if (updated == null || updated.isEmpty) return;
    sub.text = updated;
    final isar = ref.read(isarProvider);
    await isar.writeTxn(() => isar.tasks.put(widget.task));
    await _invalidateProviders();
    if (mounted) setState(() {});
  }

  Future<void> _editMiniTaskTitle(int subIndex, int miniIndex, AppThemeData theme) async {
    final mini = widget.task.subtasks[subIndex].miniTasks[miniIndex];
    final ctrl = TextEditingController(text: mini.text);
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.surface,
        title: Text('Editar Mini-tarefa', style: theme.fontStyleBase(TextStyle(color: theme.textPrimary))),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: theme.fontStyleBase(TextStyle(color: theme.textPrimary)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('Salvar')),
        ],
      ),
    );
    ctrl.dispose();
    if (updated == null || updated.isEmpty) return;
    mini.text = updated;
    final isar = ref.read(isarProvider);
    await isar.writeTxn(() => isar.tasks.put(widget.task));
    await _invalidateProviders();
    if (mounted) setState(() {});
  }

  void _addSubtask(String text) async {
    final isar = ref.read(isarProvider);
    final task = widget.task;

    final sub = Subtask()
      ..text = text
      ..createdAt = DateTime.now()
      ..sortOrder = task.subtasks.length;

    task.subtasks = [...task.subtasks, sub];
    task.hasSubtasks = true;

    await isar.writeTxn(() async {
      await isar.tasks.put(task);
    });
    await _invalidateProviders();
    setState(() {});
  }

  void _addMiniTask(Subtask parentSubtask, int subIndex, String text) async {
    final isar = ref.read(isarProvider);
    final task = widget.task;

    final mini = MiniTask()
      ..text = text
      ..sortOrder = parentSubtask.miniTasks.length;

    parentSubtask.miniTasks = [...parentSubtask.miniTasks, mini];

    final newSubs = List<Subtask>.from(task.subtasks);
    newSubs[subIndex] = parentSubtask;
    task.subtasks = newSubs;

    await isar.writeTxn(() async {
      await isar.tasks.put(task);
    });
    await _invalidateProviders();
    setState(() {});
  }

  Future<void> _toggleSubtask(int index) async {
    // N-12: conclusão/reabertura atômica centralizada no RoutineService
    final updated = await ref.read(routineServiceProvider).toggleSubtask(widget.task.id, index);
    if (updated != null) {
      widget.task.status = updated.status;
      widget.task.completedOnDate = updated.completedOnDate;
      widget.task.completedAt = updated.completedAt;
      widget.task.subtasks = updated.subtasks;
    }
    await _invalidateProviders();
    if (mounted) setState(() {});
  }

  Future<void> _toggleMiniTask(int subIndex, int miniIndex) async {
    // N-12: propagação atômica MiniTask -> Subtask -> Task pai
    final updated = await ref
        .read(routineServiceProvider)
        .toggleMiniTask(widget.task.id, subIndex, miniIndex);
    if (updated != null) {
      widget.task.status = updated.status;
      widget.task.completedOnDate = updated.completedOnDate;
      widget.task.completedAt = updated.completedAt;
      widget.task.subtasks = updated.subtasks;
    }
    await _invalidateProviders();
    if (mounted) setState(() {});
  }

  void _deleteSubtask(int index) async {
    final sub = widget.task.subtasks[index];
    int xpToDeduct = 0;
    if (sub.isCompleted) {
      xpToDeduct += 3;
    }
    for (final mini in sub.miniTasks) {
      if (mini.isCompleted) {
        xpToDeduct += 5;
      }
    }

    final newSubs = List<Subtask>.from(widget.task.subtasks);
    newSubs.removeAt(index);
    widget.task.subtasks = newSubs;

    if (widget.task.subtasks.isEmpty) {
      widget.task.hasSubtasks = false;
    }

    final isar = ref.read(isarProvider);
    await isar.writeTxn(() async {
      await isar.tasks.put(widget.task);
    });

    if (xpToDeduct > 0) {
      await ref.read(xpServiceProvider).deductXp(xpToDeduct, 'Subtask deletada (${sub.text})');
    }

    await _invalidateProviders();
    setState(() {});
  }

  void _deleteMiniTask(int subIndex, int miniIndex) async {
    final sub = widget.task.subtasks[subIndex];
    final mini = sub.miniTasks[miniIndex];
    final wasCompleted = mini.isCompleted;

    final newMinis = List<MiniTask>.from(sub.miniTasks);
    newMinis.removeAt(miniIndex);
    sub.miniTasks = newMinis;

    final newSubs = List<Subtask>.from(widget.task.subtasks);
    newSubs[subIndex] = sub;
    widget.task.subtasks = newSubs;

    final isar = ref.read(isarProvider);
    await isar.writeTxn(() async {
      await isar.tasks.put(widget.task);
    });

    if (wasCompleted) {
      await ref.read(xpServiceProvider).deductXp(5, 'MiniTask deletada (${mini.text})');
    }

    await _invalidateProviders();
    setState(() {});
  }

  void _reorderSubtasks(int oldIndex, int newIndex) async {
    final subs = List<Subtask>.from(widget.task.subtasks);
    final moved = subs.removeAt(oldIndex);
    subs.insert(newIndex, moved);

    for (int i = 0; i < subs.length; i++) {
      subs[i].sortOrder = i;
    }

    widget.task.subtasks = subs;
    final isar = ref.read(isarProvider);
    await isar.writeTxn(() async {
      await isar.tasks.put(widget.task);
    });
    await _invalidateProviders();
    setState(() {});
  }

  Color _getTaskColor(AppThemeData theme) => switch (widget.task.color) {
    TaskColor.standard => theme.taskStandard,
    TaskColor.blue     => theme.taskBlue,
    TaskColor.yellow   => theme.taskYellow,
    TaskColor.red      => theme.taskRed,
  };

  String _formatTime(DateTime? dt) {
    if (dt == null) return '';
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(currentThemeProvider);
    final task = widget.task;
    final isDone = task.status == TaskStatus.completed;
    final taskColor = _getTaskColor(theme);

    return Scaffold(
      backgroundColor: theme.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text('Árvore de Tasks', style: theme.fontStyleBase(AppTextStyles.titleMedium).copyWith(color: theme.textPrimary)),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded,
              color: theme.primary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            tooltip: 'Compartilhar / Exportar Árvore',
            icon: Icon(Icons.share_rounded, color: theme.secondary, size: 20),
            onPressed: () => ShareExportSheet.showForTask(context, widget.task),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _TaskHeader(
              task: task,
              taskColor: taskColor,
              isDone: isDone,
              theme: theme,
              isReadOnly: widget.isReadOnly,
              onEdit: () => _editMainTaskTitle(theme),
            ),

            Expanded(
              child: task.subtasks.isEmpty
                  ? _EmptySubtasks(theme: theme)
                  : ReorderableListView.builder(
                      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: EdgeInsets.fromLTRB(
                        20,
                        16,
                        20,
                        MediaQuery.of(context).viewInsets.bottom +
                            MediaQuery.of(context).viewPadding.bottom +
                            110,
                      ),
                      buildDefaultDragHandles: false,
                      onReorderItem: widget.isReadOnly
                          ? (int oldIndex, int newIndex) {}
                          : _reorderSubtasks,
                      itemCount: task.subtasks.length,
                      itemBuilder: (context, index) {
                        final sub = task.subtasks[index];
                        return ReorderableDelayedDragStartListener(
                          key: ValueKey('reorder_$index'),
                          index: index,
                          enabled: !widget.isReadOnly && !sub.isCompleted,
                          child: _SubtaskItem(
                            key: ValueKey('sub_${sub.hashCode}_$index'),
                            sub: sub,
                            subIndex: index,
                            taskColor: taskColor,
                            isReadOnly: widget.isReadOnly,
                            onToggle: () => _toggleSubtask(index),
                            onEdit: () => _editSubtaskTitle(index, theme),
                            onDelete: () => _deleteSubtask(index),
                            onAddMiniTask: (text) =>
                                _addMiniTask(sub, index, text),
                            onToggleMiniTask: (mIdx) =>
                                _toggleMiniTask(index, mIdx),
                            onEditMiniTask: (mIdx) =>
                                _editMiniTaskTitle(index, mIdx, theme),
                            onDeleteMiniTask: (mIdx) =>
                                _deleteMiniTask(index, mIdx),
                            formatTime: _formatTime,
                            theme: theme,
                          ),
                        );
                      },
                    ),
            ),

            if (!widget.isReadOnly)
              Container(
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(color: theme.border.withValues(alpha: 0.5)),
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                child: TaskInputField(
                  placeholder: 'Nova subtask...',
                  onSubmit: _addSubtask,
                  collapsed: true,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TaskHeader extends StatelessWidget {
  final Task task;
  final Color taskColor;
  final bool isDone;
  final AppThemeData theme;
  final bool isReadOnly;
  final VoidCallback onEdit;

  const _TaskHeader({
    required this.task,
    required this.taskColor,
    required this.isDone,
    required this.theme,
    required this.isReadOnly,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      decoration: BoxDecoration(
        color: isDone
            ? theme.background
            : theme.surfaceVariant,
        border: Border(
          bottom: BorderSide(
            color: isDone ? theme.border : taskColor,
            width: 1.5,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: isDone
                  ? Icon(Icons.check_circle_rounded,
                      key: const ValueKey('done'),
                      color: theme.accent,
                      size: 22)
                  : Icon(Icons.circle_outlined,
                      key: const ValueKey('active'),
                      color: taskColor,
                      size: 22),
            ),
          ),
          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.text,
                  style: theme.fontStyleBase(TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    decoration: isDone ? TextDecoration.lineThrough : null,
                  )).copyWith(
                    color: isDone
                        ? theme.textMuted
                        : theme.textPrimary,
                    decorationColor: theme.textMuted,
                  ),
                ),
                const SizedBox(height: 6),
                _SubtaskProgressPill(task: task, taskColor: taskColor, theme: theme),
              ],
            ),
          ),

          if (!isReadOnly)
            IconButton(
              icon: Icon(Icons.edit_outlined, size: 18, color: theme.textSecondary),
              tooltip: 'Editar tarefa principal',
              onPressed: onEdit,
            ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: taskColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(theme.borderRadius > 20 ? 20 : theme.borderRadius),
              border: Border.all(
                color: taskColor.withValues(alpha: 0.5),
                width: 0.8,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: taskColor,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  _colorLabel(task.color),
                  style: theme.fontStyleMono(const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  )).copyWith(color: taskColor),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _colorLabel(TaskColor c) => switch (c) {
    TaskColor.standard => 'STD',
    TaskColor.blue     => 'FREQ',
    TaskColor.yellow   => 'PEND',
    TaskColor.red      => 'DATA',
  };
}

class _SubtaskProgressPill extends StatelessWidget {
  final Task task;
  final Color taskColor;
  final AppThemeData theme;
  const _SubtaskProgressPill({required this.task, required this.taskColor, required this.theme});

  @override
  Widget build(BuildContext context) {
    if (task.subtasks.isEmpty) return const SizedBox.shrink();
    final done = task.subtasks.where((s) => s.isCompleted).length;
    final total = task.subtasks.length;
    final ratio = done / total;

    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: ratio,
              backgroundColor: theme.border,
              valueColor: AlwaysStoppedAnimation<Color>(
                done == total ? theme.accent : taskColor,
              ),
              minHeight: 3,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          '$done/$total',
          style: theme.fontStyleMono(TextStyle(
            color: done == total ? theme.accent : theme.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          )),
        ),
      ],
    );
  }
}

class _SubtaskItem extends StatefulWidget {
  final Subtask sub;
  final int subIndex;
  final Color taskColor;
  final bool isReadOnly;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final Function(String) onAddMiniTask;
  final Function(int) onToggleMiniTask;
  final Function(int) onEditMiniTask;
  final Function(int) onDeleteMiniTask;
  final String Function(DateTime?) formatTime;
  final AppThemeData theme;

  const _SubtaskItem({
    super.key,
    required this.sub,
    required this.subIndex,
    required this.taskColor,
    required this.isReadOnly,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
    required this.onAddMiniTask,
    required this.onToggleMiniTask,
    required this.onEditMiniTask,
    required this.onDeleteMiniTask,
    required this.formatTime,
    required this.theme,
  });

  @override
  State<_SubtaskItem> createState() => _SubtaskItemState();
}

class _SubtaskItemState extends State<_SubtaskItem> {
  bool _showMiniInput = false;

  @override
  Widget build(BuildContext context) {
    final isDone = widget.sub.isCompleted;
    final sub = widget.sub;
    final theme = widget.theme;

    final cardContent = Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isDone
            ? theme.background
            : theme.surfaceVariant,
        borderRadius: BorderRadius.circular(theme.borderRadius > 12 ? 12 : theme.borderRadius),
        border: Border.all(
          color: isDone
              ? theme.border
              : widget.taskColor,
          width: 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (!widget.isReadOnly && !isDone)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Icon(
                      Icons.drag_handle_rounded,
                      size: 20,
                      color: theme.textMuted.withValues(alpha: 0.5),
                    ),
                  ),

                GestureDetector(
                  onTap: widget.isReadOnly ? null : widget.onToggle,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: isDone
                          ? Icon(
                              Icons.check_circle_rounded,
                              key: const ValueKey('sub_done'),
                              color: theme.accent,
                              size: 22,
                            )
                          : Icon(
                              Icons.radio_button_unchecked_rounded,
                              key: const ValueKey('sub_active'),
                              color: widget.taskColor,
                              size: 22,
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),

                Expanded(
                  child: Text(
                    sub.text,
                    style: theme.fontStyleBase(TextStyle(
                      fontSize: 14,
                      fontWeight: isDone ? FontWeight.normal : FontWeight.w500,
                      decoration: isDone ? TextDecoration.lineThrough : null,
                    )).copyWith(
                      color: isDone
                          ? theme.textMuted
                          : theme.textSecondary,
                      decorationColor: theme.textMuted,
                    ),
                  ),
                ),

                if (isDone && sub.completedAt != null)
                  _TimePill(
                      time: widget.formatTime(sub.completedAt), theme: theme),

                if (!widget.isReadOnly)
                  IconButton(
                    icon: Icon(Icons.edit_outlined, size: 16, color: theme.textMuted),
                    tooltip: 'Editar subtarefa',
                    padding: const EdgeInsets.all(4),
                    constraints: const BoxConstraints(),
                    onPressed: widget.onEdit,
                  ),
                if (!widget.isReadOnly && !isDone)
                  Icon(
                    Icons.chevron_left_rounded,
                    size: 16,
                    color: theme.textMuted.withValues(alpha: 0.4),
                  ),
              ],
            ),
          ),

          if (sub.miniTasks.isNotEmpty ||
              (!widget.isReadOnly && _showMiniInput))
            Padding(
              padding: const EdgeInsets.fromLTRB(44, 0, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (sub.miniTasks.isNotEmpty)
                    Divider(
                      color: widget.taskColor.withValues(alpha: 0.1),
                      thickness: 0.5,
                      height: 8,
                    ),

                  ...List.generate(sub.miniTasks.length, (mIdx) {
                    final m = sub.miniTasks[mIdx];
                    return _MiniTaskItem(
                      mini: m,
                      isReadOnly: widget.isReadOnly,
                      taskColor: widget.taskColor,
                      onToggle: () => widget.onToggleMiniTask(mIdx),
                      onEdit: () => widget.onEditMiniTask(mIdx),
                      onDelete: () => widget.onDeleteMiniTask(mIdx),
                      formatTime: widget.formatTime,
                      theme: theme,
                    );
                  }),

                  if (!widget.isReadOnly)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: TaskInputField(
                        placeholder: 'Nova mini-task...',
                        onSubmit: (text) {
                          widget.onAddMiniTask(text);
                          setState(() => _showMiniInput = false);
                        },
                        collapsed: true,
                        accentColor: theme.accent,
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );

    if (widget.isReadOnly) return cardContent;

    return Slidable(
      key: ValueKey('sub_${widget.subIndex}'),
      endActionPane: ActionPane(
        motion: const DrawerMotion(),
        extentRatio: 0.50,
        children: [
          SlidableAction(
            onPressed: (_) {
              setState(() => _showMiniInput = true);
            },
            backgroundColor: theme.accent.withValues(alpha: 0.12),
            foregroundColor: theme.accent,
            icon: Icons.add_task_rounded,
            label: '+ Mini',
            borderRadius: BorderRadius.circular(12),
          ),
          SlidableAction(
            onPressed: (_) => widget.onDelete(),
            backgroundColor: theme.taskRed.withValues(alpha: 0.12),
            foregroundColor: theme.taskRed,
            icon: Icons.delete_outline_rounded,
            label: 'Apagar',
            borderRadius: BorderRadius.circular(12),
          ),
        ],
      ),
      child: cardContent,
    );
  }
}

class _MiniTaskItem extends StatelessWidget {
  final MiniTask mini;
  final bool isReadOnly;
  final Color taskColor;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final String Function(DateTime?) formatTime;
  final AppThemeData theme;

  const _MiniTaskItem({
    required this.mini,
    required this.isReadOnly,
    required this.taskColor,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
    required this.formatTime,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final isDone = mini.isCompleted;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          GestureDetector(
            onTap: isReadOnly ? null : onToggle,
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: isDone
                    ? Icon(
                        Icons.done_rounded,
                        key: const ValueKey('mini_done'),
                        color: theme.accent.withValues(alpha: 0.7),
                        size: 16,
                      )
                    : Icon(
                        Icons.fiber_manual_record_rounded,
                        key: const ValueKey('mini_active'),
                        color: theme.textMuted,
                        size: 10,
                      ),
              ),
            ),
          ),
          const SizedBox(width: 8),

          if (!isReadOnly)
            IconButton(
              icon: Icon(Icons.edit_outlined, size: 14, color: theme.textMuted),
              tooltip: 'Editar mini-tarefa',
              padding: const EdgeInsets.all(2),
              constraints: const BoxConstraints(),
              onPressed: onEdit,
            ),
          Expanded(
            child: Text(
              mini.text,
              style: theme.fontStyleBase(TextStyle(
                fontSize: 12,
                decoration: isDone ? TextDecoration.lineThrough : null,
              )).copyWith(
                color: isDone
                    ? theme.textMuted
                    : theme.textSecondary.withValues(alpha: 0.8),
                decorationColor: theme.textMuted,
              ),
            ),
          ),

          if (isDone && mini.completedAt != null)
            _TimePill(time: formatTime(mini.completedAt), small: true, theme: theme),

          if (!isReadOnly)
            GestureDetector(
              onTap: onDelete,
              child: Container(
                padding: const EdgeInsets.all(4),
                child: Icon(
                  Icons.close_rounded,
                  size: 13,
                  color: theme.textMuted.withValues(alpha: 0.5),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TimePill extends StatelessWidget {
  final String time;
  final bool small;
  final AppThemeData theme;

  const _TimePill({required this.time, this.small = false, required this.theme});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 4),
      padding: EdgeInsets.symmetric(
        horizontal: small ? 5 : 7,
        vertical: small ? 2 : 3,
      ),
      decoration: BoxDecoration(
        color: theme.accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: theme.accent.withValues(alpha: 0.25),
          width: 0.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.check_rounded,
            size: small ? 9 : 10,
            color: theme.accent,
          ),
          const SizedBox(width: 3),
          Text(
            time,
            style: theme.fontStyleMono(TextStyle(
              color: theme.accent,
              fontSize: small ? 9 : 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
            )),
          ),
        ],
      ),
    );
  }
}

class _EmptySubtasks extends StatelessWidget {
  final AppThemeData theme;
  const _EmptySubtasks({required this.theme});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: theme.primary.withValues(alpha: 0.06),
              border: Border.all(
                color: theme.primary.withValues(alpha: 0.2),
              ),
            ),
            child: Icon(
              Icons.account_tree_outlined,
              color: theme.primary,
              size: 28,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Nenhuma subtask ainda',
            style: theme.fontStyleBase(TextStyle(color: theme.textSecondary, fontSize: 14)),
          ),
          const SizedBox(height: 6),
          Text(
            'Use o campo abaixo para adicionar',
            style: theme.fontStyleBase(TextStyle(color: theme.textMuted, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}
