import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/providers/core_providers.dart';
import '../../core/theme/theme_config.dart';
import '../../core/theme/app_text_styles.dart';
import '../../shared/models/enums.dart';
import '../../shared/models/task.dart';
import '../../shared/widgets/undo_snackbar.dart';
import '../routine/task_tree_screen.dart';
import '../routine/widgets/alarm_sheet.dart';
import 'screens/blue_tasks_manager_screen.dart';

class RadarScreen extends ConsumerWidget {
  const RadarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(currentThemeProvider);
    final radarTasksAsync = ref.watch(radarProvider);

    return radarTasksAsync.when(
      data: (tasks) {
        final overdue = tasks.where((t) => t.category == RadarCategory.overdue).toList();
        final today = tasks.where((t) => t.category == RadarCategory.today).toList();
        final upcoming = tasks.where((t) => t.category == RadarCategory.upcoming).toList();
        final noDate = tasks.where((t) => t.category == RadarCategory.importantNoDate).toList();

        final criticalOverdueCount = overdue.where((t) => t.isCriticalOverdue).length;
        final redCount = tasks.where((t) => t.task.color == TaskColor.red).length;
        final total = tasks.length;
        final double redRatio = total == 0 ? 0.0 : redCount / total;

        // TT-08: Transição de cor suave preservando contraste do texto.
        // Quando há vermelhas atrasadas, reforça topo sem ofuscar legibilidade.
        final Color topColor;
        final Color midColor;
        final Color bottomColor = theme.background;

        final redTop = Color.lerp(
          theme.background,
          theme.taskRed,
          criticalOverdueCount > 0 ? 0.36 : 0.26,
        )!;
        final redMid = Color.lerp(
          theme.background,
          theme.taskRed,
          criticalOverdueCount > 0 ? 0.14 : 0.10,
        )!;
        final yellowTop = Color.lerp(theme.background, theme.taskYellow, 0.22)!;
        final yellowMid = Color.lerp(theme.background, theme.taskYellow, 0.08)!;

        if (total == 0) {
          topColor = theme.background;
          midColor = theme.background;
        } else if (criticalOverdueCount > 0) {
          topColor = redTop;
          midColor = redMid;
        } else if (redCount > 0 && redCount == total) {
          topColor = redTop;
          midColor = redMid;
        } else if (redCount == 0) {
          topColor = yellowTop;
          midColor = yellowMid;
        } else {
          topColor = Color.lerp(yellowTop, redTop, redRatio)!;
          midColor = Color.lerp(yellowMid, redMid, redRatio)!;
        }

        return AnimatedContainer(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomCenter,
              colors: total == 0
                  ? [theme.background, theme.background, theme.background]
                  : [topColor, midColor, bottomColor],
              stops: const [0.0, 0.40, 1.0],
            ),
          ),
          child: SafeArea(
            child: CustomScrollView(
              slivers: [
                // ── Header sempre visível (N-09: Tasks Azuis acessível mesmo com Radar vazio) ─
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              'RADAR',
                              style: theme.fontStyleBase(AppTextStyles.displayMedium).copyWith(
                                color: theme.textPrimary,
                                letterSpacing: 4,
                              ),
                            ),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: theme.taskBlue,
                                side: BorderSide(color: theme.taskBlue.withValues(alpha: 0.5)),
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                backgroundColor: theme.taskBlue.withValues(alpha: 0.10),
                              ),
                              icon: const Icon(Icons.repeat_rounded, size: 14),
                              label: Text(
                                'Tasks Azuis',
                                style: theme.fontStyleBase(
                                  const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                                ),
                              ),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const BlueTasksManagerScreen()),
                                );
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            if (criticalOverdueCount > 0)
                              _SummaryPill(
                                icon: Icons.warning_amber_rounded,
                                label: '$criticalOverdueCount CRÍTICA${criticalOverdueCount > 1 ? 'S' : ''} ATRASADA${criticalOverdueCount > 1 ? 'S' : ''}',
                                color: theme.taskRed,
                                filled: true,
                                theme: theme,
                              ),
                            _SummaryPill(
                              icon: Icons.schedule_rounded,
                              label: '${overdue.length} atrasadas',
                              color: overdue.isNotEmpty ? theme.taskRed : theme.textMuted,
                              theme: theme,
                            ),
                            _SummaryPill(
                              icon: Icons.today_rounded,
                              label: '${today.length} hoje',
                              color: today.isNotEmpty ? theme.primary : theme.textMuted,
                              theme: theme,
                            ),
                            _SummaryPill(
                              icon: Icons.upcoming_rounded,
                              label: '${upcoming.length} próximas',
                              color: upcoming.isNotEmpty ? theme.secondary : theme.textMuted,
                              theme: theme,
                            ),
                          ],
                        ),
                        if (total > 0) ...[
                          const SizedBox(height: 14),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: Row(
                              children: [
                                if (overdue.isNotEmpty)
                                  Flexible(
                                    flex: overdue.length,
                                    child: Container(height: 4, color: theme.taskRed),
                                  ),
                                if (today.isNotEmpty)
                                  Flexible(
                                    flex: today.length,
                                    child: Container(height: 4, color: theme.primary),
                                  ),
                                if (upcoming.isNotEmpty || noDate.isNotEmpty)
                                  Flexible(
                                    flex: upcoming.length + noDate.length,
                                    child: Container(height: 4, color: theme.taskYellow),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                if (tasks.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _buildEmpty(theme),
                  )
                else ...[
                  if (overdue.isNotEmpty)
                    ..._buildSection(
                      title: 'ATRASADAS',
                      icon: Icons.warning_amber_rounded,
                      accent: theme.taskRed,
                      items: overdue,
                      theme: theme,
                    ),
                  if (today.isNotEmpty)
                    ..._buildSection(
                      title: 'HOJE',
                      icon: Icons.today_rounded,
                      accent: theme.primary,
                      items: today,
                      theme: theme,
                    ),
                  if (upcoming.isNotEmpty)
                    ..._buildSection(
                      title: 'PRÓXIMAS',
                      icon: Icons.upcoming_rounded,
                      accent: theme.secondary,
                      items: upcoming,
                      theme: theme,
                    ),
                  if (noDate.isNotEmpty)
                    ..._buildSection(
                      title: 'IMPORTANTES SEM DATA',
                      icon: Icons.bookmark_border_rounded,
                      accent: theme.taskYellow,
                      items: noDate,
                      theme: theme,
                    ),
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: MediaQuery.of(context).viewPadding.bottom + 120,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
      loading: () => Center(child: CircularProgressIndicator(color: theme.taskYellow)),
      error: (err, stack) => Center(
        child: Text('Erro: $err', style: theme.fontStyleBase(TextStyle(color: theme.taskRed))),
      ),
    );
  }

  List<Widget> _buildSection({
    required String title,
    required IconData icon,
    required Color accent,
    required List<RadarTaskInfo> items,
    required AppThemeData theme,
  }) {
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
          child: Row(
            children: [
              Icon(icon, size: 15, color: accent),
              const SizedBox(width: 8),
              Text(
                '$title (${items.length})',
                style: theme.fontStyleBase(AppTextStyles.labelSmall).copyWith(
                  color: accent,
                  letterSpacing: 2,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
      SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: _RadarActionCard(taskInfo: items[index]),
          ),
          childCount: items.length,
        ),
      ),
    ];
  }

  Widget _buildEmpty(AppThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.surface,
                border: Border.all(color: theme.accent.withValues(alpha: 0.4)),
                boxShadow: theme.useGlowBorder ? theme.glowShadow(theme.accent, intensity: 0.4) : null,
              ),
              child: Icon(Icons.radar, size: 40, color: theme.accent),
            ),
            const SizedBox(height: 20),
            Text(
              'Radar Limpo!',
              style: theme.fontStyleBase(AppTextStyles.titleMedium).copyWith(color: theme.accent),
            ),
            const SizedBox(height: 8),
            Text(
              'Nenhuma pendência ou compromisso crítico.\nUse "Tasks Azuis" acima para gerenciar seus hábitos.',
              textAlign: TextAlign.center,
              style: theme.fontStyleBase(AppTextStyles.bodySmall).copyWith(color: theme.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool filled;
  final AppThemeData theme;

  const _SummaryPill({
    required this.icon,
    required this.label,
    required this.color,
    required this.theme,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: filled ? color.withValues(alpha: 0.22) : theme.surface.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: filled ? color : color.withValues(alpha: 0.35),
          width: filled ? 1.5 : 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: theme.fontStyleMono(TextStyle(
              color: filled ? theme.textPrimary : color,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            )),
          ),
        ],
      ),
    );
  }
}

/// Card interativo do Radar (TT-08):
/// - Destaque multi-sinal para vermelhas atrasadas (borda espessa + ícone + badge explícito)
/// - Concluir direto com Desfazer (Undo)
/// - Editar / Reagendar alarme ou abrir TaskTree sem cair em rotina antiga somente leitura
class _RadarActionCard extends ConsumerWidget {
  final RadarTaskInfo taskInfo;
  const _RadarActionCard({required this.taskInfo});

  Color _accentFor(Task task, AppThemeData theme) => switch (task.color) {
        TaskColor.red => theme.taskRed,
        TaskColor.yellow => theme.taskYellow,
        TaskColor.blue => theme.taskBlue,
        TaskColor.standard => theme.primary,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(currentThemeProvider);
    final task = taskInfo.task;
    final accent = _accentFor(task, theme);
    final isCriticalOverdue = taskInfo.isCriticalOverdue;
    final due = task.dueDate ?? task.scheduledDate;

    return InkWell(
      borderRadius: BorderRadius.circular(theme.borderRadius),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => TaskTreeScreen(task: task)),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isCriticalOverdue
              ? theme.cardRed
              : (task.color == TaskColor.yellow ? theme.cardYellow : theme.card),
          borderRadius: BorderRadius.circular(theme.borderRadius),
          border: Border.all(
            color: isCriticalOverdue ? theme.taskRed : accent.withValues(alpha: 0.5),
            width: isCriticalOverdue ? 2.0 : 1.0,
          ),
          boxShadow: isCriticalOverdue && theme.useGlowBorder
              ? theme.glowShadow(theme.taskRed, intensity: 0.7)
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Botão direto de conclusão
                InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () async {
                    final service = ref.read(routineServiceProvider);
                    final receipt = await service.completeTask(task.id);
                    if (receipt != null && context.mounted) {
                      ref.invalidate(radarProvider);
                      ref.invalidate(todayRoutineProvider);
                      ref.invalidate(routineDaysProvider);
                      ref.invalidate(weekendTasksProvider);
                      showAutoDismissUndoSnackBar(
                        context: context,
                        theme: theme,
                        message: 'Tarefa "${task.text}" concluída!',
                        onUndo: () async {
                          await service.undoCompletion(receipt);
                          ref.invalidate(radarProvider);
                          ref.invalidate(todayRoutineProvider);
                          ref.invalidate(routineDaysProvider);
                          ref.invalidate(weekendTasksProvider);
                        },
                      );
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.only(right: 10, top: 2),
                    child: Icon(
                      Icons.radio_button_unchecked_rounded,
                      color: accent,
                      size: 22,
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (isCriticalOverdue || taskInfo.isOverdue)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: theme.taskRed.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: theme.taskRed),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.warning_amber_rounded, size: 12, color: theme.taskRed),
                                const SizedBox(width: 4),
                                Text(
                                  isCriticalOverdue
                                      ? 'CRÍTICA · ATRASADA ${taskInfo.daysOverdue}d'
                                      : 'ATRASADA ${taskInfo.daysOverdue}d',
                                  style: theme.fontStyleMono(TextStyle(
                                    color: theme.taskRed,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  )),
                                ),
                              ],
                            ),
                          ),
                        ),
                      Text(
                        task.text,
                        style: theme.fontStyleBase(AppTextStyles.titleSmall).copyWith(
                          color: theme.textPrimary,
                          fontWeight: isCriticalOverdue ? FontWeight.w700 : FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Text(
                            taskInfo.divisionName,
                            style: theme.fontStyleMono(TextStyle(
                              color: theme.textSecondary,
                              fontSize: 11,
                            )),
                          ),
                          if (due != null)
                            Text(
                              '· ${DateFormat('dd/MM').format(due)}',
                              style: theme.fontStyleMono(TextStyle(
                                color: taskInfo.isOverdue ? theme.taskRed : accent,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              )),
                            ),
                          if (task.hasAlarm && task.alarmTime != null)
                            Text(
                              '· ⏰ ${DateFormat('HH:mm').format(task.alarmTime!)}',
                              style: theme.fontStyleMono(TextStyle(
                                color: theme.primary,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              )),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Ações rápidas com fundo e borda de alto contraste em temas claros e escuros
                const SizedBox(width: 6),
                if (task.color == TaskColor.red || taskInfo.isOverdue) ...[
                  _RadarQuickIconButton(
                    tooltip: 'Reagendar Data',
                    icon: Icons.event_repeat_rounded,
                    iconColor: theme.taskYellow,
                    backgroundColor: theme.surface.withValues(alpha: theme.isDark ? 0.88 : 0.94),
                    borderColor: theme.taskYellow.withValues(alpha: 0.45),
                    onPressed: () async {
                      final now = DateTime.now();
                      final initial = due != null && due.isAfter(now) ? due : now;
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: initial,
                        firstDate: DateTime(now.year, now.month, now.day),
                        lastDate: DateTime(now.year + 5),
                      );
                      if (picked == null || !context.mounted) return;
                      await ref.read(routineServiceProvider).setTaskRed(task, picked);
                      ref.invalidate(radarProvider);
                      ref.invalidate(todayRoutineProvider);
                      ref.invalidate(routineDaysProvider);
                    },
                  ),
                  const SizedBox(width: 6),
                ],
                _RadarQuickIconButton(
                  tooltip: task.hasAlarm ? 'Editar Alarme' : 'Configurar Alarme',
                  icon: task.hasAlarm ? Icons.alarm_on_rounded : Icons.alarm_rounded,
                  iconColor: task.hasAlarm ? theme.primary : theme.textPrimary,
                  backgroundColor: theme.surface.withValues(alpha: theme.isDark ? 0.88 : 0.94),
                  borderColor: (task.hasAlarm ? theme.primary : theme.textSecondary)
                      .withValues(alpha: 0.45),
                  onPressed: () => AlarmSheet.show(context, task),
                ),
                const SizedBox(width: 6),
                _RadarQuickIconButton(
                  tooltip: 'Abrir Árvore / Editar',
                  icon: Icons.account_tree_rounded,
                  iconColor: theme.primary,
                  backgroundColor: theme.surface.withValues(alpha: theme.isDark ? 0.88 : 0.94),
                  borderColor: theme.primary.withValues(alpha: 0.45),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => TaskTreeScreen(task: task)),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RadarQuickIconButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final Color iconColor;
  final Color backgroundColor;
  final Color borderColor;
  final VoidCallback onPressed;

  const _RadarQuickIconButton({
    required this.tooltip,
    required this.icon,
    required this.iconColor,
    required this.backgroundColor,
    required this.borderColor,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: backgroundColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: borderColor, width: 1.1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onPressed,
          child: SizedBox(
            width: 34,
            height: 34,
            child: Icon(icon, size: 18, color: iconColor),
          ),
        ),
      ),
    );
  }
}
