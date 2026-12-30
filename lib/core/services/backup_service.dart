import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../shared/models/blue_habit.dart';
import '../../shared/models/calendar_import_record.dart';
import '../../shared/models/enums.dart';
import '../../shared/models/mini_task.dart';
import '../../shared/models/routine.dart';
import '../../shared/models/routine_day.dart';
import '../../shared/models/subtask.dart';
import '../../shared/models/task.dart';
import '../../shared/models/user_profile.dart';
import '../../shared/models/xp_event.dart';
import '../database/migration_service.dart';
import 'alarm_reconciler.dart';
import 'alarm_service.dart';
import 'image_service.dart';

enum BackupOperationStatus { success, cancelled, error }

class BackupOperationResult {
  final BackupOperationStatus status;
  final String message;
  final int attachmentsRestored;
  final int missingAttachmentsCleared;

  const BackupOperationResult({
    required this.status,
    required this.message,
    this.attachmentsRestored = 0,
    this.missingAttachmentsCleared = 0,
  });

  bool get isSuccess => status == BackupOperationStatus.success;
}

class _ParsedBackupPayload {
  final UserProfile? userProfile;
  final bool hasBlueHabitsField;
  final List<BlueHabit> blueHabits;
  final List<CalendarImportRecord> calendarImportRecords;
  final List<Task> tasks;
  final List<RoutineDay> days;
  final List<Routine> routines;
  final List<XPEvent> xpEvents;
  final Map<int, List<int>> dayTaskLinks;
  final Map<int, List<int>> routineDayLinks;
  final Map<String, dynamic>? mascotSettings;

  const _ParsedBackupPayload({
    required this.userProfile,
    required this.hasBlueHabitsField,
    required this.blueHabits,
    this.calendarImportRecords = const [],
    required this.tasks,
    required this.days,
    required this.routines,
    required this.xpEvents,
    required this.dayTaskLinks,
    required this.routineDayLinks,
    this.mascotSettings,
  });
}

class BackupService {
  static const int currentBackupDataVersion = 6;
  static const String completeBackupFormat = 'tasktasker.backup.zip';
  static const int completeBackupFormatVersion = 1;
  static const String _attachmentsPrefix = 'attachments/';
  static const int _maxBackupJsonBytes = 25 * 1024 * 1024;
  static const int _maxAttachmentBytes = 10 * 1024 * 1024;
  static const int _maxTotalUncompressedBytes = 100 * 1024 * 1024;

  final Isar isar;
  BackupService(this.isar);

  /// Callback opcional usado pela UI/Riverpod para exportar ou restaurar
  /// preferências do mascote (V3 Ciclo 2 persistirá no UserProfile / SharedPreferences).
  static Map<String, dynamic> Function()? mascotSettingsExporter;
  static Future<void> Function(Map<String, dynamic> settings)? mascotSettingsImporter;

  // ── Serialization ──────────────────────────────────────────────────────────

  Map<String, dynamic> _taskToJson(Task task) {
    return {
      'id': task.id,
      'text': task.text,
      'createdAt': task.createdAt.toIso8601String(),
      'sortOrder': task.sortOrder,
      'color': task.color.name,
      'status': task.status.name,
      'scheduledDate': task.scheduledDate?.toIso8601String(),
      'completedOnDate': task.completedOnDate?.toIso8601String(),
      'imageFileName': task.imageFileName,
      'frequency': task.frequency.name,
      'frequencyDays': task.frequencyDays,
      'lastAppearedDate': task.lastAppearedDate?.toIso8601String(),
      'alarmTime': task.alarmTime?.toIso8601String(),
      'alarmRepeat': task.alarmRepeat,
      'alarmFullScreen': task.alarmFullScreen,
      'focusCount': task.focusCount,
      'hasImage': task.hasImage,
      'hasSubtasks': task.hasSubtasks,
      'habitId': task.habitId,
      'cadenceAnchor': task.cadenceAnchor?.toIso8601String(),
      'isRecurrenceActive': task.isRecurrenceActive,
      'recurrenceEndDate': task.recurrenceEndDate?.toIso8601String(),
      'isWeekendTask': task.isWeekendTask,
      'weekendOriginId': task.weekendOriginId,
      'rootId': task.rootId,
      'occurrenceDate': task.occurrenceDate?.toIso8601String(),
      'plannedDate': task.plannedDate?.toIso8601String(),
      'dueDate': task.dueDate?.toIso8601String(),
      'completedAt': task.completedAt?.toIso8601String(),
      'archivedAt': task.archivedAt?.toIso8601String(),
      'isInboxTask': task.isInboxTask,
      'alarmIndependent': task.alarmIndependent,
      'version': task.version,
      'subtasks': task.subtasks.map(_subtaskToJson).toList(),
    };
  }

  Map<String, dynamic> _subtaskToJson(Subtask sub) {
    return {
      'text': sub.text,
      'createdAt': sub.createdAt.toIso8601String(),
      'isCompleted': sub.isCompleted,
      'completedAt': sub.completedAt?.toIso8601String(),
      'sortOrder': sub.sortOrder,
      'miniTasks': sub.miniTasks.map(_miniTaskToJson).toList(),
    };
  }

  Map<String, dynamic> _miniTaskToJson(MiniTask mini) {
    return {
      'text': mini.text,
      'isCompleted': mini.isCompleted,
      'completedAt': mini.completedAt?.toIso8601String(),
      'sortOrder': mini.sortOrder,
    };
  }

  Map<String, dynamic> _routineDayToJson(RoutineDay day) {
    return {
      'id': day.id,
      'division': day.division.name,
      'customName': day.customName,
      'taskIds': day.tasks.map((t) => t.id).toList(),
    };
  }

  Map<String, dynamic> _routineToJson(Routine r) {
    return {
      'id': r.id,
      'name': r.name,
      'date': r.date.toIso8601String(),
      'createdAt': r.createdAt.toIso8601String(),
      'lifecycleState': r.lifecycleState.name,
      'autoPrepared': r.autoPrepared,
      'dayIds': r.days.map((d) => d.id).toList(),
    };
  }

  Map<String, dynamic> _userProfileToJson(UserProfile p) {
    return {
      'id': p.id,
      'routineName': p.routineName,
      'totalXP': p.totalXP,
      'currentLevel': p.currentLevel,
      'streakDays': p.streakDays,
      'streakRecord': p.streakRecord,
      'lastOpenedDate': p.lastOpenedDate?.toIso8601String(),
      'lastRoutineDate': p.lastRoutineDate?.toIso8601String(),
      'lastWeekendInjection': p.lastWeekendInjection?.toIso8601String(),
      'divisionMorningName': p.divisionMorningName,
      'divisionAfternoonName': p.divisionAfternoonName,
      'divisionNightName': p.divisionNightName,
      'divisionTomorrowName': p.divisionTomorrowName,
      'notifMorningOffsetMin': p.notifMorningOffsetMin,
      'notifAfternoonOffsetMin': p.notifAfternoonOffsetMin,
      'notifNightOffsetMin': p.notifNightOffsetMin,
      'notificationFrequencyHours': p.notificationFrequencyHours,
      'appTheme': p.appTheme.name,
      'notifEnabled': p.notifEnabled,
      'alarmSoundEnabled': p.alarmSoundEnabled,
      'brightnessOverride': p.brightnessOverride,
      'useBrightnessOverride': p.useBrightnessOverride,
      'planningReminderEnabled': p.planningReminderEnabled,
      'planningReminderHour': p.planningReminderHour,
      'planningReminderMinute': p.planningReminderMinute,
      'planningReminderDays': p.planningReminderDays,
      'planningReminderSound': p.planningReminderSound,
      'eveningReviewEnabled': p.eveningReviewEnabled,
      'eveningReviewHour': p.eveningReviewHour,
      'eveningReviewMinute': p.eveningReviewMinute,
      'quietHoursEnabled': p.quietHoursEnabled,
      'quietHoursStartHour': p.quietHoursStartHour,
      'quietHoursEndHour': p.quietHoursEndHour,
      'defaultSnoozeMinutes': p.defaultSnoozeMinutes,
      'mascotMotionModeIndex': p.mascotMotionModeIndex,
      'mascotTouchEnabled': p.mascotTouchEnabled,
      'mascotSpontaneityIndex': p.mascotSpontaneityIndex,
      'calendarBridgeEnabled': p.calendarBridgeEnabled,
      'linkedCalendarId': p.linkedCalendarId,
      'linkedCalendarName': p.linkedCalendarName,
      'linkedCalendarAccount': p.linkedCalendarAccount,
      'linkedCalendarAccountType': p.linkedCalendarAccountType,
      'linkedCalendarOwnerAccount': p.linkedCalendarOwnerAccount,
      'lastCalendarSyncAt': p.lastCalendarSyncAt?.toIso8601String(),
      'schemaVersion': p.schemaVersion,
    };
  }

  Map<String, dynamic> _xpEventToJson(XPEvent e) {
    return {
      'id': e.id,
      'earnedAt': e.earnedAt.toIso8601String(),
      'amount': e.amount,
      'description': e.description,
    };
  }

  Map<String, dynamic> _blueHabitToJson(BlueHabit h) {
    return {
      'id': h.id,
      'habitId': h.habitId,
      'text': h.text,
      'frequency': h.frequency.name,
      'frequencyDays': h.frequencyDays,
      'targetDivision': h.targetDivision.name,
      'alarmTime': h.alarmTime?.toIso8601String(),
      'alarmRepeat': h.alarmRepeat,
      'alarmFullScreen': h.alarmFullScreen,
      'isActive': h.isActive,
      'recurrenceEndDate': h.recurrenceEndDate?.toIso8601String(),
      'cadenceAnchor': h.cadenceAnchor?.toIso8601String(),
      'lastCompletedDate': h.lastCompletedDate?.toIso8601String(),
      'createdAt': h.createdAt.toIso8601String(),
      'updatedAt': h.updatedAt.toIso8601String(),
    };
  }

  Map<String, dynamic> _calendarImportRecordToJson(CalendarImportRecord r) {
    return {
      'id': r.id,
      'externalKey': r.externalKey,
      'calendarId': r.calendarId,
      'contentFingerprint': r.contentFingerprint,
      'linkedRootId': r.linkedRootId,
      'linkedHabitId': r.linkedHabitId,
      'locallyModified': r.locallyModified,
      'userDeleted': r.userDeleted,
      'deferredUntilDate': r.deferredUntilDate?.toIso8601String(),
      'deferredPayloadJson': r.deferredPayloadJson,
      'importedAt': r.importedAt.toIso8601String(),
      'updatedAt': r.updatedAt.toIso8601String(),
    };
  }

  // ── Safe Deserialization Helpers ───────────────────────────────────────────

  T _enumByNameSafe<T extends Enum>(List<T> values, Object? raw, T fallback) {
    if (raw is! String) return fallback;
    for (final v in values) {
      if (v.name == raw) return v;
    }
    return fallback;
  }

  Task _taskFromJson(Map<String, dynamic> json) {
    final rawImage = json['imageFileName'] as String?;
    final safeImage = (rawImage != null && ImageService.isSafeFileName(rawImage)) ? rawImage : null;

    final task = Task()
      ..id = json['id'] as int
      ..text = json['text'] as String
      ..createdAt = DateTime.parse(json['createdAt'] as String)
      ..sortOrder = (json['sortOrder'] as num?)?.toInt() ?? 0
      ..color = _enumByNameSafe(TaskColor.values, json['color'], TaskColor.standard)
      ..status = _enumByNameSafe(TaskStatus.values, json['status'], TaskStatus.active)
      ..scheduledDate = json['scheduledDate'] != null ? DateTime.parse(json['scheduledDate'] as String) : null
      ..completedOnDate = json['completedOnDate'] != null ? DateTime.parse(json['completedOnDate'] as String) : null
      ..imageFileName = safeImage
      ..frequency = _enumByNameSafe(FrequencyType.values, json['frequency'], FrequencyType.daily)
      ..frequencyDays = ((json['frequencyDays'] as List?) ?? const []).cast<int>()
      ..lastAppearedDate = json['lastAppearedDate'] != null ? DateTime.parse(json['lastAppearedDate'] as String) : null
      ..alarmTime = json['alarmTime'] != null ? DateTime.parse(json['alarmTime'] as String) : null
      ..alarmRepeat = json['alarmRepeat'] as bool? ?? false
      ..alarmFullScreen = json['alarmFullScreen'] as bool? ?? false
      ..focusCount = (json['focusCount'] as num?)?.toInt() ?? 0
      ..hasImage = safeImage != null && (json['hasImage'] as bool? ?? false)
      ..hasSubtasks = json['hasSubtasks'] as bool? ?? false
      ..habitId = json['habitId'] as String?
      ..cadenceAnchor = json['cadenceAnchor'] != null ? DateTime.parse(json['cadenceAnchor'] as String) : null
      ..isRecurrenceActive = json['isRecurrenceActive'] as bool? ?? true
      ..recurrenceEndDate = json['recurrenceEndDate'] != null ? DateTime.parse(json['recurrenceEndDate'] as String) : null
      ..isWeekendTask = json['isWeekendTask'] as bool? ?? false
      ..weekendOriginId = (json['weekendOriginId'] as num?)?.toInt()
      ..rootId = json['rootId'] as String?
      ..occurrenceDate = json['occurrenceDate'] != null ? DateTime.parse(json['occurrenceDate'] as String) : null
      ..plannedDate = json['plannedDate'] != null ? DateTime.parse(json['plannedDate'] as String) : null
      ..dueDate = json['dueDate'] != null ? DateTime.parse(json['dueDate'] as String) : null
      ..completedAt = json['completedAt'] != null ? DateTime.parse(json['completedAt'] as String) : null
      ..archivedAt = json['archivedAt'] != null ? DateTime.parse(json['archivedAt'] as String) : null
      ..isInboxTask = json['isInboxTask'] as bool? ?? false
      ..alarmIndependent = json['alarmIndependent'] as bool? ?? false
      ..version = (json['version'] as num?)?.toInt() ?? 1;

    if (json['subtasks'] != null) {
      task.subtasks = (json['subtasks'] as List)
          .map((s) => _subtaskFromJson(s as Map<String, dynamic>))
          .toList();
    }
    return task;
  }

  Subtask _subtaskFromJson(Map<String, dynamic> json) {
    final sub = Subtask()
      ..text = json['text'] as String
      ..createdAt = json['createdAt'] != null ? DateTime.parse(json['createdAt'] as String) : DateTime.now()
      ..isCompleted = json['isCompleted'] as bool? ?? false
      ..completedAt = json['completedAt'] != null ? DateTime.parse(json['completedAt'] as String) : null
      ..sortOrder = (json['sortOrder'] as num?)?.toInt() ?? 0;

    if (json['miniTasks'] != null) {
      sub.miniTasks = (json['miniTasks'] as List)
          .map((m) => _miniTaskFromJson(m as Map<String, dynamic>))
          .toList();
    }
    return sub;
  }

  MiniTask _miniTaskFromJson(Map<String, dynamic> json) {
    return MiniTask()
      ..text = json['text'] as String
      ..isCompleted = json['isCompleted'] as bool? ?? false
      ..completedAt = json['completedAt'] != null ? DateTime.parse(json['completedAt'] as String) : null
      ..sortOrder = (json['sortOrder'] as num?)?.toInt() ?? 0;
  }

  RoutineDay _routineDayFromJson(Map<String, dynamic> json) {
    return RoutineDay()
      ..id = json['id'] as int
      ..division = _enumByNameSafe(DivisionType.values, json['division'], DivisionType.morning)
      ..customName = json['customName'] as String? ?? 'Divisão';
  }

  Routine _routineFromJson(Map<String, dynamic> json) {
    return Routine()
      ..id = json['id'] as int
      ..name = json['name'] as String? ?? 'Minha Rotina'
      ..date = DateTime.parse(json['date'] as String)
      ..createdAt = json['createdAt'] != null ? DateTime.parse(json['createdAt'] as String) : DateTime.parse(json['date'] as String)
      ..lifecycleState = _enumByNameSafe(
        RoutineLifecycleState.values,
        json['lifecycleState'],
        RoutineLifecycleState.started,
      )
      ..autoPrepared = json['autoPrepared'] as bool? ?? false;
  }

  UserProfile _userProfileFromJson(Map<String, dynamic> json) {
    int clampInt(Object? raw, int fallback, int min, int max) {
      final v = (raw as num?)?.toInt() ?? fallback;
      if (v < min) return min;
      if (v > max) return max;
      return v;
    }

    return UserProfile()
      ..id = 1
      ..routineName = json['routineName'] as String? ?? 'Minha Rotina'
      ..totalXP = clampInt(json['totalXP'], 0, 0, 100000000)
      ..currentLevel = clampInt(json['currentLevel'], 1, 1, 10000)
      ..streakDays = clampInt(json['streakDays'], 0, 0, 100000)
      ..streakRecord = clampInt(json['streakRecord'], 0, 0, 100000)
      ..lastOpenedDate = json['lastOpenedDate'] != null ? DateTime.parse(json['lastOpenedDate'] as String) : null
      ..lastRoutineDate = json['lastRoutineDate'] != null ? DateTime.parse(json['lastRoutineDate'] as String) : null
      ..lastWeekendInjection = json['lastWeekendInjection'] != null ? DateTime.parse(json['lastWeekendInjection'] as String) : null
      ..divisionMorningName = json['divisionMorningName'] as String? ?? 'Manhã'
      ..divisionAfternoonName = json['divisionAfternoonName'] as String? ?? 'Tarde'
      ..divisionNightName = json['divisionNightName'] as String? ?? 'Noite'
      ..divisionTomorrowName = json['divisionTomorrowName'] as String? ?? 'Para Amanhã'
      ..notifMorningOffsetMin = clampInt(json['notifMorningOffsetMin'], 0, -120, 120)
      ..notifAfternoonOffsetMin = clampInt(json['notifAfternoonOffsetMin'], 0, -120, 120)
      ..notifNightOffsetMin = clampInt(json['notifNightOffsetMin'], 0, -120, 120)
      ..notificationFrequencyHours = clampInt(json['notificationFrequencyHours'], 6, 1, 24)
      ..appTheme = _enumByNameSafe(AppThemeType.values, json['appTheme'], AppThemeType.cyberpunkDark)
      ..notifEnabled = json['notifEnabled'] as bool? ?? true
      ..alarmSoundEnabled = json['alarmSoundEnabled'] as bool? ?? true
      ..brightnessOverride = json['brightnessOverride'] as bool? ?? false
      ..useBrightnessOverride = json['useBrightnessOverride'] as bool? ?? false
      ..planningReminderEnabled = json['planningReminderEnabled'] as bool? ?? true
      ..planningReminderHour = clampInt(json['planningReminderHour'], 8, 0, 23)
      ..planningReminderMinute = clampInt(json['planningReminderMinute'], 0, 0, 59)
      ..planningReminderDays = ((json['planningReminderDays'] as List?)?.cast<int>() ?? [1, 2, 3, 4, 5, 6, 7])
          .where((d) => d >= 1 && d <= 7)
          .toSet()
          .toList()
      ..planningReminderSound = json['planningReminderSound'] as bool? ?? true
      ..eveningReviewEnabled = json['eveningReviewEnabled'] as bool? ?? false
      ..eveningReviewHour = clampInt(json['eveningReviewHour'], 21, 0, 23)
      ..eveningReviewMinute = clampInt(json['eveningReviewMinute'], 0, 0, 59)
      ..quietHoursEnabled = json['quietHoursEnabled'] as bool? ?? false
      ..quietHoursStartHour = clampInt(json['quietHoursStartHour'], 22, 0, 23)
      ..quietHoursEndHour = clampInt(json['quietHoursEndHour'], 7, 0, 23)
      ..defaultSnoozeMinutes = clampInt(json['defaultSnoozeMinutes'], 15, 1, 120)
      ..mascotMotionModeIndex = clampInt(json['mascotMotionModeIndex'], 0, 0, 2)
      ..mascotTouchEnabled = json['mascotTouchEnabled'] as bool? ?? true
      ..mascotSpontaneityIndex = clampInt(json['mascotSpontaneityIndex'], 1, 0, 2)
      ..calendarBridgeEnabled = json['calendarBridgeEnabled'] as bool? ?? false
      ..linkedCalendarId = json['linkedCalendarId'] as String?
      ..linkedCalendarName = json['linkedCalendarName'] as String?
      ..linkedCalendarAccount = json['linkedCalendarAccount'] as String?
      ..linkedCalendarAccountType = json['linkedCalendarAccountType'] as String?
      ..linkedCalendarOwnerAccount = json['linkedCalendarOwnerAccount'] as String?
      ..lastCalendarSyncAt = json['lastCalendarSyncAt'] != null
          ? DateTime.parse(json['lastCalendarSyncAt'] as String)
          : null
      ..schemaVersion = clampInt(json['schemaVersion'], 1, 1, 100);
  }

  XPEvent _xpEventFromJson(Map<String, dynamic> json) {
    return XPEvent()
      ..id = json['id'] as int
      ..earnedAt = DateTime.parse(json['earnedAt'] as String)
      ..amount = (json['amount'] as num?)?.toInt() ?? 0
      ..description = json['description'] as String? ?? '';
  }

  BlueHabit _blueHabitFromJson(Map<String, dynamic> json) {
    return BlueHabit()
      ..id = (json['id'] as num?)?.toInt() ?? Isar.autoIncrement
      ..habitId = json['habitId'] as String
      ..text = json['text'] as String
      ..frequency = _enumByNameSafe(FrequencyType.values, json['frequency'], FrequencyType.daily)
      ..frequencyDays = (json['frequencyDays'] as List? ?? const []).cast<int>()
      ..targetDivision = _enumByNameSafe(DivisionType.values, json['targetDivision'], DivisionType.morning)
      ..alarmTime = json['alarmTime'] != null ? DateTime.parse(json['alarmTime'] as String) : null
      ..alarmRepeat = json['alarmRepeat'] as bool? ?? false
      ..alarmFullScreen = json['alarmFullScreen'] as bool? ?? true
      ..isActive = json['isActive'] as bool? ?? true
      ..recurrenceEndDate = json['recurrenceEndDate'] != null ? DateTime.parse(json['recurrenceEndDate'] as String) : null
      ..cadenceAnchor = json['cadenceAnchor'] != null ? DateTime.parse(json['cadenceAnchor'] as String) : null
      ..lastCompletedDate = json['lastCompletedDate'] != null ? DateTime.parse(json['lastCompletedDate'] as String) : null
      ..createdAt = json['createdAt'] != null ? DateTime.parse(json['createdAt'] as String) : DateTime.now()
      ..updatedAt = json['updatedAt'] != null ? DateTime.parse(json['updatedAt'] as String) : DateTime.now();
  }

  CalendarImportRecord _calendarImportRecordFromJson(Map<String, dynamic> json) {
    return CalendarImportRecord()
      ..id = (json['id'] as num?)?.toInt() ?? Isar.autoIncrement
      ..externalKey = json['externalKey'] as String
      ..calendarId = (json['calendarId'] as String?) ?? ''
      ..contentFingerprint = (json['contentFingerprint'] as String?) ?? ''
      ..linkedRootId = json['linkedRootId'] as String?
      ..linkedHabitId = json['linkedHabitId'] as String?
      ..locallyModified = json['locallyModified'] as bool? ?? false
      ..userDeleted = json['userDeleted'] as bool? ?? false
      ..deferredUntilDate = json['deferredUntilDate'] != null
          ? DateTime.parse(json['deferredUntilDate'] as String)
          : null
      ..deferredPayloadJson = json['deferredPayloadJson'] as String?
      ..importedAt = json['importedAt'] != null
          ? DateTime.parse(json['importedAt'] as String)
          : DateTime.now()
      ..updatedAt = json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : DateTime.now();
  }

  _ParsedBackupPayload _parseAndValidateJson(String jsonString) {
    final decoded = jsonDecode(jsonString);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Formato de backup inválido: objeto JSON esperado.');
    }
    final rawVersion = decoded['version'];
    if (rawVersion is! int || rawVersion < 1) {
      throw const FormatException('Formato de backup inválido: versão ausente.');
    }
    if (rawVersion > currentBackupDataVersion) {
      throw FormatException(
        'Backup criado por versão mais nova do app (v$rawVersion > v$currentBackupDataVersion).',
      );
    }

    final profileJson = decoded['userProfile'] as Map<String, dynamic>?;
    final hasBlueHabitsField = decoded.containsKey('blueHabits') && decoded['blueHabits'] != null;
    final blueHabitsJson = decoded['blueHabits'] as List<dynamic>?;
    final calendarRecordsJson = decoded['calendarImportRecords'] as List<dynamic>?;
    final routinesJson = decoded['routines'] as List<dynamic>?;
    final routineDaysJson = decoded['routineDays'] as List<dynamic>?;
    final tasksJson = decoded['tasks'] as List<dynamic>?;
    final xpEventsJson = decoded['xpEvents'] as List<dynamic>?;

    final userProfile = profileJson != null ? _userProfileFromJson(profileJson) : null;
    final blueHabits = blueHabitsJson != null
        ? blueHabitsJson.map((h) => _blueHabitFromJson(h as Map<String, dynamic>)).toList()
        : <BlueHabit>[];
    final calendarImportRecords = calendarRecordsJson != null
        ? calendarRecordsJson
            .map((r) => _calendarImportRecordFromJson(r as Map<String, dynamic>))
            .toList()
        : <CalendarImportRecord>[];
    final tasks = tasksJson != null
        ? tasksJson.map((t) => _taskFromJson(t as Map<String, dynamic>)).toList()
        : <Task>[];
    final days = routineDaysJson != null
        ? routineDaysJson.map((d) => _routineDayFromJson(d as Map<String, dynamic>)).toList()
        : <RoutineDay>[];
    final routines = routinesJson != null
        ? routinesJson.map((r) => _routineFromJson(r as Map<String, dynamic>)).toList()
        : <Routine>[];
    final xpEvents = xpEventsJson != null
        ? xpEventsJson.map((e) => _xpEventFromJson(e as Map<String, dynamic>)).toList()
        : <XPEvent>[];

    final dayTaskLinks = <int, List<int>>{};
    if (routineDaysJson != null) {
      for (final dayJson in routineDaysJson) {
        final map = dayJson as Map<String, dynamic>;
        dayTaskLinks[map['id'] as int] = ((map['taskIds'] as List?) ?? const []).cast<int>();
      }
    }
    final routineDayLinks = <int, List<int>>{};
    if (routinesJson != null) {
      for (final routineJson in routinesJson) {
        final map = routineJson as Map<String, dynamic>;
        routineDayLinks[map['id'] as int] = ((map['dayIds'] as List?) ?? const []).cast<int>();
      }
    }

    if (!hasBlueHabitsField && userProfile != null && userProfile.schemaVersion >= 3) {
      userProfile.schemaVersion = 2;
    }

    final rawMascot = decoded['mascotSettings'];
    final mascotSettings = rawMascot is Map<String, dynamic> ? rawMascot : null;

    return _ParsedBackupPayload(
      userProfile: userProfile,
      hasBlueHabitsField: hasBlueHabitsField,
      blueHabits: blueHabits,
      calendarImportRecords: calendarImportRecords,
      tasks: tasks,
      days: days,
      routines: routines,
      xpEvents: xpEvents,
      dayTaskLinks: dayTaskLinks,
      routineDayLinks: routineDayLinks,
      mascotSettings: mascotSettings,
    );
  }

  // ── Export (Snapshot Atômico) ──────────────────────────────────────────────

  /// Exporta o banco inteiro em JSON leve dentro de uma única transação de leitura
  /// (snapshot consistente contra escritas concorrentes em background).
  Future<String> exportBackupData() async {
    return isar.txn(() async {
      final profile = await isar.userProfiles.get(1);
      final routines = await isar.routines.where().findAll();
      for (final r in routines) {
        await r.days.load();
      }
      final routineDays = await isar.routineDays.where().findAll();
      for (final d in routineDays) {
        await d.tasks.load();
      }
      final tasks = await isar.tasks.where().findAll();
      final blueHabits = await isar.blueHabits.where().findAll();
      final calendarRecords = await isar.calendarImportRecords.where().findAll();
      final xpEvents = await isar.xPEvents.where().findAll();

      final backup = <String, dynamic>{
        'version': currentBackupDataVersion,
        'exportedAt': DateTime.now().toIso8601String(),
        'userProfile': profile != null ? _userProfileToJson(profile) : null,
        'blueHabits': blueHabits.map(_blueHabitToJson).toList(),
        'calendarImportRecords': calendarRecords.map(_calendarImportRecordToJson).toList(),
        'routines': routines.map(_routineToJson).toList(),
        'routineDays': routineDays.map(_routineDayToJson).toList(),
        'tasks': tasks.map(_taskToJson).toList(),
        'xpEvents': xpEvents.map(_xpEventToJson).toList(),
        if (mascotSettingsExporter != null) 'mascotSettings': mascotSettingsExporter!(),
      };
      return jsonEncode(backup);
    });
  }

  /// Gera backup completo portátil em `.zip` contendo:
  /// - `manifest.json` (versão, formato, SHA-256 de `backup.json` e de cada anexo)
  /// - `backup.json` (dados estruturados v5)
  /// - `attachments/<safeFileName>` (bytes reais de todas as imagens em `task_images/`)
  Future<Uint8List> exportCompleteBackupBytes() async {
    final jsonString = await exportBackupData();
    final jsonBytes = Uint8List.fromList(utf8.encode(jsonString));
    final parsed = _parseAndValidateJson(jsonString);

    final referencedImages = parsed.tasks
        .map((t) => t.imageFileName)
        .whereType<String>()
        .where(ImageService.isSafeFileName)
        .toSet();
    final storedImages = await ImageService.readAllStoredImages(referencedImages);

    final archive = Archive();
    final attachmentsMeta = <Map<String, dynamic>>[];

    for (final entry in storedImages.entries) {
      final bytes = entry.value;
      final digest = sha256.convert(bytes).toString();
      attachmentsMeta.add({
        'fileName': entry.key,
        'bytes': bytes.length,
        'sha256': digest,
      });
      archive.addFile(ArchiveFile.bytes('$_attachmentsPrefix${entry.key}', bytes));
    }

    final manifest = <String, dynamic>{
      'format': completeBackupFormat,
      'formatVersion': completeBackupFormatVersion,
      'dataVersion': currentBackupDataVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'dataFile': 'backup.json',
      'dataBytes': jsonBytes.length,
      'dataSha256': sha256.convert(jsonBytes).toString(),
      'attachments': attachmentsMeta,
      'counts': {
        'routines': parsed.routines.length,
        'tasks': parsed.tasks.length,
        'blueHabits': parsed.blueHabits.length,
        'calendarImportRecords': parsed.calendarImportRecords.length,
        'xpEvents': parsed.xpEvents.length,
        'attachments': attachmentsMeta.length,
      },
    };
    final manifestBytes = Uint8List.fromList(utf8.encode(jsonEncode(manifest)));

    archive.addFile(ArchiveFile.bytes('manifest.json', manifestBytes));
    archive.addFile(ArchiveFile.bytes('backup.json', jsonBytes));

    final encoded = ZipEncoder().encode(archive);
    return Uint8List.fromList(encoded);
  }

  Future<bool> shareBackupFile() async {
    try {
      final jsonString = await exportBackupData();
      final tempDir = await getTemporaryDirectory();
      final backupFile = File('${tempDir.path}/tasktasker_backup.json');
      await backupFile.writeAsString(jsonString);
      final result = await SharePlus.instance.share(
        ShareParams(
          files: [XFile(backupFile.path)],
          text: 'Backup leve do TaskTasker (.json)',
        ),
      );
      return result.status == ShareResultStatus.success;
    } catch (e) {
      debugPrint('shareBackupFile error: $e');
      return false;
    }
  }

  Future<bool> shareCompleteBackupFile() async {
    try {
      final zipBytes = await exportCompleteBackupBytes();
      final tempDir = await getTemporaryDirectory();
      final stamp = DateTime.now().toIso8601String().split('T').first;
      final backupFile = File('${tempDir.path}/tasktasker_backup_completo_$stamp.zip');
      await backupFile.writeAsBytes(zipBytes, flush: true);
      final result = await SharePlus.instance.share(
        ShareParams(
          files: [XFile(backupFile.path)],
          text: 'Backup completo do TaskTasker (.zip com anexos)',
        ),
      );
      return result.status == ShareResultStatus.success;
    } catch (e) {
      debugPrint('shareCompleteBackupFile error: $e');
      return false;
    }
  }

  // ── Restore (Atômico e Protegido contra Corrupção / Zip-Slip) ─────────────

  Future<BackupOperationResult> _commitParsedPayload(
    _ParsedBackupPayload payload, {
    required Map<String, Uint8List>? stagedAttachments,
    required bool isCompleteArchive,
  }) async {
    int missingCleared = 0;

    // 1. Preparar diretório de imagens ANTES da transação se for backup completo
    Directory? liveImagesDir;
    Directory? stagingDir;
    Directory? previousBackupDir;

    try {
      if (isCompleteArchive && stagedAttachments != null) {
        final supportDir = await ImageService.supportDirProvider();
        liveImagesDir = Directory('${supportDir.path}/task_images');
        final stamp = DateTime.now().microsecondsSinceEpoch;
        stagingDir = Directory('${supportDir.path}/task_images_staging_$stamp');
        previousBackupDir = Directory('${supportDir.path}/task_images_prev_$stamp');
        await stagingDir.create(recursive: true);

        for (final entry in stagedAttachments.entries) {
          final target = File('${stagingDir.path}/${entry.key}');
          await target.writeAsBytes(entry.value, flush: true);
        }
      }

      // 2. Validar referências de imagem (nunca deixar hasImage=true quebrado).
      // Em restore de backup JSON leve sem acesso ao canal de suporte (ex.: testes headless),
      // preserva os metadados originais de imagem se o sistema de arquivos não estiver disponível.
      for (final task in payload.tasks) {
        final fname = task.imageFileName;
        if (fname == null || !ImageService.isSafeFileName(fname)) {
          if (task.hasImage || task.imageFileName != null) {
            task.imageFileName = null;
            task.hasImage = false;
            missingCleared++;
          }
          continue;
        }
        bool? exists;
        if (isCompleteArchive) {
          exists = stagedAttachments?.containsKey(fname) ?? false;
        } else {
          try {
            exists = await ImageService.isValidStoredImage(fname);
          } catch (_) {
            exists = null;
          }
        }
        if (exists == false) {
          task.imageFileName = null;
          task.hasImage = false;
          missingCleared++;
        } else if (exists == true) {
          task.hasImage = true;
        }
      }

      // 3. Garantir UserProfile singleton válido (evita travar app se JSON tiver null)
      final safeProfile = payload.userProfile ?? (UserProfile()..id = 1);
      safeProfile.id = 1;

      // 4. Troca atômica do diretório task_images (com rollback se writeTxn falhar)
      bool swappedDir = false;
      if (isCompleteArchive && liveImagesDir != null && stagingDir != null && previousBackupDir != null) {
        if (await liveImagesDir.exists()) {
          await liveImagesDir.rename(previousBackupDir.path);
        }
        await stagingDir.rename(liveImagesDir.path);
        swappedDir = true;
      }

      try {
        await isar.writeTxn(() async {
          await isar.userProfiles.clear();
          await isar.blueHabits.clear();
          await isar.calendarImportRecords.clear();
          await isar.routines.clear();
          await isar.routineDays.clear();
          await isar.tasks.clear();
          await isar.xPEvents.clear();

          await isar.userProfiles.put(safeProfile);
          if (payload.blueHabits.isNotEmpty) {
            await isar.blueHabits.putAll(payload.blueHabits);
          }
          if (payload.calendarImportRecords.isNotEmpty) {
            await isar.calendarImportRecords.putAll(payload.calendarImportRecords);
          }
          if (payload.tasks.isNotEmpty) {
            await isar.tasks.putAll(payload.tasks);
          }
          if (payload.days.isNotEmpty) {
            await isar.routineDays.putAll(payload.days);
          }
          if (payload.routines.isNotEmpty) {
            await isar.routines.putAll(payload.routines);
          }
          if (payload.xpEvents.isNotEmpty) {
            await isar.xPEvents.putAll(payload.xpEvents);
          }

          for (final entry in payload.dayTaskLinks.entries) {
            final dayObj = await isar.routineDays.get(entry.key);
            if (dayObj != null) {
              final linked = await isar.tasks.getAll(entry.value);
              dayObj.tasks.addAll(linked.whereType<Task>());
              await dayObj.tasks.save();
            }
          }
          for (final entry in payload.routineDayLinks.entries) {
            final routineObj = await isar.routines.get(entry.key);
            if (routineObj != null) {
              final linked = await isar.routineDays.getAll(entry.value);
              routineObj.days.addAll(linked.whereType<RoutineDay>());
              await routineObj.days.save();
            }
          }
        });
      } catch (e) {
        // Rollback de imagens caso a transação Isar falhe
        if (swappedDir && liveImagesDir != null && previousBackupDir != null) {
          try {
            if (await liveImagesDir.exists()) {
              await liveImagesDir.delete(recursive: true);
            }
            if (await previousBackupDir.exists()) {
              await previousBackupDir.rename(liveImagesDir.path);
            }
          } catch (_) {}
        }
        rethrow;
      }

      if (previousBackupDir != null && await previousBackupDir.exists()) {
        try {
          await previousBackupDir.delete(recursive: true);
        } catch (_) {}
      }
    } finally {
      if (stagingDir != null && await stagingDir.exists()) {
        try {
          await stagingDir.delete(recursive: true);
        } catch (_) {}
      }
    }

    if (payload.mascotSettings != null && mascotSettingsImporter != null) {
      try {
        await mascotSettingsImporter!(payload.mascotSettings!);
      } catch (e) {
        debugPrint('Erro ao restaurar preferências do mascote: $e');
      }
    }

    await MigrationService.run(isar);

    // Cancela sonecas pré-restore (slot 3 e hábitos) antes de reconciliar
    try {
      await AlarmService.cancelAllSnoozes();
      await AlarmReconciler.reconcile(isar);
    } catch (e) {
      debugPrint('Erro ao reconciliar alarmes após importar backup: $e');
    }

    final restoredCount = stagedAttachments?.length ?? 0;
    final extra = missingCleared > 0
        ? ' ($missingCleared referência(s) de imagem ausente(s) saneada(s))'
        : '';
    return BackupOperationResult(
      status: BackupOperationStatus.success,
      message: isCompleteArchive
          ? 'Backup completo restaurado com $restoredCount anexo(s)$extra.'
          : 'Backup JSON restaurado com sucesso$extra.',
      attachmentsRestored: restoredCount,
      missingAttachmentsCleared: missingCleared,
    );
  }

  /// Restaura o banco Isar a partir de uma string JSON leve (retrocompatível v1–v5).
  Future<void> importBackupData(String jsonString) async {
    final payload = _parseAndValidateJson(jsonString);
    await _commitParsedPayload(
      payload,
      stagedAttachments: null,
      isCompleteArchive: false,
    );
  }

  /// Restaura um backup completo `.zip` validando estrutura, Zip-Slip e SHA-256
  /// de `backup.json` e de cada anexo **antes** de tocar no banco ou em disco.
  Future<BackupOperationResult> importCompleteBackupBytes(Uint8List zipBytes) async {
    final archive = ZipDecoder().decodeBytes(zipBytes, verify: true);
    ArchiveFile? manifestEntry;
    ArchiveFile? dataEntry;
    final attachmentEntries = <String, ArchiveFile>{};

    int totalDeclaredBytes = 0;
    for (final entry in archive.files) {
      if (!entry.isFile) continue;
      final normalized = entry.name.replaceAll('\\', '/');
      if (normalized.startsWith('/') ||
          normalized.contains('..') ||
          normalized.contains(':')) {
        throw FormatException('Caminho inseguro detectado no ZIP: ${entry.name}');
      }
      totalDeclaredBytes += entry.size;
      if (totalDeclaredBytes > _maxTotalUncompressedBytes) {
        throw const FormatException('Backup ZIP excede o limite seguro de tamanho descomprimido.');
      }
      if (normalized == 'manifest.json') {
        manifestEntry = entry;
      } else if (normalized == 'backup.json') {
        if (entry.size > _maxBackupJsonBytes) {
          throw const FormatException('Arquivo backup.json excede o limite seguro (25 MB).');
        }
        dataEntry = entry;
      } else if (normalized.startsWith(_attachmentsPrefix)) {
        if (entry.size > _maxAttachmentBytes) {
          throw FormatException('Anexo excede o limite seguro (10 MB): ${entry.name}');
        }
        final fileName = normalized.substring(_attachmentsPrefix.length);
        if (!ImageService.isSafeFileName(fileName)) {
          throw FormatException('Nome de anexo inválido no ZIP: ${entry.name}');
        }
        attachmentEntries[fileName] = entry;
      }
    }

    if (manifestEntry == null || dataEntry == null) {
      throw const FormatException('Backup ZIP inválido: manifest.json ou backup.json ausente.');
    }

    final manifestMap = jsonDecode(utf8.decode(manifestEntry.readBytes() ?? const []))
        as Map<String, dynamic>;
    if (manifestMap['format'] != completeBackupFormat) {
      throw const FormatException('Backup ZIP inválido: formato não reconhecido.');
    }
    final formatVersion = manifestMap['formatVersion'];
    if (formatVersion is! int || formatVersion > completeBackupFormatVersion) {
      throw FormatException('Versão de manifesto ZIP não suportada: $formatVersion.');
    }

    final dataBytes = Uint8List.fromList(dataEntry.readBytes() ?? const []);
    final expectedDataSha = manifestMap['dataSha256'] as String?;
    final actualDataSha = sha256.convert(dataBytes).toString();
    if (expectedDataSha == null || expectedDataSha != actualDataSha) {
      throw const FormatException('Integridade falhou: SHA-256 de backup.json divergente.');
    }

    final parsed = _parseAndValidateJson(utf8.decode(dataBytes));

    final attachmentsMeta = (manifestMap['attachments'] as List?) ?? const [];
    final verifiedAttachments = <String, Uint8List>{};
    for (final rawMeta in attachmentsMeta) {
      final meta = rawMeta as Map<String, dynamic>;
      final fileName = meta['fileName'] as String?;
      final expectedSha = meta['sha256'] as String?;
      if (fileName == null || !ImageService.isSafeFileName(fileName) || expectedSha == null) {
        throw const FormatException('Metadados de anexo inválidos no manifesto.');
      }
      final entry = attachmentEntries[fileName];
      if (entry == null) {
        throw FormatException('Anexo declarado no manifesto não encontrado no ZIP: $fileName.');
      }
      final bytes = Uint8List.fromList(entry.readBytes() ?? const []);
      final actualSha = sha256.convert(bytes).toString();
      if (actualSha != expectedSha) {
        throw FormatException('Integridade falhou: SHA-256 divergente para anexo $fileName.');
      }
      verifiedAttachments[fileName] = bytes;
    }

    return _commitParsedPayload(
      parsed,
      stagedAttachments: verifiedAttachments,
      isCompleteArchive: true,
    );
  }

  /// Abre o seletor aceitando `.zip` (backup completo) e `.json` (backup leve),
  /// diferenciando cancelamento de erro com mensagem explícita.
  Future<BackupOperationResult> importBackupFromFileDetailed() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['zip', 'json'],
      );
      if (result == null || result.files.single.path == null) {
        return const BackupOperationResult(
          status: BackupOperationStatus.cancelled,
          message: 'Importação cancelada.',
        );
      }

      final filePath = result.files.single.path!;
      final file = File(filePath);
      if (filePath.toLowerCase().endsWith('.zip')) {
        final bytes = await file.readAsBytes();
        return await importCompleteBackupBytes(bytes);
      } else {
        final content = await file.readAsString();
        final payload = _parseAndValidateJson(content);
        return await _commitParsedPayload(
          payload,
          stagedAttachments: null,
          isCompleteArchive: false,
        );
      }
    } catch (e) {
      debugPrint('importBackupFromFileDetailed error: $e');
      return BackupOperationResult(
        status: BackupOperationStatus.error,
        message: 'Falha ao restaurar backup: $e',
      );
    }
  }

  /// Mantido por retrocompatibilidade com chamadas booleanas existentes.
  Future<bool> importBackupFromFile() async {
    final res = await importBackupFromFileDetailed();
    return res.isSuccess;
  }
}
