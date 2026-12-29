import 'dart:io';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import '../../shared/models/blue_habit.dart';
import '../../shared/models/calendar_import_record.dart';
import '../../shared/models/routine.dart';
import '../../shared/models/routine_day.dart';
import '../../shared/models/task.dart';
import '../../shared/models/user_profile.dart';
import '../../shared/models/enums.dart';
import '../services/backup_service.dart';
import '../utils/habit_id.dart';

/// Migrações de dados versionadas pelo campo [UserProfile.schemaVersion].
///
/// Todas as etapas são idempotentes: podem rodar novamente (ex.: após importar
/// um backup antigo) sem duplicar ou corromper dados.
class MigrationService {
  MigrationService._();

  static const int currentSchemaVersion = 6;
  static const Uuid _uuid = Uuid();

  /// Hook opcional para testes definirem diretório de backup pré-migração.
  static Future<Directory> Function()? backupDirectoryProvider;

  static Future<void> run(Isar isar) async {
    final profile = await isar.userProfiles.get(1);
    if (profile == null) return;
    if (profile.schemaVersion >= currentSchemaVersion) return;

    // Backup pré-migração (best-effort: nunca impede a migração se path_provider não estiver disponível em testes)
    await _writePreMigrationSnapshot(isar, profile.schemaVersion);

    try {
      if (profile.schemaVersion < 2) {
        await _migrateToV2(isar);
      }
      if (profile.schemaVersion < 3) {
        await _migrateToV3(isar);
      }
      if (profile.schemaVersion < 4) {
        await _migrateToV4(isar);
      }
      if (profile.schemaVersion < 5) {
        await _migrateToV5(isar);
      }
      if (profile.schemaVersion < 6) {
        await _migrateToV6(isar);
      }

      // R-07: reler profile dentro do writeTxn para não sobrescrever campos alterados durante a migração
      await isar.writeTxn(() async {
        final freshProfile = await isar.userProfiles.get(1);
        if (freshProfile != null) {
          freshProfile.schemaVersion = currentSchemaVersion;
          await isar.userProfiles.put(freshProfile);
        }
      });
    } catch (e) {
      // Não bloqueia a abertura do app; tenta novamente no próximo boot.
      debugPrint('MigrationService error: $e');
    }
  }

  static Future<File?> _writePreMigrationSnapshot(
    Isar isar,
    int fromVersion,
  ) async {
    try {
      final dir = backupDirectoryProvider != null
          ? await backupDirectoryProvider!()
          : await getApplicationDocumentsDirectory();
      final backupDir = Directory('${dir.path}/migration_backups');
      if (!await backupDir.exists()) {
        await backupDir.create(recursive: true);
      }
      final json = await BackupService(isar).exportBackupData();
      final stamp = DateTime.now().millisecondsSinceEpoch;
      final file = File(
        '${backupDir.path}/pre_v${fromVersion}_to_v${currentSchemaVersion}_$stamp.json',
      );
      await file.writeAsString(json);
      // Mantém no máximo os 3 snapshots pré-migração mais recentes (sem acúmulo ilimitado)
      try {
        final existing =
            (await backupDir.list().toList())
                .whereType<File>()
                .where((f) => f.path.endsWith('.json'))
                .toList()
              ..sort((a, b) => b.path.compareTo(a.path));
        for (int i = 3; i < existing.length; i++) {
          await existing[i].delete();
        }
      } catch (_) {}
      return file;
    } catch (e) {
      debugPrint('Pre-migration backup skipped: $e');
      return null;
    }
  }

  /// v2: identidade de hábitos azuis (habitId/cadenceAnchor) e limpeza das
  /// cópias de tasks de fim de semana que se duplicavam a cada sábado.
  static Future<void> _migrateToV2(Isar isar) async {
    // ── 1. habitId para tasks azuis existentes ────────────────────
    final blues = await isar.tasks
        .filter()
        .colorEqualTo(TaskColor.blue)
        .findAll();
    final groups = <String, List<Task>>{};
    for (final t in blues) {
      groups.putIfAbsent(t.text.trim().toLowerCase(), () => []).add(t);
    }

    final toPut = <Task>[];
    for (final group in groups.values) {
      group.sort((a, b) => a.id.compareTo(b.id));
      final existingId = group
          .map((t) => t.habitId)
          .firstWhere((h) => h != null, orElse: () => null);
      final habitId = existingId ?? HabitIdGenerator.generate();
      final latest = group.last;
      final anchor =
          latest.cadenceAnchor ??
          DateTime(
            latest.createdAt.year,
            latest.createdAt.month,
            latest.createdAt.day,
          );

      for (final t in group) {
        bool changed = false;
        if (t.habitId == null) {
          t.habitId = habitId;
          changed = true;
        }
        if (t.cadenceAnchor == null) {
          t.cadenceAnchor = anchor;
          changed = true;
        }
        if (changed) toPut.add(t);
      }
    }

    // ── 2. Cópias de fim de semana (vinculadas a uma rotina) ──────
    final linkedIds = <int>{};
    final allDays = await isar.routineDays.where().findAll();
    for (final d in allDays) {
      await d.tasks.load();
      linkedIds.addAll(d.tasks.map((t) => t.id));
    }

    final weekend = await isar.tasks
        .filter()
        .isWeekendTaskEqualTo(true)
        .weekendOriginIdIsNull()
        .findAll();
    final originals = weekend.where((t) => !linkedIds.contains(t.id)).toList();
    final originalByText = <String, Task>{
      for (final o in originals) o.text.trim().toLowerCase(): o,
    };

    for (final t in weekend) {
      if (!linkedIds.contains(t.id)) continue; // é original (vive solto)
      final origin = originalByText[t.text.trim().toLowerCase()];
      if (origin != null && origin.id != t.id) {
        t.weekendOriginId = origin.id;
        toPut.add(t);
      }
    }

    if (toPut.isNotEmpty) {
      await isar.writeTxn(() => isar.tasks.putAll(toPut));
    }
    debugPrint('MigrationService v2: ${toPut.length} tasks atualizadas.');
  }

  /// v3: extração do catálogo mestre BlueHabit (Arquitetura 3-B) a partir
  /// das tasks azuis existentes no histórico.
  static Future<void> _migrateToV3(Isar isar) async {
    final blues = await isar.tasks
        .filter()
        .colorEqualTo(TaskColor.blue)
        .findAll();
    if (blues.isEmpty) return;

    final groups = <String, List<Task>>{};
    for (final t in blues) {
      final key = (t.habitId != null && t.habitId!.trim().isNotEmpty)
          ? t.habitId!.trim()
          : t.text.trim().toLowerCase();
      groups.putIfAbsent(key, () => []).add(t);
    }

    final habitsToPut = <BlueHabit>[];
    final tasksToUpdate = <Task>[];

    final allTasks = await isar.tasks.where().findAll();
    final latestAnyColorByHabitId = <String, Task>{};
    for (final t in allTasks) {
      final hid = t.habitId?.trim();
      if (hid == null || hid.isEmpty) continue;
      final cur = latestAnyColorByHabitId[hid];
      if (cur == null || t.id > cur.id) {
        latestAnyColorByHabitId[hid] = t;
      }
    }

    for (final entry in groups.entries) {
      final group = entry.value;
      group.sort((a, b) => a.id.compareTo(b.id));

      final existingHabitId = group
          .map((t) => t.habitId)
          .firstWhere(
            (h) => h != null && h.trim().isNotEmpty,
            orElse: () => null,
          );
      final habitId = existingHabitId ?? HabitIdGenerator.generate();

      final existingHabit = await isar.blueHabits
          .filter()
          .habitIdEqualTo(habitId)
          .findFirst();

      final latest = group.last;
      final latestAny = latestAnyColorByHabitId[habitId] ?? latest;

      if (existingHabit == null) {
        DivisionType targetDivision = DivisionType.morning;
        final parentDay = await isar.routineDays
            .filter()
            .tasks((q) => q.idEqualTo(latest.id))
            .findFirst();
        if (parentDay != null && parentDay.division != DivisionType.tomorrow) {
          targetDivision = parentDay.division;
        }

        // O estado ativo deve refletir a ocorrência MAIS RECENTE desse habitId
        // (e não group.any), evitando ressuscitar hábitos encerrados ou convertidos em 1.0.0.
        final isActive =
            latestAny.color == TaskColor.blue &&
            latestAny.isRecurrenceActive &&
            latestAny.recurrenceEndDate == null &&
            !latestAny.isWeekendTask;
        final habit = BlueHabit()
          ..habitId = habitId
          ..text = latest.text.trim()
          ..frequency = latest.frequency
          ..frequencyDays = List<int>.from(latest.frequencyDays)
          ..targetDivision = targetDivision
          ..alarmTime = latest.alarmTime
          ..alarmRepeat = latest.alarmRepeat
          ..alarmFullScreen = latest.alarmFullScreen
          ..isActive = isActive
          ..recurrenceEndDate = latest.recurrenceEndDate
          ..cadenceAnchor =
              latest.cadenceAnchor ??
              DateTime(
                latest.createdAt.year,
                latest.createdAt.month,
                latest.createdAt.day,
              )
          ..createdAt = group.first.createdAt
          ..updatedAt = DateTime.now();

        habitsToPut.add(habit);
      }

      for (final t in group) {
        if (t.habitId != habitId) {
          t.habitId = habitId;
          tasksToUpdate.add(t);
        }
      }
    }

    if (habitsToPut.isNotEmpty || tasksToUpdate.isNotEmpty) {
      await isar.writeTxn(() async {
        if (habitsToPut.isNotEmpty) {
          await isar.blueHabits.putAll(habitsToPut);
        }
        if (tasksToUpdate.isNotEmpty) {
          await isar.tasks.putAll(tasksToUpdate);
        }
      });
    }

    debugPrint(
      'MigrationService v3: ${habitsToPut.length} BlueHabits criados, '
      '${tasksToUpdate.length} tasks vinculadas ao habitId.',
    );
  }

  /// v4 (Fase 3): atribui identidade lógica estável (`rootId`), separa datas
  /// (`dueDate`, `occurrenceDate`, `completedAt`, `archivedAt`), preserva alarmes
  /// independentes de vermelhas e define ciclo de vida em rotinas preexistentes.
  ///
  /// NUNCA agrupa tarefas antigas apenas por título igual — só compartilha
  /// `rootId` quando há vínculo relacional explícito (`weekendOriginId`).
  static Future<void> _migrateToV4(Isar isar) async {
    final allTasks = await isar.tasks.where().findAll();
    final taskById = <int, Task>{for (final t in allTasks) t.id: t};

    // Mapear cada task à data da rotina que a contém (para preencher occurrenceDate)
    final taskRoutineDate = <int, DateTime>{};
    final allRoutines = await isar.routines.where().findAll();
    final routinesToUpdate = <Routine>[];
    for (final r in allRoutines) {
      if (!r.autoPrepared &&
          r.lifecycleState == RoutineLifecycleState.prepared) {
        r.lifecycleState = RoutineLifecycleState.started;
        routinesToUpdate.add(r);
      }
      await r.days.load();
      final normDate = DateTime(r.date.year, r.date.month, r.date.day);
      for (final d in r.days) {
        await d.tasks.load();
        for (final t in d.tasks) {
          taskRoutineDate[t.id] = normDate;
        }
      }
    }

    final tasksToUpdate = <Task>[];

    // Passo 1: garantir rootId em origens (sem weekendOriginId) primeiro
    for (final t in allTasks) {
      if (t.weekendOriginId != null) continue;
      bool changed = false;
      if (t.rootId == null || t.rootId!.isEmpty) {
        t.rootId = _uuid.v4();
        changed = true;
      }
      if (t.occurrenceDate == null && taskRoutineDate.containsKey(t.id)) {
        t.occurrenceDate = taskRoutineDate[t.id];
        changed = true;
      }
      if (t.color == TaskColor.red &&
          t.scheduledDate != null &&
          t.dueDate == null) {
        t.dueDate = t.scheduledDate;
        changed = true;
      }
      if (t.color == TaskColor.red && t.hasAlarm && !t.alarmIndependent) {
        t.alarmIndependent = true;
        changed = true;
      }
      if (t.status == TaskStatus.completed && t.completedAt == null) {
        t.completedAt = t.completedOnDate ?? t.createdAt;
        changed = true;
      }
      if (t.isWeekendTask &&
          t.weekendOriginId == null &&
          t.status == TaskStatus.completed &&
          t.archivedAt == null) {
        t.archivedAt = t.completedAt ?? t.completedOnDate ?? t.createdAt;
        changed = true;
      }
      if (changed) tasksToUpdate.add(t);
    }

    // Passo 2: cópias com weekendOriginId explícito herdam o rootId da origem
    for (final t in allTasks) {
      if (t.weekendOriginId == null) continue;
      bool changed = false;
      final origin = taskById[t.weekendOriginId!];
      final targetRootId = origin?.rootId ?? _uuid.v4();
      if (t.rootId != targetRootId) {
        t.rootId = targetRootId;
        changed = true;
      }
      if (t.occurrenceDate == null && taskRoutineDate.containsKey(t.id)) {
        t.occurrenceDate = taskRoutineDate[t.id];
        changed = true;
      }
      if (t.color == TaskColor.red &&
          t.scheduledDate != null &&
          t.dueDate == null) {
        t.dueDate = t.scheduledDate;
        changed = true;
      }
      if (t.status == TaskStatus.completed && t.completedAt == null) {
        t.completedAt = t.completedOnDate ?? t.createdAt;
        changed = true;
      }
      if (origin != null &&
          origin.status == TaskStatus.completed &&
          t.status != TaskStatus.completed) {
        t.status = TaskStatus.completed;
        t.completedAt =
            origin.completedAt ?? origin.completedOnDate ?? t.createdAt;
        t.completedOnDate = t.completedAt;
        changed = true;
      } else if (origin != null &&
          t.status == TaskStatus.completed &&
          origin.status != TaskStatus.completed) {
        origin.status = TaskStatus.completed;
        origin.completedAt = t.completedAt ?? t.completedOnDate ?? t.createdAt;
        origin.completedOnDate = origin.completedAt;
        if (origin.isWeekendTask && origin.weekendOriginId == null) {
          origin.archivedAt = origin.completedAt;
        }
        if (!tasksToUpdate.any((e) => e.id == origin.id)) {
          tasksToUpdate.add(origin);
        }
      }
      if (changed) tasksToUpdate.add(t);
    }

    if (tasksToUpdate.isNotEmpty || routinesToUpdate.isNotEmpty) {
      await isar.writeTxn(() async {
        if (tasksToUpdate.isNotEmpty) {
          await isar.tasks.putAll(tasksToUpdate);
        }
        if (routinesToUpdate.isNotEmpty) {
          await isar.routines.putAll(routinesToUpdate);
        }
      });
    }

    debugPrint(
      'MigrationService v4: ${tasksToUpdate.length} tasks migradas com rootId/datas, '
      '${routinesToUpdate.length} rotinas atualizadas.',
    );
  }

  /// v5: saneia BlueHabits que tenham sido reativados indevidamente pela v3 (`group.any`)
  /// quando a ocorrência mais recente daquele `habitId` já havia sido encerrada,
  /// convertida para outra cor (ex.: vermelha em 1.0.0) ou movida ao fim de semana.
  static Future<void> _migrateToV5(Isar isar) async {
    final activeHabits = await isar.blueHabits
        .filter()
        .isActiveEqualTo(true)
        .findAll();
    if (activeHabits.isEmpty) return;

    final allTasks = await isar.tasks.where().findAll();
    final latestByHabitId = <String, Task>{};
    for (final t in allTasks) {
      final hid = t.habitId?.trim();
      if (hid == null || hid.isEmpty) continue;
      final cur = latestByHabitId[hid];
      if (cur == null || t.id > cur.id) {
        latestByHabitId[hid] = t;
      }
    }

    final toDeactivate = <BlueHabit>[];
    for (final habit in activeHabits) {
      final latest = latestByHabitId[habit.habitId];
      if (latest == null) continue;
      final shouldBeActive =
          latest.color == TaskColor.blue &&
          latest.isRecurrenceActive &&
          latest.recurrenceEndDate == null &&
          !latest.isWeekendTask;
      if (!shouldBeActive) {
        habit.isActive = false;
        habit.recurrenceEndDate ??=
            latest.recurrenceEndDate ?? latest.createdAt;
        habit.updatedAt = DateTime.now();
        toDeactivate.add(habit);
      }
    }

    if (toDeactivate.isNotEmpty) {
      await isar.writeTxn(() async {
        await isar.blueHabits.putAll(toDeactivate);
      });
    }
    debugPrint(
      'MigrationService v5: ${toDeactivate.length} BlueHabits encerrados/convertidos saneados.',
    );
  }

  /// v6: inicializa o catálogo de soberania local [CalendarImportRecord] e os campos
  /// opcionais da ponte ChatGPT Plus ↔ Google Calendar no [UserProfile].
  static Future<void> _migrateToV6(Isar isar) async {
    final count = await isar.calendarImportRecords.count();
    debugPrint('MigrationService v6: coleção CalendarImportRecord pronta ($count registros).');
  }
}
