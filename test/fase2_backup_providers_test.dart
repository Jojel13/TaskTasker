import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:task_tasker/core/providers/core_providers.dart';
import 'package:task_tasker/core/services/alarm_service.dart';
import 'package:task_tasker/core/services/backup_service.dart';
import 'package:task_tasker/features/analytics/analytics_provider.dart';
import 'package:task_tasker/shared/models/blue_habit.dart';
import 'package:task_tasker/shared/models/enums.dart';
import 'package:task_tasker/shared/models/routine.dart';
import 'package:task_tasker/shared/models/routine_day.dart';
import 'package:task_tasker/shared/models/task.dart';
import 'package:task_tasker/shared/models/user_profile.dart';
import 'package:task_tasker/shared/models/xp_event.dart';

import 'helpers/test_env.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late TestEnv srcEnv;
  late TestEnv dstEnv;

  setUp(() async {
    final now = DateTime.now();
    AlarmService.clock = () => now;
    srcEnv = await TestEnv.create(name: 'prov_src_${now.microsecondsSinceEpoch}');
    dstEnv = await TestEnv.create(name: 'prov_dst_${now.microsecondsSinceEpoch}');
  });

  tearDown(() async {
    AlarmService.clock = DateTime.now;
    await srcEnv.dispose();
    await dstEnv.dispose();
  });

  test('Fase 2.4 · invalidateAllCoreDataProviders + analyticsProvider sincroniza todos os estados após restore', () async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Popula banco de origem com perfil, rotina de hoje, task amarela (Radar), task FDS, BlueHabit e XP
    int routineId = 0;
    await srcEnv.isar.writeTxn(() async {
      await srcEnv.isar.userProfiles.put(
        UserProfile()
          ..id = 1
          ..routineName = 'Rotina Restaurada'
          ..totalXP = 950
          ..currentLevel = 5
          ..streakDays = 9
          ..schemaVersion = 3,
      );
      await srcEnv.isar.blueHabits.put(
        BlueHabit()
          ..habitId = 'h-restored'
          ..text = 'Hábito Restaurado'
          ..isActive = true,
      );
      final yellowTask = Task()
        ..text = 'Pendência Radar'
        ..createdAt = now
        ..color = TaskColor.yellow
        ..status = TaskStatus.active;
      final completedTask = Task()
        ..text = 'Concluída Hoje'
        ..createdAt = now
        ..color = TaskColor.standard
        ..status = TaskStatus.completed
        ..completedOnDate = now;
      final weekendTask = Task()
        ..text = 'Tarefa Sábado'
        ..createdAt = now
        ..color = TaskColor.standard
        ..status = TaskStatus.active
        ..isWeekendTask = true;
      await srcEnv.isar.tasks.putAll([yellowTask, completedTask, weekendTask]);

      final day = RoutineDay()
        ..division = DivisionType.morning
        ..customName = 'Manhã';
      await srcEnv.isar.routineDays.put(day);
      day.tasks.addAll([yellowTask, completedTask]);
      await day.tasks.save();

      final routine = Routine()
        ..name = 'Rotina Restaurada'
        ..date = today
        ..createdAt = now;
      routineId = await srcEnv.isar.routines.put(routine);
      routine.days.add(day);
      await routine.days.save();

      await srcEnv.isar.xPEvents.put(
        XPEvent()
          ..earnedAt = now
          ..amount = 50
          ..description = 'Bônus restaurado',
      );
    });

    final backupJson = await BackupService(srcEnv.isar).exportBackupData();

    final container = ProviderContainer(
      overrides: [isarProvider.overrideWithValue(dstEnv.isar)],
    );
    addTearDown(container.dispose);

    // Lê os providers ANTES da restauração (cacheando o estado inicial vazio)
    expect((await container.read(allRoutinesProvider.future)), isEmpty);
    expect((await container.read(routineDaysProvider(routineId).future)), isEmpty);
    expect((await container.read(heatmapProvider.future)), isEmpty);
    expect((await container.read(blueHabitsProvider.future)), isEmpty);
    expect((await container.read(weekendTasksProvider.future)), isEmpty);
    expect((await container.read(radarProvider.future)), isEmpty);
    expect((await container.read(analyticsProvider.future)).totalTasksCompleted, 0);

    // Importa o backup e dispara a invalidação centralizada
    await BackupService(dstEnv.isar).importBackupData(backupJson);
    invalidateAllCoreDataProviders(container.invalidate);
    container.invalidate(analyticsProvider);

    // Verifica que TODOS os providers refletem imediatamente os dados restaurados
    final profile = await container.read(userProfileProvider.future);
    expect(profile!.routineName, 'Rotina Restaurada');
    expect(profile.totalXP, 950);
    expect(profile.currentLevel, 5);

    expect((await container.read(allRoutinesProvider.future)).length, 1);
    expect((await container.read(todayRoutineProvider.future))?.name, 'Rotina Restaurada');
    expect((await container.read(routineDaysProvider(routineId).future)).first.tasks.length, 2);
    expect((await container.read(blueHabitsProvider.future)).single.text, 'Hábito Restaurado');
    expect((await container.read(weekendTasksProvider.future)).single.text, 'Tarefa Sábado');
    expect((await container.read(radarProvider.future)).single.task.text, 'Pendência Radar');
    expect((await container.read(heatmapProvider.future)), isNotEmpty);
    expect((await container.read(recentXpEventsProvider.future)).single.amount, 50);
    expect((await container.read(analyticsProvider.future)).totalTasksCompleted, 1);
  });
}
