import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar/isar.dart';

import 'package:task_tasker/core/services/alarm_service.dart';
import 'package:task_tasker/core/services/backup_service.dart';
import 'package:task_tasker/core/services/routine_service.dart';
import 'package:task_tasker/shared/models/blue_habit.dart';
import 'package:task_tasker/shared/models/enums.dart';
import 'package:task_tasker/shared/models/mini_task.dart';
import 'package:task_tasker/shared/models/routine.dart';
import 'package:task_tasker/shared/models/routine_day.dart';
import 'package:task_tasker/shared/models/subtask.dart';
import 'package:task_tasker/shared/models/task.dart';
import 'package:task_tasker/shared/models/user_profile.dart';
import 'package:task_tasker/shared/models/xp_event.dart';

import 'helpers/test_env.dart';

void main() {
  late TestEnv sourceEnv;
  late TestEnv targetEnv;

  setUp(() async {
    AlarmService.clock = () => DateTime(2026, 12, 7, 8, 0);
    sourceEnv = await TestEnv.create(name: 'src_${DateTime.now().microsecondsSinceEpoch}');
    targetEnv = await TestEnv.create(name: 'dst_${DateTime.now().microsecondsSinceEpoch}');
  });

  tearDown(() async {
    AlarmService.clock = DateTime.now;
    await sourceEnv.dispose();
    await targetEnv.dispose();
  });

  Future<void> seedRichDatabase(Isar isar) async {
    await isar.writeTxn(() async {
      final profile = UserProfile()
        ..id = 1
        ..routineName = 'Rotina Joel'
        ..totalXP = 420
        ..currentLevel = 3
        ..streakDays = 5
        ..streakRecord = 12
        ..divisionMorningName = 'Manhã Foco'
        ..appTheme = AppThemeType.dracula
        ..notifEnabled = true
        ..alarmSoundEnabled = false
        ..schemaVersion = 3;
      await isar.userProfiles.put(profile);

      // 2 BlueHabits: um com tarefa já gerada e outro sem tarefa gerada ainda (ex.: sábado)
      final habit1 = BlueHabit()
        ..habitId = 'h-daily'
        ..text = 'Beber 2L água'
        ..frequency = FrequencyType.daily
        ..targetDivision = DivisionType.morning
        ..alarmTime = DateTime(2026, 12, 7, 9, 30)
        ..alarmRepeat = true
        ..alarmFullScreen = true
        ..isActive = true
        ..cadenceAnchor = DateTime(2026, 12, 1)
        ..lastCompletedDate = DateTime(2026, 12, 6);

      final habit2 = BlueHabit()
        ..habitId = 'h-weekend-only'
        ..text = 'Revisão semanal'
        ..frequency = FrequencyType.custom
        ..frequencyDays = [DateTime.sunday]
        ..targetDivision = DivisionType.night
        ..isActive = true
        ..cadenceAnchor = DateTime(2026, 12, 1);

      await isar.blueHabits.putAll([habit1, habit2]);

      final taskWithTree = Task()
        ..text = 'Projeto Flutter'
        ..createdAt = DateTime(2026, 12, 7, 8, 0)
        ..color = TaskColor.red
        ..status = TaskStatus.active
        ..scheduledDate = DateTime(2026, 12, 10)
        ..alarmTime = DateTime(2026, 12, 10, 14, 0)
        ..alarmRepeat = true
        ..imageFileName = 'img_1.jpg'
        ..hasImage = true
        ..hasSubtasks = true
        ..focusCount = 3
        ..subtasks = [
          Subtask()
            ..text = 'Criar testes'
            ..createdAt = DateTime(2026, 12, 7, 8, 5)
            ..isCompleted = true
            ..completedAt = DateTime(2026, 12, 7, 9, 0)
            ..miniTasks = [
              MiniTask()
                ..text = 'Helper Isar'
                ..isCompleted = true
                ..completedAt = DateTime(2026, 12, 7, 8, 30),
            ],
        ];

      final blueTask = Task()
        ..text = 'Beber 2L água'
        ..createdAt = DateTime(2026, 12, 7, 8, 0)
        ..color = TaskColor.blue
        ..habitId = 'h-daily'
        ..frequency = FrequencyType.daily
        ..status = TaskStatus.active;

      await isar.tasks.putAll([taskWithTree, blueTask]);

      final day = RoutineDay()
        ..division = DivisionType.morning
        ..customName = 'Manhã Foco';
      await isar.routineDays.put(day);
      day.tasks.addAll([taskWithTree, blueTask]);
      await day.tasks.save();

      final routine = Routine()
        ..name = 'Rotina Joel'
        ..date = DateTime(2026, 12, 7)
        ..createdAt = DateTime(2026, 12, 7, 8, 0);
      await isar.routines.put(routine);
      routine.days.add(day);
      await routine.days.save();

      final xpEvent = XPEvent()
        ..earnedAt = DateTime(2026, 12, 7, 9, 0)
        ..amount = 30
        ..description = 'Task vermelha concluída';
      await isar.xPEvents.put(xpEvent);
    });
  }

  group('N-04 · Integridade de Backup e Restauração (Round-Trip)', () {
    test('round-trip completo preserva BlueHabit, Routine, RoutineDay, Task, Subtask, MiniTask, Profile e XP', () async {
      await seedRichDatabase(sourceEnv.isar);

      final srcBackup = BackupService(sourceEnv.isar);
      final jsonStr = await srcBackup.exportBackupData();

      final dstBackup = BackupService(targetEnv.isar);
      await dstBackup.importBackupData(jsonStr);

      // 1. BlueHabits (inclusive hábito sem task gerada!)
      final dstHabits = await targetEnv.isar.blueHabits.where().findAll();
      expect(dstHabits.length, 2, reason: 'Todos os BlueHabits (mesmo sem ocorrência gerada) devem ser restaurados.');
      final h1 = dstHabits.firstWhere((h) => h.habitId == 'h-daily');
      expect(h1.text, 'Beber 2L água');
      expect(h1.alarmRepeat, isTrue);
      expect(h1.alarmTime?.hour, 9);
      expect(h1.alarmTime?.minute, 30);
      expect(h1.lastCompletedDate, DateTime(2026, 12, 6));

      final h2 = dstHabits.firstWhere((h) => h.habitId == 'h-weekend-only');
      expect(h2.frequency, FrequencyType.custom);
      expect(h2.frequencyDays, [DateTime.sunday]);
      expect(h2.targetDivision, DivisionType.night);

      // 2. Profile & configs
      final dstProfile = await targetEnv.isar.userProfiles.get(1);
      expect(dstProfile!.routineName, 'Rotina Joel');
      expect(dstProfile.totalXP, 420);
      expect(dstProfile.currentLevel, 3);
      expect(dstProfile.streakDays, 5);
      expect(dstProfile.appTheme, AppThemeType.dracula);
      expect(dstProfile.alarmSoundEnabled, isFalse);

      // 3. Relacionamentos Routine -> RoutineDay -> Task -> Subtask -> MiniTask
      final dstRoutines = await targetEnv.isar.routines.where().findAll();
      expect(dstRoutines.length, 1);
      final days = await RoutineService(targetEnv.isar).loadDays(dstRoutines.first);
      expect(days.length, 1);
      expect(days.first.tasks.length, 2);

      final red = days.first.tasks.firstWhere((t) => t.color == TaskColor.red);
      expect(red.imageFileName, 'img_1.jpg');
      expect(red.focusCount, 3);
      expect(red.subtasks.length, 1);
      expect(red.subtasks.first.miniTasks.length, 1);
      expect(red.subtasks.first.miniTasks.first.text, 'Helper Isar');

      // 4. XP Events
      final dstXp = await targetEnv.isar.xPEvents.where().findAll();
      expect(dstXp.length, 1);
      expect(dstXp.first.amount, 30);
    });

    test('restauração em banco com BlueHabits preexistentes limpa hábitos antigos sem misturar', () async {
      await seedRichDatabase(sourceEnv.isar);
      final jsonStr = await BackupService(sourceEnv.isar).exportBackupData();

      // Popula targetEnv com um hábito antigo que NÃO existe no backup
      await targetEnv.isar.writeTxn(() async {
        await targetEnv.isar.blueHabits.put(
          BlueHabit()
            ..habitId = 'stale-old-habit'
            ..text = 'Hábito antigo que deve sumir'
            ..isActive = true,
        );
      });

      await BackupService(targetEnv.isar).importBackupData(jsonStr);

      final dstHabits = await targetEnv.isar.blueHabits.where().findAll();
      expect(dstHabits.any((h) => h.habitId == 'stale-old-habit'), isFalse,
          reason: 'BlueHabits antigos do banco destino devem ser limpos antes da restauração.');
      expect(dstHabits.length, 2);
    });

    test('backup legado v2 (sem campo blueHabits, mesmo com schemaVersion 3) reconstrói BlueHabits via migração', () async {
      final legacyJson = jsonEncode({
        'version': 2,
        'exportedAt': DateTime(2026, 12, 7).toIso8601String(),
        'userProfile': {
          'id': 1,
          'routineName': 'Legado',
          'totalXP': 15,
          'currentLevel': 1,
          'streakDays': 1,
          'streakRecord': 1,
          'divisionMorningName': 'Manhã',
          'divisionAfternoonName': 'Tarde',
          'divisionNightName': 'Noite',
          'divisionTomorrowName': 'Para Amanhã',
          'notifMorningOffsetMin': 0,
          'notifAfternoonOffsetMin': 0,
          'notifNightOffsetMin': 0,
          'notificationFrequencyHours': 6,
          'appTheme': 'cyberpunkDark',
          'schemaVersion': 3, // Backup gerado antes da inclusão de blueHabits
        },
        'routines': [
          {
            'id': 1,
            'name': 'Legado',
            'date': DateTime(2026, 12, 7).toIso8601String(),
            'createdAt': DateTime(2026, 12, 7).toIso8601String(),
            'dayIds': [1],
          }
        ],
        'routineDays': [
          {
            'id': 1,
            'division': 'morning',
            'customName': 'Manhã',
            'taskIds': [10],
          }
        ],
        'tasks': [
          {
            'id': 10,
            'text': 'Ler 10 páginas',
            'createdAt': DateTime(2026, 12, 7).toIso8601String(),
            'sortOrder': 0,
            'color': 'blue',
            'status': 'active',
            'frequency': 'daily',
            'frequencyDays': <int>[],
            'habitId': 'legacy-h1',
            'isRecurrenceActive': true,
          }
        ],
        'xpEvents': <dynamic>[],
      });

      await BackupService(targetEnv.isar).importBackupData(legacyJson);

      final habits = await targetEnv.isar.blueHabits.where().findAll();
      expect(habits.length, 1);
      expect(habits.first.habitId, 'legacy-h1');
      expect(habits.first.text, 'Ler 10 páginas');
    });

    test('importação de JSON inválido não apaga nem corrompe dados existentes (proteção contra restauração parcial)', () async {
      await seedRichDatabase(targetEnv.isar);

      final badJson = jsonEncode({
        'version': 3,
        'userProfile': {'id': 1, 'routineName': 'Quebrado'}, // faltam campos obrigatórios
        'tasks': 'nao-e-uma-lista',
      });

      await expectLater(
        BackupService(targetEnv.isar).importBackupData(badJson),
        throwsA(anything),
      );

      // Dados originais do banco destino devem permanecer intactos!
      final profile = await targetEnv.isar.userProfiles.get(1);
      final habits = await targetEnv.isar.blueHabits.where().findAll();
      expect(profile!.routineName, 'Rotina Joel');
      expect(habits.length, 2);
    });
  });
}
