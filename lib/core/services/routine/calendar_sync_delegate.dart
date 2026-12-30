import 'dart:convert';
import 'dart:io';

import 'package:calendar_bridge/calendar_bridge.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:isar/isar.dart';
import 'package:uuid/uuid.dart';

import '../../../shared/models/blue_habit.dart';
import '../../../shared/models/calendar_import_record.dart';
import '../../../shared/models/enums.dart';
import '../../../shared/models/routine.dart';
import '../../../shared/models/routine_day.dart';
import '../../../shared/models/task.dart';
import '../../../shared/models/user_profile.dart';
import '../../utils/blue_cadence.dart';
import '../../utils/habit_id.dart';
import '../alarm_reconciler.dart';
import '../alarm_service.dart';
import '../calendar/calendar_event_parser.dart';
import '../routine_service.dart';

/// Relatório estruturado de uma execução idempotente do [CalendarSyncDelegate].
class CalendarSyncReport {
  final bool bridgeDisabled;
  final bool permissionMissing;
  final bool calendarNotFound;
  final bool primaryCalendarBlocked;
  final bool throttled;
  final int importedTasks;
  final int importedHabits;
  final int deferredFutureWhiteTasks;
  final int materializedDeferredTasks;
  final int updatedEntities;
  final int skippedUnchanged;
  final int skippedTombstones;
  final int skippedLocallyModified;
  final List<String> newlyImportedExternalKeys;

  const CalendarSyncReport({
    this.bridgeDisabled = false,
    this.permissionMissing = false,
    this.calendarNotFound = false,
    this.primaryCalendarBlocked = false,
    this.throttled = false,
    this.importedTasks = 0,
    this.importedHabits = 0,
    this.deferredFutureWhiteTasks = 0,
    this.materializedDeferredTasks = 0,
    this.updatedEntities = 0,
    this.skippedUnchanged = 0,
    this.skippedTombstones = 0,
    this.skippedLocallyModified = 0,
    this.newlyImportedExternalKeys = const [],
  });

  int get totalNewVisibleCount =>
      importedTasks + importedHabits + materializedDeferredTasks;

  bool get hasAnyChange =>
      totalNewVisibleCount > 0 ||
      deferredFutureWhiteTasks > 0 ||
      updatedEntities > 0;
}

/// Motor central de sincronização unidirecional (Google Calendar → TaskTasker)
/// com Soberania Local Absoluta (*Import-Once + Tombstone + Fila Diferida de Brancas*).
class CalendarSyncDelegate {
  CalendarSyncDelegate._();

  static const Uuid _uuid = Uuid();
  static DateTime Function() clock = DateTime.now;
  static Duration resumeThrottle = const Duration(seconds: 30);

  static Future<CalendarSyncReport>? _activeRun;
  static DateTime? _lastAutoSyncAttemptAt;

  static void resetThrottleForTests() {
    _lastAutoSyncAttemptAt = null;
  }

  // ── Ganchos Transacionais de Soberania Local (chamados dentro de writeTxn) ──

  static Future<void> markDeletedByRootIdInTxn(
    Isar isar,
    String? rootId,
    DateTime now,
  ) async {
    if (rootId == null || rootId.isEmpty) return;
    final records = await isar.calendarImportRecords
        .filter()
        .linkedRootIdEqualTo(rootId)
        .findAll();
    if (records.isEmpty) return;
    for (final r in records) {
      r.userDeleted = true;
      r.deferredUntilDate = null;
      r.deferredPayloadJson = null;
      r.updatedAt = now;
    }
    await isar.calendarImportRecords.putAll(records);
  }

  static Future<void> markDeletedByHabitIdInTxn(
    Isar isar,
    String? habitId,
    DateTime now,
  ) async {
    if (habitId == null || habitId.isEmpty) return;
    final records = await isar.calendarImportRecords
        .filter()
        .linkedHabitIdEqualTo(habitId)
        .findAll();
    if (records.isEmpty) return;
    for (final r in records) {
      r.userDeleted = true;
      r.deferredUntilDate = null;
      r.deferredPayloadJson = null;
      r.updatedAt = now;
    }
    await isar.calendarImportRecords.putAll(records);
  }

  static Future<void> markModifiedByRootIdInTxn(
    Isar isar,
    String? rootId,
    DateTime now,
  ) async {
    if (rootId == null || rootId.isEmpty) return;
    final records = await isar.calendarImportRecords
        .filter()
        .linkedRootIdEqualTo(rootId)
        .findAll();
    if (records.isEmpty) return;
    final toPut = <CalendarImportRecord>[];
    for (final r in records) {
      if (!r.locallyModified) {
        r.locallyModified = true;
        r.updatedAt = now;
        toPut.add(r);
      }
    }
    if (toPut.isNotEmpty) {
      await isar.calendarImportRecords.putAll(toPut);
    }
  }

  static Future<void> markTaskModifiedInTxn(
    Isar isar,
    Task task,
    DateTime now,
  ) async {
    await markModifiedByRootIdInTxn(isar, task.rootId, now);
    if (task.habitId != null && task.habitId!.isNotEmpty) {
      await markModifiedByHabitIdInTxn(isar, task.habitId, now);
    }
  }

  static Future<void> markModifiedByHabitIdInTxn(
    Isar isar,
    String? habitId,
    DateTime now,
  ) async {
    if (habitId == null || habitId.isEmpty) return;
    final records = await isar.calendarImportRecords
        .filter()
        .linkedHabitIdEqualTo(habitId)
        .findAll();
    if (records.isEmpty) return;
    final toPut = <CalendarImportRecord>[];
    for (final r in records) {
      if (!r.locallyModified) {
        r.locallyModified = true;
        r.updatedAt = now;
        toPut.add(r);
      }
    }
    if (toPut.isNotEmpty) {
      await isar.calendarImportRecords.putAll(toPut);
    }
  }

  // ── Consultas de Tarefas Brancas Diferidas ─────────────────────────────────

  static Future<List<CalendarImportRecord>> getPendingDeferredWhiteRecords(
    Isar isar,
  ) async {
    final list = await isar.calendarImportRecords
        .filter()
        .userDeletedEqualTo(false)
        .and()
        .deferredUntilDateIsNotNull()
        .findAll();
    list.sort(
      (a, b) => (a.deferredUntilDate ?? a.importedAt)
          .compareTo(b.deferredUntilDate ?? b.importedAt),
    );
    return list;
  }

  static Future<void> cancelDeferredRecord(Isar isar, int recordId) async {
    final now = clock();
    await isar.writeTxn(() async {
      final rec = await isar.calendarImportRecords.get(recordId);
      if (rec == null) return;
      rec.userDeleted = true;
      rec.deferredUntilDate = null;
      rec.deferredPayloadJson = null;
      rec.updatedAt = now;
      await isar.calendarImportRecords.put(rec);
    });
    try {
      await AlarmReconciler.reconcile(isar);
    } catch (e) {
      debugPrint('cancelDeferredRecord reconcile warning: $e');
    }
  }

  // ── Desfazer Lote Recém-Importado (SnackBar Undo) ──────────────────────────

  static Future<int> undoImportBatch(
    Isar isar,
    List<String> externalKeys,
  ) async {
    if (externalKeys.isEmpty) return 0;
    final now = clock();
    final taskIdsToCancelAlarms = <int>[];
    final habitIdsToCancelAlarms = <String>[];
    int undone = 0;

    await isar.writeTxn(() async {
      for (final key in externalKeys) {
        final rec = await isar.calendarImportRecords
            .filter()
            .externalKeyEqualTo(key)
            .findFirst();
        if (rec == null) continue;

        if (rec.linkedRootId != null && rec.linkedRootId!.isNotEmpty) {
          final tasks = await isar.tasks
              .filter()
              .rootIdEqualTo(rec.linkedRootId)
              .findAll();
          for (final t in tasks) {
            final days = await isar.routineDays
                .filter()
                .tasks((q) => q.idEqualTo(t.id))
                .findAll();
            for (final d in days) {
              await d.tasks.load();
              d.tasks.removeWhere((x) => x.id == t.id);
              await d.tasks.save();
            }
            taskIdsToCancelAlarms.add(t.id);
            await isar.tasks.delete(t.id);
          }
        }

        if (rec.linkedHabitId != null && rec.linkedHabitId!.isNotEmpty) {
          final hid = rec.linkedHabitId!;
          habitIdsToCancelAlarms.add(hid);
          final habit = await isar.blueHabits
              .filter()
              .habitIdEqualTo(hid)
              .findFirst();
          if (habit != null) {
            await isar.blueHabits.delete(habit.id);
          }
          final occurrences = await isar.tasks
              .filter()
              .habitIdEqualTo(hid)
              .findAll();
          for (final t in occurrences) {
            final days = await isar.routineDays
                .filter()
                .tasks((q) => q.idEqualTo(t.id))
                .findAll();
            for (final d in days) {
              await d.tasks.load();
              d.tasks.removeWhere((x) => x.id == t.id);
              await d.tasks.save();
            }
            taskIdsToCancelAlarms.add(t.id);
            await isar.tasks.delete(t.id);
          }
        }

        rec.userDeleted = true;
        rec.deferredUntilDate = null;
        rec.deferredPayloadJson = null;
        rec.updatedAt = now;
        await isar.calendarImportRecords.put(rec);
        undone++;
      }
    });

    for (final tid in taskIdsToCancelAlarms) {
      await AlarmService.cancelAllForTask(tid);
    }
    for (final hid in habitIdsToCancelAlarms) {
      await AlarmService.cancelHabitAlarms(hid);
    }
    try {
      await AlarmReconciler.reconcile(isar);
    } catch (e) {
      debugPrint('undoImportBatch reconcile warning: $e');
    }
    return undone;
  }

  // ── Execução Principal de Sincronização ────────────────────────────────────

  static Future<CalendarSyncReport> sync(
    Isar isar, {
    CalendarBridgeClient? bridgeOverride,
    bool force = false,
    bool triggerAccountSync = false,
  }) {
    if (_activeRun != null) return _activeRun!;
    final future = _withCrossIsolateLock(
      isar,
      () => _syncInternal(
        isar,
        bridge: bridgeOverride ?? MethodChannelCalendarBridge.instance,
        force: force,
        triggerAccountSync: triggerAccountSync,
      ),
    );
    _activeRun = future;
    future.whenComplete(() => _activeRun = null);
    return future;
  }

  static Future<CalendarSyncReport> _withCrossIsolateLock(
    Isar isar,
    Future<CalendarSyncReport> Function() body,
  ) async {
    RandomAccessFile? raf;
    try {
      final dirPath = isar.directory;
      if (dirPath != null && dirPath.isNotEmpty) {
        final lockFile = File('$dirPath/tasktasker_calendar_sync.lock');
        raf = await lockFile.open(mode: FileMode.write);
        await raf.lock(FileLock.blockingExclusive);
      }
    } catch (_) {
      raf = null;
    }
    try {
      return await body();
    } finally {
      if (raf != null) {
        try {
          await raf.unlock();
        } catch (_) {}
        try {
          await raf.close();
        } catch (_) {}
      }
    }
  }

  static Future<CalendarSyncReport> _syncInternal(
    Isar isar, {
    required CalendarBridgeClient bridge,
    required bool force,
    required bool triggerAccountSync,
  }) async {
    final now = clock();
    final today = DateTime(now.year, now.month, now.day);
    final routineService = RoutineService(isar, clock: () => now);

    // 1. Materializar tarefas `#branca` diferidas cujo dia D chegou hoje (mesmo offline/ponte desligada)
    final materializedResult = await _processDueDeferredRecords(
      isar: isar,
      routineService: routineService,
      today: today,
      now: now,
    );

    final profile = await isar.userProfiles.get(1);
    if (profile == null || !profile.calendarBridgeEnabled) {
      if (materializedResult.materializedCount > 0 || materializedResult.expiredCount > 0) {
        try {
          await AlarmReconciler.reconcile(isar);
        } catch (_) {}
      }
      return CalendarSyncReport(
        bridgeDisabled: true,
        materializedDeferredTasks: materializedResult.materializedCount,
        newlyImportedExternalKeys: materializedResult.materializedKeys,
      );
    }

    // 2. Throttle de 30s em retomadas rápidas de tela (`AppLifecycleState.resumed`)
    if (!force &&
        _lastAutoSyncAttemptAt != null &&
        now.difference(_lastAutoSyncAttemptAt!).abs() < resumeThrottle) {
      if (materializedResult.materializedCount > 0) {
        try {
          await AlarmReconciler.reconcile(isar);
        } catch (_) {}
      }
      return CalendarSyncReport(
        throttled: true,
        materializedDeferredTasks: materializedResult.materializedCount,
        newlyImportedExternalKeys: materializedResult.materializedKeys,
      );
    }
    _lastAutoSyncAttemptAt = now;

    // 3. Verificar permissão READ_CALENDAR
    final hasPerm = await bridge.checkPermission();
    if (!hasPerm) {
      return CalendarSyncReport(
        permissionMissing: true,
        materializedDeferredTasks: materializedResult.materializedCount,
        newlyImportedExternalKeys: materializedResult.materializedKeys,
      );
    }

    if (triggerAccountSync &&
        profile.linkedCalendarAccount != null &&
        profile.linkedCalendarAccount!.trim().isNotEmpty) {
      await bridge.requestAccountSync(
        accountName: profile.linkedCalendarAccount!,
        accountType: profile.linkedCalendarAccountType ?? 'com.google',
      );
    }

    // 4. Localizar a agenda vinculada (com rebind seguro pós-restore e bloqueio da agenda principal)
    final calendars = await bridge.listCalendars();
    final targetCal = _resolveLinkedCalendar(profile, calendars);
    if (targetCal == null) {
      return CalendarSyncReport(
        calendarNotFound: true,
        materializedDeferredTasks: materializedResult.materializedCount,
        newlyImportedExternalKeys: materializedResult.materializedKeys,
      );
    }
    if (targetCal.isPrimary) {
      return CalendarSyncReport(
        primaryCalendarBlocked: true,
        materializedDeferredTasks: materializedResult.materializedCount,
        newlyImportedExternalKeys: materializedResult.materializedKeys,
      );
    }

    // Atualiza vínculo local se o _ID do Android mudou após restaurar backup em outro aparelho
    if (profile.linkedCalendarId != targetCal.id ||
        (profile.linkedCalendarOwnerAccount ?? '').isEmpty &&
            targetCal.ownerAccount.isNotEmpty) {
      await isar.writeTxn(() async {
        final fresh = await isar.userProfiles.get(1);
        if (fresh != null) {
          fresh.linkedCalendarId = targetCal.id;
          if (targetCal.ownerAccount.isNotEmpty) {
            fresh.linkedCalendarOwnerAccount = targetCal.ownerAccount;
          }
          if (targetCal.accountName.isNotEmpty) {
            fresh.linkedCalendarAccount = targetCal.accountName;
          }
          if (targetCal.accountType.isNotEmpty) {
            fresh.linkedCalendarAccountType = targetCal.accountType;
          }
          await isar.userProfiles.put(fresh);
        }
      });
    }

    final globalScope = targetCal.ownerAccount.trim().isNotEmpty
        ? targetCal.ownerAccount.trim()
        : (profile.linkedCalendarOwnerAccount?.trim().isNotEmpty == true
            ? profile.linkedCalendarOwnerAccount!.trim()
            : 'cal_${targetCal.id}');

    // 5. Consultar eventos recentes/futuros e séries recorrentes da agenda secundária
    final windowStart = today.subtract(const Duration(days: 14));
    final rawEvents = await bridge.queryEvents(
      calendarId: targetCal.id,
      windowStartMs: windowStart.millisecondsSinceEpoch,
      includeCancelled: false,
    );

    int importedTasks = 0;
    int importedHabits = 0;
    int deferredWhite = 0;
    int updatedEntities = 0;
    int skippedUnchanged = 0;
    int skippedTombstones = 0;
    int skippedLocallyModified = 0;
    final newKeys = <String>[...materializedResult.materializedKeys];

    for (final raw in rawEvents) {
      // Exceções individuais de séries recorrentes (ORIGINAL_SYNC_ID) são ignoradas
      // para não duplicarem hábitos azuis já representados pela série mestre.
      if (raw.originalSyncId != null && raw.originalSyncId!.trim().isNotEmpty) {
        skippedUnchanged++;
        continue;
      }
      final parsed = CalendarEventParser.parse(
        raw,
        referenceToday: today,
        calendarGlobalScope: globalScope,
      );
      if (parsed == null) continue;

      final existing = await isar.calendarImportRecords
          .filter()
          .externalKeyEqualTo(parsed.externalKey)
          .findFirst();

      if (existing != null) {
        if (existing.userDeleted) {
          skippedTombstones++;
          continue;
        }
        if (existing.contentFingerprint == parsed.contentFingerprint) {
          skippedUnchanged++;
          continue;
        }
        if (existing.locallyModified) {
          skippedLocallyModified++;
          continue;
        }

        final didUpdate = await _applyRemoteUpdateToUntouchedEntity(
          isar: isar,
          routineService: routineService,
          record: existing,
          parsed: parsed,
          calendarId: targetCal.id,
          today: today,
          now: now,
        );
        if (didUpdate) {
          updatedEntities++;
        } else {
          skippedLocallyModified++;
        }
        continue;
      }

      // Novo evento nunca visto antes
      final outcome = await _importNewParsedEvent(
        isar: isar,
        routineService: routineService,
        parsed: parsed,
        calendarId: targetCal.id,
        today: today,
        now: now,
      );
      switch (outcome) {
        case _NewImportOutcome.importedTask:
          importedTasks++;
          newKeys.add(parsed.externalKey);
          break;
        case _NewImportOutcome.importedHabit:
          importedHabits++;
          newKeys.add(parsed.externalKey);
          break;
        case _NewImportOutcome.deferredWhite:
          deferredWhite++;
          break;
        case _NewImportOutcome.skippedExpiredWhite:
          skippedUnchanged++;
          break;
      }
    }

    await isar.writeTxn(() async {
      final fresh = await isar.userProfiles.get(1);
      if (fresh != null) {
        fresh.lastCalendarSyncAt = now;
        await isar.userProfiles.put(fresh);
      }
    });

    final report = CalendarSyncReport(
      importedTasks: importedTasks,
      importedHabits: importedHabits,
      deferredFutureWhiteTasks: deferredWhite,
      materializedDeferredTasks: materializedResult.materializedCount,
      updatedEntities: updatedEntities,
      skippedUnchanged: skippedUnchanged,
      skippedTombstones: skippedTombstones,
      skippedLocallyModified: skippedLocallyModified,
      newlyImportedExternalKeys: newKeys,
    );

    if (report.hasAnyChange || materializedResult.expiredCount > 0) {
      try {
        await AlarmReconciler.reconcile(isar);
      } catch (e) {
        debugPrint('CalendarSyncDelegate reconcile warning: $e');
      }
    }

    return report;
  }

  static DeviceCalendarInfo? _resolveLinkedCalendar(
    UserProfile profile,
    List<DeviceCalendarInfo> calendars,
  ) {
    if (calendars.isEmpty) return null;

    final ownerTarget = profile.linkedCalendarOwnerAccount?.trim().toLowerCase();
    if (ownerTarget != null && ownerTarget.isNotEmpty) {
      for (final c in calendars) {
        if (!c.isPrimary && c.ownerAccount.trim().toLowerCase() == ownerTarget) {
          return c;
        }
      }
    }

    final idTarget = profile.linkedCalendarId?.trim();
    if (idTarget != null && idTarget.isNotEmpty) {
      for (final c in calendars) {
        if (c.id == idTarget) return c;
      }
    }

    final nameTarget = profile.linkedCalendarName?.trim().toLowerCase();
    if (nameTarget != null && nameTarget.isNotEmpty) {
      for (final c in calendars) {
        if (!c.isPrimary && c.displayName.trim().toLowerCase() == nameTarget) {
          return c;
        }
      }
    }

    return null;
  }

  static Future<({int materializedCount, int expiredCount, List<String> materializedKeys})>
      _processDueDeferredRecords({
    required Isar isar,
    required RoutineService routineService,
    required DateTime today,
    required DateTime now,
  }) async {
    final pending = await isar.calendarImportRecords
        .filter()
        .userDeletedEqualTo(false)
        .and()
        .deferredUntilDateIsNotNull()
        .findAll();
    if (pending.isEmpty) {
      return (materializedCount: 0, expiredCount: 0, materializedKeys: const <String>[]);
    }

    int materialized = 0;
    int expired = 0;
    final keys = <String>[];

    for (final rec in pending) {
      final defRaw = rec.deferredUntilDate!;
      final defDay = DateTime(defRaw.year, defRaw.month, defRaw.day);

      if (defDay.isAfter(today)) continue;

      if (defDay.isBefore(today) || rec.deferredPayloadJson == null) {
        // Task branca de um dia anterior não aberto expira sem criar histórico falso.
        await isar.writeTxn(() async {
          rec.deferredUntilDate = null;
          rec.deferredPayloadJson = null;
          rec.updatedAt = now;
          await isar.calendarImportRecords.put(rec);
        });
        expired++;
        continue;
      }

      // Hoje == defDay: materializar na divisão planejada da rotina de hoje!
      try {
        final decoded = jsonDecode(rec.deferredPayloadJson!) as Map<String, dynamic>;
        final parsed = ParsedCalendarEvent.fromDeferredJson(decoded);
        final rootId = await _insertSingleTaskIntoDestination(
          isar: isar,
          routineService: routineService,
          parsed: parsed,
          today: today,
          now: now,
        );
        await isar.writeTxn(() async {
          rec.linkedRootId = rootId;
          rec.deferredUntilDate = null;
          rec.deferredPayloadJson = null;
          rec.updatedAt = now;
          await isar.calendarImportRecords.put(rec);
        });
        materialized++;
        keys.add(rec.externalKey);
      } catch (e) {
        debugPrint('Erro ao materializar tarefa branca diferida (${rec.externalKey}): $e');
      }
    }

    return (
      materializedCount: materialized,
      expiredCount: expired,
      materializedKeys: keys,
    );
  }

  static Future<_NewImportOutcome> _importNewParsedEvent({
    required Isar isar,
    required RoutineService routineService,
    required ParsedCalendarEvent parsed,
    required String calendarId,
    required DateTime today,
    required DateTime now,
  }) async {
    // 1. Hábito Azul (série recorrente RRULE ou !cor:azul)
    if (parsed.color == TaskColor.blue &&
        parsed.destination == CalendarImportDestination.routineDivision) {
      final habitId = await _insertBlueHabitAndTodayIfEligible(
        isar: isar,
        routineService: routineService,
        parsed: parsed,
        today: today,
        now: now,
      );
      final rec = CalendarImportRecord()
        ..externalKey = parsed.externalKey
        ..calendarId = calendarId
        ..contentFingerprint = parsed.contentFingerprint
        ..linkedHabitId = habitId
        ..importedAt = now
        ..updatedAt = now;
      await isar.writeTxn(() => isar.calendarImportRecords.put(rec));
      return _NewImportOutcome.importedHabit;
    }

    // 2. Task Branca com data no passado (não propaga; grava registro já processado)
    if (parsed.color == TaskColor.standard &&
        parsed.destination == CalendarImportDestination.routineDivision &&
        parsed.eventDate.isBefore(today)) {
      final rec = CalendarImportRecord()
        ..externalKey = parsed.externalKey
        ..calendarId = calendarId
        ..contentFingerprint = parsed.contentFingerprint
        ..importedAt = now
        ..updatedAt = now;
      await isar.writeTxn(() => isar.calendarImportRecords.put(rec));
      return _NewImportOutcome.skippedExpiredWhite;
    }

    // 3. Task Branca agendada para data futura -> fila diferida até o dia D!
    if (parsed.color == TaskColor.standard &&
        parsed.destination == CalendarImportDestination.routineDivision &&
        parsed.eventDate.isAfter(today)) {
      final rec = CalendarImportRecord()
        ..externalKey = parsed.externalKey
        ..calendarId = calendarId
        ..contentFingerprint = parsed.contentFingerprint
        ..deferredUntilDate = parsed.eventDate
        ..deferredPayloadJson = jsonEncode(parsed.toDeferredJson())
        ..importedAt = now
        ..updatedAt = now;
      await isar.writeTxn(() => isar.calendarImportRecords.put(rec));
      return _NewImportOutcome.deferredWhite;
    }

    // 4. Task Branca de hoje, Amarela, Vermelha, @fds ou @inbox -> cria imediatamente!
    final rootId = await _insertSingleTaskIntoDestination(
      isar: isar,
      routineService: routineService,
      parsed: parsed,
      today: today,
      now: now,
    );
    final rec = CalendarImportRecord()
      ..externalKey = parsed.externalKey
      ..calendarId = calendarId
      ..contentFingerprint = parsed.contentFingerprint
      ..linkedRootId = rootId
      ..importedAt = now
      ..updatedAt = now;
    await isar.writeTxn(() => isar.calendarImportRecords.put(rec));
    return _NewImportOutcome.importedTask;
  }

  static Future<String> _insertBlueHabitAndTodayIfEligible({
    required Isar isar,
    required RoutineService routineService,
    required ParsedCalendarEvent parsed,
    required DateTime today,
    required DateTime now,
  }) async {
    final habitId = HabitIdGenerator.generate();
    final targetDivision = parsed.targetDivision == DivisionType.tomorrow
        ? DivisionType.morning
        : parsed.targetDivision;

    final habitAlarm = parsed.alarmTime != null
        ? DateTime(
            today.year,
            today.month,
            today.day,
            parsed.alarmTime!.hour,
            parsed.alarmTime!.minute,
          )
        : null;

    final habit = BlueHabit()
      ..habitId = habitId
      ..text = parsed.cleanTitle
      ..frequency = parsed.rruleSpec?.frequency ?? FrequencyType.daily
      ..frequencyDays = List<int>.from(parsed.rruleSpec?.frequencyDays ?? const [])
      ..targetDivision = targetDivision
      ..alarmTime = habitAlarm
      ..alarmRepeat = parsed.alarmRepeat
      ..alarmFullScreen = parsed.alarmFullScreen
      ..isActive = true
      ..recurrenceEndDate = parsed.rruleSpec?.recurrenceEndDateExclusive
      ..cadenceAnchor = parsed.eventDate
      ..createdAt = now
      ..updatedAt = now;

    // Verifica se o hábito já vale para hoje E se hoje faz parte da cadência (ex.: BYDAY=MO,WE,FR)
    final eligibleToday = !parsed.eventDate.isAfter(today) &&
        BlueCadence.isHabitEligibleOn(habit, today);

    Routine? todayRoutine;
    if (eligibleToday) {
      todayRoutine = await routineService.ensureTodayRoutinePrepared();
    }

    await isar.writeTxn(() async {
      await isar.blueHabits.put(habit);

      if (eligibleToday && todayRoutine != null) {
        final freshRoutine = await isar.routines.get(todayRoutine.id);
        if (freshRoutine != null) {
          await freshRoutine.days.load();
          RoutineDay? targetDay;
          for (final d in freshRoutine.days) {
            if (d.division == targetDivision) {
              targetDay = d;
              break;
            }
          }
          targetDay ??= freshRoutine.days.isNotEmpty ? freshRoutine.days.first : null;
          if (targetDay != null) {
            await targetDay.tasks.load();
            int maxSort = -1;
            for (final t in targetDay.tasks) {
              if (t.sortOrder > maxSort) maxSort = t.sortOrder;
            }
            final subs = parsed.buildIsarSubtasks(now);
            final occurrence = Task()
              ..rootId = _uuid.v4()
              ..text = habit.text
              ..createdAt = now
              ..occurrenceDate = today
              ..plannedDate = today
              ..sortOrder = maxSort + 1
              ..color = TaskColor.blue
              ..status = TaskStatus.active
              ..habitId = habitId
              ..frequency = habit.frequency
              ..frequencyDays = List<int>.from(habit.frequencyDays)
              ..cadenceAnchor = habit.cadenceAnchor
              ..isRecurrenceActive = true
              ..recurrenceEndDate = habit.recurrenceEndDate
              ..alarmTime = habitAlarm
              ..alarmRepeat = habit.alarmRepeat
              ..alarmFullScreen = habit.alarmFullScreen
              ..alarmIndependent = false
              ..subtasks = subs
              ..hasSubtasks = subs.isNotEmpty;
            await isar.tasks.put(occurrence);
            targetDay.tasks.add(occurrence);
            await targetDay.tasks.save();
          }
        }
      }
    });

    return habitId;
  }

  static Future<String> _insertSingleTaskIntoDestination({
    required Isar isar,
    required RoutineService routineService,
    required ParsedCalendarEvent parsed,
    required DateTime today,
    required DateTime now,
  }) async {
    final rootId = _uuid.v4();
    final effectiveColor = parsed.color == TaskColor.blue
        ? TaskColor.standard
        : parsed.color;
    final hasFutureOrRedDate =
        effectiveColor == TaskColor.red || parsed.eventDate.isAfter(today);
    final subs = parsed.buildIsarSubtasks(now);

    if (parsed.destination == CalendarImportDestination.inbox) {
      await isar.writeTxn(() async {
        final task = Task()
          ..rootId = rootId
          ..text = parsed.cleanTitle
          ..createdAt = now
          ..color = effectiveColor
          ..status = TaskStatus.active
          ..isInboxTask = true
          ..plannedDate = parsed.eventDate
          ..scheduledDate = hasFutureOrRedDate ? parsed.eventDate : null
          ..dueDate = hasFutureOrRedDate ? parsed.eventDate : null
          ..alarmTime = parsed.alarmTime
          ..alarmRepeat = parsed.alarmRepeat
          ..alarmFullScreen = parsed.alarmFullScreen
          ..alarmIndependent = parsed.alarmIndependent || effectiveColor == TaskColor.red
          ..subtasks = subs
          ..hasSubtasks = subs.isNotEmpty;
        await isar.tasks.put(task);
      });
      return rootId;
    }

    if (parsed.destination == CalendarImportDestination.weekend) {
      final isWeekendToday =
          today.weekday == DateTime.saturday || today.weekday == DateTime.sunday;
      Routine? todayRoutine;
      if (isWeekendToday) {
        todayRoutine = await routineService.ensureTodayRoutinePrepared();
      }

      await isar.writeTxn(() async {
        final origin = Task()
          ..rootId = rootId
          ..text = parsed.cleanTitle
          ..createdAt = now
          ..color = effectiveColor
          ..status = TaskStatus.active
          ..isWeekendTask = true
          ..scheduledDate = hasFutureOrRedDate ? parsed.eventDate : null
          ..dueDate = hasFutureOrRedDate ? parsed.eventDate : null
          ..alarmTime = parsed.alarmTime
          ..alarmRepeat = parsed.alarmRepeat
          ..alarmFullScreen = parsed.alarmFullScreen
          ..alarmIndependent = parsed.alarmIndependent || effectiveColor == TaskColor.red
          ..subtasks = subs
          ..hasSubtasks = subs.isNotEmpty;
        await isar.tasks.put(origin);

        if (isWeekendToday && todayRoutine != null) {
          final freshRoutine = await isar.routines.get(todayRoutine.id);
          if (freshRoutine != null) {
            await freshRoutine.days.load();
            RoutineDay? targetDay;
            for (final d in freshRoutine.days) {
              if (d.division == parsed.targetDivision) {
                targetDay = d;
                break;
              }
            }
            targetDay ??= freshRoutine.days.isNotEmpty ? freshRoutine.days.first : null;
            if (targetDay != null) {
              await targetDay.tasks.load();
              int maxSort = -1;
              for (final t in targetDay.tasks) {
                if (t.sortOrder > maxSort) maxSort = t.sortOrder;
              }
              final copySubs = parsed.buildIsarSubtasks(now);
              final copy = Task()
                ..rootId = rootId
                ..text = parsed.cleanTitle
                ..createdAt = now
                ..occurrenceDate = today
                ..plannedDate = today
                ..sortOrder = maxSort + 1
                ..color = effectiveColor
                ..status = TaskStatus.active
                ..weekendOriginId = origin.id
                ..scheduledDate = origin.scheduledDate
                ..dueDate = origin.dueDate
                ..alarmTime = parsed.alarmTime
                ..alarmRepeat = parsed.alarmRepeat
                ..alarmFullScreen = parsed.alarmFullScreen
                ..alarmIndependent = parsed.alarmIndependent || effectiveColor == TaskColor.red
                ..subtasks = copySubs
                ..hasSubtasks = copySubs.isNotEmpty;
              await isar.tasks.put(copy);
              targetDay.tasks.add(copy);
              await targetDay.tasks.save();
            }
          }
        }
      });
      return rootId;
    }

    // Destino padrão: divisão direta (Manhã / Tarde / Noite / Para Amanhã) na rotina de hoje!
    final routine = await routineService.ensureTodayRoutinePrepared();
    await isar.writeTxn(() async {
      final freshRoutine = await isar.routines.get(routine.id);
      if (freshRoutine == null) return;
      await freshRoutine.days.load();

      RoutineDay? targetDay;
      for (final d in freshRoutine.days) {
        if (d.division == parsed.targetDivision) {
          targetDay = d;
          break;
        }
      }
      targetDay ??= freshRoutine.days.isNotEmpty ? freshRoutine.days.first : null;
      if (targetDay == null) return;

      await targetDay.tasks.load();
      int maxSort = -1;
      for (final t in targetDay.tasks) {
        if (t.sortOrder > maxSort) maxSort = t.sortOrder;
      }

      final task = Task()
        ..rootId = rootId
        ..text = parsed.cleanTitle
        ..createdAt = now
        ..occurrenceDate = today
        ..plannedDate = effectiveColor == TaskColor.red ? parsed.eventDate : today
        ..scheduledDate = hasFutureOrRedDate ? parsed.eventDate : null
        ..dueDate = hasFutureOrRedDate ? parsed.eventDate : null
        ..sortOrder = maxSort + 1
        ..color = effectiveColor
        ..status = TaskStatus.active
        ..alarmTime = parsed.alarmTime
        ..alarmRepeat = parsed.alarmRepeat
        ..alarmFullScreen = parsed.alarmFullScreen
        ..alarmIndependent = parsed.alarmIndependent || effectiveColor == TaskColor.red
        ..subtasks = subs
        ..hasSubtasks = subs.isNotEmpty;
      await isar.tasks.put(task);
      targetDay.tasks.add(task);
      await targetDay.tasks.save();
    });

    return rootId;
  }

  /// Aplica uma atualização remota (`update_event` no ChatGPT Plus) SOMENTE quando
  /// o registro ainda não foi editado, concluído ou excluído localmente pelo usuário.
  static Future<bool> _applyRemoteUpdateToUntouchedEntity({
    required Isar isar,
    required RoutineService routineService,
    required CalendarImportRecord record,
    required ParsedCalendarEvent parsed,
    required String calendarId,
    required DateTime today,
    required DateTime now,
  }) async {
    // Caso A: registro ainda estava na fila diferida de tarefa `#branca` futura
    if (record.deferredUntilDate != null) {
      if (parsed.color == TaskColor.standard &&
          parsed.destination == CalendarImportDestination.routineDivision &&
          parsed.eventDate.isAfter(today)) {
        await isar.writeTxn(() async {
          record.calendarId = calendarId;
          record.contentFingerprint = parsed.contentFingerprint;
          record.deferredUntilDate = parsed.eventDate;
          record.deferredPayloadJson = jsonEncode(parsed.toDeferredJson());
          record.updatedAt = now;
          await isar.calendarImportRecords.put(record);
        });
        return true;
      }

      // Foi antecipada para hoje ou convertida para amarela/vermelha/azul!
      if (parsed.color == TaskColor.blue &&
          parsed.destination == CalendarImportDestination.routineDivision) {
        final habitId = await _insertBlueHabitAndTodayIfEligible(
          isar: isar,
          routineService: routineService,
          parsed: parsed,
          today: today,
          now: now,
        );
        await isar.writeTxn(() async {
          record.calendarId = calendarId;
          record.contentFingerprint = parsed.contentFingerprint;
          record.linkedHabitId = habitId;
          record.linkedRootId = null;
          record.deferredUntilDate = null;
          record.deferredPayloadJson = null;
          record.updatedAt = now;
          await isar.calendarImportRecords.put(record);
        });
        return true;
      }

      final rootId = await _insertSingleTaskIntoDestination(
        isar: isar,
        routineService: routineService,
        parsed: parsed,
        today: today,
        now: now,
      );
      await isar.writeTxn(() async {
        record.calendarId = calendarId;
        record.contentFingerprint = parsed.contentFingerprint;
        record.linkedRootId = rootId;
        record.deferredUntilDate = null;
        record.deferredPayloadJson = null;
        record.updatedAt = now;
        await isar.calendarImportRecords.put(record);
      });
      return true;
    }

    // Caso B: tarefa vinculada por `linkedRootId`
    if (record.linkedRootId != null && record.linkedRootId!.isNotEmpty) {
      final tasks = await isar.tasks
          .filter()
          .rootIdEqualTo(record.linkedRootId)
          .findAll();
      if (tasks.isEmpty) return false;

      // Se alguma cópia já foi concluída ou teve subtarefa marcada, preserva estado local!
      final anyTouched = tasks.any(
        (t) =>
            t.status == TaskStatus.completed ||
            t.subtasks.any((s) => s.isCompleted || s.miniTasks.any((m) => m.isCompleted)),
      );
      if (anyTouched) {
        await isar.writeTxn(() async {
          record.locallyModified = true;
          record.updatedAt = now;
          await isar.calendarImportRecords.put(record);
        });
        return false;
      }

      tasks.sort((a, b) => b.id.compareTo(a.id));
      final latestTask = tasks.first;
      final effectiveColor = parsed.color == TaskColor.blue
          ? latestTask.color
          : parsed.color;
      final hasFutureOrRedDate =
          effectiveColor == TaskColor.red || parsed.eventDate.isAfter(today);

      final todayRoutine = await routineService.findTodayRoutine();

      await isar.writeTxn(() async {
        final fresh = await isar.tasks.get(latestTask.id);
        if (fresh == null) return;
        fresh.text = parsed.cleanTitle;
        fresh.color = effectiveColor;
        fresh.scheduledDate = hasFutureOrRedDate ? parsed.eventDate : null;
        fresh.dueDate = hasFutureOrRedDate ? parsed.eventDate : null;
        fresh.plannedDate = effectiveColor == TaskColor.red ? parsed.eventDate : (fresh.plannedDate ?? today);
        fresh.alarmTime = parsed.alarmTime;
        fresh.alarmRepeat = parsed.alarmRepeat;
        fresh.alarmFullScreen = parsed.alarmFullScreen;
        fresh.alarmIndependent = parsed.alarmIndependent || effectiveColor == TaskColor.red;
        final newSubs = parsed.buildIsarSubtasks(now);
        fresh.subtasks = newSubs;
        fresh.hasSubtasks = newSubs.isNotEmpty;
        fresh.version++;
        await isar.tasks.put(fresh);

        // Reposicionar divisão na rotina de hoje se aplicável
        if (!fresh.isInboxTask &&
            !fresh.isWeekendTask &&
            todayRoutine != null &&
            parsed.destination == CalendarImportDestination.routineDivision) {
          final r = await isar.routines.get(todayRoutine.id);
          if (r != null) {
            await r.days.load();
            RoutineDay? currentDay;
            RoutineDay? desiredDay;
            for (final d in r.days) {
              await d.tasks.load();
              if (d.tasks.any((t) => t.id == fresh.id)) currentDay = d;
              if (d.division == parsed.targetDivision) desiredDay = d;
            }
            if (currentDay != null &&
                desiredDay != null &&
                currentDay.id != desiredDay.id) {
              currentDay.tasks.removeWhere((t) => t.id == fresh.id);
              await currentDay.tasks.save();
              int maxSort = -1;
              for (final t in desiredDay.tasks) {
                if (t.sortOrder > maxSort) maxSort = t.sortOrder;
              }
              fresh.sortOrder = maxSort + 1;
              await isar.tasks.put(fresh);
              desiredDay.tasks.add(fresh);
              await desiredDay.tasks.save();
            }
          }
        }

        record.calendarId = calendarId;
        record.contentFingerprint = parsed.contentFingerprint;
        record.updatedAt = now;
        await isar.calendarImportRecords.put(record);
      });
      return true;
    }

    // Caso C: hábito azul vinculado por `linkedHabitId`
    if (record.linkedHabitId != null && record.linkedHabitId!.isNotEmpty) {
      final habit = await isar.blueHabits
          .filter()
          .habitIdEqualTo(record.linkedHabitId!)
          .findFirst();
      if (habit == null || !habit.isActive) return false;

      final targetDivision = parsed.targetDivision == DivisionType.tomorrow
          ? DivisionType.morning
          : parsed.targetDivision;
      final habitAlarm = parsed.alarmTime != null
          ? DateTime(
              today.year,
              today.month,
              today.day,
              parsed.alarmTime!.hour,
              parsed.alarmTime!.minute,
            )
          : null;

      final todayTask =
          await routineService.resolveHabitTaskForToday(habit.habitId, createIfMissing: false);

      await isar.writeTxn(() async {
        habit.text = parsed.cleanTitle;
        habit.frequency = parsed.rruleSpec?.frequency ?? habit.frequency;
        habit.frequencyDays = List<int>.from(
          parsed.rruleSpec?.frequencyDays ?? habit.frequencyDays,
        );
        habit.targetDivision = targetDivision;
        habit.alarmTime = habitAlarm;
        habit.alarmRepeat = parsed.alarmRepeat;
        habit.alarmFullScreen = parsed.alarmFullScreen;
        habit.recurrenceEndDate = parsed.rruleSpec?.recurrenceEndDateExclusive;
        habit.updatedAt = now;
        await isar.blueHabits.put(habit);

        if (todayTask != null && todayTask.status != TaskStatus.completed) {
          todayTask.text = parsed.cleanTitle;
          todayTask.frequency = habit.frequency;
          todayTask.frequencyDays = List<int>.from(habit.frequencyDays);
          todayTask.alarmTime = habitAlarm;
          todayTask.alarmRepeat = habit.alarmRepeat;
          todayTask.alarmFullScreen = habit.alarmFullScreen;
          final subs = parsed.buildIsarSubtasks(now);
          todayTask.subtasks = subs;
          todayTask.hasSubtasks = subs.isNotEmpty;
          todayTask.version++;
          await isar.tasks.put(todayTask);
        }

        record.calendarId = calendarId;
        record.contentFingerprint = parsed.contentFingerprint;
        record.updatedAt = now;
        await isar.calendarImportRecords.put(record);
      });
      return true;
    }

    return false;
  }
}

enum _NewImportOutcome {
  importedTask,
  importedHabit,
  deferredWhite,
  skippedExpiredWhite,
}
