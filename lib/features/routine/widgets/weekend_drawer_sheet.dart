import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/theme_config.dart';
import '../../../shared/models/task.dart';
import '../../../shared/models/enums.dart';
import '../../../shared/widgets/blur_confirm_dialog.dart';
import '../task_tree_screen.dart';
import 'alarm_sheet.dart';
import '../../../shared/widgets/share_export_sheet.dart';

/// Gatilho reativo com DragTarget para a aba de Fim de Semana
class WeekendTabTrigger extends ConsumerStatefulWidget {
  final int routineId;
  const WeekendTabTrigger({super.key, required this.routineId});

  @override
  ConsumerState<WeekendTabTrigger> createState() => _WeekendTabTriggerState();
}

class _WeekendTabTriggerState extends ConsumerState<WeekendTabTrigger>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  bool _isHovered = false;
  bool _justDropped = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(currentThemeProvider);
    final isDragging = ref.watch(isDraggingTaskProvider);
    final weekendTasksAsync = ref.watch(weekendTasksProvider);
    final taskCount = weekendTasksAsync.valueOrNull?.length ?? 0;

    if (isDragging && !_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    } else if (!isDragging &&
        _pulseController.isAnimating &&
        !_isHovered &&
        !_justDropped) {
      _pulseController.stop();
      _pulseController.reset();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: DragTarget<Task>(
        onWillAcceptWithDetails: (details) {
          if (details.data.status == TaskStatus.completed) {
            return false;
          }
          if (!_isHovered) {
            HapticFeedback.selectionClick();
            setState(() => _isHovered = true);
          }
          return true;
        },
        onLeave: (_) {
          if (_isHovered) {
            setState(() => _isHovered = false);
          }
        },
        onAcceptWithDetails: (details) async {
          setState(() {
            _isHovered = false;
            _justDropped = true;
          });
          HapticFeedback.mediumImpact();
          final task = details.data;
          await ref.read(routineServiceProvider).moveToWeekendBacklog(task.id);
          ref.invalidate(routineDaysProvider(widget.routineId));
          ref.invalidate(weekendTasksProvider);
          ref.invalidate(blueHabitsProvider);
          ref.invalidate(radarProvider);

          Future.delayed(const Duration(milliseconds: 900), () {
            if (mounted) setState(() => _justDropped = false);
          });

          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      color: theme.accent,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        task.color != TaskColor.standard
                            ? '"${task.text}" movida para o Fim de Semana (convertida em tarefa padrão).'
                            : '"${task.text}" agendada para o Fim de Semana!',
                        style: theme.fontStyleBase(
                          const TextStyle(color: Colors.white),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                backgroundColor: theme.surface,
                duration: const Duration(seconds: 2),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            );
          }
        },
        builder: (context, candidateData, rejectedData) {
          final isTargetHovered = candidateData.isNotEmpty || _isHovered;

          return ScaleTransition(
            scale: _justDropped
                ? const AlwaysStoppedAnimation(1.03)
                : (isTargetHovered
                      ? const AlwaysStoppedAnimation(1.04)
                      : (isDragging
                            ? _pulseAnimation
                            : const AlwaysStoppedAnimation(1.0))),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: _justDropped
                      ? [
                          theme.accent.withValues(alpha: 0.35),
                          theme.accent.withValues(alpha: 0.15),
                        ]
                      : (isTargetHovered
                            ? [
                                theme.secondary.withValues(alpha: 0.35),
                                theme.secondary.withValues(alpha: 0.18),
                              ]
                            : (isDragging
                                  ? [
                                      theme.surfaceVariant.withValues(
                                        alpha: 0.95,
                                      ),
                                      theme.secondary.withValues(alpha: 0.15),
                                    ]
                                  : [
                                      theme.surface.withValues(alpha: 0.85),
                                      theme.surfaceVariant.withValues(
                                        alpha: 0.65,
                                      ),
                                    ])),
                ),
                borderRadius: BorderRadius.circular(
                  theme.borderRadius > 14 ? 14 : theme.borderRadius,
                ),
                border: Border.all(
                  color: _justDropped
                      ? theme.accent
                      : (isTargetHovered
                            ? theme.secondary
                            : (isDragging
                                  ? theme.secondary.withValues(alpha: 0.6)
                                  : theme.border)),
                  width: (_justDropped || isTargetHovered) ? 2.0 : 1.0,
                ),
                boxShadow: _justDropped
                    ? theme.glowShadow(theme.accent, intensity: 0.70)
                    : (isTargetHovered
                          ? theme.glowShadow(theme.secondary, intensity: 0.65)
                          : (isDragging
                                ? theme.glowShadow(
                                    theme.secondary,
                                    intensity: 0.25,
                                  )
                                : null)),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () =>
                      WeekendDrawerSheet.show(context, widget.routineId),
                  borderRadius: BorderRadius.circular(
                    theme.borderRadius > 14 ? 14 : theme.borderRadius,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: _justDropped
                                ? theme.accent
                                : (isTargetHovered
                                      ? theme.secondary
                                      : theme.secondary.withValues(
                                          alpha: 0.15,
                                        )),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _justDropped
                                ? Icons.check_rounded
                                : Icons.weekend_rounded,
                            size: 16,
                            color: (_justDropped || isTargetHovered)
                                ? Colors.white
                                : theme.secondary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _justDropped
                                    ? 'Task Absorvida! ✨'
                                    : (isTargetHovered
                                          ? 'Solte para o Fim de Semana ✨'
                                          : 'Aba de Fim de Semana'),
                                style: theme.fontStyleBase(
                                  TextStyle(
                                    color: _justDropped
                                        ? theme.accent
                                        : (isTargetHovered
                                              ? theme.secondary
                                              : theme.textPrimary),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                              Text(
                                _justDropped
                                    ? 'Agendada com sucesso para o sábado'
                                    : (isTargetHovered
                                          ? 'Aparece no sábado como task branca'
                                          : (isDragging
                                                ? 'Arraste a task até aqui'
                                                : (taskCount == 0
                                                      ? 'Nenhuma task agendada'
                                                      : '$taskCount ${taskCount == 1 ? 'task agendada' : 'tasks agendadas'}'))),
                                style: theme.fontStyleBase(
                                  TextStyle(
                                    color: _justDropped
                                        ? theme.accent.withValues(alpha: 0.9)
                                        : (isTargetHovered
                                              ? theme.secondary.withValues(
                                                  alpha: 0.9,
                                                )
                                              : theme.textMuted),
                                    fontSize: 10,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (taskCount > 0 &&
                            !isTargetHovered &&
                            !_justDropped) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: theme.secondary.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: theme.secondary.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Text(
                              '$taskCount',
                              style: theme.fontStyleMono(
                                TextStyle(
                                  color: theme.secondary,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 12,
                          color: _justDropped
                              ? theme.accent
                              : (isTargetHovered
                                    ? theme.secondary
                                    : theme.textMuted),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Modal Bottom Sheet exibindo a gestão completa das tasks de fim de semana
class WeekendDrawerSheet extends ConsumerStatefulWidget {
  final int routineId;
  const WeekendDrawerSheet({super.key, required this.routineId});

  static Future<void> show(BuildContext context, int routineId) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.65),
      // useSafeArea garante que o sheet não fique atrás da nav bar
      useSafeArea: false,
      builder: (context) {
        final mq = MediaQuery.of(context);
        // viewInsets.bottom = teclado visível
        // viewPadding.bottom = barra de navegação do Android (gesture bar ou botões)
        final bottomInset = mq.viewInsets.bottom + mq.viewPadding.bottom;
        return Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: WeekendDrawerSheet(routineId: routineId),
        );
      },
    );
  }

  @override
  ConsumerState<WeekendDrawerSheet> createState() => _WeekendDrawerSheetState();
}

class _WeekendDrawerSheetState extends ConsumerState<WeekendDrawerSheet> {
  final TextEditingController _inputController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _isAdding = false;
  bool _showCompletedHistory = false;

  @override
  void dispose() {
    _inputController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _submitNewTask() async {
    final text = _inputController.text.trim();
    if (text.isEmpty || _isAdding) return;

    setState(() => _isAdding = true);
    try {
      await ref.read(routineServiceProvider).addWeekendTask(text);
      _inputController.clear();
      ref.invalidate(weekendTasksProvider);
      ref.invalidate(routineDaysProvider(widget.routineId));
    } finally {
      if (mounted) setState(() => _isAdding = false);
    }
  }

  Future<void> _showMoveOutSheet(Task task, AppThemeData theme) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: theme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Mover "${task.text}" para...',
                style: theme.fontStyleBase(
                  TextStyle(
                    color: theme.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: Icon(Icons.wb_sunny_rounded, color: theme.taskYellow),
                title: Text(
                  'Hoje — Manhã',
                  style: TextStyle(color: theme.textPrimary),
                ),
                onTap: () => Navigator.pop(ctx, 'morning'),
              ),
              ListTile(
                leading: Icon(Icons.wb_cloudy_rounded, color: theme.secondary),
                title: Text(
                  'Hoje — Tarde',
                  style: TextStyle(color: theme.textPrimary),
                ),
                onTap: () => Navigator.pop(ctx, 'afternoon'),
              ),
              ListTile(
                leading: Icon(Icons.nightlight_round, color: theme.accent),
                title: Text(
                  'Hoje — Noite',
                  style: TextStyle(color: theme.textPrimary),
                ),
                onTap: () => Navigator.pop(ctx, 'night'),
              ),
              ListTile(
                leading: Icon(Icons.inbox_rounded, color: theme.primary),
                title: Text(
                  'Caixa de Entrada (Inbox)',
                  style: TextStyle(color: theme.textPrimary),
                ),
                onTap: () => Navigator.pop(ctx, 'inbox'),
              ),
            ],
          ),
        ),
      ),
    );

    if (choice == null || !mounted) return;
    final svc = ref.read(routineServiceProvider);
    switch (choice) {
      case 'morning':
        await svc.moveWeekendTaskOut(
          task.id,
          targetDivision: DivisionType.morning,
        );
        break;
      case 'afternoon':
        await svc.moveWeekendTaskOut(
          task.id,
          targetDivision: DivisionType.afternoon,
        );
        break;
      case 'night':
        await svc.moveWeekendTaskOut(
          task.id,
          targetDivision: DivisionType.night,
        );
        break;
      case 'inbox':
        await svc.moveWeekendTaskOut(task.id, toInbox: true);
        break;
    }
    invalidateAllCoreDataProviders(ref.invalidate);
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(currentThemeProvider);
    final tasksAsync = ref.watch(weekendTasksProvider);
    final completedAsync = ref.watch(completedWeekendTasksProvider);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.75,
      ),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(
            theme.borderRadius > 22 ? 22 : theme.borderRadius,
          ),
        ),
        border: Border(top: BorderSide(color: theme.border, width: 1.0)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Handle ──────────────────────────────────────────
          Center(
            child: Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(top: 12, bottom: 12),
              decoration: BoxDecoration(
                color: theme.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // ── Header ──────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: theme.secondary.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.weekend_rounded,
                    color: theme.secondary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tasks do Fim de Semana',
                        style: theme
                            .fontStyleBase(AppTextStyles.titleMedium)
                            .copyWith(color: theme.textPrimary),
                      ),
                      Text(
                        'Aparecem no sábado como tasks brancas',
                        style: theme
                            .fontStyleBase(AppTextStyles.bodySmall)
                            .copyWith(color: theme.textMuted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Compartilhar tarefas de FDS',
                  icon: Icon(
                    Icons.share_rounded,
                    size: 18,
                    color: theme.secondary,
                  ),
                  onPressed: () {
                    final list =
                        ref.read(weekendTasksProvider).valueOrNull ?? [];
                    ShareExportSheet.showForTaskList(
                      context,
                      title: 'Tarefas do Fim de Semana',
                      tasks: list,
                      scope: 'weekend',
                    );
                  },
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: theme.surfaceVariant,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: theme.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Regra explicativa ────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.surfaceVariant.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: theme.border.withValues(alpha: 0.5)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: theme.secondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Se não concluídas no sábado, passam para o domingo. Se não feitas no domingo, pulam para o próximo fim de semana.',
                      style: theme.fontStyleBase(
                        TextStyle(
                          color: theme.textSecondary,
                          fontSize: 11,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Campo para nova task ────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: theme.surfaceVariant,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: theme.border),
                    ),
                    child: TextField(
                      controller: _inputController,
                      focusNode: _focusNode,
                      style: theme.fontStyleBase(
                        TextStyle(color: theme.textPrimary, fontSize: 13),
                      ),
                      decoration: InputDecoration(
                        hintText: 'Adicionar task de fim de semana...',
                        hintStyle: theme.fontStyleBase(
                          TextStyle(color: theme.textMuted, fontSize: 13),
                        ),
                        border: InputBorder.none,
                      ),
                      onSubmitted: (_) => _submitNewTask(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: theme.secondary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: _isAdding
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(
                          Icons.arrow_upward_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                  onPressed: _submitNewTask,
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // ── Lista de Tasks ──────────────────────────────────
          Flexible(
            child: tasksAsync.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(24.0),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (e, _) => Center(
                child: Text(
                  'Erro: $e',
                  style: theme.fontStyleBase(TextStyle(color: theme.taskRed)),
                ),
              ),
              data: (tasks) {
                final completedTasks =
                    completedAsync.valueOrNull ?? const <Task>[];
                if (tasks.isEmpty && completedTasks.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 36,
                      horizontal: 24,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.weekend_outlined,
                          size: 40,
                          color: theme.textMuted.withValues(alpha: 0.5),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Nenhuma task no backlog de fim de semana',
                          style: theme.fontStyleBase(
                            TextStyle(color: theme.textMuted, fontSize: 13),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Arraste uma task da sua rotina ou digite acima para agendar.',
                          style: theme.fontStyleBase(
                            TextStyle(
                              color: theme.textMuted.withValues(alpha: 0.7),
                              fontSize: 11,
                            ),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                }

                return ListView(
                  shrinkWrap: true,
                  padding: EdgeInsets.fromLTRB(
                    20,
                    8,
                    20,
                    28 + MediaQuery.of(context).viewPadding.bottom,
                  ),
                  children: [
                    if (tasks.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: Text(
                          'Todas as tasks de fim de semana foram concluídas!',
                          textAlign: TextAlign.center,
                          style: theme.fontStyleBase(
                            TextStyle(
                              color: theme.accent,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ...tasks.map(
                      (t) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: _WeekendTaskCard(
                          task: t,
                          theme: theme,
                          onToggle: () async {
                            await ref
                                .read(routineServiceProvider)
                                .toggleTask(t);
                            if (!mounted) return;
                            ref.invalidate(routineDaysProvider);
                            ref.invalidate(heatmapProvider);
                          },
                          onDelete: () async {
                            await ref
                                .read(routineServiceProvider)
                                .deleteWeekendTask(t.id);
                            if (!mounted) return;
                            ref.invalidate(routineDaysProvider);
                            ref.invalidate(heatmapProvider);
                          },
                          onEdit: () async {
                            await _WeekendEditSheet.show(context, t);
                            if (!mounted) return;
                            ref.invalidate(routineDaysProvider);
                          },
                          onOpenTree: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => TaskTreeScreen(task: t),
                              ),
                            );
                            if (!mounted) return;
                            ref.invalidate(routineDaysProvider);
                            ref.invalidate(heatmapProvider);
                          },
                          onMoveOut: () => _showMoveOutSheet(t, theme),
                        ),
                      ),
                    ),
                    if (completedTasks.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      InkWell(
                        onTap: () => setState(
                          () => _showCompletedHistory = !_showCompletedHistory,
                        ),
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              Icon(
                                _showCompletedHistory
                                    ? Icons.expand_less_rounded
                                    : Icons.expand_more_rounded,
                                size: 18,
                                color: theme.textMuted,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'CONCLUÍDAS (${completedTasks.length})',
                                style: theme.fontStyleMono(
                                  TextStyle(
                                    color: theme.textMuted,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_showCompletedHistory)
                        ...completedTasks.map(
                          (t) => Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: _WeekendTaskCard(
                              task: t,
                              theme: theme,
                              onToggle: () async {
                                await ref
                                    .read(routineServiceProvider)
                                    .toggleTask(t);
                                if (!mounted) return;
                                ref.invalidate(routineDaysProvider);
                                ref.invalidate(heatmapProvider);
                              },
                              onDelete: () async {
                                await ref
                                    .read(routineServiceProvider)
                                    .deleteWeekendTask(t.id);
                                if (!mounted) return;
                                ref.invalidate(routineDaysProvider);
                                ref.invalidate(heatmapProvider);
                              },
                              onEdit: () async {
                                await _WeekendEditSheet.show(context, t);
                                if (!mounted) return;
                                ref.invalidate(routineDaysProvider);
                              },
                              onOpenTree: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => TaskTreeScreen(task: t),
                                  ),
                                );
                                if (!mounted) return;
                                ref.invalidate(routineDaysProvider);
                                ref.invalidate(heatmapProvider);
                              },
                              onMoveOut: () => _showMoveOutSheet(t, theme),
                            ),
                          ),
                        ),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ── Card de task de fim de semana ────────────────────────────────────────────
class _WeekendTaskCard extends StatefulWidget {
  final Task task;
  final AppThemeData theme;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  final VoidCallback onEdit;
  final VoidCallback onOpenTree;
  final VoidCallback onMoveOut;

  const _WeekendTaskCard({
    required this.task,
    required this.theme,
    required this.onToggle,
    required this.onDelete,
    required this.onEdit,
    required this.onOpenTree,
    required this.onMoveOut,
  });

  @override
  State<_WeekendTaskCard> createState() => _WeekendTaskCardState();
}

class _WeekendTaskCardState extends State<_WeekendTaskCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final t = widget.task;
    final theme = widget.theme;
    final isCompleted = t.status == TaskStatus.completed;
    final hasSubtasks = t.subtasks.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: isCompleted
            ? theme.surfaceVariant.withValues(alpha: 0.6)
            : theme.surfaceVariant,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isCompleted
              ? theme.border.withValues(alpha: 0.5)
              : theme.border,
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                GestureDetector(
                  onTap: widget.onToggle,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isCompleted ? theme.accent : Colors.transparent,
                      border: Border.all(
                        color: isCompleted ? theme.accent : theme.border,
                        width: 1.5,
                      ),
                    ),
                    child: isCompleted
                        ? const Icon(Icons.check, size: 13, color: Colors.white)
                        : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: hasSubtasks
                        ? () => setState(() => _expanded = !_expanded)
                        : widget.onToggle,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.text,
                          style: theme.fontStyleBase(
                            TextStyle(
                              color: isCompleted
                                  ? theme.textMuted
                                  : theme.textPrimary,
                              fontSize: 13,
                              decoration: isCompleted
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                        ),
                        if (hasSubtasks)
                          Text(
                            '${t.subtasks.length} subtask${t.subtasks.length > 1 ? 's' : ''}  •  toque para ver',
                            style: theme.fontStyleBase(
                              TextStyle(color: theme.textMuted, fontSize: 10),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (hasSubtasks)
                  IconButton(
                    icon: Icon(
                      _expanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      size: 18,
                      color: theme.textMuted,
                    ),
                    onPressed: () => setState(() => _expanded = !_expanded),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                const SizedBox(width: 4),
                IconButton(
                  icon: Icon(
                    Icons.account_tree_rounded,
                    size: 17,
                    color: theme.primary,
                  ),
                  onPressed: widget.onOpenTree,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  tooltip: 'Abrir TaskTree (subtarefas)',
                ),
                const SizedBox(width: 6),
                if (!isCompleted) ...[
                  IconButton(
                    icon: Icon(
                      Icons.drive_file_move_outlined,
                      size: 18,
                      color: theme.accent,
                    ),
                    onPressed: widget.onMoveOut,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    tooltip: 'Mover para Hoje ou Inbox',
                  ),
                  const SizedBox(width: 6),
                ],
                IconButton(
                  icon: Icon(
                    Icons.edit_outlined,
                    size: 18,
                    color: theme.textMuted,
                  ),
                  onPressed: widget.onEdit,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  tooltip: 'Editar task',
                ),
                const SizedBox(width: 4),
                IconButton(
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: theme.textMuted,
                  ),
                  onPressed: () => showDialog(
                    context: context,
                    builder: (_) => BlurConfirmDialog(
                      title: 'Remover Task',
                      message: 'Deseja remover esta task do fim de semana?',
                      confirmLabel: 'Remover',
                      onConfirm: widget.onDelete,
                    ),
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
          ),
          if (_expanded && hasSubtasks)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.fromLTRB(34, 0, 14, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: t.subtasks
                    .map(
                      (sub) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              sub.isCompleted
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              size: 14,
                              color: sub.isCompleted
                                  ? theme.secondary
                                  : theme.textMuted,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                sub.text,
                                style: theme.fontStyleBase(
                                  TextStyle(
                                    color: sub.isCompleted
                                        ? theme.textMuted
                                        : theme.textSecondary,
                                    fontSize: 12,
                                    decoration: sub.isCompleted
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
        ],
      ),
    );
  }
}

// ── Sheet de edicao de task de fim de semana ─────────────────────────────────
class _WeekendEditSheet extends ConsumerStatefulWidget {
  final Task task;
  const _WeekendEditSheet({required this.task});

  static Future<void> show(BuildContext context, Task task) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.65),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom:
              MediaQuery.of(ctx).viewInsets.bottom +
              MediaQuery.of(ctx).viewPadding.bottom,
        ),
        child: _WeekendEditSheet(task: task),
      ),
    );
  }

  @override
  ConsumerState<_WeekendEditSheet> createState() => _WeekendEditSheetState();
}

class _WeekendEditSheetState extends ConsumerState<_WeekendEditSheet> {
  late TextEditingController _textController;
  late List<TextEditingController> _subtaskControllers;
  late TaskColor _selectedColor;
  DateTime? _selectedDueDate;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.task.text);
    _subtaskControllers = widget.task.subtasks
        .map((s) => TextEditingController(text: s.text))
        .toList();
    _selectedColor = widget.task.color;
    _selectedDueDate = widget.task.dueDate ?? widget.task.scheduledDate;
  }

  Future<void> _reloadFromDb() async {
    final fresh = await ref.read(isarProvider).tasks.get(widget.task.id);
    if (fresh == null || !mounted) return;
    widget.task.text = fresh.text;
    widget.task.color = fresh.color;
    widget.task.dueDate = fresh.dueDate;
    widget.task.scheduledDate = fresh.scheduledDate;
    widget.task.alarmTime = fresh.alarmTime;
    widget.task.alarmRepeat = fresh.alarmRepeat;
    widget.task.alarmFullScreen = fresh.alarmFullScreen;
    widget.task.hasImage = fresh.hasImage;
    widget.task.imageFileName = fresh.imageFileName;
    widget.task.subtasks = fresh.subtasks;
    for (final c in _subtaskControllers) {
      c.dispose();
    }
    _textController.text = fresh.text;
    _subtaskControllers = fresh.subtasks
        .map((s) => TextEditingController(text: s.text))
        .toList();
    _selectedColor = fresh.color;
    _selectedDueDate = fresh.dueDate ?? fresh.scheduledDate;
    setState(() {});
  }

  @override
  void dispose() {
    _textController.dispose();
    for (final c in _subtaskControllers) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;

    setState(() => _isSaving = true);
    try {
      await ref
          .read(routineServiceProvider)
          .updateWeekendTask(
            widget.task.id,
            text,
            _subtaskControllers.map((c) => c.text).toList(),
            color: _selectedColor,
            dueDate: _selectedDueDate,
            updateSchedule: true,
          );
      ref.invalidate(weekendTasksProvider);
      ref.invalidate(radarProvider);
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(currentThemeProvider);
    return Container(
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(
            theme.borderRadius > 22 ? 22 : theme.borderRadius,
          ),
        ),
        border: Border(top: BorderSide(color: theme.border)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: theme.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Editar Task de Fim de Semana',
                  style: theme
                      .fontStyleBase(
                        const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      )
                      .copyWith(color: theme.textPrimary),
                ),
                IconButton(
                  tooltip: 'Compartilhar tarefa',
                  icon: Icon(
                    Icons.share_rounded,
                    size: 18,
                    color: theme.secondary,
                  ),
                  onPressed: () =>
                      ShareExportSheet.showForTask(context, widget.task),
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: theme.surfaceVariant,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: theme.textMuted,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'Nome',
              style: theme
                  .fontStyleBase(
                    const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                  )
                  .copyWith(color: theme.textMuted),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: theme.surfaceVariant,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: theme.border),
              ),
              child: TextField(
                controller: _textController,
                autofocus: true,
                style: theme.fontStyleBase(
                  TextStyle(color: theme.textPrimary, fontSize: 14),
                ),
                decoration: const InputDecoration(border: InputBorder.none),
              ),
            ),
            if (widget.task.subtasks.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(
                'Subtasks',
                style: theme
                    .fontStyleBase(
                      const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    )
                    .copyWith(color: theme.textMuted),
              ),
              const SizedBox(height: 8),
              ...List.generate(widget.task.subtasks.length, (i) {
                final sub = widget.task.subtasks[i];
                return Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: theme.surfaceVariant,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: theme.border),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        sub.isCompleted
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        size: 16,
                        color: sub.isCompleted
                            ? theme.secondary
                            : theme.textMuted,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _subtaskControllers[i],
                          style: theme.fontStyleBase(
                            TextStyle(
                              color: theme.textPrimary,
                              fontSize: 13,
                              decoration: sub.isCompleted
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
            const SizedBox(height: 16),
            // TT-07: Prioridade e Data opcional
            Text('Prioridade', style: theme.fontStyleBase(const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)).copyWith(color: theme.textMuted)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final entry in [
                  (TaskColor.standard, 'Normal', theme.taskStandard),
                  (TaskColor.yellow, 'Importante', theme.taskYellow),
                  (TaskColor.red, 'Crítica', theme.taskRed),
                ])
                  ChoiceChip(
                    label: Text(entry.$2, style: TextStyle(fontSize: 11, color: theme.textPrimary)),
                    selected: _selectedColor == entry.$1,
                    selectedColor: entry.$3.withValues(alpha: 0.3),
                    backgroundColor: theme.surfaceVariant,
                    onSelected: (_) => setState(() => _selectedColor = entry.$1),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            // TT-07: ações rápidas reutilizando componentes existentes (TaskTree, Data, Alarme, Anexo)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(
                  avatar: Icon(
                    Icons.account_tree_rounded,
                    size: 16,
                    color: theme.primary,
                  ),
                  label: Text(
                    'Subtarefas / TaskTree',
                    style: TextStyle(color: theme.textPrimary, fontSize: 12),
                  ),
                  backgroundColor: theme.surfaceVariant,
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => TaskTreeScreen(task: widget.task),
                      ),
                    );
                    await _reloadFromDb();
                  },
                ),
                ActionChip(
                  avatar: Icon(Icons.calendar_today_rounded, size: 15, color: theme.taskYellow),
                  label: Text(
                    _selectedDueDate != null
                        ? 'Prazo: ${_selectedDueDate!.day.toString().padLeft(2, '0')}/${_selectedDueDate!.month.toString().padLeft(2, '0')}'
                        : 'Definir Prazo',
                    style: TextStyle(color: theme.textPrimary, fontSize: 12),
                  ),
                  backgroundColor: theme.surfaceVariant,
                  onPressed: () async {
                    final now = DateTime.now();
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _selectedDueDate ?? now,
                      firstDate: now.subtract(const Duration(days: 30)),
                      lastDate: now.add(const Duration(days: 365)),
                    );
                    if (picked != null && mounted) {
                      setState(() => _selectedDueDate = picked);
                    }
                  },
                ),
                ActionChip(
                  avatar: Icon(
                    Icons.alarm_rounded,
                    size: 16,
                    color: theme.secondary,
                  ),
                  label: Text(
                    widget.task.hasAlarm ? 'Editar Alarme' : 'Definir Alarme',
                    style: TextStyle(color: theme.textPrimary, fontSize: 12),
                  ),
                  backgroundColor: theme.surfaceVariant,
                  onPressed: () async {
                    await AlarmSheet.show(context, widget.task);
                    await _reloadFromDb();
                  },
                ),
                ActionChip(
                  avatar: Icon(
                    Icons.image_outlined,
                    size: 16,
                    color: theme.accent,
                  ),
                  label: Text(
                    widget.task.hasImage ? 'Trocar Imagem' : 'Anexar Imagem',
                    style: TextStyle(color: theme.textPrimary, fontSize: 12),
                  ),
                  backgroundColor: theme.surfaceVariant,
                  onPressed: () async {
                    await ref
                        .read(routineServiceProvider)
                        .replaceTaskImage(widget.task.id);
                    await _reloadFromDb();
                  },
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: theme.secondary,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _isSaving ? null : _save,
                child: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Salvar',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
