import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/theme_config.dart';
import '../../../shared/models/enums.dart';
import '../../../shared/models/task.dart';

/// Resumo Diário e Revisão Rápida (Fase 5 — Seção 18).
/// Apresenta de forma consolidada: Hoje, Atrasadas, Inbox sem planejamento,
/// Hábitos ativos e Concluídas hoje, sem alterar prazos críticos automaticamente.
class DailyReviewSheet extends ConsumerWidget {
  const DailyReviewSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const DailyReviewSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(currentThemeProvider);
    final isar = ref.watch(isarProvider);
    final inboxAsync = ref.watch(inboxTasksProvider);
    final habitsAsync = ref.watch(blueHabitsProvider);
    final todayRoutineAsync = ref.watch(todayRoutineProvider);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      builder: (context, scrollCtrl) {
        return Container(
          decoration: BoxDecoration(
            color: theme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(top: BorderSide(color: theme.primary.withValues(alpha: 0.5), width: 1.5)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.textMuted.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 16, 10),
                child: Row(
                  children: [
                    Icon(Icons.fact_check_rounded, color: theme.primary, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Revisão do Dia',
                        style: theme.fontStyleBase(AppTextStyles.titleMedium).copyWith(
                          color: theme.textPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close_rounded, color: theme.textMuted),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: theme.divider),
              Expanded(
                child: FutureBuilder<List<Task>>(
                  future: isar.tasks
                      .filter()
                      .statusEqualTo(TaskStatus.active)
                      .archivedAtIsNull()
                      .findAll(),
                  builder: (context, snap) {
                    final allActive = snap.data ?? const <Task>[];
                    final overdue = <Task>[];
                    final seenRoots = <String>{};
                    for (final t in allActive) {
                      final due = t.dueDate ?? t.scheduledDate;
                      if (due == null) continue;
                      final dueDay = DateTime(due.year, due.month, due.day);
                      if (dueDay.isBefore(today)) {
                        final key = t.rootId ?? 'id_${t.id}';
                        if (seenRoots.add(key)) overdue.add(t);
                      }
                    }

                    final inbox = inboxAsync.valueOrNull ?? const <Task>[];
                    final habits = habitsAsync.valueOrNull ?? const [];
                    final todayRoutine = todayRoutineAsync.valueOrNull;

                    return ListView(
                      controller: scrollCtrl,
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                      children: [
                        _MetricRow(
                          theme: theme,
                          overdueCount: overdue.length,
                          inboxCount: inbox.length,
                          habitsCount: habits.length,
                        ),
                        const SizedBox(height: 18),
                        if (overdue.isNotEmpty) ...[
                          _SectionHeader(
                            theme: theme,
                            title: 'ATRASADAS (${overdue.length})',
                            color: theme.taskRed,
                            icon: Icons.warning_amber_rounded,
                          ),
                          const SizedBox(height: 8),
                          ...overdue.map(
                            (t) => _ReviewTile(
                              theme: theme,
                              title: t.text,
                              subtitle: 'Prazo vencido — requer atenção',
                              accent: theme.taskRed,
                              onComplete: () async {
                                await ref.read(routineServiceProvider).completeTask(t.id);
                                invalidateAllCoreDataProviders(ref.invalidate);
                              },
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                        if (inbox.isNotEmpty) ...[
                          _SectionHeader(
                            theme: theme,
                            title: 'INBOX SEM PLANEJAMENTO (${inbox.length})',
                            color: theme.secondary,
                            icon: Icons.inbox_rounded,
                          ),
                          const SizedBox(height: 8),
                          ...inbox.take(8).map(
                            (t) => _ReviewTile(
                              theme: theme,
                              title: t.text,
                              subtitle: 'Toque para enviar para Hoje (Manhã)',
                              accent: theme.secondary,
                              actionIcon: Icons.today_rounded,
                              onComplete: () async {
                                await ref
                                    .read(routineServiceProvider)
                                    .moveInboxTaskToToday(t.id, DivisionType.morning);
                                invalidateAllCoreDataProviders(ref.invalidate);
                              },
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                        if (todayRoutine != null) ...[
                          _TodayRoutineSummaryBlock(
                            routineId: todayRoutine.id,
                            theme: theme,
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
      },
    );
  }
}

class _MetricRow extends StatelessWidget {
  final AppThemeData theme;
  final int overdueCount;
  final int inboxCount;
  final int habitsCount;

  const _MetricRow({
    required this.theme,
    required this.overdueCount,
    required this.inboxCount,
    required this.habitsCount,
  });

  @override
  Widget build(BuildContext context) {
    Widget chip(String label, int value, Color color) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            color: theme.surfaceVariant,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withValues(alpha: 0.45)),
          ),
          child: Column(
            children: [
              Text(
                '$value',
                style: theme.fontStyleMono(TextStyle(
                  color: color,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                )),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: theme.fontStyleBase(TextStyle(
                  color: theme.textSecondary,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                )),
              ),
            ],
          ),
        ),
      );
    }

    return Row(
      children: [
        chip('Atrasadas', overdueCount, overdueCount > 0 ? theme.taskRed : theme.textMuted),
        const SizedBox(width: 8),
        chip('Inbox', inboxCount, theme.secondary),
        const SizedBox(width: 8),
        chip('Hábitos', habitsCount, theme.taskBlue),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final AppThemeData theme;
  final String title;
  final Color color;
  final IconData icon;

  const _SectionHeader({
    required this.theme,
    required this.title,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 6),
        Text(
          title,
          style: theme.fontStyleMono(TextStyle(
            color: color,
            fontSize: 11,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.0,
          )),
        ),
      ],
    );
  }
}

class _ReviewTile extends StatelessWidget {
  final AppThemeData theme;
  final String title;
  final String subtitle;
  final Color accent;
  final IconData actionIcon;
  final VoidCallback onComplete;

  const _ReviewTile({
    required this.theme,
    required this.title,
    required this.subtitle,
    required this.accent,
    this.actionIcon = Icons.check_circle_outline_rounded,
    required this.onComplete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: theme.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accent.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.fontStyleBase(TextStyle(
                    color: theme.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  )),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: theme.fontStyleBase(TextStyle(
                    color: theme.textSecondary,
                    fontSize: 11,
                  )),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(actionIcon, color: accent, size: 22),
            onPressed: onComplete,
          ),
        ],
      ),
    );
  }
}

class _TodayRoutineSummaryBlock extends ConsumerWidget {
  final int routineId;
  final AppThemeData theme;

  const _TodayRoutineSummaryBlock({
    required this.routineId,
    required this.theme,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final daysAsync = ref.watch(routineDaysProvider(routineId));
    return daysAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (days) {
        final todayTasks = days
            .where((d) => d.division != DivisionType.tomorrow)
            .expand((d) => d.tasks)
            .toList();
        final done = todayTasks.where((t) => t.status == TaskStatus.completed).toList();
        final pending = todayTasks.where((t) => t.status != TaskStatus.completed).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SectionHeader(
              theme: theme,
              title: 'HOJE: ${done.length} CONCLUÍDAS · ${pending.length} PENDENTES',
              color: theme.accent,
              icon: Icons.today_rounded,
            ),
            const SizedBox(height: 8),
            if (pending.isEmpty && done.isEmpty)
              Text(
                'Nenhuma tarefa registrada na rotina de hoje ainda.',
                style: theme.fontStyleBase(TextStyle(color: theme.textMuted, fontSize: 12)),
              ),
            ...pending.take(6).map(
              (t) => _ReviewTile(
                theme: theme,
                title: t.text,
                subtitle: 'Pendente hoje',
                accent: theme.primary,
                onComplete: () async {
                  await ref.read(routineServiceProvider).completeTask(t.id);
                  invalidateAllCoreDataProviders(ref.invalidate);
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
