import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:isar/isar.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'package:task_tasker/core/database/migration_service.dart';
import 'package:task_tasker/shared/models/blue_habit.dart';
import 'package:task_tasker/shared/models/calendar_import_record.dart';
import 'package:task_tasker/shared/models/routine.dart';
import 'package:task_tasker/shared/models/routine_day.dart';
import 'package:task_tasker/shared/models/task.dart';
import 'package:task_tasker/shared/models/user_profile.dart';
import 'package:task_tasker/shared/models/xp_event.dart';

class ScheduledNotifCall {
  final int id;
  final String? title;
  final String? body;
  final tz.TZDateTime scheduledDate;
  final String? payload;
  final AndroidNotificationDetails? details;
  final AndroidScheduleMode? scheduleMode;

  ScheduledNotifCall({
    required this.id,
    required this.title,
    required this.body,
    required this.scheduledDate,
    required this.payload,
    required this.details,
    this.scheduleMode,
  });

  bool get isSilent => details?.silent ?? false;
  List<AndroidNotificationAction> get actions => details?.actions ?? const [];
}

class ShownNotifCall {
  final int id;
  final String? title;
  final String? body;
  final String? payload;

  ShownNotifCall({
    required this.id,
    required this.title,
    required this.body,
    required this.payload,
  });
}

/// Fake em memória de [AndroidFlutterLocalNotificationsPlugin] para testes
/// sem canal nativo, permitindo inspecionar agendamentos e cancelamentos.
class FakeAndroidNotificationsPlugin extends AndroidFlutterLocalNotificationsPlugin {
  final Map<int, ScheduledNotifCall> activeScheduled = {};
  final List<ScheduledNotifCall> scheduleHistory = [];
  final List<int> cancelledIds = [];
  final List<ShownNotifCall> shown = [];
  int cancelAllCount = 0;

  void reset() {
    activeScheduled.clear();
    scheduleHistory.clear();
    cancelledIds.clear();
    shown.clear();
    cancelAllCount = 0;
  }

  /// Rejeita IDs que causariam overflow de inteiro Java 32-bit assinado (`id * 16 > 2^31 - 1`).
  void _assertSafeJavaId(int id) {
    if (id < 0 || id > 0x7FFFFFFF || (id * 16) > 0x7FFFFFFF) {
      throw ArgumentError(
        'ID de notificação inseguro para Java 32-bit (id=$id, id*16=${id * 16}). '
        'Deve estar entre 0 e 134217727.',
      );
    }
  }

  @override
  Future<void> zonedSchedule({
    required int id,
    String? title,
    String? body,
    required tz.TZDateTime scheduledDate,
    AndroidNotificationDetails? notificationDetails,
    required AndroidScheduleMode scheduleMode,
    String? payload,
    DateTimeComponents? matchDateTimeComponents,
  }) async {
    _assertSafeJavaId(id);
    final call = ScheduledNotifCall(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduledDate,
      payload: payload,
      details: notificationDetails,
      scheduleMode: scheduleMode,
    );
    activeScheduled[id] = call;
    scheduleHistory.add(call);
  }

  @override
  Future<void> cancel({required int id, String? tag}) async {
    _assertSafeJavaId(id);
    activeScheduled.remove(id);
    cancelledIds.add(id);
  }

  @override
  Future<void> cancelAll() async {
    activeScheduled.clear();
    cancelAllCount++;
  }

  @override
  Future<void> show({
    required int id,
    String? title,
    String? body,
    AndroidNotificationDetails? notificationDetails,
    String? payload,
  }) async {
    _assertSafeJavaId(id);
    shown.add(ShownNotifCall(
      id: id,
      title: title,
      body: body,
      payload: payload,
    ));
  }

  @override
  Future<List<PendingNotificationRequest>> pendingNotificationRequests() async {
    return activeScheduled.values
        .map((c) => PendingNotificationRequest(c.id, c.title, c.body, c.payload))
        .toList();
  }
}

/// Ambiente isolado de testes com banco Isar temporário (nunca acessa dados reais).
class TestEnv {
  static bool _coreInitialized = false;
  static bool _tzInitialized = false;

  final Isar isar;
  final Directory tempDir;
  final FakeAndroidNotificationsPlugin fakeNotifs;

  TestEnv._({
    required this.isar,
    required this.tempDir,
    required this.fakeNotifs,
  });

  static Future<void> _ensureCoreInitialized() async {
    if (!_tzInitialized) {
      tz_data.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('America/Sao_Paulo'));
      _tzInitialized = true;
    }

    if (_coreInitialized) return;

    final libPath = _resolveIsarLibFromPackageConfig();
    if (libPath != null && File(libPath).existsSync()) {
      await Isar.initializeIsarCore(
        libraries: {Abi.current(): libPath},
      );
    } else {
      await Isar.initializeIsarCore(download: true);
    }
    _coreInitialized = true;
  }

  static String? _resolveIsarLibFromPackageConfig() {
    try {
      final configFile = File('.dart_tool/package_config.json');
      if (!configFile.existsSync()) return null;
      final data = jsonDecode(configFile.readAsStringSync()) as Map<String, dynamic>;
      final packages = data['packages'] as List<dynamic>;
      for (final p in packages) {
        final map = p as Map<String, dynamic>;
        if (map['name'] == 'isar_flutter_libs') {
          final rootUri = Uri.parse(map['rootUri'] as String);
          final rootPath = rootUri.toFilePath();
          if (Platform.isWindows) {
            return '$rootPath\\windows\\isar.dll';
          } else if (Platform.isLinux) {
            return '$rootPath/linux/libisar.so';
          } else if (Platform.isMacOS) {
            return '$rootPath/macos/libisar.dylib';
          }
        }
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  /// Abre uma instância Isar isolada em diretório temporário com [UserProfile] inicializado.
  static Future<TestEnv> create({
    String? name,
    bool createUserProfile = true,
    int schemaVersion = MigrationService.currentSchemaVersion,
  }) async {
    await _ensureCoreInitialized();

    final fakeNotifs = FakeAndroidNotificationsPlugin();
    FlutterLocalNotificationsPlatform.instance = fakeNotifs;

    final tempDir = Directory.systemTemp.createTempSync('tasktasker_test_');
    final dbName = name ?? 'test_db_${DateTime.now().microsecondsSinceEpoch}';

    final isar = await Isar.open(
      [
        BlueHabitSchema,
        CalendarImportRecordSchema,
        RoutineSchema,
        RoutineDaySchema,
        TaskSchema,
        UserProfileSchema,
        XPEventSchema,
      ],
      directory: tempDir.path,
      name: dbName,
      inspector: false,
    );

    if (createUserProfile) {
      await isar.writeTxn(() async {
        final profile = UserProfile()..schemaVersion = schemaVersion;
        await isar.userProfiles.put(profile);
      });
    }

    return TestEnv._(
      isar: isar,
      tempDir: tempDir,
      fakeNotifs: fakeNotifs,
    );
  }

  Future<void> dispose() async {
    if (isar.isOpen) {
      await isar.close(deleteFromDisk: true);
    }
    if (tempDir.existsSync()) {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    }
  }
}
