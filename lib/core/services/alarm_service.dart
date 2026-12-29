import 'dart:typed_data';
import 'package:flutter/material.dart' show Color;
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:flutter_timezone/flutter_timezone.dart';
import '../../shared/models/blue_habit.dart';
import '../../shared/models/task.dart';
import '../../shared/models/enums.dart';
import '../../shared/models/user_profile.dart';
import '../utils/blue_cadence.dart';
import 'notification_service.dart';
import 'permission_service.dart';
import 'routine/quiet_hours_helper.dart';

/// Serviço de alarmes individuais por task e hábitos azuis.
///
/// Regras de ID seguras para Java 32-bit (`id * 16 <= 2_147_483_647` -> `id < 134_217_728`):
/// - Lembretes de planejamento: `20_001 .. 20_007`
/// - Revisão noturna: `20_011 .. 20_017`
/// - Timer de Foco: `30_001`
/// - Tarefas (`slot 0..2` alarme/repeat, `3` soneca, `9` aviso 8h vermelha):
///   `100_000 .. 99_099_999` (`safeId % 9_900_000`)
/// - Hábitos azuis (janela de 14 dias × até 3 disparos repeat):
///   `100_000_000 .. 115_840_047` (`hash % 330_000`)
/// - Soneca dedicada de hábito azul:
///   `120_000_000 .. 120_999_999` (`hash % 1_000_000`)
/// - Tarefas brancas futuras diferidas da agenda (`CalendarImportRecord`):
///   `125_000_000 .. 127_700_002` (`recordId % 900_000`)
class AlarmService {
  static FlutterLocalNotificationsPlugin get _plugin =>
      NotificationService.instance.plugin;

  static bool _initialized = false;
  static bool _tzDataLoaded = false;

  /// Verdadeiro quando o último agendamento precisou cair para `inexactAllowWhileIdle`
  /// por falta de permissão `SCHEDULE_EXACT_ALARM` / `USE_EXACT_ALARM`.
  static bool usingInexactFallback = false;

  /// Relógio injetável para testes determinísticos (padrão: [DateTime.now]).
  static DateTime Function() clock = DateTime.now;

  // ─── Constantes de Canais e Faixas ────────────────────────────────

  static const String alarmChannelId = 'task_alarms_v2';
  static const String alarmSilentChannelId = 'task_alarms_silent_v2';
  static const String routineChannelId = 'tasktasker_routine';
  static const String routineSilentChannelId = 'tasktasker_routine_silent_v1';
  static const String redAlertChannelId = 'task_red_alert';
  static const String redAlertSilentChannelId = 'task_red_alert_silent_v1';

  static const int habitWindowDays = 14;
  static const int planningReminderBaseId = 20000;
  static const int eveningReviewBaseId = 20010;
  static const int focusEndNotifId = 30001;

  static const int _taskBaseId = 100000;
  static const int _taskModulo = 9900000;
  static const int _habitBaseId = 100000000;
  static const int _habitHashModulo = 330000;
  static const int _habitSnoozeBaseId = 120000000;
  static const int _habitSnoozeModulo = 1000000;
  static const int _deferredCalBaseId = 125000000;
  static const int _deferredCalModulo = 900000;

  // ─── Inicialização & Timezone ─────────────────────────────────────

  /// Deve ser chamado em main(), após [NotificationService.initialize()].
  static Future<void> initialize() async {
    if (_initialized) return;
    await refreshLocalTimezone();

    final android = _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    for (final channel in alarmChannels) {
      await android?.createNotificationChannel(channel);
    }
    await android?.deleteNotificationChannel(channelId: 'task_alarms');
    _initialized = true;
  }

  /// Atualiza `tz.local` caso o usuário tenha mudado de fuso horário ou DST.
  static Future<void> refreshLocalTimezone() async {
    if (!_tzDataLoaded) {
      tz_data.initializeTimeZones();
      _tzDataLoaded = true;
    }
    try {
      final timeZoneInfo = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timeZoneInfo.identifier));
    } catch (e) {
      debugPrint('Error setting local timezone: $e');
    }
  }

  /// Canais compartilhados com o [NotificationService] (fonte única).
  static final List<AndroidNotificationChannel> alarmChannels = [
    const AndroidNotificationChannel(
      alarmChannelId,
      '⏰ Alarme de Task',
      description: 'Alarmes individuais configurados para cada tarefa',
      importance: Importance.max,
      playSound: true,
      sound: UriAndroidNotificationSound('content://settings/system/alarm_alert'),
      enableVibration: true,
      audioAttributesUsage: AudioAttributesUsage.alarm,
    ),
    const AndroidNotificationChannel(
      alarmSilentChannelId,
      '⏰ Alarme de Task (silencioso)',
      description: 'Alarmes sem som (preferência "som do alarme" ou silêncio)',
      importance: Importance.max,
      playSound: false,
      enableVibration: true,
    ),
    const AndroidNotificationChannel(
      routineSilentChannelId,
      'Lembretes de Rotina (silencioso)',
      description: 'Lembretes de rotina sem som durante silêncio ou mudo',
      importance: Importance.high,
      playSound: false,
      enableVibration: true,
    ),
    const AndroidNotificationChannel(
      redAlertSilentChannelId,
      '🔴 Compromisso Urgente (silencioso)',
      description: 'Avisos urgentes sem som',
      importance: Importance.max,
      playSound: false,
      enableVibration: true,
    ),
  ];

  /// Converte um DateTime de relógio de parede local para [tz.TZDateTime] (N-05).
  static tz.TZDateTime _toLocalTz(DateTime dt) => tz.TZDateTime(
        tz.local,
        dt.year,
        dt.month,
        dt.day,
        dt.hour,
        dt.minute,
        dt.second,
      );

  /// Wrapper resiliente que tenta agendamento exato (`alarmClock` para despertador
  /// tela cheia ou `exactAllowWhileIdle`) e faz fallback automático para
  /// `inexactAllowWhileIdle` quando a permissão é negada ou revogada pelo Android.
  static Future<bool> _zonedScheduleSafe({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails notificationDetails,
    required String payload,
    bool preferAlarmClock = false,
  }) async {
    bool canExact = true;
    try {
      canExact = await PermissionService.canScheduleExactAlarms();
    } catch (_) {
      canExact = false;
    }

    final exactMode = preferAlarmClock
        ? AndroidScheduleMode.alarmClock
        : AndroidScheduleMode.exactAllowWhileIdle;

    if (canExact) {
      try {
        await _plugin.zonedSchedule(
          id: id,
          title: title,
          body: body,
          scheduledDate: scheduledDate,
          notificationDetails: notificationDetails,
          androidScheduleMode: exactMode,
          payload: payload,
        );
        usingInexactFallback = false;
        return true;
      } on PlatformException catch (e) {
        if (e.code != 'exact_alarms_not_permitted') {
          debugPrint('AlarmService zonedSchedule error (id=$id): $e');
          return false;
        }
        usingInexactFallback = true;
      } catch (e) {
        debugPrint('AlarmService unexpected schedule error (id=$id): $e');
        return false;
      }
    } else {
      usingInexactFallback = true;
    }

    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: notificationDetails,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: payload,
      );
      return true;
    } catch (e) {
      debugPrint('AlarmService inexact fallback error (id=$id): $e');
      return false;
    }
  }

  // ─── Agendar alarme ───────────────────────────────────────────────

  /// Agenda uma (ou três) notificação(ões) para a task preservando eventual soneca
  /// ativa (slot 3). Usa [cancelAlarmSlotsOnly] para nunca destruir uma soneca válida
  /// durante reconciliação.
  static Future<void> scheduleAlarm(
    Task task, {
    bool soundEnabled = true,
    UserProfile? profile,
  }) async {
    if (task.alarmTime == null) return;

    await cancelAlarmSlotsOnly(task.id);

    final alarmAt = task.alarmTime!;
    final now = clock();
    if (!alarmAt.isAfter(now)) return;

    final isCritical = task.color == TaskColor.red || task.alarmFullScreen;
    final primarySound = profile != null
        ? QuietHoursHelper.effectiveSound(
            profile: profile,
            at: alarmAt,
            isCritical: isCritical,
            baseSoundEnabled: soundEnabled,
          )
        : soundEnabled;

    final tz.TZDateTime tzAlarm = _toLocalTz(alarmAt);

    await _zonedScheduleSafe(
      id: _notifId(task.id, 0),
      title: '⏰ ${task.text}',
      body: _body(task, 1),
      scheduledDate: tzAlarm,
      notificationDetails: _details(task, 1, soundEnabled: primarySound),
      payload: 'complete_task_${task.id}',
      preferAlarmClock: task.alarmFullScreen,
    );

    if (task.alarmRepeat) {
      for (int i = 1; i <= 2; i++) {
        final shotAt = alarmAt.add(Duration(minutes: 5 * i));
        final shotSound = profile != null
            ? QuietHoursHelper.effectiveSound(
                profile: profile,
                at: shotAt,
                isCritical: isCritical,
                baseSoundEnabled: soundEnabled,
              )
            : primarySound;
        await _zonedScheduleSafe(
          id: _notifId(task.id, i),
          title: '⏰ ${task.text} (${i + 1}/3)',
          body: _body(task, i + 1),
          scheduledDate: _toLocalTz(shotAt),
          notificationDetails: _details(task, i + 1, soundEnabled: shotSound),
          payload: 'complete_task_${task.id}',
          preferAlarmClock: task.alarmFullScreen,
        );
      }
    }
  }

  // ─── Agendar Soneca ───────────────────────────────────────────────

  /// Soneca em slot dedicado (3): não altera o `alarmTime` persistido.
  static Future<void> scheduleSnooze(
    Task task,
    int minutes, {
    bool soundEnabled = true,
    String? payload,
  }) async {
    final snoozeTime = clock().add(Duration(minutes: minutes));
    final tzAlarm = _toLocalTz(snoozeTime);
    final temp = Task()
      ..id = task.id
      ..text = task.text
      ..color = task.color
      ..alarmTime = snoozeTime
      ..alarmFullScreen = task.alarmFullScreen;

    await _zonedScheduleSafe(
      id: _notifId(task.id, 3),
      title: '⏰ Soneca: ${task.text}',
      body: 'Toque para abrir o TaskTasker',
      scheduledDate: tzAlarm,
      notificationDetails: _details(temp, 1, soundEnabled: soundEnabled),
      payload: payload ?? 'complete_task_${task.id}',
      preferAlarmClock: task.alarmFullScreen,
    );
  }

  /// Soneca dedicada para hábito azul (faixa segura `120M+`, sem overflow Java `id * 16`).
  static int habitSnoozeId(String habitId) =>
      _habitSnoozeBaseId + (_habitHash(habitId) % _habitSnoozeModulo);

  static Future<void> scheduleHabitSnooze({
    required String habitId,
    required String text,
    required int minutes,
    bool soundEnabled = true,
    bool fullScreen = true,
  }) async {
    final snoozeTime = clock().add(Duration(minutes: minutes));
    final temp = Task()
      ..text = text
      ..color = TaskColor.blue
      ..alarmTime = snoozeTime
      ..alarmFullScreen = fullScreen;

    await _zonedScheduleSafe(
      id: habitSnoozeId(habitId),
      title: '⏰ Soneca: $text',
      body: 'Toque para abrir o TaskTasker',
      scheduledDate: _toLocalTz(snoozeTime),
      notificationDetails: _details(temp, 1, soundEnabled: soundEnabled),
      payload: habitPayload(habitId),
      preferAlarmClock: fullScreen,
    );
  }

  static Future<void> cancelHabitSnooze(String habitId) async {
    await _plugin.cancel(id: habitSnoozeId(habitId));
  }

  // ─── Timer de Foco (conclusão com tela bloqueada) ─────────────────

  static Future<void> scheduleFocusEndNotification({
    required DateTime endTime,
    required String taskText,
    bool soundEnabled = true,
  }) async {
    await cancelFocusEndNotification();
    if (!endTime.isAfter(clock())) return;

    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        soundEnabled ? routineChannelId : routineSilentChannelId,
        soundEnabled ? 'Lembretes de Rotina' : 'Lembretes de Rotina (silencioso)',
        channelDescription: 'Notificações diárias sobre sua rotina',
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
        playSound: soundEnabled,
        silent: !soundEnabled,
        category: AndroidNotificationCategory.alarm,
      ),
    );

    await _zonedScheduleSafe(
      id: focusEndNotifId,
      title: '🎯 Sessão de foco concluída!',
      body: 'Tempo encerrado para: $taskText. Toque para voltar ao TaskTasker.',
      scheduledDate: _toLocalTz(endTime),
      notificationDetails: details,
      payload: 'open_today_routine',
    );
  }

  static Future<void> cancelFocusEndNotification() async {
    await _plugin.cancel(id: focusEndNotifId);
  }

  // ─── Cancelar alarme ──────────────────────────────────────────────

  /// Cancela apenas os slots 0-2 (alarme + repetições), preservando slot 3 (soneca ativa).
  static Future<void> cancelAlarmSlotsOnly(int taskId) async {
    for (int i = 0; i <= 2; i++) {
      await _plugin.cancel(id: _notifId(taskId, i));
    }
  }

  /// Cancela os slots 0-2 (alarme + repetições) e 3 (soneca) de uma task.
  static Future<void> cancelAlarm(int taskId) async {
    for (int i = 0; i <= 3; i++) {
      await _plugin.cancel(id: _notifId(taskId, i));
    }
  }

  /// Cancela tudo de uma task: alarme, repetições, soneca e aviso das 8h.
  static Future<void> cancelAllForTask(int taskId) async {
    await cancelAlarm(taskId);
    await cancelRedTaskNotification(taskId);
  }

  /// Cancela explicitamente sonecas (slot 3 e 120M+) pendentes — usado após backup restore.
  static Future<void> cancelAllSnoozes() async {
    try {
      final pending = await _plugin.pendingNotificationRequests();
      for (final req in pending) {
        if (isSnoozeId(req.id)) {
          await _plugin.cancel(id: req.id);
        }
      }
    } catch (e) {
      debugPrint('cancelAllSnoozes skipped: $e');
    }
  }

  // ─── Helpers de faixa ─────────────────────────────────────────────

  static List<int> alarmSlotIdsForTask(Task task) {
    final ids = <int>[_notifId(task.id, 0)];
    if (task.alarmRepeat) {
      ids.add(_notifId(task.id, 1));
      ids.add(_notifId(task.id, 2));
    }
    return ids;
  }

  static int taskSnoozeId(int taskId) => _notifId(taskId, 3);

  static int redNoticeIdForTask(int taskId) => _notifId(taskId, 9);

  static bool isSnoozeId(int id) {
    if (id >= _habitSnoozeBaseId && id < _habitSnoozeBaseId + _habitSnoozeModulo) {
      return true;
    }
    if (id >= _taskBaseId && id < _habitBaseId) {
      return (id - _taskBaseId) % 10 == 3;
    }
    // Faixa legada de soneca de hábito (400M+)
    if (id >= 400000000 && id < 401000000) return true;
    return false;
  }

  /// Indica se [id] pertence às faixas gerenciadas pelo [AlarmReconciler]
  /// (preservando sonecas válidas fora da limpeza cega; inclui faixas legadas
  /// `300M+`/`400M+` para purga automática de IDs antigos com overflow).
  static bool isManagedScheduleId(int id) {
    if (id >= 20001 && id <= 20017) return true; // planejamento + revisão noturna
    if (id >= _habitBaseId && id < _habitSnoozeBaseId) return true; // hábitos azuis
    if (id >= _deferredCalBaseId && id < 128000000) return true; // brancas futuras diferidas
    if (id >= 300000000 && id < 400000000) return true; // legado 300M+ (limpeza segura)
    if (id >= _taskBaseId && id < _habitBaseId) {
      final slot = (id - _taskBaseId) % 10;
      return slot != 3; // preserva slot 3 (soneca ativa do usuário)
    }
    return false;
  }

  /// Agenda alarme de segurança para tarefa `#branca` futura ainda na fila diferida,
  /// garantindo disparo pontual mesmo se o app não for aberto na manhã do dia D.
  static Future<List<int>> scheduleDeferredWhiteTaskAlarm({
    required int recordId,
    required String title,
    required DateTime alarmTime,
    required bool alarmRepeat,
    required bool alarmFullScreen,
    required bool soundEnabled,
    UserProfile? profile,
  }) async {
    final safeRec = recordId == -9223372036854775808 ? 0 : recordId.abs();
    final base = _deferredCalBaseId + (safeRec % _deferredCalModulo) * 3;
    for (int r = 0; r <= 2; r++) {
      await _plugin.cancel(id: base + r);
    }

    final now = clock();
    final scheduled = <int>[];
    final shots = alarmRepeat ? 3 : 1;
    final dummyTask = Task()
      ..text = title
      ..color = TaskColor.standard
      ..alarmTime = alarmTime
      ..alarmRepeat = alarmRepeat
      ..alarmFullScreen = alarmFullScreen;

    for (int r = 0; r < shots; r++) {
      final shotAt = alarmTime.add(Duration(minutes: 5 * r));
      if (!shotAt.isAfter(now)) continue;
      final effectiveSound = QuietHoursHelper.effectiveSound(
        profile: profile,
        at: shotAt,
        isCritical: alarmFullScreen,
        baseSoundEnabled: soundEnabled,
      );
      final id = base + r;
      final ok = await _zonedScheduleSafe(
        id: id,
        title: r == 0 ? '⏰ $title' : '⏰ $title (${r + 1}/3)',
        body: _body(dummyTask, r + 1),
        scheduledDate: _toLocalTz(shotAt),
        notificationDetails: _details(dummyTask, r + 1, soundEnabled: effectiveSound),
        payload: 'open_today_routine',
        preferAlarmClock: alarmFullScreen,
      );
      if (ok) scheduled.add(id);
    }
    return scheduled;
  }

  static int _habitHash(String habitId) {
    int h = 0x811c9dc5;
    for (final c in habitId.codeUnits) {
      h ^= c;
      h = (h * 0x01000193) & 0xFFFFFFFF;
    }
    return h;
  }

  static int _habitNotifId(String habitId, DateTime day, {int repeatSlot = 0}) {
    final dayIndex = DateTime.utc(day.year, day.month, day.day)
            .millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
    final safeRepeat = repeatSlot.clamp(0, 2);
    return _habitBaseId +
        (_habitHash(habitId) % _habitHashModulo) * 48 +
        (dayIndex % 16) * 3 +
        safeRepeat;
  }

  static String habitPayload(String habitId) => 'habit_alarm_$habitId';

  // ─── Alarmes de hábito (independem da rotina do dia existir) ──────

  static Future<void> refreshHabitAlarms(
    Task sample, {
    required bool includeToday,
    bool soundEnabled = true,
    UserProfile? profile,
    int windowDays = habitWindowDays,
  }) async {
    final habitId = sample.habitId;
    if (habitId == null) return;
    final now = clock();
    final today = DateTime(now.year, now.month, now.day);

    for (int d = 0; d <= habitWindowDays; d++) {
      final day = DateTime(today.year, today.month, today.day + d);
      for (int r = 0; r <= 2; r++) {
        await _plugin.cancel(id: _habitNotifId(habitId, day, repeatSlot: r));
      }

      if (d > windowDays) continue;
      if (d == 0 && !includeToday) continue;
      if (sample.alarmTime == null || sample.color != TaskColor.blue) continue;
      if (!BlueCadence.isEligibleOn(sample, day)) continue;

      final at = DateTime(day.year, day.month, day.day,
          sample.alarmTime!.hour, sample.alarmTime!.minute);
      final shots = sample.alarmRepeat ? 3 : 1;
      for (int r = 0; r < shots; r++) {
        final shotAt = at.add(Duration(minutes: 5 * r));
        if (!shotAt.isAfter(now)) continue;

        final effectiveSound = QuietHoursHelper.effectiveSound(
          profile: profile,
          at: shotAt,
          isCritical: sample.alarmFullScreen,
          baseSoundEnabled: soundEnabled,
        );
        final temp = Task()
          ..text = sample.text
          ..color = TaskColor.blue
          ..alarmTime = at
          ..alarmRepeat = sample.alarmRepeat
          ..alarmFullScreen = sample.alarmFullScreen;

        await _zonedScheduleSafe(
          id: _habitNotifId(habitId, day, repeatSlot: r),
          title: r == 0 ? '⏰ ${sample.text}' : '⏰ ${sample.text} (${r + 1}/3)',
          body: _body(temp, r + 1),
          scheduledDate: _toLocalTz(shotAt),
          notificationDetails: _details(temp, r + 1, soundEnabled: effectiveSound),
          payload: habitPayload(habitId),
          preferAlarmClock: sample.alarmFullScreen,
        );
      }
    }
  }

  /// Re-agenda a janela de [windowDays] dias (padrão 14, redutível sob orçamento Samsung)
  /// do hábito mestre [habit] e retorna os IDs efetivamente agendados.
  static Future<List<int>> refreshHabitAlarmsForHabit(
    BlueHabit habit, {
    required bool includeToday,
    bool soundEnabled = true,
    UserProfile? profile,
    int windowDays = habitWindowDays,
  }) async {
    final habitId = habit.habitId;
    final now = clock();
    final today = DateTime(now.year, now.month, now.day);
    final scheduledIds = <int>[];

    for (int d = 0; d <= habitWindowDays; d++) {
      final day = DateTime(today.year, today.month, today.day + d);
      for (int r = 0; r <= 2; r++) {
        await _plugin.cancel(id: _habitNotifId(habitId, day, repeatSlot: r));
      }

      if (d > windowDays) continue;
      if (d == 0 && !includeToday) continue;
      if (habit.alarmTime == null || !habit.isActive) continue;
      if (!BlueCadence.isHabitEligibleOn(habit, day)) continue;

      if (habit.lastCompletedDate != null &&
          habit.lastCompletedDate!.year == day.year &&
          habit.lastCompletedDate!.month == day.month &&
          habit.lastCompletedDate!.day == day.day) {
        continue;
      }

      final at = DateTime(day.year, day.month, day.day,
          habit.alarmTime!.hour, habit.alarmTime!.minute);
      final shots = habit.alarmRepeat ? 3 : 1;

      for (int r = 0; r < shots; r++) {
        final shotAt = at.add(Duration(minutes: 5 * r));
        if (!shotAt.isAfter(now)) continue;

        final effectiveSound = QuietHoursHelper.effectiveSound(
          profile: profile,
          at: shotAt,
          isCritical: habit.alarmFullScreen,
          baseSoundEnabled: soundEnabled,
        );

        final dummyTask = Task()
          ..text = habit.text
          ..color = TaskColor.blue
          ..alarmTime = at
          ..alarmRepeat = habit.alarmRepeat
          ..alarmFullScreen = habit.alarmFullScreen;

        final id = _habitNotifId(habitId, day, repeatSlot: r);
        final ok = await _zonedScheduleSafe(
          id: id,
          title: r == 0 ? '⏰ ${habit.text}' : '⏰ ${habit.text} (${r + 1}/3)',
          body: _body(dummyTask, r + 1),
          scheduledDate: _toLocalTz(shotAt),
          notificationDetails: _details(dummyTask, r + 1, soundEnabled: effectiveSound),
          payload: habitPayload(habitId),
          preferAlarmClock: habit.alarmFullScreen,
        );
        if (ok) scheduledIds.add(id);
      }
    }
    return scheduledIds;
  }

  /// Agenda lembretes diários de planejamento (TT-02) independentes da existência de rotina.
  static Future<List<int>> schedulePlanningReminders({
    required int hour,
    required int minute,
    required List<int> weekdays,
    required bool soundEnabled,
    required bool skipToday,
  }) async {
    final now = clock();
    final today = DateTime(now.year, now.month, now.day);
    final scheduledIds = <int>[];

    for (int d = 0; d < 7; d++) {
      final day = DateTime(today.year, today.month, today.day + d);
      final id = planningReminderBaseId + day.weekday;
      await _plugin.cancel(id: id);

      if (d == 0 && skipToday) continue;
      if (!weekdays.contains(day.weekday)) continue;

      final at = DateTime(day.year, day.month, day.day, hour, minute);
      if (!at.isAfter(now)) continue;

      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          soundEnabled ? routineChannelId : routineSilentChannelId,
          soundEnabled ? 'Lembretes de Rotina' : 'Lembretes de Rotina (silencioso)',
          channelDescription: 'Notificações diárias sobre sua rotina',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          playSound: soundEnabled,
          silent: !soundEnabled,
          category: AndroidNotificationCategory.reminder,
        ),
      );

      final ok = await _zonedScheduleSafe(
        id: id,
        title: '🐸 Hora de revisar seu dia no TaskTasker',
        body: 'Sua visão diária está pronta — toque para iniciar ou revisar sua rotina.',
        scheduledDate: _toLocalTz(at),
        notificationDetails: details,
        payload: 'open_today_routine',
      );
      if (ok) scheduledIds.add(id);
    }
    return scheduledIds;
  }

  /// Agenda revisão noturna opcional (IDs 20011..20017, payload `open_daily_review`).
  static Future<List<int>> scheduleEveningReviewReminders({
    required int hour,
    required int minute,
    required bool soundEnabled,
  }) async {
    final now = clock();
    final today = DateTime(now.year, now.month, now.day);
    final scheduledIds = <int>[];

    for (int d = 0; d < 7; d++) {
      final day = DateTime(today.year, today.month, today.day + d);
      final id = eveningReviewBaseId + day.weekday;
      await _plugin.cancel(id: id);

      final at = DateTime(day.year, day.month, day.day, hour, minute);
      if (!at.isAfter(now)) continue;

      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          soundEnabled ? routineChannelId : routineSilentChannelId,
          soundEnabled ? 'Lembretes de Rotina' : 'Lembretes de Rotina (silencioso)',
          channelDescription: 'Notificações diárias sobre sua rotina',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          icon: '@mipmap/ic_launcher',
          playSound: soundEnabled,
          silent: !soundEnabled,
          category: AndroidNotificationCategory.reminder,
        ),
      );

      final ok = await _zonedScheduleSafe(
        id: id,
        title: '🌙 Revisão rápida do dia',
        body: 'Veja o que você concluiu hoje e o que precisa de atenção amanhã.',
        scheduledDate: _toLocalTz(at),
        notificationDetails: details,
        payload: 'open_daily_review',
      );
      if (ok) scheduledIds.add(id);
    }
    return scheduledIds;
  }

  /// Cancela o pré-agendamento (incluindo repetições e soneca) de um dia específico.
  static Future<void> cancelHabitAlarmForDay(String habitId, DateTime day) async {
    for (int r = 0; r <= 2; r++) {
      await _plugin.cancel(id: _habitNotifId(habitId, day, repeatSlot: r));
    }
    await cancelHabitSnooze(habitId);
  }

  /// Cancela toda a janela de pré-agendamento e soneca de um hábito.
  static Future<void> cancelHabitAlarms(String habitId) async {
    final now = clock();
    final today = DateTime(now.year, now.month, now.day);
    for (int d = -1; d <= habitWindowDays; d++) {
      final day = DateTime(today.year, today.month, today.day + d);
      for (int r = 0; r <= 2; r++) {
        await _plugin.cancel(id: _habitNotifId(habitId, day, repeatSlot: r));
      }
    }
    await cancelHabitSnooze(habitId);
  }

  /// Agenda a notificação das 8h para task vermelha (slot 9).
  /// Usa payload `red_notice_<id>` para que adiar o aviso das 8h nunca apague
  /// o alarme individual posterior da própria tarefa vermelha.
  static Future<void> scheduleRedTaskNotification(
    Task task, {
    bool soundEnabled = true,
  }) async {
    if (task.color != TaskColor.red || task.scheduledDate == null) return;

    final notifId = _notifId(task.id, 9);
    await cancelRedTaskNotification(task.id);

    final scheduledDay = task.scheduledDate!;
    final alarmAt = DateTime(
      scheduledDay.year,
      scheduledDay.month,
      scheduledDay.day,
      8,
      0,
    );

    if (!alarmAt.isAfter(clock())) return;

    await _zonedScheduleSafe(
      id: notifId,
      title: '⚠️ Compromisso Eminente!',
      body: 'Compromisso hoje: ${task.text}',
      scheduledDate: _toLocalTz(alarmAt),
      notificationDetails: _redTaskDetails(task, soundEnabled: soundEnabled),
      payload: 'red_notice_${task.id}',
    );
  }

  static Future<void> cancelRedTaskNotification(int taskId) async {
    await _plugin.cancel(id: _notifId(taskId, 9));
  }

  static Future<bool> requestPermissions() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestNotificationsPermission() ?? false;
  }

  // ─── Helpers ─────────────────────────────────────────────────────

  /// ID único seguro para Java 32-bit (`100_000 .. 99_099_999`).
  static int _notifId(int taskId, int slot) {
    final safeId = taskId == -9223372036854775808 ? 0 : taskId.abs();
    return _taskBaseId + (safeId % _taskModulo) * 10 + slot;
  }

  static String _body(Task task, int shot) {
    if (!task.alarmRepeat) return 'Toque para abrir o TaskTasker';
    return 'Disparo $shot/3 · ${shot < 3 ? "Próximo em 5 min" : "Último lembrete"}';
  }

  static NotificationDetails _details(Task task, int shot, {bool soundEnabled = true}) {
    Color ledColor;
    if (shot > 1) {
      ledColor = const Color(0xFFFF9500);
    } else {
      switch (task.color) {
        case TaskColor.red:
          ledColor = const Color(0xFFFF2D55);
          break;
        case TaskColor.yellow:
          ledColor = const Color(0xFFFFCC00);
          break;
        case TaskColor.blue:
        case TaskColor.standard:
          ledColor = const Color(0xFF007AFF);
          break;
      }
    }

    final Int64List vibrationPattern = Int64List.fromList([0, 500, 200, 500]);
    final timeStr = task.alarmTime != null
        ? '${task.alarmTime!.hour.toString().padLeft(2, '0')}:${task.alarmTime!.minute.toString().padLeft(2, '0')}'
        : '';

    final bigTextStyleInfo = BigTextStyleInformation(
      'Compromisso: ${task.text}\nHorário: $timeStr\nStatus: Pendente',
      htmlFormatBigText: false,
      contentTitle: shot > 1 ? '⏰ Alarme (Repetição $shot/3)' : '⏰ Alarme de Task',
      htmlFormatContentTitle: false,
      summaryText: 'TaskTasker Alarme',
      htmlFormatSummaryText: false,
    );

    final androidDetails = AndroidNotificationDetails(
      soundEnabled ? alarmChannelId : alarmSilentChannelId,
      soundEnabled ? '⏰ Alarme de Task' : '⏰ Alarme de Task (silencioso)',
      channelDescription: 'Alarmes individuais configurados para cada tarefa',
      importance: Importance.max,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      color: ledColor,
      enableLights: true,
      ledColor: ledColor,
      ledOnMs: 1000,
      ledOffMs: 500,
      vibrationPattern: vibrationPattern,
      playSound: soundEnabled,
      silent: !soundEnabled,
      styleInformation: bigTextStyleInfo,
      fullScreenIntent: task.alarmFullScreen,
      category: AndroidNotificationCategory.alarm,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      additionalFlags: (task.alarmFullScreen && soundEnabled)
          ? Int32List.fromList(<int>[4])
          : null,
      actions: const <AndroidNotificationAction>[
        AndroidNotificationAction(
          'action_complete_task',
          '✓ Concluir',
          showsUserInterface: false,
          cancelNotification: true,
        ),
        AndroidNotificationAction(
          'action_snooze_task',
          'Adiar',
          showsUserInterface: false,
          cancelNotification: true,
        ),
        AndroidNotificationAction(
          'action_dismiss_alarm',
          'Silenciar',
          showsUserInterface: false,
          cancelNotification: true,
        ),
      ],
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    return NotificationDetails(android: androidDetails, iOS: iosDetails);
  }

  static NotificationDetails _redTaskDetails(Task task, {bool soundEnabled = true}) {
    final Int64List vibrationPattern = Int64List.fromList([0, 800, 300, 800, 300, 800]);
    final now = clock();
    final isToday = task.scheduledDate != null &&
        task.scheduledDate!.year == now.year &&
        task.scheduledDate!.month == now.month &&
        task.scheduledDate!.day == now.day;
    final dateFormatted = task.scheduledDate != null
        ? '${task.scheduledDate!.day.toString().padLeft(2, '0')}/${task.scheduledDate!.month.toString().padLeft(2, '0')}/${task.scheduledDate!.year}'
        : '';

    final bigTextStyleInfo = BigTextStyleInformation(
      'Compromisso para hoje: $dateFormatted\nEsta é uma tarefa urgente e inadiável. Conclua hoje!',
      htmlFormatBigText: false,
      contentTitle: '⚠️ ${task.text}',
      htmlFormatContentTitle: false,
      summaryText: 'Compromisso Urgente',
      htmlFormatSummaryText: false,
    );

    final androidDetails = AndroidNotificationDetails(
      soundEnabled ? redAlertChannelId : redAlertSilentChannelId,
      soundEnabled ? '🔴 Compromisso Urgente' : '🔴 Compromisso Urgente (silencioso)',
      channelDescription: 'Notificações para tarefas vermelhas inadiáveis',
      importance: Importance.max,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      color: const Color(0xFFFF3B30),
      enableLights: true,
      ledColor: const Color(0xFFFF3B30),
      ledOnMs: 1000,
      ledOffMs: 500,
      vibrationPattern: vibrationPattern,
      playSound: soundEnabled,
      silent: !soundEnabled,
      styleInformation: bigTextStyleInfo,
      ongoing: isToday,
      category: AndroidNotificationCategory.reminder,
      actions: const <AndroidNotificationAction>[
        AndroidNotificationAction(
          'action_complete_task',
          '✓ Concluir',
          showsUserInterface: false,
          cancelNotification: true,
        ),
        AndroidNotificationAction(
          'action_snooze_task',
          'Adiar',
          showsUserInterface: false,
          cancelNotification: true,
        ),
      ],
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    return NotificationDetails(android: androidDetails, iOS: iosDetails);
  }
}
