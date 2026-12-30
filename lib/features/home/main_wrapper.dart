import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/core_providers.dart';
import '../../core/services/alarm_reconciler.dart';
import '../../core/services/calendar/calendar_ui_helper.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/alarm_service.dart';
import 'home_screen.dart';
import 'widgets/daily_review_sheet.dart';
import '../radar/radar_screen.dart';
import 'widgets/floating_bottom_bar.dart';
import '../routine/routine_screen.dart';
import '../routine/screens/alarm_ringing_screen.dart';
import '../../shared/models/task.dart';
import '../../shared/models/enums.dart';
import '../../shared/widgets/particles_background.dart';

class MainWrapper extends ConsumerStatefulWidget {
  const MainWrapper({super.key});

  @override
  ConsumerState<MainWrapper> createState() => _MainWrapperState();
}

class _MainWrapperState extends ConsumerState<MainWrapper> with WidgetsBindingObserver {
  int _currentIndex = 0;
  late PageController _pageController;
  bool _isCreatingRoutine = false;
  bool _isAlarmScreenOpen = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentIndex);
    WidgetsBinding.instance.addObserver(this);

    // P3: Escutar o notifier de navegação via tap na notificação (foreground)
    // e registrar ReceivePort cross-isolate (Seção 5) para receber conclusões em background.
    pendingPayloadNotifier.addListener(_onPendingPayloadChanged);
    notificationDataRefreshNotifier.addListener(_onNotificationDataChanged);
    registerNotificationRefreshPort(_onNotificationDataChanged);

    // P3: Verificar cold-start via tap em notificação (app estava fechado)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _prepareTodayRoutineAndReconcile();
      _checkColdStartNotification();
      _checkActiveAlarm();
    });
  }

  Future<void> _prepareTodayRoutineAndReconcile() async {
    try {
      await ref.read(routineServiceProvider).ensureTodayRoutinePrepared();
      if (mounted) {
        await runCalendarSyncWithFeedback(context: context, ref: ref, manual: false);
      }
      await AlarmReconciler.reconcile(ref.read(isarProvider));
    } catch (e) {
      debugPrint('Auto-prepare routine warning: $e');
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    pendingPayloadNotifier.removeListener(_onPendingPayloadChanged);
    notificationDataRefreshNotifier.removeListener(_onNotificationDataChanged);
    unregisterNotificationRefreshPort();
    super.dispose();
  }

  void _onNotificationDataChanged() {
    if (!mounted) return;
    invalidateAllCoreDataProviders(ref.invalidate);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Seção 5: invalida providers ao retornar ao foreground para refletir
      // qualquer conclusão feita em isolate de background enquanto o app esteve suspenso.
      if (mounted) {
        invalidateAllCoreDataProviders(ref.invalidate);
      }
      _prepareTodayRoutineAndReconcile();
      _checkActiveAlarm();
    }
  }

  void _onPageChanged(int index) => setState(() => _currentIndex = index);

  /// P3: Chamado quando o notifier sinaliza uma task pendente (toque em foreground)
  void _onPendingPayloadChanged() {
    final payload = pendingPayloadNotifier.value;
    if (payload != null) {
      pendingPayloadNotifier.value = null; // Limpa antes de navegar
      _handlePayload(payload);
    }
  }

  /// P3: Verificar se o app foi aberto via toque em notificação (cold start)
  Future<void> _checkColdStartNotification() async {
    final payload = await NotificationService.instance.checkLaunchNotification();
    if (payload != null && mounted) {
      _handlePayload(payload);
    }
  }

  /// Warm start: quando o full-screen intent traz o app para frente,
  /// verifica se há alarme fullscreen disparando de task não concluída.
  Future<void> _checkActiveAlarm() async {
    if (_isAlarmScreenOpen || !mounted) return;
    try {
      final active = await NotificationService.instance.plugin.getActiveNotifications();
      final isar = ref.read(isarProvider);
      for (final n in active) {
        if (n.channelId == AlarmService.alarmChannelId ||
            n.channelId == AlarmService.alarmSilentChannelId) {
          final payload = n.payload;
          if (payload != null && payload.startsWith('complete_task_')) {
            final idStr = payload.replaceFirst('complete_task_', '');
            final id = int.tryParse(idStr);
            if (id != null) {
              final task = await isar.tasks.get(id);
              if (task != null &&
                  task.alarmFullScreen &&
                  task.status != TaskStatus.completed) {
                _isAlarmScreenOpen = true;
                try {
                  await _handlePayload(payload);
                } finally {
                  _isAlarmScreenOpen = false;
                }
                break;
              }
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Erro ao verificar alarmes ativos no resumed: $e');
    }
  }

  Future<void> _handlePayload(String payload) async {
    if (!mounted) return;
    final svc = ref.read(routineServiceProvider);
    final isar = ref.read(isarProvider);

    // TT-02 / Revisão diária: abrir diretamente a visão do dia sem empilhar rotas (N-14)
    if (payload == 'open_daily_review') {
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
      await DailyReviewSheet.show(context);
      return;
    }
    if (payload == 'open_today_routine') {
      final routine = await svc.createRoutine();
      await AlarmReconciler.reconcile(isar);
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
      Navigator.push(
        context,
        PageRouteBuilder(
          pageBuilder: (c, a1, a2) => RoutineScreen(routine: routine),
          transitionsBuilder: (c, anim, a2, child) => FadeTransition(opacity: anim, child: child),
          transitionDuration: const Duration(milliseconds: 250),
        ),
      );
      return;
    }

    Task? task;
    if (payload.startsWith('complete_task_') || payload.startsWith('red_notice_')) {
      final raw = payload
          .replaceFirst('complete_task_', '')
          .replaceFirst('red_notice_', '');
      final taskId = int.tryParse(raw);
      if (taskId != null) {
        task = await isar.tasks.get(taskId);
      }
    } else if (payload.startsWith('habit_alarm_')) {
      final habitId = payload.replaceFirst('habit_alarm_', '');
      task = await svc.resolveHabitTaskForToday(habitId, createIfMissing: true);
    }

    if (task == null || !mounted) return;

    // Se alarme em tela cheia e task pendente, abre AlarmRingingScreen
    if (task.alarmFullScreen && task.status != TaskStatus.completed) {
      if (_isAlarmScreenOpen) return;
      _isAlarmScreenOpen = true;
      try {
        await Navigator.push(
          context,
          PageRouteBuilder(
            pageBuilder: (c, a1, a2) => AlarmRingingScreen(task: task!),
            transitionsBuilder: (c, anim, a2, child) => FadeTransition(opacity: anim, child: child),
            transitionDuration: const Duration(milliseconds: 300),
          ),
        );
      } finally {
        _isAlarmScreenOpen = false;
      }
      return;
    }

    // Caso contrário, abre a rotina de hoje dando scroll até a task sem empilhar telas (N-14)
    final routine = await svc.findTodayRoutine();
    if (routine == null || !mounted) return;

    Navigator.of(context).popUntil((route) => route.isFirst);
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (c, a1, a2) => RoutineScreen(
          routine: routine,
          scrollToTaskId: task!.id,
        ),
        transitionsBuilder: (c, anim, a2, child) => FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 300),
      ),
    );
  }

  void _onNavTap(int index) {
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  Future<void> _onPlusTap() async {
    if (_isCreatingRoutine) return;
    setState(() => _isCreatingRoutine = true);
    try {
      final svc = ref.read(routineServiceProvider);
      final routine = await svc.createRoutine();
      if (mounted) {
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
    } finally {
      if (mounted) {
        setState(() => _isCreatingRoutine = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(currentThemeProvider);
    return Scaffold(
      backgroundColor: theme.background,
      body: Stack(
        children: [
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: _currentIndex == 0
                  ? const RepaintBoundary(
                      child: ParticlesBackground(intensive: false),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
          PageView(
            controller: _pageController,
            onPageChanged: _onPageChanged,
            physics: const NeverScrollableScrollPhysics(),
            children: const [
              HomeScreen(),
              RadarScreen(),
            ],
          ),
        ],
      ),
      extendBody: true,
      bottomNavigationBar: Opacity(
        opacity: _isCreatingRoutine ? 0.5 : 1.0,
        child: FloatingBottomBar(
          currentIndex: _currentIndex,
          onNavTap: _onNavTap,
          onPlusTap: _isCreatingRoutine ? () {} : _onPlusTap,
        ),
      ),
    );
  }
}
