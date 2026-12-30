import 'dart:io';
import 'dart:isolate';
import 'dart:ui' show DartPluginRegistrant, IsolateNameServer;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Color, ValueNotifier;
import 'package:flutter/widgets.dart' show WidgetsFlutterBinding;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:workmanager/workmanager.dart' hide TaskStatus;
import 'package:path_provider/path_provider.dart';
import 'package:isar/isar.dart';
import '../database/isar_service.dart';
import '../../shared/models/blue_habit.dart';
import '../../shared/models/calendar_import_record.dart';
import '../../shared/models/routine.dart';
import '../../shared/models/routine_day.dart';
import '../../shared/models/task.dart';
import '../../shared/models/enums.dart';
import '../../shared/models/user_profile.dart';
import '../../shared/models/xp_event.dart';
import '../services/routine_service.dart';
import 'alarm_reconciler.dart';
import 'alarm_service.dart';
import 'routine/calendar_sync_delegate.dart';
import 'routine/quiet_hours_helper.dart';

/// P3: Notifier global que comunica ao UI qual payload de notificação foi tocado.
/// Valores: `complete_task_<taskId>`, `habit_alarm_<habitId>`,
/// `open_today_routine` ou `open_daily_review`.
final ValueNotifier<String?> pendingPayloadNotifier = ValueNotifier<String?>(null);

/// Nome registrado no [IsolateNameServer] para comunicação real entre o
/// isolate de background (`notificationTapBackground`) e o isolate principal da UI (Seção 5).
const String kNotificationRefreshPortName = 'tasktasker_notif_refresh_port';

ReceivePort? _mainRefreshPort;

/// Registra o canal de comunicação cross-isolate no isolate principal da UI.
void registerNotificationRefreshPort(void Function() onDataChanged) {
  unregisterNotificationRefreshPort();
  final port = ReceivePort();
  IsolateNameServer.registerPortWithName(port.sendPort, kNotificationRefreshPortName);
  port.listen((_) {
    // MainWrapper já escuta notificationDataRefreshNotifier; apenas incrementa
    // para evitar invalidação dupla de todos os providers.
    notificationDataRefreshNotifier.value++;
  });
  _mainRefreshPort = port;
}

/// Remove o registro do canal cross-isolate no dispose do app.
void unregisterNotificationRefreshPort() {
  IsolateNameServer.removePortNameMapping(kNotificationRefreshPortName);
  _mainRefreshPort?.close();
  _mainRefreshPort = null;
}

/// Notifica o isolate principal (se ativo na memória) que o banco foi alterado
/// por uma ação inline na notificação. Funciona tanto em foreground quanto cross-isolate.
void notifyMainIsolateDataChanged() {
  final sendPort = IsolateNameServer.lookupPortByName(kNotificationRefreshPortName);
  if (sendPort != null) {
    sendPort.send(DateTime.now().millisecondsSinceEpoch);
  } else {
    notificationDataRefreshNotifier.value++;
  }
}

/// Notifier reativo incrementado quando uma ação inline na notificação altera
/// o banco (ex.: Concluir / Adiar), forçando invalidação imediata dos providers na UI.
final ValueNotifier<int> notificationDataRefreshNotifier = ValueNotifier<int>(0);

@pragma('vm:entry-point')
Future<void> notificationTapBackground(NotificationResponse response) async {
  try {
    WidgetsFlutterBinding.ensureInitialized();
    DartPluginRegistrant.ensureInitialized();
  } catch (_) {}

  final actionId = response.actionId;
  final payload = response.payload;

  // Cancela imediatamente a notificação ativa para silenciar som insistente
  try {
    await NotificationService.instance.initializeForBackground();
    if (response.id != null) {
      await NotificationService.instance.plugin.cancel(id: response.id!);
    }
  } catch (e) {
    debugPrint('Background cancel notification warning: $e');
  }

  // Silenciar/Dispensar: interrompe o alarme e cancela repetições (+5/+10m) sem concluir a tarefa
  if (actionId == 'action_dismiss_alarm') {
    if (payload != null) {
      try {
        if (payload.startsWith('complete_task_')) {
          final taskId = int.tryParse(payload.replaceFirst('complete_task_', ''));
          if (taskId != null) await AlarmService.cancelAlarm(taskId);
        } else if (payload.startsWith('red_notice_')) {
          final taskId = int.tryParse(payload.replaceFirst('red_notice_', ''));
          if (taskId != null) await AlarmService.cancelRedTaskNotification(taskId);
        } else if (payload.startsWith('habit_alarm_')) {
          final habitId = payload.replaceFirst('habit_alarm_', '');
          final now = AlarmService.clock();
          await AlarmService.cancelHabitAlarmForDay(
            habitId,
            DateTime(now.year, now.month, now.day),
          );
        }
      } catch (e) {
        debugPrint('Background dismiss cancel warning: $e');
      }
    }
    return;
  }

  if (payload == null) return;
  if (actionId != 'action_complete_task' && actionId != 'action_snooze_task') {
    return;
  }

  await handleNotificationAction(
    actionId: actionId!,
    payload: payload,
    notificationId: response.id,
  );
}

Future<void> _notifActionQueue = Future<void>.value();

/// Processa ações inline (`action_complete_task` e `action_snooze_task`) de forma
/// serializada (evita corrida de `Isar.open`/`close` no isolate background persistente).
Future<bool> handleNotificationAction({
  required String actionId,
  required String payload,
  int? notificationId,
  Isar? isarOverride,
  DateTime Function()? clock,
}) {
  final prev = _notifActionQueue;
  final current = prev.catchError((_) {}).then(
        (_) => _handleNotificationActionImpl(
          actionId: actionId,
          payload: payload,
          notificationId: notificationId,
          isarOverride: isarOverride,
          clock: clock,
        ),
      );
  _notifActionQueue = current.then((_) {}, onError: (_) {});
  return current;
}

Future<bool> _handleNotificationActionImpl({
  required String actionId,
  required String payload,
  int? notificationId,
  Isar? isarOverride,
  DateTime Function()? clock,
}) async {
  Isar? isar = isarOverride ?? Isar.getInstance('tasktasker_db');
  bool openedHere = false;
  try {
    if (isar == null) {
      final dir = await getApplicationDocumentsDirectory();
      isar = await Isar.open(
        [
          BlueHabitSchema,
          CalendarImportRecordSchema,
          RoutineSchema,
          RoutineDaySchema,
          TaskSchema,
          UserProfileSchema,
          XPEventSchema,
        ],
        directory: dir.path,
        name: 'tasktasker_db',
      );
      openedHere = true;
      try {
        await AlarmService.initialize();
      } catch (e) {
        debugPrint('Background AlarmService init failed: $e');
      }
    }

    if (notificationId != null) {
      try {
        await NotificationService.instance.plugin.cancel(id: notificationId);
      } catch (_) {}
    }

    final routineService = RoutineService(isar, clock: clock);
    final profile = await isar.userProfiles.get(1);
    final soundEnabled = profile?.alarmSoundEnabled ?? true;
    final snoozeMinutes = profile?.defaultSnoozeMinutes ?? 15;

    final isRedNotice = payload.startsWith('red_notice_');
    Task? task;
    if (payload.startsWith('complete_task_') || isRedNotice) {
      final rawId = isRedNotice
          ? payload.replaceFirst('red_notice_', '')
          : payload.replaceFirst('complete_task_', '');
      final taskId = int.tryParse(rawId);
      if (taskId != null) task = await isar.tasks.get(taskId);
    } else if (payload.startsWith('habit_alarm_')) {
      final habitId = payload.replaceFirst('habit_alarm_', '');
      if (actionId == 'action_complete_task') {
        task = await routineService.resolveHabitTaskForToday(habitId, createIfMissing: false);
        if (task == null) {
          await routineService.markHabitCompletedEarly(habitId);
          notifyMainIsolateDataChanged();
          return true;
        }
      } else if (actionId == 'action_snooze_task') {
        final habit = await isar.blueHabits.filter().habitIdEqualTo(habitId).findFirst();
        if (habit != null) {
          final snoozeAt = (clock ?? DateTime.now)().add(Duration(minutes: snoozeMinutes));
          final effectiveSnoozeSound = QuietHoursHelper.effectiveSound(
            profile: profile,
            at: snoozeAt,
            isCritical: habit.alarmFullScreen,
            baseSoundEnabled: soundEnabled,
          );
          await AlarmService.scheduleHabitSnooze(
            habitId: habitId,
            text: habit.text,
            minutes: snoozeMinutes,
            soundEnabled: effectiveSnoozeSound,
            fullScreen: habit.alarmFullScreen,
          );
          return true;
        }
      }
    }

    if (task == null) return false;

    if (actionId == 'action_complete_task') {
      await routineService.completeTask(task.id);
      notifyMainIsolateDataChanged();
      return true;
    } else if (actionId == 'action_snooze_task') {
      if (isRedNotice) {
        // Adiar o aviso das 8h de tarefa vermelha NÃO apaga o alarme individual posterior!
        await AlarmService.cancelRedTaskNotification(task.id);
      } else {
        await AlarmService.cancelAlarmSlotsOnly(task.id);
      }
      final snoozeAt = (clock ?? DateTime.now)().add(Duration(minutes: snoozeMinutes));
      final effectiveSnoozeSound = QuietHoursHelper.effectiveSound(
        profile: profile,
        at: snoozeAt,
        isCritical: task.color == TaskColor.red || task.alarmFullScreen,
        baseSoundEnabled: soundEnabled,
      );
      await AlarmService.scheduleSnooze(
        task,
        snoozeMinutes,
        soundEnabled: effectiveSnoozeSound,
        payload: isRedNotice ? 'complete_task_${task.id}' : payload,
      );
      return true;
    }
    return false;
  } catch (e) {
    debugPrint('Error in handleNotificationAction: $e');
    return false;
  } finally {
    if (openedHere) {
      await isar?.close();
    }
  }
}

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    Isar? isar;
    try {
      try {
        WidgetsFlutterBinding.ensureInitialized();
        DartPluginRegistrant.ensureInitialized();
      } catch (_) {}

      final notifService = NotificationService.instance;
      await notifService.initializeForBackground();

      final dir = await getApplicationDocumentsDirectory();
      isar = await Isar.open(
        [
          BlueHabitSchema,
          CalendarImportRecordSchema,
          RoutineSchema,
          RoutineDaySchema,
          TaskSchema,
          UserProfileSchema,
          XPEventSchema,
        ],
        directory: dir.path,
        name: 'tasktasker_db',
      );

      final profile = await isar.userProfiles.get(1);

      // Sincroniza agenda e reconcilia alarmes em background protegidos pelos
      // lockfiles cross-isolate (funciona mesmo quando o app está minimizado em recentes).
      try {
        await AlarmService.initialize();
        final syncReport = await CalendarSyncDelegate.sync(isar);
        if (syncReport.hasAnyChange) {
          notifyMainIsolateDataChanged();
        } else {
          await AlarmReconciler.reconcile(isar);
        }
      } catch (e) {
        debugPrint('Background CalendarSync/AlarmReconciler warning: $e');
      }

      // N-15: tratar weekly_summary_task ANTES do early-return de !notifEnabled
      // para nunca quebrar definitivamente a cadeia semanal ao silenciar notificações.
      if (task == "weekly_summary_task") {
        if (profile == null || profile.notifEnabled) {
          await notifService.showWeeklySummaryNotification();
        }
        final delay = calculateDelayUntilNextMonday9AM(DateTime.now());
        await Workmanager().registerOneOffTask(
          "tasktasker_weekly_summary_task",
          "weekly_summary_task",
          initialDelay: delay,
          existingWorkPolicy: ExistingWorkPolicy.replace,
        );
        return true;
      }

      if (profile != null && !profile.notifEnabled) {
        return true;
      }

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final todayEnd = DateTime(today.year, today.month, today.day, 23, 59, 59, 999);

      if (QuietHoursHelper.isHourInQuietHours(profile, now.hour)) {
        return true;
      }

      final routine = await isar.routines
          .filter()
          .dateBetween(today, todayEnd)
          .findFirst();
      // TT-06: lembrete periódico só dispara se a rotina foi iniciada pelo usuário.
      if (routine != null && routine.lifecycleState == RoutineLifecycleState.started) {
        await routine.days.load();

        int totalRemaining = 0;
        int urgentCount = 0;
        final List<String> activeTaskTexts = [];
        TaskColor dominantColor = TaskColor.standard;

        for (final day in routine.days) {
          // N-06: "Para Amanhã" nunca entra no restante/urgentes de hoje.
          if (day.division == DivisionType.tomorrow) continue;
          await day.tasks.load();
          for (final t in day.tasks) {
            if (t.status != TaskStatus.completed && t.archivedAt == null) {
              totalRemaining++;
              if (t.color == TaskColor.red) {
                urgentCount++;
                dominantColor = TaskColor.red;
              } else if (t.color == TaskColor.yellow) {
                if (dominantColor != TaskColor.red) {
                  dominantColor = TaskColor.yellow;
                }
              } else if (t.color == TaskColor.blue) {
                if (dominantColor != TaskColor.red && dominantColor != TaskColor.yellow) {
                  dominantColor = TaskColor.blue;
                }
              }

              if (activeTaskTexts.length < 3) {
                activeTaskTexts.add('• ${t.text}');
              }
            }
          }
        }

        if (totalRemaining > 0) {
          final Color ledColor = switch (dominantColor) {
            TaskColor.red => const Color(0xFFFF3B30),
            TaskColor.yellow => const Color(0xFFFFCC00),
            TaskColor.blue || TaskColor.standard => const Color(0xFF007AFF),
          };

          final String periodStr = (now.hour >= 6 && now.hour < 12)
              ? 'manhã'
              : (now.hour >= 12 && now.hour < 18)
                  ? 'tarde'
                  : 'noite';

          final title = 'Como está sua rotina nesta $periodStr?';
          final summary = urgentCount == 0
              ? '$totalRemaining tasks restantes'
              : '$totalRemaining tasks restantes • $urgentCount urgentes';

          await notifService.showRichDailyNotification(
            id: 5000 + now.hour,
            title: title,
            summary: summary,
            lines: activeTaskTexts,
            ledColor: ledColor,
            payload: 'open_today_routine',
          );
        }
      }
    } catch (e) {
      debugPrint('Error in background task: $e');
    } finally {
      if (isar != null && isar.isOpen) {
        await isar.close();
      }
    }
    return true;
  });
}

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();
  
  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
  FlutterLocalNotificationsPlugin get plugin => _flutterLocalNotificationsPlugin;
  bool _initialized = false;
  
  Future<void> initializeForBackground() async {
    if (_initialized || kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) return;

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
        
    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
    );
    
    await _flutterLocalNotificationsPlugin.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: (response) {
        _handleForegroundNotificationResponse(response);
      },
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );

    // Configurar Canais Separados (Android)
    final androidPlugin = _flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
            
    if (androidPlugin != null) {
      const List<AndroidNotificationChannel> channels = [
        AndroidNotificationChannel(
          'tasktasker_routine',
          'Lembretes de Rotina',
          description: 'Notificações diárias sobre sua rotina',
          importance: Importance.high,
          playSound: true,
        ),
        AndroidNotificationChannel(
          'task_red_alert',
          '🔴 Compromisso Urgente',
          description: 'Notificações para tarefas vermelhas inadiáveis',
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
        ),
        AndroidNotificationChannel(
          'weekly_summary',
          '📊 Resumo Semanal',
          description: 'Recapitulação semanal do seu desempenho',
          importance: Importance.defaultImportance,
          playSound: false,
        ),
      ];

      for (final channel in [...channels, ...AlarmService.alarmChannels]) {
        await androidPlugin.createNotificationChannel(channel);
      }
    }

    _initialized = true;
  }

  /// Solicita permissões de notificação no Android e iOS
  Future<bool> requestPermissions() async {
    if (kIsWeb) return false;
    
    bool granted = false;
    if (Platform.isAndroid) {
      final android = _flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      final notifGranted = await android?.requestNotificationsPermission() ?? false;
      final exactAlarmGranted = await android?.requestExactAlarmsPermission() ?? false;
      granted = notifGranted && exactAlarmGranted;
    } else if (Platform.isIOS) {
      final ios = _flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>();
      granted = await ios?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }
    return granted;
  }

  /// P3: Handler para respostas de notificações em foreground.
  /// - Botão inline 'action_complete_task' → delega para [notificationTapBackground]
  ///   (que reutiliza a instância Isar já aberta no isolate principal)
  /// - Toque genérico (sem actionId) → sinaliza [pendingPayloadNotifier] para navegação
  void _handleForegroundNotificationResponse(NotificationResponse response) {
    if (response.actionId == 'action_complete_task' ||
        response.actionId == 'action_snooze_task' ||
        response.actionId == 'action_dismiss_alarm') {
      notificationTapBackground(response);
      return;
    }

    final payload = response.payload;
    if (payload != null &&
        (payload.startsWith('complete_task_') ||
            payload.startsWith('red_notice_') ||
            payload.startsWith('habit_alarm_') ||
            payload == 'open_today_routine' ||
            payload == 'open_daily_review')) {
      pendingPayloadNotifier.value = payload;
    }
  }

  /// P3: Payload da notificação que abriu o app (cold start), se houver.
  Future<String?> checkLaunchNotification() async {
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) return null;
    final details = await _flutterLocalNotificationsPlugin.getNotificationAppLaunchDetails();
    if (details?.didNotificationLaunchApp == true && details?.notificationResponse?.payload != null) {
      final payload = details!.notificationResponse!.payload!;
      if (payload.startsWith('complete_task_') ||
          payload.startsWith('red_notice_') ||
          payload.startsWith('habit_alarm_') ||
          payload == 'open_today_routine' ||
          payload == 'open_daily_review') {
        return payload;
      }
    }
    return null;
  }

  Future<void> initialize() async {
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) return;
    // AVISO-01: verificar _initialized ANTES de initializeForBackground (que também o seta)
    // para evitar que Workmanager seja ignorado em chamadas subsequentes.
    final wasAlreadyInitialized = _initialized;
    if (!wasAlreadyInitialized) {
      await initializeForBackground();
      await Workmanager().initialize(callbackDispatcher);
    }

    final isar = IsarService.instance;
    final profile = await isar.userProfiles.get(1);
    final hours = profile?.notificationFrequencyHours ?? 6;

    await updatePeriodicChecks(hours);
    if (!wasAlreadyInitialized) {
      await _scheduleWeeklySummaryTask();
    }
  }
  
  Future<void> updatePeriodicChecks(int hours) async {
    await Workmanager().registerPeriodicTask(
      "tasktasker_daily_checks",
      "check_routines_and_notify",
      frequency: Duration(hours: hours),
      // Sem 'update' a política padrão (keep) ignora a nova frequência
      existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
      constraints: Constraints(
        requiresBatteryNotLow: true,
      ),
    );
  }

  Future<void> _scheduleWeeklySummaryTask() async {
    final now = DateTime.now();
    final delay = calculateDelayUntilNextMonday9AM(now);
    // N-15: ExistingWorkPolicy.replace garante agenda sempre alinhada à próxima segunda 9h
    await Workmanager().registerOneOffTask(
      "tasktasker_weekly_summary_task",
      "weekly_summary_task",
      initialDelay: delay,
      existingWorkPolicy: ExistingWorkPolicy.replace,
    );
  }

  Future<void> showWeeklySummaryNotification() async {
    if (!_initialized) return;

    const androidPlatformChannelSpecifics = AndroidNotificationDetails(
      'weekly_summary',
      '📊 Resumo Semanal',
      channelDescription: 'Recapitulação semanal do seu desempenho',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      icon: '@mipmap/ic_launcher',
    );

    const platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
    );

    await _flutterLocalNotificationsPlugin.show(
      id: 888,
      title: '📊 Resumo Semanal Disponível!',
      body: 'Seu resumo da semana passada está pronto. Veja o que você conquistou! 🐸',
      notificationDetails: platformChannelSpecifics,
    );
  }

  /// Exibe uma notificação de teste imediata (usada pelo botão "Testar Notificação"
  /// nas Configurações). Usa o canal [tasktasker_routine] já registrado formalmente.
  Future<void> showTestNotification({required int id, required String title, required String body}) async {
    if (!_initialized) {
      await initializeForBackground();
    }
    // Permissões são solicitadas no fluxo dedicado (PermissionService);
    // pedir aqui abria o diálogo do sistema a cada aviso automático.

    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'tasktasker_routine',
      'Lembretes de Rotina',
      channelDescription: 'Notificações diárias sobre sua rotina',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );
    const NotificationDetails platformChannelSpecifics =
        NotificationDetails(android: androidPlatformChannelSpecifics);

    await _flutterLocalNotificationsPlugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: platformChannelSpecifics,
    );
  }

  void ensureWeeklySummaryScheduled() {
    _scheduleWeeklySummaryTask();
  }

  Future<void> showRichDailyNotification({
    required int id,
    required String title,
    required String summary,
    required List<String> lines,
    required Color ledColor,
    String? payload,
  }) async {
    if (!_initialized) return;

    final inboxStyle = InboxStyleInformation(
      lines,
      contentTitle: title,
      summaryText: summary,
    );

    final androidPlatformChannelSpecifics = AndroidNotificationDetails(
      'tasktasker_routine',
      'Lembretes de Rotina',
      channelDescription: 'Notificações diárias sobre sua rotina',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      color: ledColor,
      enableLights: true,
      ledColor: ledColor,
      ledOnMs: 1000,
      ledOffMs: 500,
      styleInformation: inboxStyle,
    );

    final platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
    );

    await _flutterLocalNotificationsPlugin.show(
      id: id,
      title: title,
      body: summary,
      notificationDetails: platformChannelSpecifics,
      payload: payload,
    );
  }
}

Duration calculateDelayUntilNextMonday9AM(DateTime now) {
  int daysUntilNextMonday = (DateTime.monday - now.weekday) % 7;
  if (daysUntilNextMonday == 0 && now.hour >= 9) {
    daysUntilNextMonday = 7;
  }

  final nextMonday = DateTime(now.year, now.month, now.day + daysUntilNextMonday);
  var targetTime = DateTime(nextMonday.year, nextMonday.month, nextMonday.day, 9, 0);
  var diff = targetTime.difference(now);
  // Evita disparo duplo se WorkManager acordar poucos minutos/segundos antes das 09:00
  if (diff < const Duration(hours: 1)) {
    targetTime = DateTime(nextMonday.year, nextMonday.month, nextMonday.day + 7, 9, 0);
    diff = targetTime.difference(now);
  }
  return diff;
}
