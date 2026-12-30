import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/providers/core_providers.dart';
import '../../core/services/calendar/calendar_ui_helper.dart';
import '../../core/theme/app_text_styles.dart';
import '../../shared/models/routine.dart';
import '../../shared/models/routine_day.dart';
import '../../shared/models/enums.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'widgets/daily_review_sheet.dart';
import 'widgets/routine_card.dart';
import '../routine/routine_screen.dart';
import '../routine/task_tree_screen.dart';
import 'settings_screen.dart';
import '../dashboard/xp_dashboard_screen.dart';
import '../analytics/analytics_screen.dart';
import '../weekly_summary/weekly_summary_screen.dart';
import '../../shared/mascot/mascot_state_controller.dart';
import '../../shared/widgets/pixel_effect_sprite.dart';
import '../../shared/widgets/xp_bar.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    // Saudação única por sessão executada uma única vez na montagem inicial
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(mascotStateMachineProvider.notifier).notifyAppOpened();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final routinesAsync = ref.watch(allRoutinesProvider);
    final profile = ref.watch(userProfileProvider).valueOrNull;
    final theme = ref.watch(currentThemeProvider);

    return SafeArea(
      child: Column(children: [
        // ── Header ─────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 8, 8),
          child: Row(children: [
            // Título
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  'TASKTASKER',
                  style: theme.fontStyleMono(AppTextStyles.monoSmall).copyWith(
                    color: theme.primary,
                    letterSpacing: 2.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  profile?.routineName ?? 'Minha Rotina',
                  style: theme.fontStyleBase(AppTextStyles.displayMedium).copyWith(
                    color: theme.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ]),
            ),

            // Streak badge
            GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const XpDashboardScreen()),
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: theme.surfaceVariant, // Cor sólida Peak
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: theme.accent, // Borda brilhante
                    width: 1.0,
                  ),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const PixelEffectSprite(
                    effectName: 'pixel_flame',
                    size: 16,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${profile?.streakDays ?? 0}',
                    style: theme.fontStyleMono(AppTextStyles.monoSmall).copyWith(
                      color: theme.accent,
                      fontSize: 12,
                    ),
                  ),
                ]),
              ),
            ),
            const SizedBox(width: 4),

            // Botão rápido de sincronização com a agenda TaskTasker (quando ativa)
            if (profile?.calendarBridgeEnabled == true)
              Consumer(
                builder: (context, ref, _) {
                  final syncing = ref.watch(isCalendarSyncingProvider);
                  return _HeaderIconButton(
                    icon: syncing ? Icons.hourglass_top_rounded : Icons.sync_rounded,
                    color: theme.secondary,
                    tooltip: 'Sincronizar agenda TaskTasker',
                    onTap: () {
                      if (!syncing) {
                        runCalendarSyncWithFeedback(
                          context: context,
                          ref: ref,
                          manual: true,
                        );
                      }
                    },
                  );
                },
              ),

            // Revisão rápida do dia (Fase 5 — Seção 18)
            _HeaderIconButton(
              icon: Icons.fact_check_rounded,
              color: theme.primary,
              tooltip: 'Revisão do Dia',
              onTap: () => DailyReviewSheet.show(context),
            ),

            // XP Dashboard
            _HeaderIconButton(
              icon: Icons.star_rounded,
              color: theme.accent,
              tooltip: 'XP e Nível',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const XpDashboardScreen()),
              ),
            ),

            // Menu de opções (Análise, Resumo Semanal, Configurações)
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert_rounded, color: theme.textSecondary),
              tooltip: 'Mais opções',
              color: theme.surfaceVariant,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: theme.border, width: 1),
              ),
              elevation: 8,
              onSelected: (value) {
                switch (value) {
                  case 'analytics':
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AnalyticsScreen()),
                    );
                    break;
                  case 'weekly':
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const WeeklySummaryScreen()),
                    );
                    break;
                  case 'settings':
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SettingsScreen()),
                    );
                    break;
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'analytics',
                  child: Row(children: [
                    Icon(Icons.bar_chart_rounded, color: theme.secondary, size: 20),
                    const SizedBox(width: 12),
                    Text('Análise', style: TextStyle(color: theme.textPrimary, fontSize: 14)),
                  ]),
                ),
                PopupMenuItem(
                  value: 'weekly',
                  child: Row(children: [
                    Icon(Icons.date_range_rounded, color: theme.primary, size: 20),
                    const SizedBox(width: 12),
                    Text('Resumo Semanal', style: TextStyle(color: theme.textPrimary, fontSize: 14)),
                  ]),
                ),
                const PopupMenuDivider(),
                PopupMenuItem(
                  value: 'settings',
                  child: Row(children: [
                    Icon(Icons.settings_outlined, color: theme.textSecondary, size: 20),
                    const SizedBox(width: 12),
                    Text('Configurações', style: TextStyle(color: theme.textPrimary, fontSize: 14)),
                  ]),
                ),
              ],
            ),
          ]),
        ),

        // ── XP Bar ──────────────────────────────────────────────
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4.0),
          child: XpBar(),
        ),

        // ── Captura Rápida — Inbox Permanente (Fase 5 — Seção 17) ──
        const _QuickCaptureInboxBar(),

        // ── Lista de rotinas ─────────────────────────────────────
        Expanded(
          child: routinesAsync.when(
            loading: () => Center(
                child: CircularProgressIndicator(color: theme.primary)),
            error: (e, _) => Center(
                child: Text('Erro: $e',
                    style: TextStyle(color: theme.taskRed))),
            data: (routines) {
              if (routines.isEmpty) return const _EmptyState();
              
              final idx = routines.indexWhere((r) => _isToday(r));
              final todayRoutine = idx != -1 ? routines[idx] : null;

              return Column(
                children: [
                  if (todayRoutine != null)
                    _TodayProgressBanner(routine: todayRoutine),
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.only(top: 8, bottom: 120),
                      itemCount: routines.length,
                      itemBuilder: (context, i) {
                        return _RoutineCardLoader(
                          routine: routines[i],
                          isToday: i == idx,
                          onTap: () => _openRoutine(context, ref, routines[i]),
                          onDelete: () => _deleteRoutine(ref, routines[i]),
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ]),
    );
  }

  bool _isToday(Routine r) {
    final now = DateTime.now();
    return r.date.year == now.year &&
        r.date.month == now.month &&
        r.date.day == now.day;
  }

  void _openRoutine(BuildContext context, WidgetRef ref, Routine routine) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (c, a1, a2) => RoutineScreen(routine: routine),
        transitionsBuilder: (c, anim, a2, child) => SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
          child: child,
        ),
        transitionDuration: const Duration(milliseconds: 350),
      ),
    );
  }

  Future<void> _deleteRoutine(WidgetRef ref, Routine routine) async {
    await ref.read(routineServiceProvider).deleteRoutine(routine.id);
  }
}

// ── Botão de ícone do header ─────────────────────────────────────────────────
class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback onTap;

  const _HeaderIconButton({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkResponse(
          onTap: onTap,
          radius: 24,
          splashColor: color.withValues(alpha: 0.2),
          highlightColor: color.withValues(alpha: 0.1),
          child: Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            child: Icon(icon, color: color, size: 22),
          ),
        ),
      ),
    );
  }
}

// ── Carrega os days de cada rotina para o card ───────────────────────────────
class _RoutineCardLoader extends ConsumerWidget {
  final Routine routine;
  final bool isToday;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _RoutineCardLoader({
    required this.routine,
    required this.isToday,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final daysAsync = ref.watch(routineDaysProvider(routine.id));
    final theme = ref.watch(currentThemeProvider);
    return daysAsync.when(
      loading: () => SizedBox(
          height: 80,
          child: Center(
              child: CircularProgressIndicator(
                  color: theme.primary, strokeWidth: 2))),
      error: (_, _) => const SizedBox.shrink(),
      data: (days) => RoutineCard(
        routine: routine,
        days: days,
        isToday: isToday,
        onTap: onTap,
        onDelete: onDelete,
      ),
    );
  }
}

// ── Estado vazio ─────────────────────────────────────────────────────────────
class _EmptyState extends ConsumerWidget {
  const _EmptyState();

  Future<void> _onCreateRoutine(BuildContext context, WidgetRef ref) async {
    final svc = ref.read(routineServiceProvider);
    final routine = await svc.createRoutine();
    if (context.mounted) {
      Navigator.push(
        context,
        PageRouteBuilder(
          pageBuilder: (c, a1, a2) => RoutineScreen(routine: routine),
          transitionsBuilder: (c, anim, a2, child) => SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
            child: child,
          ),
          transitionDuration: const Duration(milliseconds: 350),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(currentThemeProvider);
    return Center(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        GestureDetector(
          onTap: () => _onCreateRoutine(context, ref),
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: theme.primary.withValues(alpha: 0.08),
              border: Border.all(
                color: theme.primary.withValues(alpha: 0.3),
              ),
            ),
            child: Icon(Icons.add_rounded, color: theme.primary, size: 36),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Nenhuma rotina ainda',
          style: theme.fontStyleBase(TextStyle(color: theme.textSecondary, fontSize: 16)),
        ),
        const SizedBox(height: 8),
        Text(
          'Toque em + para começar',
          style: theme.fontStyleMono(AppTextStyles.monoSmall).copyWith(
            color: theme.primaryDim,
            fontSize: 11,
          ),
        ),
      ]),
    );
  }
}

// ── Banner de Progresso para a rotina de hoje ────────────────────────────
class _TodayProgressBanner extends ConsumerWidget {
  final Routine routine;
  const _TodayProgressBanner({required this.routine});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final daysAsync = ref.watch(routineDaysProvider(routine.id));
    final theme = ref.watch(currentThemeProvider);
    
    return daysAsync.when(
      data: (days) {
          final tasks = days.todayTasks;
          final total = tasks.length;
         if (total == 0) return const SizedBox.shrink();
         
         final done = tasks.where((t) => t.status == TaskStatus.completed).length;
         final percent = (done / total * 100).toInt();
         final left = total - done;

         final isPerfect = left == 0;

         return Container(
           margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
           padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
           decoration: BoxDecoration(
             color: theme.surfaceVariant, // Cor sólida Peak
             borderRadius: BorderRadius.circular(12),
             border: Border.all(
               color: isPerfect ? theme.accent : theme.primary,
               width: 1.5,
             ),
             boxShadow: isPerfect ? theme.glowShadow(theme.accent, intensity: 0.3) : null,
           ),
            child: Row(
              children: [
                isPerfect
                    ? const PixelEffectSprite(
                        effectName: 'pixel_star',
                        size: 24,
                      )
                        .animate()
                        .scaleXY(end: 1.15, duration: 600.ms, curve: Curves.easeOutBack)
                    : Icon(
                        Icons.track_changes_rounded,
                        color: theme.primary,
                        size: 20,
                      ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        DateFormat('EEEE, dd \'de\' MMMM', 'pt_BR').format(DateTime.now()).toUpperCase(),
                        style: theme.fontStyleMono(TextStyle(
                          color: theme.textMuted,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        )),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isPerfect ? '100% CONCLUÍDO! OTIMIZAÇÃO MÁXIMA!' : '$left tarefas restantes hoje',
                        style: theme.fontStyleBase(TextStyle(
                          color: isPerfect ? theme.accent : theme.textPrimary, 
                          fontWeight: FontWeight.bold, 
                          fontSize: isPerfect ? 14 : 13,
                          letterSpacing: isPerfect ? 0.5 : 0,
                        ))
                      )
                          .animate(target: isPerfect ? 1 : 0)
                          .fade(duration: 400.ms),
                    ],
                  ),
                ),
               if (!isPerfect)
                 Text(
                   '$percent%',
                   style: theme.fontStyleMono(TextStyle(color: theme.textSecondary, fontWeight: FontWeight.bold, fontSize: 13)),
                 ),
             ],
           ),
         ).animate(target: isPerfect ? 1 : 0).shimmer(duration: 2000.ms, color: theme.accent.withValues(alpha: 0.2));
      },
      loading: () => const SizedBox.shrink(),
      error: (e, stack) => const SizedBox.shrink(),
    );
  }
}

// ── Captura Rápida — Inbox Permanente (Fase 5 — Seção 17) ────────────────────
class _QuickCaptureInboxBar extends ConsumerStatefulWidget {
  const _QuickCaptureInboxBar();

  @override
  ConsumerState<_QuickCaptureInboxBar> createState() => _QuickCaptureInboxBarState();
}

class _QuickCaptureInboxBarState extends ConsumerState<_QuickCaptureInboxBar> {
  final TextEditingController _ctrl = TextEditingController();
  bool _expanded = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    _ctrl.clear();
    await ref.read(routineServiceProvider).addInboxTask(text);
    ref.invalidate(inboxTasksProvider);
    ref.read(mascotStateMachineProvider.notifier).notifyTaskCreated();
    if (mounted && !_expanded) {
      setState(() => _expanded = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(currentThemeProvider);
    final inbox = ref.watch(inboxTasksProvider).valueOrNull ?? const [];

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.inbox_rounded, color: theme.secondary, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  style: theme.fontStyleBase(TextStyle(color: theme.textPrimary, fontSize: 13)),
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    hintText: 'Captura rápida (Inbox sem precisar de rotina)...',
                    hintStyle: theme.fontStyleBase(TextStyle(color: theme.textMuted, fontSize: 12)),
                  ),
                ),
              ),
              IconButton(
                icon: Icon(Icons.add_circle_rounded, color: theme.secondary, size: 22),
                tooltip: 'Capturar na Inbox',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                onPressed: _submit,
              ),
              if (inbox.isNotEmpty)
                InkWell(
                  onTap: () => setState(() => _expanded = !_expanded),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: theme.secondary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${inbox.length}',
                          style: theme.fontStyleMono(TextStyle(
                            color: theme.secondary,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          )),
                        ),
                        Icon(
                          _expanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                          size: 16,
                          color: theme.secondary,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          if (_expanded && inbox.isNotEmpty) ...[
            Divider(height: 12, color: theme.divider),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 160),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: inbox.length,
                separatorBuilder: (_, _) => const SizedBox(height: 4),
                itemBuilder: (context, idx) {
                  final item = inbox[idx];
                  return Row(
                    children: [
                      InkWell(
                        onTap: () async {
                          await ref.read(routineServiceProvider).completeTask(item.id);
                          if (!mounted) return;
                          ref.invalidate(routineDaysProvider);
                          ref.invalidate(heatmapProvider);
                        },
                        child: Icon(Icons.radio_button_unchecked_rounded, size: 18, color: theme.textSecondary),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: InkWell(
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => TaskTreeScreen(task: item)),
                          ),
                          child: Text(
                            item.text,
                            style: theme.fontStyleBase(TextStyle(color: theme.textPrimary, fontSize: 12)),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      PopupMenuButton<DivisionType>(
                        tooltip: 'Mover para divisão de hoje',
                        color: theme.modalSurface,
                        padding: EdgeInsets.zero,
                        onSelected: (div) async {
                          await ref.read(routineServiceProvider).moveInboxTaskToToday(item.id, div);
                          if (!mounted) return;
                          ref.invalidate(routineDaysProvider);
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: DivisionType.morning, child: Text('☀️ Manhã')),
                          PopupMenuItem(value: DivisionType.afternoon, child: Text('🌤️ Tarde')),
                          PopupMenuItem(value: DivisionType.night, child: Text('🌙 Noite')),
                        ],
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                          child: Text('Hoje ▾', style: TextStyle(color: theme.primary, fontSize: 11, fontWeight: FontWeight.w600)),
                        ),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          minimumSize: const Size(0, 26),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () async {
                          await ref.read(routineServiceProvider).moveToWeekendBacklog(item.id);
                          if (!mounted) return;
                          ref.invalidate(routineDaysProvider);
                        },
                        child: Text('FDS', style: TextStyle(color: theme.secondary, fontSize: 11)),
                      ),
                      IconButton(
                        icon: Icon(Icons.close_rounded, size: 15, color: theme.taskRed),
                        tooltip: 'Excluir da Inbox',
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                        onPressed: () async {
                          await ref.read(routineServiceProvider).deleteInboxTask(item.id);
                        },
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}
