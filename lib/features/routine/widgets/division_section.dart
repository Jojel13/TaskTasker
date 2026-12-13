import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/theme/theme_config.dart';
import '../../../shared/models/routine.dart';
import '../../../shared/models/routine_day.dart';
import '../../../shared/models/task.dart';
import '../../../shared/models/enums.dart';
import 'task_card.dart';
import 'task_input_field.dart';

class DivisionSection extends ConsumerWidget {
  final Routine routine;
  final RoutineDay day;
  final bool isToday;
  final bool isYesterday;
  /// Mapa de GlobalKeys para permitir scroll-to-task a partir do Radar
  final Map<int, GlobalKey>? taskKeys;

  const DivisionSection({
    super.key,
    required this.routine,
    required this.day,
    this.isToday = true,
    this.isYesterday = false,
    this.taskKeys,
  });

  Color _accentColor(AppThemeData theme) => switch (day.division) {
    DivisionType.morning   => theme.taskYellow,
    DivisionType.afternoon => theme.secondary,
    DivisionType.night     => theme.accent,
    DivisionType.tomorrow  => theme.textSecondary,
  };

  IconData get _iconData => switch (day.division) {
    DivisionType.morning   => Icons.wb_sunny_rounded,
    DivisionType.afternoon => Icons.wb_cloudy_rounded,
    DivisionType.night     => Icons.nightlight_round,
    DivisionType.tomorrow  => Icons.arrow_forward_rounded,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(currentThemeProvider);
    final accent = _accentColor(theme);

    final tasks = day.tasks.toList()
      ..sort((a, b) => a.sortOrder != b.sortOrder
          ? a.sortOrder.compareTo(b.sortOrder)
          : a.createdAt.compareTo(b.createdAt));

    final completedCount = tasks.where((t) => t.status == TaskStatus.completed).length;
    final pendingTasks = tasks.where((t) => t.status != TaskStatus.completed).toList();
    final pendingCount = pendingTasks.length;
    final now = DateTime.now();
    final todayDate = DateTime(now.year, now.month, now.day);
    final redCount = pendingTasks.where((t) => t.color == TaskColor.red).length;
    final overdueCount = pendingTasks.where((t) {
      final due = t.dueDate ?? t.scheduledDate;
      if (due == null) return false;
      return DateTime(due.year, due.month, due.day).isBefore(todayDate);
    }).length;

    final collapsedSet = ref.watch(collapsedDivisionsProvider);
    final isCollapsed = collapsedSet.contains(day.division);

    void toggleCollapse() {
      final next = Set<DivisionType>.from(ref.read(collapsedDivisionsProvider));
      if (next.contains(day.division)) {
        next.remove(day.division);
      } else {
        next.add(day.division);
      }
      ref.read(collapsedDivisionsProvider.notifier).state = next;
    }

    final children = <Widget>[];

    // ── Division header (TT-14: expansível/recolhível com indicadores críticos) ─
    children.add(
      InkWell(
        onTap: toggleCollapse,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(0, 20, 0, 10),
          child: Row(children: [
            Icon(
              isCollapsed ? Icons.chevron_right_rounded : Icons.expand_more_rounded,
              size: 18,
              color: accent,
            ),
            const SizedBox(width: 4),
            Icon(_iconData, size: 14, color: accent),
            const SizedBox(width: 6),
            Text(
              day.customName.toUpperCase(),
              style: theme.fontStyleBase(TextStyle(
                color: accent,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 2.2,
              )),
            ),
            if (isCollapsed && (overdueCount > 0 || redCount > 0)) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: theme.taskRed.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: theme.taskRed.withValues(alpha: 0.7)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      overdueCount > 0 ? Icons.warning_amber_rounded : Icons.priority_high_rounded,
                      size: 11,
                      color: theme.taskRed,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      overdueCount > 0 ? '$overdueCount atras.' : '$redCount crit.',
                      style: theme.fontStyleMono(TextStyle(
                        color: theme.taskRed,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      )),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(width: 8),
            Expanded(
              child: Container(
                height: 0.5,
                color: accent.withValues(alpha: 0.25),
              ),
            ),
            const SizedBox(width: 8),
            if (isCollapsed && pendingCount > 0) ...[
              Text(
                '$pendingCount pend. · ',
                style: theme.fontStyleMono(TextStyle(
                  color: theme.textSecondary,
                  fontSize: 10,
                )),
              ),
            ],
            Text(
              '$completedCount/${tasks.length}',
              style: theme.fontStyleMono(TextStyle(
                color: completedCount == tasks.length && tasks.isNotEmpty
                    ? accent
                    : theme.textMuted,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              )),
            ),
          ]),
        ),
      ),
    );

    // Se não estiver recolhida, monta os cards e o campo de adição;
    // quando recolhida, ainda envolve o header no DragTarget abaixo para permitir soltar tarefas!
    if (!isCollapsed) {
    // ── Task list ──────────────────────────────────────────────
    for (int i = 0; i < tasks.length; i++) {
      final task = tasks[i];
      // Use ValueKey for widget identity; GlobalKey is only a scroll-anchor
      // injected via KeyedSubtree to avoid Duplicate GlobalKey errors when
      // the same task briefly appears in two divisions (e.g. tomorrow→today).
      final widgetKey = ValueKey('task_widget_${task.id}_${day.division.name}');
      final GlobalKey? scrollAnchorKey = taskKeys != null
          ? (taskKeys![task.id] ??= GlobalKey())
          : null;

      final card = TaskCard(
        key: ValueKey(task.id),
        task: task,
        isReadOnly: !isToday,
        isYesterday: isYesterday,
        onToggle: () async {
          final svc = ref.read(routineServiceProvider);
          final receipt = await svc.toggleTask(task);
          ref.invalidate(routineDaysProvider(routine.id));
          ref.invalidate(weekendTasksProvider);
          ref.invalidate(completedWeekendTasksProvider);
          if (receipt != null && context.mounted) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text(
                    'Tarefa concluída (+${receipt.totalXpDelta} XP)',
                    style: theme.fontStyleBase(TextStyle(color: theme.textPrimary)),
                  ),
                  backgroundColor: theme.surfaceVariant,
                  duration: const Duration(seconds: 4),
                  action: SnackBarAction(
                    label: 'Desfazer',
                    textColor: theme.accent,
                    onPressed: () async {
                      await svc.undoCompletion(receipt);
                      ref.invalidate(routineDaysProvider(routine.id));
                      ref.invalidate(weekendTasksProvider);
                      ref.invalidate(completedWeekendTasksProvider);
                    },
                  ),
                ),
              );
          }
        },
        onColorCycle: () async {
          await ref.read(routineServiceProvider).cycleColor(task);
          ref.invalidate(routineDaysProvider(routine.id));
        },
        onDelete: ({bool endHabit = false}) async {
          await ref.read(routineServiceProvider).deleteTask(day.id, task.id, endHabit: endHabit);
          ref.invalidate(routineDaysProvider(routine.id));
        },
      );

      if (!isToday) {
        Widget readOnlyCard = SizedBox(key: widgetKey, child: card)
            .animate(delay: Duration(milliseconds: i * 40))
            .fade(duration: 150.ms)
            .slideX(begin: 0.03, end: 0);
        if (scrollAnchorKey != null) {
          readOnlyCard = KeyedSubtree(key: scrollAnchorKey, child: readOnlyCard);
        }
        children.add(readOnlyCard);
        continue;
      }

      final draggable = LongPressDraggable<Task>(
        key: widgetKey,
        data: task,
        delay: const Duration(milliseconds: 300),
        feedback: Material(
          color: Colors.transparent,
          elevation: 0,
          child: Transform.rotate(
            angle: -0.024,
            child: Transform.scale(
              scale: 1.03,
              child: SizedBox(
                width: MediaQuery.of(context).size.width - 32,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(theme.borderRadius),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: theme.isDark ? 0.45 : 0.22),
                        blurRadius: 18,
                        spreadRadius: 1,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Opacity(opacity: 0.96, child: card),
                ),
              ),
            ),
          ),
        ),
        childWhenDragging: Opacity(opacity: 0.2, child: card),
        onDragStarted: () => ref.read(isDraggingTaskProvider.notifier).state = true,
        onDragEnd: (_) => ref.read(isDraggingTaskProvider.notifier).state = false,
        onDraggableCanceled: (velocity, offset) => ref.read(isDraggingTaskProvider.notifier).state = false,
        child: card,
      );

      Widget dragTargetWidget = DragTarget<Task>(
        onWillAcceptWithDetails: (details) => details.data.id != task.id,
        onAcceptWithDetails: (details) async {
          final droppedTask = details.data;
          final oldIndex = tasks.indexWhere((t) => t.id == droppedTask.id);
          if (oldIndex != -1) {
            await ref.read(routineServiceProvider).reorderTasks(day.id, oldIndex, i);
          } else {
            await ref.read(routineServiceProvider).moveTaskToDay(droppedTask.id, day.id, targetIndex: i);
          }
          ref.invalidate(routineDaysProvider(routine.id));
        },
        builder: (context, candidateData, _) {
          final isHovering = candidateData.isNotEmpty;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isHovering)
                Container(
                  height: 56,
                  margin: const EdgeInsets.only(bottom: 6, top: 2),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.1),
                    border: Border.all(color: accent, width: 1.5, strokeAlign: BorderSide.strokeAlignOutside),
                    borderRadius: BorderRadius.circular(theme.borderRadius),
                  ),
                ),
              draggable,
            ],
          );
        },
      ).animate(delay: Duration(milliseconds: i * 40))
       .fade(duration: 150.ms)
       .slideX(begin: 0.03, end: 0);

      // Wrap with scroll-anchor key (GlobalKey) without making it the widget key
      if (scrollAnchorKey != null) {
        dragTargetWidget = KeyedSubtree(key: scrollAnchorKey, child: dragTargetWidget);
      }
      children.add(dragTargetWidget);
    }

    // ── Input field ────────────────────────────────────────────
    if (isToday) {
      children.add(
        TaskInputField(
          onSubmit: (text) async {
            await ref.read(routineServiceProvider).addTask(day.id, text);
            ref.invalidate(routineDaysProvider(routine.id));
          },
        ),
      );
    }
    } // fim if (!isCollapsed)

    Widget content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );

    if (!isToday) return content;

    return DragTarget<Task>(
      // BUG-17: aceitar apenas tasks que n\u00e3o s\u00e3o o \u00fanico elemento sendo arrastado
      // para si mesmo (sem mover) ou que vem de outra divis\u00e3o
      onWillAcceptWithDetails: (details) {
        final task = details.data;
        // Aceitar se vem de outra divis\u00e3o
        final isFromThisDay = tasks.any((t) => t.id == task.id);
        if (!isFromThisDay) return true;
        // Aceitar reordenação apenas se houver mais de 1 task
        return tasks.length > 1;
      },
      onAcceptWithDetails: (details) async {
        final task = details.data;
        final oldIndex = tasks.indexWhere((t) => t.id == task.id);
        if (oldIndex != -1) {
          // Soltou no final da própria divisão
          await ref.read(routineServiceProvider).reorderTasks(day.id, oldIndex, tasks.length);
        } else {
          // Veio de outra divisão
          await ref.read(routineServiceProvider).moveTaskToDay(task.id, day.id);
        }
        ref.invalidate(routineDaysProvider(routine.id));
      },
      builder: (context, candidateData, rejectedData) {
        final isHovering = candidateData.isNotEmpty;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          decoration: BoxDecoration(
            color: isHovering
                ? accent.withValues(alpha: 0.05)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(theme.borderRadius),
            border: isHovering
                ? Border.all(color: accent.withValues(alpha: 0.3), width: 1)
                : null,
          ),
          child: content,
        );
      },
    );
  }
}
