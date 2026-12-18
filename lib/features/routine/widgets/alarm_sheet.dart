import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/theme/theme_config.dart';
import '../../../core/services/alarm_service.dart';
import '../../../core/services/permission_service.dart';
import '../../../shared/models/blue_habit.dart';
import '../../../shared/models/task.dart';
import '../../../shared/models/enums.dart';

class AlarmSheet extends ConsumerStatefulWidget {
  final Task? task;
  final BlueHabit? habit;

  const AlarmSheet({super.key, this.task, this.habit})
      : assert((task != null) ^ (habit != null), 'Informe exatamente um entre task ou habit.');

  /// Abre o bottom sheet de alarme para uma tarefa de rotina.
  static Future<void> show(BuildContext context, Task task) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      barrierColor: Colors.black.withValues(alpha: 0.65),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: AlarmSheet(task: task),
      ),
    );
  }

  /// Abre o bottom sheet de alarme diretamente para um hábito mestre (BlueHabit),
  /// sem criar Task transitória incompleta.
  static Future<void> showForHabit(BuildContext context, BlueHabit habit) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      barrierColor: Colors.black.withValues(alpha: 0.65),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: AlarmSheet(habit: habit),
      ),
    );
  }

  @override
  ConsumerState<AlarmSheet> createState() => _AlarmSheetState();
}

class _AlarmSheetState extends ConsumerState<AlarmSheet> {
  late TimeOfDay _selectedTime;
  late bool _repeat;
  late bool _fullScreen;
  bool _saving = false;

  DateTime? get _currentAlarmTime =>
      widget.task != null ? widget.task!.alarmTime : widget.habit?.alarmTime;
  bool get _hasAlarm => _currentAlarmTime != null;
  String get _targetTitle =>
      widget.task != null ? widget.task!.text : (widget.habit?.text ?? '');
  TaskColor get _targetColor => widget.task?.color ?? TaskColor.blue;
  DateTime? get _targetScheduledDate =>
      widget.task?.dueDate ?? widget.task?.scheduledDate;
  bool get _isWeekendTask => widget.task?.isWeekendTask ?? false;

  @override
  void initState() {
    super.initState();
    final initialAlarm = _currentAlarmTime;
    if (initialAlarm != null) {
      _selectedTime = TimeOfDay(hour: initialAlarm.hour, minute: initialAlarm.minute);
    } else {
      final now = DateTime.now();
      final nextMin = now.minute < 30 ? 30 : 0;
      final nextHour = now.minute < 30 ? now.hour : (now.hour + 1) % 24;
      _selectedTime = TimeOfDay(hour: nextHour, minute: nextMin);
    }
    _repeat = widget.task != null
        ? widget.task!.alarmRepeat
        : (widget.habit?.alarmRepeat ?? false);
    _fullScreen = widget.task != null
        ? widget.task!.alarmFullScreen
        : (widget.habit?.alarmFullScreen ?? false);
  }

  Future<void> _pickTime(AppThemeData theme) async {
    final onPrimary =
        theme.primary.computeLuminance() > 0.5 ? Colors.black : Colors.white;
    final baseScheme = theme.isDark
        ? ColorScheme.dark(
            primary: theme.primary,
            onPrimary: onPrimary,
            surface: theme.surface,
            onSurface: theme.textPrimary,
          )
        : ColorScheme.light(
            primary: theme.primary,
            onPrimary: onPrimary,
            surface: theme.surface,
            onSurface: theme.textPrimary,
          );
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: baseScheme,
          timePickerTheme: TimePickerThemeData(
            backgroundColor: theme.surface,
            hourMinuteColor: theme.surfaceVariant,
            hourMinuteTextColor: theme.textPrimary,
            dialBackgroundColor: theme.surfaceVariant,
            dialHandColor: theme.primary,
            dialTextColor: theme.textPrimary,
            entryModeIconColor: theme.textSecondary,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _selectedTime = picked);
  }

  Future<void> _saveAlarm(AppThemeData theme) async {
    setState(() => _saving = true);
    HapticFeedback.mediumImpact();

    try {
      final notifOk = await PermissionService.areNotificationsEnabled();
      if (!notifOk) {
        final granted = await PermissionService.requestNotifications();
        if (!granted) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Permissão de notificação necessária para tocar alarmes.',
                  style: theme.fontStyleBase(TextStyle(color: theme.textPrimary)),
                ),
                backgroundColor: theme.surface,
              ),
            );
          }
          return;
        }
      }

      final exactOk = await PermissionService.canScheduleExactAlarms();
      if (!exactOk) {
        await PermissionService.requestExactAlarms();
      }

      if (_fullScreen) {
        await PermissionService.requestFullScreenIntent();
      }

      final now = DateTime.now();
      final baseDate = (_targetColor == TaskColor.red && _targetScheduledDate != null)
          ? _targetScheduledDate!
          : now;

      var alarmDateTime = DateTime(
        baseDate.year, baseDate.month, baseDate.day,
        _selectedTime.hour, _selectedTime.minute,
      );
      
      bool activeTomorrow = false;
      if (alarmDateTime.isBefore(now)) {
        if (_targetColor == TaskColor.standard || _isWeekendTask) {
          alarmDateTime = alarmDateTime.add(const Duration(days: 1));
        } else if (_targetColor != TaskColor.red) {
          activeTomorrow = true;
        }
      }

      if (widget.habit != null) {
        await ref.read(routineServiceProvider).setHabitAlarm(
          widget.habit!.habitId,
          alarmDateTime,
          repeat: _repeat,
          fullScreen: _fullScreen,
        );
      } else if (widget.task != null) {
        await ref.read(routineServiceProvider).setAlarm(
          widget.task!,
          alarmDateTime,
          repeat: _repeat,
          fullScreen: _fullScreen,
        );
      }
      ref.invalidate(blueHabitsProvider);
      ref.invalidate(radarProvider);
      ref.invalidate(todayRoutineProvider);
      ref.invalidate(routineDaysProvider);

      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.pop(context);
        
        final msg = activeTomorrow 
            ? 'Alarme salvo, ativo a partir de amanhã'
            : 'Alarme definido para ${_selectedTime.format(context)}';
            
        messenger.showSnackBar(
          SnackBar(
            content: Row(children: [
              Icon(Icons.alarm_on_rounded, color: theme.primary, size: 18),
              const SizedBox(width: 8),
              Text(
                msg,
                style: theme.fontStyleBase(TextStyle(color: theme.textPrimary)),
              ),
            ]),
            backgroundColor: theme.surface,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _clearAlarm() async {
    HapticFeedback.selectionClick();
    if (widget.habit != null) {
      await ref.read(routineServiceProvider).clearHabitAlarm(widget.habit!.habitId);
    } else if (widget.task != null) {
      await ref.read(routineServiceProvider).clearAlarm(widget.task!);
    }
    ref.invalidate(blueHabitsProvider);
    ref.invalidate(radarProvider);
    ref.invalidate(todayRoutineProvider);
    ref.invalidate(routineDaysProvider);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(currentThemeProvider);
    final hasAlarm = _hasAlarm;

    final now = DateTime.now();
    final isRedScheduled = _targetColor == TaskColor.red && _targetScheduledDate != null;
    final baseDate = isRedScheduled ? _targetScheduledDate! : now;
    final alarmDateTime = DateTime(
      baseDate.year,
      baseDate.month,
      baseDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );
    final bool willFireTomorrow = alarmDateTime.isBefore(now) && !isRedScheduled;
    final String predictionText = willFireTomorrow
        ? '⏰ Vai tocar amanhã às ${_selectedTime.format(context)}'
        : (isRedScheduled && !DateUtils.isSameDay(baseDate, now)
            ? '⏰ Vai tocar em ${baseDate.day.toString().padLeft(2, '0')}/${baseDate.month.toString().padLeft(2, '0')} às ${_selectedTime.format(context)}'
            : '⏰ Vai tocar hoje às ${_selectedTime.format(context)}');

    return Container(
      decoration: BoxDecoration(
        color: theme.modalSurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(theme.borderRadius > 24 ? 24 : theme.borderRadius)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (AlarmService.usingInexactFallback)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: theme.taskYellow.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: theme.taskYellow.withValues(alpha: 0.5)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, size: 16, color: theme.taskYellow),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Alarmes exatos indisponíveis no sistema — o disparo pode ter atraso aproximado. Ative "Alarmes e lembretes" nas Configurações do Android para precisão.',
                        style: theme.fontStyleBase(TextStyle(color: theme.textPrimary, fontSize: 11)),
                      ),
                    ),
                  ],
                ),
              ),
          // Handle
          Center(
            child: Container(
              width: 36, height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: theme.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.alarm_add_rounded, color: theme.primary, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Configurar Alarme',
                      style: theme.fontStyleBase(const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      )).copyWith(color: theme.textPrimary)
                    ),
                    Text(
                      _targetTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.fontStyleBase(const TextStyle(fontSize: 12)).copyWith(color: theme.textSecondary),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: theme.surfaceVariant,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.close_rounded,
                      size: 18, color: theme.textMuted),
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Seletor de horário (tap para abrir TimePicker)
          GestureDetector(
            onTap: () => _pickTime(theme),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              decoration: BoxDecoration(
                color: theme.surfaceVariant,
                borderRadius: BorderRadius.circular(theme.borderRadius > 16 ? 16 : theme.borderRadius),
                border: Border.all(
                  color: theme.primary.withValues(alpha: 0.25),
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.access_time_rounded,
                      color: theme.primary, size: 28),
                  const SizedBox(width: 16),
                  Text(
                    _selectedTime.format(context),
                    style: theme.fontStyleMono(const TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.w300,
                      letterSpacing: 4,
                    )).copyWith(color: theme.textPrimary),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.edit_rounded,
                          color: theme.textMuted, size: 14),
                      const SizedBox(height: 4),
                      Text(
                        'Toque\npara editar',
                        style: theme.fontStyleBase(TextStyle(
                          color: theme.textMuted,
                          fontSize: 9,
                          height: 1.3,
                        )),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Chip preditivo de horário
          Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: willFireTomorrow
                    ? theme.taskYellow.withValues(alpha: 0.12)
                    : theme.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: willFireTomorrow
                      ? theme.taskYellow.withValues(alpha: 0.35)
                      : theme.primary.withValues(alpha: 0.35),
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    willFireTomorrow ? Icons.update_rounded : Icons.today_rounded,
                    size: 14,
                    color: willFireTomorrow ? theme.taskYellow : theme.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    predictionText,
                    style: theme.fontStyleBase(TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: willFireTomorrow ? theme.taskYellow : theme.primary,
                    )),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Toggle "Repetir 3x a cada 5 min"
          GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _repeat = !_repeat);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: _repeat
                    ? theme.secondary.withValues(alpha: 0.08)
                    : theme.surfaceVariant,
                borderRadius: BorderRadius.circular(theme.borderRadius > 12 ? 12 : theme.borderRadius),
                border: Border.all(
                  color: _repeat
                      ? theme.secondary.withValues(alpha: 0.35)
                      : theme.border,
                  width: _repeat ? 1 : 0.5,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.repeat_rounded,
                    color: _repeat ? theme.secondary : theme.textMuted,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Repetir 3x a cada 5 minutos',
                          style: theme.fontStyleBase(TextStyle(
                            fontSize: 14,
                            fontWeight: _repeat
                                ? FontWeight.w600
                                : FontWeight.normal,
                          )).copyWith(
                            color: _repeat
                                ? theme.textPrimary
                                : theme.textSecondary,
                          ),
                        ),
                        if (_repeat)
                          Text(
                            'Alarme dispara às ${_selectedTime.format(context)}, +5min e +10min',
                            style: theme.fontStyleBase(TextStyle(
                              color: theme.textMuted,
                              fontSize: 11,
                            )),
                          ),
                      ],
                    ),
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 44,
                    height: 24,
                    decoration: BoxDecoration(
                      color: _repeat
                          ? theme.secondary
                          : theme.surfaceVariant,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: _repeat
                              ? theme.secondary
                              : theme.border),
                    ),
                    child: AnimatedAlign(
                      duration: const Duration(milliseconds: 200),
                      alignment: _repeat
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.all(2),
                        width: 20,
                        height: 20,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Toggle "Modo Alarme Completo (Tela Cheia)"
          GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _fullScreen = !_fullScreen);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: _fullScreen
                    ? theme.primary.withValues(alpha: 0.08)
                    : theme.surfaceVariant,
                borderRadius: BorderRadius.circular(theme.borderRadius > 12 ? 12 : theme.borderRadius),
                border: Border.all(
                  color: _fullScreen
                      ? theme.primary.withValues(alpha: 0.35)
                      : theme.border,
                  width: _fullScreen ? 1 : 0.5,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.fullscreen_rounded,
                    color: _fullScreen ? theme.primary : theme.textMuted,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Modo Alarme (Tela Cheia)',
                          style: theme.fontStyleBase(TextStyle(
                            fontSize: 14,
                            fontWeight: _fullScreen
                                ? FontWeight.w600
                                : FontWeight.normal,
                          )).copyWith(
                            color: _fullScreen
                                ? theme.textPrimary
                                : theme.textSecondary,
                          ),
                        ),
                        Text(
                          'Exibe tela cheia ao disparar (apenas Android)',
                          style: theme.fontStyleBase(TextStyle(
                            color: theme.textMuted,
                            fontSize: 11,
                          )),
                        ),
                      ],
                    ),
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 44,
                    height: 24,
                    decoration: BoxDecoration(
                      color: _fullScreen
                          ? theme.primary
                          : theme.surfaceVariant,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: _fullScreen
                              ? theme.primary
                              : theme.border),
                    ),
                    child: AnimatedAlign(
                      duration: const Duration(milliseconds: 200),
                      alignment: _fullScreen
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.all(2),
                        width: 20,
                        height: 20,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.only(top: 8, left: 4, right: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 14,
                  color: theme.textMuted.withValues(alpha: 0.8),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Desperta como despertador com a tela bloqueada. Se limitado pelo sistema, tocará como notificação de prioridade máxima.',
                    style: theme.fontStyleBase(TextStyle(
                      color: theme.textMuted.withValues(alpha: 0.8),
                      fontSize: 11,
                      height: 1.3,
                    )),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Botões de ação
          Row(children: [
            if (hasAlarm) ...[
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.taskRed,
                    side: BorderSide(
                        color: theme.taskRed.withValues(alpha: 0.4)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(theme.borderRadius > 12 ? 12 : theme.borderRadius)),
                  ),
                  icon: const Icon(Icons.alarm_off_rounded, size: 18),
                  label: Text('Remover', style: theme.fontStyleBase(const TextStyle(fontWeight: FontWeight.bold))),
                  onPressed: _saving ? null : _clearAlarm,
                ),
              ),
              const SizedBox(width: 12),
            ],

            Expanded(
              flex: hasAlarm ? 2 : 1,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.primary,
                  foregroundColor: theme.onColor(theme.primary),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(theme.borderRadius > 12 ? 12 : theme.borderRadius)),
                  elevation: 0,
                  shadowColor: Colors.transparent,
                ),
                icon: _saving
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            color: theme.onColor(theme.primary), strokeWidth: 2),
                      )
                    : const Icon(Icons.alarm_on_rounded, size: 18),
                label: Text(
                  hasAlarm ? 'Atualizar Alarme' : 'Ativar Alarme',
                  style: theme.fontStyleBase(const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 15)),
                ),
                onPressed: _saving ? null : () => _saveAlarm(theme),
              ),
            ),
          ]),
        ],
        ),
      ),
    );
  }
}
