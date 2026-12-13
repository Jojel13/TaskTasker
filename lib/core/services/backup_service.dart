import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';

import '../database/migration_service.dart';
import 'alarm_service.dart';
import 'notification_service.dart';
import 'routine_service.dart';

import '../../shared/models/blue_habit.dart';
import '../../shared/models/routine.dart';
import '../../shared/models/routine_day.dart';
import '../../shared/models/task.dart';
import '../../shared/models/subtask.dart';
import '../../shared/models/mini_task.dart';
import '../../shared/models/user_profile.dart';
import '../../shared/models/xp_event.dart';
import '../../shared/models/enums.dart';

class BackupService {
  final Isar isar;
  BackupService(this.isar);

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
      'subtasks': task.subtasks.map((s) => _subtaskToJson(s)).toList(),
    };
  }

  Map<String, dynamic> _subtaskToJson(Subtask sub) {
    return {
      'text': sub.text,
      'createdAt': sub.createdAt.toIso8601String(),
      'isCompleted': sub.isCompleted,
      'completedAt': sub.completedAt?.toIso8601String(),
      'sortOrder': sub.sortOrder,
      'miniTasks': sub.miniTasks.map((m) => _miniTaskToJson(m)).toList(),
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

  // ── Deserialization ────────────────────────────────────────────────────────

  Task _taskFromJson(Map<String, dynamic> json) {
    final task = Task()
      ..id = json['id'] as int
      ..text = json['text'] as String
      ..createdAt = DateTime.parse(json['createdAt'] as String)
      ..sortOrder = json['sortOrder'] as int
      ..color = TaskColor.values.byName(json['color'] as String)
      ..status = TaskStatus.values.byName(json['status'] as String)
      ..scheduledDate = json['scheduledDate'] != null ? DateTime.parse(json['scheduledDate'] as String) : null
      ..completedOnDate = json['completedOnDate'] != null ? DateTime.parse(json['completedOnDate'] as String) : null
      ..imageFileName = json['imageFileName'] as String?
      ..frequency = FrequencyType.values.byName(json['frequency'] as String)
      ..frequencyDays = (json['frequencyDays'] as List).cast<int>()
      ..lastAppearedDate = json['lastAppearedDate'] != null ? DateTime.parse(json['lastAppearedDate'] as String) : null
      ..alarmTime = json['alarmTime'] != null ? DateTime.parse(json['alarmTime'] as String) : null
      ..alarmRepeat = json['alarmRepeat'] as bool? ?? false
      ..alarmFullScreen = json['alarmFullScreen'] as bool? ?? false
      ..focusCount = json['focusCount'] as int? ?? 0
      ..hasImage = json['hasImage'] as bool? ?? false
      ..hasSubtasks = json['hasSubtasks'] as bool? ?? false
      ..habitId = json['habitId'] as String?
      ..cadenceAnchor = json['cadenceAnchor'] != null ? DateTime.parse(json['cadenceAnchor'] as String) : null
      ..isRecurrenceActive = json['isRecurrenceActive'] as bool? ?? true
      ..recurrenceEndDate = json['recurrenceEndDate'] != null ? DateTime.parse(json['recurrenceEndDate'] as String) : null
      ..isWeekendTask = json['isWeekendTask'] as bool? ?? false
      ..weekendOriginId = json['weekendOriginId'] as int?
      ..rootId = json['rootId'] as String?
      ..occurrenceDate = json['occurrenceDate'] != null ? DateTime.parse(json['occurrenceDate'] as String) : null
      ..plannedDate = json['plannedDate'] != null ? DateTime.parse(json['plannedDate'] as String) : null
      ..dueDate = json['dueDate'] != null ? DateTime.parse(json['dueDate'] as String) : null
      ..completedAt = json['completedAt'] != null ? DateTime.parse(json['completedAt'] as String) : null
      ..archivedAt = json['archivedAt'] != null ? DateTime.parse(json['archivedAt'] as String) : null
      ..isInboxTask = json['isInboxTask'] as bool? ?? false
      ..alarmIndependent = json['alarmIndependent'] as bool? ?? false
      ..version = json['version'] as int? ?? 1;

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
      ..createdAt = DateTime.parse(json['createdAt'] as String)
      ..isCompleted = json['isCompleted'] as bool
      ..completedAt = json['completedAt'] != null ? DateTime.parse(json['completedAt'] as String) : null
      ..sortOrder = json['sortOrder'] as int;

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
      ..isCompleted = json['isCompleted'] as bool
      ..completedAt = json['completedAt'] != null ? DateTime.parse(json['completedAt'] as String) : null
      ..sortOrder = json['sortOrder'] as int;
  }

  RoutineDay _routineDayFromJson(Map<String, dynamic> json) {
    return RoutineDay()
      ..id = json['id'] as int
      ..division = DivisionType.values.byName(json['division'] as String)
      ..customName = json['customName'] as String;
  }

  Routine _routineFromJson(Map<String, dynamic> json) {
    final lcName = json['lifecycleState'] as String?;
    final lifecycle = lcName != null
        ? RoutineLifecycleState.values.firstWhere(
            (e) => e.name == lcName,
            orElse: () => RoutineLifecycleState.started,
          )
        : RoutineLifecycleState.started;
    return Routine()
      ..id = json['id'] as int
      ..name = json['name'] as String
      ..date = DateTime.parse(json['date'] as String)
      ..createdAt = DateTime.parse(json['createdAt'] as String)
      ..lifecycleState = lifecycle
      ..autoPrepared = json['autoPrepared'] as bool? ?? false;
  }

  UserProfile _userProfileFromJson(Map<String, dynamic> json) {
    return UserProfile()
      ..id = json['id'] as int
      ..routineName = json['routineName'] as String
      ..totalXP = json['totalXP'] as int
      ..currentLevel = json['currentLevel'] as int
      ..streakDays = json['streakDays'] as int
      ..streakRecord = json['streakRecord'] as int
      ..lastOpenedDate = json['lastOpenedDate'] != null ? DateTime.parse(json['lastOpenedDate'] as String) : null
      ..lastRoutineDate = json['lastRoutineDate'] != null ? DateTime.parse(json['lastRoutineDate'] as String) : null
      ..lastWeekendInjection = json['lastWeekendInjection'] != null ? DateTime.parse(json['lastWeekendInjection'] as String) : null
      ..divisionMorningName = json['divisionMorningName'] as String
      ..divisionAfternoonName = json['divisionAfternoonName'] as String
      ..divisionNightName = json['divisionNightName'] as String
      ..divisionTomorrowName = json['divisionTomorrowName'] as String
      ..notifMorningOffsetMin = json['notifMorningOffsetMin'] as int
      ..notifAfternoonOffsetMin = json['notifAfternoonOffsetMin'] as int
      ..notifNightOffsetMin = json['notifNightOffsetMin'] as int
      ..notificationFrequencyHours = json['notificationFrequencyHours'] as int
      ..appTheme = AppThemeType.values.byName(json['appTheme'] as String)
      ..notifEnabled = json['notifEnabled'] as bool? ?? true
      ..alarmSoundEnabled = json['alarmSoundEnabled'] as bool? ?? true
      ..brightnessOverride = json['brightnessOverride'] as bool? ?? false
      ..useBrightnessOverride = json['useBrightnessOverride'] as bool? ?? false
      ..planningReminderEnabled = json['planningReminderEnabled'] as bool? ?? true
      ..planningReminderHour = json['planningReminderHour'] as int? ?? 8
      ..planningReminderMinute = json['planningReminderMinute'] as int? ?? 0
      ..planningReminderDays = (json['planningReminderDays'] as List?)?.cast<int>() ?? [1, 2, 3, 4, 5, 6, 7]
      ..planningReminderSound = json['planningReminderSound'] as bool? ?? true
      ..eveningReviewEnabled = json['eveningReviewEnabled'] as bool? ?? false
      ..eveningReviewHour = json['eveningReviewHour'] as int? ?? 21
      ..eveningReviewMinute = json['eveningReviewMinute'] as int? ?? 0
      ..quietHoursEnabled = json['quietHoursEnabled'] as bool? ?? false
      ..quietHoursStartHour = json['quietHoursStartHour'] as int? ?? 22
      ..quietHoursEndHour = json['quietHoursEndHour'] as int? ?? 7
      ..defaultSnoozeMinutes = json['defaultSnoozeMinutes'] as int? ?? 15
      ..schemaVersion = json['schemaVersion'] as int? ?? 1;
  }

  XPEvent _xpEventFromJson(Map<String, dynamic> json) {
    return XPEvent()
      ..id = json['id'] as int
      ..earnedAt = DateTime.parse(json['earnedAt'] as String)
      ..amount = json['amount'] as int
      ..description = json['description'] as String;
  }

  BlueHabit _blueHabitFromJson(Map<String, dynamic> json) {
    return BlueHabit()
      ..id = json['id'] as int? ?? Isar.autoIncrement
      ..habitId = json['habitId'] as String
      ..text = json['text'] as String
      ..frequency = FrequencyType.values.byName(json['frequency'] as String? ?? 'daily')
      ..frequencyDays = (json['frequencyDays'] as List? ?? const []).cast<int>()
      ..targetDivision = DivisionType.values.byName(json['targetDivision'] as String? ?? 'morning')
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

  // ── Operations ─────────────────────────────────────────────────────────────

  /// Exporta o banco de dados inteiro em formato JSON em string
  Future<String> exportBackupData() async {
    final profile = await isar.userProfiles.get(1);
    final routines = await isar.routines.where().findAll();
    for (final r in routines) {
      await r.days.load();
    }
    
    final routineDays = await isar.routineDays.where().findAll();
    for (final d in routineDays) {
      await d.tasks.load();
    }
    
    // Para as tasks, blueHabits e xpevents, precisamos carregar e serializar
    final tasks = await isar.tasks.where().findAll();
    final blueHabits = await isar.blueHabits.where().findAll();
    final xpEvents = await isar.xPEvents.where().findAll();

    final backup = {
      'version': 4,
      'exportedAt': DateTime.now().toIso8601String(),
      'userProfile': profile != null ? _userProfileToJson(profile) : null,
      'blueHabits': blueHabits.map((h) => _blueHabitToJson(h)).toList(),
      'routines': routines.map((r) => _routineToJson(r)).toList(),
      'routineDays': routineDays.map((d) => _routineDayToJson(d)).toList(),
      'tasks': tasks.map((t) => _taskToJson(t)).toList(),
      'xpEvents': xpEvents.map((e) => _xpEventToJson(e)).toList(),
    };

    return jsonEncode(backup);
  }

  /// Gera o arquivo de backup e abre o popup de compartilhamento (Share) nativo do sistema
  Future<bool> shareBackupFile() async {
    try {
      final jsonString = await exportBackupData();
      final tempDir = await getTemporaryDirectory();
      final backupFile = File('${tempDir.path}/tasktasker_backup.json');
      await backupFile.writeAsString(jsonString);

      final result = await SharePlus.instance.share(
        ShareParams(
          files: [XFile(backupFile.path)],
          text: 'Backup do TaskTasker',
        ),
      );
      
      return result.status == ShareResultStatus.success;
    } catch (e) {
      return false;
    }
  }

  /// Restaura o banco de dados Isar a partir de uma string JSON
  Future<void> importBackupData(String jsonString) async {
    final data = jsonDecode(jsonString) as Map<String, dynamic>;
    if (data['version'] == null) {
      throw const FormatException('Formato de backup inválido.');
    }
    
    final int version = data['version'] as int;
    if (version < 2) {
      debugPrint('Aviso: Importando backup de versão antiga ($version). Alguns campos podem usar valores padrão.');
    }

    final Map<String, dynamic>? profileJson = data['userProfile'] as Map<String, dynamic>?;
    final bool hasBlueHabitsField = data.containsKey('blueHabits') && data['blueHabits'] != null;
    final List<dynamic>? blueHabitsJson = data['blueHabits'] as List<dynamic>?;
    final List<dynamic>? routinesJson = data['routines'] as List<dynamic>?;
    final List<dynamic>? routineDaysJson = data['routineDays'] as List<dynamic>?;
    final List<dynamic>? tasksJson = data['tasks'] as List<dynamic>?;
    final List<dynamic>? xpEventsJson = data['xpEvents'] as List<dynamic>?;

    // Instancia e valida todos os modelos ANTES de alterar o banco (evita restauração parcial)
    final userProfile = profileJson != null ? _userProfileFromJson(profileJson) : null;
    final blueHabitsList = blueHabitsJson != null
        ? blueHabitsJson.map((h) => _blueHabitFromJson(h as Map<String, dynamic>)).toList()
        : <BlueHabit>[];
    final tasksList = tasksJson != null ? tasksJson.map((t) => _taskFromJson(t as Map<String, dynamic>)).toList() : <Task>[];
    final daysList = routineDaysJson != null ? routineDaysJson.map((d) => _routineDayFromJson(d as Map<String, dynamic>)).toList() : <RoutineDay>[];
    final routinesList = routinesJson != null ? routinesJson.map((r) => _routineFromJson(r as Map<String, dynamic>)).toList() : <Routine>[];
    final xpEventsList = xpEventsJson != null ? xpEventsJson.map((e) => _xpEventFromJson(e as Map<String, dynamic>)).toList() : <XPEvent>[];

    // Pré-valida os IDs de relacionamentos antes de abrir a transação
    final dayTaskLinks = <int, List<int>>{};
    if (routineDaysJson != null) {
      for (final dayJson in routineDaysJson) {
        final map = dayJson as Map<String, dynamic>;
        dayTaskLinks[map['id'] as int] = (map['taskIds'] as List).cast<int>();
      }
    }
    final routineDayLinks = <int, List<int>>{};
    if (routinesJson != null) {
      for (final routineJson in routinesJson) {
        final map = routineJson as Map<String, dynamic>;
        routineDayLinks[map['id'] as int] = (map['dayIds'] as List).cast<int>();
      }
    }

    // Backups legados sem o campo 'blueHabits' precisam rodar _migrateToV3 mesmo se schemaVersion >= 3
    if (!hasBlueHabitsField && userProfile != null && userProfile.schemaVersion >= 3) {
      userProfile.schemaVersion = 2;
    }

    // Transação única e atômica: limpa, restaura entidades e reconstrói relacionamentos
    await isar.writeTxn(() async {
      // 1. Limpar todas as tabelas (incluindo blueHabits)
      await isar.userProfiles.clear();
      await isar.blueHabits.clear();
      await isar.routines.clear();
      await isar.routineDays.clear();
      await isar.tasks.clear();
      await isar.xPEvents.clear();

      // 2. Inserir os registros com os IDs originais
      if (userProfile != null) {
        await isar.userProfiles.put(userProfile);
      }
      if (blueHabitsList.isNotEmpty) {
        await isar.blueHabits.putAll(blueHabitsList);
      }
      if (tasksList.isNotEmpty) {
        await isar.tasks.putAll(tasksList);
      }
      if (daysList.isNotEmpty) {
        await isar.routineDays.putAll(daysList);
      }
      if (routinesList.isNotEmpty) {
        await isar.routines.putAll(routinesList);
      }
      if (xpEventsList.isNotEmpty) {
        await isar.xPEvents.putAll(xpEventsList);
      }

      // 3. Reconstruir os relacionamentos (IsarLinks) na mesma transação
      for (final entry in dayTaskLinks.entries) {
        final dayObj = await isar.routineDays.get(entry.key);
        if (dayObj != null) {
          final tasks = await isar.tasks.getAll(entry.value);
          dayObj.tasks.addAll(tasks.whereType<Task>());
          await dayObj.tasks.save();
        }
      }

      for (final entry in routineDayLinks.entries) {
        final routineObj = await isar.routines.get(entry.key);
        if (routineObj != null) {
          final days = await isar.routineDays.getAll(entry.value);
          routineObj.days.addAll(days.whereType<RoutineDay>());
          await routineObj.days.save();
        }
      }
    });

    // 4. Executar migrações caso o backup seja de versão anterior
    await MigrationService.run(isar);

    // 5. Re-agendar alarmes da rotina de hoje e hábitos
    try {
      await NotificationService.instance.plugin.cancelAll();
      final routineService = RoutineService(isar);
      final todayRoutine = await routineService.findTodayRoutine();
      final profile = await isar.userProfiles.get(1);
      final soundEnabled = profile?.alarmSoundEnabled ?? true;
      if (todayRoutine != null) {
        await todayRoutine.days.load();
        for (final day in todayRoutine.days) {
          await day.tasks.load();
          for (final t in day.tasks) {
            if (t.status != TaskStatus.completed) {
              if (t.hasAlarm) {
                await AlarmService.scheduleAlarm(t, soundEnabled: soundEnabled);
              }
              if (t.color == TaskColor.red) {
                await AlarmService.scheduleRedTaskNotification(t, soundEnabled: soundEnabled);
              }
            }
          }
        }
      }
      await routineService.refreshAllHabitAlarms();
    } catch (e) {
      debugPrint('Erro ao reagendar alarmes após importar backup: $e');
    }
  }

  /// Abre o seletor de arquivos, lê o arquivo backup JSON e restaura os dados
  Future<bool> importBackupFromFile() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (result == null || result.files.single.path == null) {
        return false; // Cancelado
      }

      final file = File(result.files.single.path!);
      final content = await file.readAsString();
      await importBackupData(content);
      return true;
    } catch (e) {
      return false;
    }
  }
}
