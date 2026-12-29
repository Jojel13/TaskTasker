import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Metadados de uma agenda disponível no `CalendarContract` do dispositivo Android.
class DeviceCalendarInfo {
  final String id;
  final String displayName;
  final String internalName;
  final String accountName;
  final String accountType;
  final String ownerAccount;
  final bool isPrimary;
  final bool syncEnabled;
  final bool visible;
  final int? calendarColor;
  final int accessLevel;

  const DeviceCalendarInfo({
    required this.id,
    required this.displayName,
    this.internalName = '',
    this.accountName = '',
    this.accountType = '',
    this.ownerAccount = '',
    this.isPrimary = false,
    this.syncEnabled = true,
    this.visible = true,
    this.calendarColor,
    this.accessLevel = 0,
  });

  /// Verdadeiro quando o nome corresponde à agenda dedicada recomendada (`TaskTasker`).
  bool get isRecommendedTaskTaskerCalendar =>
      !isPrimary && displayName.trim().toLowerCase() == 'tasktasker';

  factory DeviceCalendarInfo.fromMap(Map<Object?, Object?> raw) {
    return DeviceCalendarInfo(
      id: (raw['id'] ?? '').toString(),
      displayName: (raw['displayName'] ?? '').toString(),
      internalName: (raw['internalName'] ?? '').toString(),
      accountName: (raw['accountName'] ?? '').toString(),
      accountType: (raw['accountType'] ?? '').toString(),
      ownerAccount: (raw['ownerAccount'] ?? '').toString(),
      isPrimary: raw['isPrimary'] == true,
      syncEnabled: raw['syncEnabled'] != false,
      visible: raw['visible'] != false,
      calendarColor: (raw['calendarColor'] as num?)?.toInt(),
      accessLevel: (raw['accessLevel'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Evento bruto retornado pelo `CalendarContract.Events` do Android.
class DeviceCalendarEvent {
  final String localEventId;
  final String calendarId;
  final String? syncId;
  final String? uid2445;
  final String title;
  final String description;
  final int? dtStartMs;
  final int? dtEndMs;
  final String? duration;
  final bool allDay;
  final String? eventTimezone;
  final String? rrule;
  final String? colorKey;
  final int? eventColor;
  final bool isCancelled;
  final int dirty;
  final String? originalSyncId;

  const DeviceCalendarEvent({
    required this.localEventId,
    required this.calendarId,
    this.syncId,
    this.uid2445,
    required this.title,
    this.description = '',
    this.dtStartMs,
    this.dtEndMs,
    this.duration,
    this.allDay = false,
    this.eventTimezone,
    this.rrule,
    this.colorKey,
    this.eventColor,
    this.isCancelled = false,
    this.dirty = 0,
    this.originalSyncId,
  });

  /// Chave externa determinística e portátil entre aparelhos/restaurações de backup.
  ///
  /// Prioriza o identificador global do Google Calendar (`syncId` / `uid2445`) combinado
  /// ao identificador global da agenda (`calendarScope`, ex.: `ownerAccount`), caindo
  /// para `localEventId` apenas se o evento tiver sido criado localmente offline sem sync.
  String buildExternalKey({String? calendarGlobalScope}) {
    final scope = (calendarGlobalScope != null && calendarGlobalScope.trim().isNotEmpty)
        ? calendarGlobalScope.trim().toLowerCase()
        : 'cal_$calendarId';
    final globalEventId = (syncId != null && syncId!.trim().isNotEmpty)
        ? syncId!.trim()
        : (uid2445 != null && uid2445!.trim().isNotEmpty)
            ? uid2445!.trim().replaceAll(RegExp(r'@google\.com$', caseSensitive: false), '')
            : 'local_$localEventId';
    return 'gcal:$scope:$globalEventId';
  }

  factory DeviceCalendarEvent.fromMap(Map<Object?, Object?> raw) {
    return DeviceCalendarEvent(
      localEventId: (raw['localEventId'] ?? '').toString(),
      calendarId: (raw['calendarId'] ?? '').toString(),
      syncId: raw['syncId']?.toString(),
      uid2445: raw['uid2445']?.toString(),
      title: (raw['title'] ?? '').toString(),
      description: (raw['description'] ?? '').toString(),
      dtStartMs: (raw['dtStartMs'] as num?)?.toInt(),
      dtEndMs: (raw['dtEndMs'] as num?)?.toInt(),
      duration: raw['duration']?.toString(),
      allDay: raw['allDay'] == true,
      eventTimezone: raw['eventTimezone']?.toString(),
      rrule: raw['rrule']?.toString(),
      colorKey: raw['colorKey']?.toString(),
      eventColor: (raw['eventColor'] as num?)?.toInt(),
      isCancelled: raw['isCancelled'] == true,
      dirty: (raw['dirty'] as num?)?.toInt() ?? 0,
      originalSyncId: raw['originalSyncId']?.toString(),
    );
  }
}

/// Interface abstrata da ponte com calendário, permitindo injeção de fakes determinísticos nos testes.
abstract class CalendarBridgeClient {
  Future<bool> checkPermission();
  Future<bool> requestPermission();
  Future<List<DeviceCalendarInfo>> listCalendars();
  Future<List<DeviceCalendarEvent>> queryEvents({
    required String calendarId,
    int? windowStartMs,
    int? windowEndMs,
    bool includeCancelled = false,
  });
  Future<bool> requestAccountSync({
    required String accountName,
    String accountType = 'com.google',
  });
}

/// Implementação padrão via `MethodChannel` nativo no Android (no-op seguro em outras plataformas).
class MethodChannelCalendarBridge implements CalendarBridgeClient {
  static const MethodChannel _channel =
      MethodChannel('com.tasktasker.task_tasker/calendar_bridge');

  /// Permite sobrescrever globalmente a ponte durante testes automatizados.
  static CalendarBridgeClient? testOverride;

  static CalendarBridgeClient get instance =>
      testOverride ?? const MethodChannelCalendarBridge();

  const MethodChannelCalendarBridge();

  bool get _isSupportedPlatform => !kIsWeb && Platform.isAndroid;

  @override
  Future<bool> checkPermission() async {
    if (!_isSupportedPlatform) return false;
    try {
      return await _channel.invokeMethod<bool>('checkPermission') ?? false;
    } catch (e) {
      debugPrint('CalendarBridge.checkPermission warning: $e');
      return false;
    }
  }

  @override
  Future<bool> requestPermission() async {
    if (!_isSupportedPlatform) return false;
    try {
      return await _channel.invokeMethod<bool>('requestPermission') ?? false;
    } catch (e) {
      debugPrint('CalendarBridge.requestPermission warning: $e');
      return false;
    }
  }

  @override
  Future<List<DeviceCalendarInfo>> listCalendars() async {
    if (!_isSupportedPlatform) return const [];
    try {
      final raw = await _channel.invokeMethod<List<Object?>>('listCalendars');
      if (raw == null) return const [];
      return raw
          .whereType<Map<Object?, Object?>>()
          .map(DeviceCalendarInfo.fromMap)
          .toList();
    } catch (e) {
      debugPrint('CalendarBridge.listCalendars warning: $e');
      return const [];
    }
  }

  @override
  Future<List<DeviceCalendarEvent>> queryEvents({
    required String calendarId,
    int? windowStartMs,
    int? windowEndMs,
    bool includeCancelled = false,
  }) async {
    if (!_isSupportedPlatform || calendarId.trim().isEmpty) return const [];
    try {
      final raw = await _channel.invokeMethod<List<Object?>>(
        'queryEvents',
        <String, Object?>{
          'calendarId': calendarId.trim(),
          'windowStartMs': windowStartMs,
          'windowEndMs': windowEndMs,
          'includeCancelled': includeCancelled,
        },
      );
      if (raw == null) return const [];
      return raw
          .whereType<Map<Object?, Object?>>()
          .map(DeviceCalendarEvent.fromMap)
          .toList();
    } catch (e) {
      debugPrint('CalendarBridge.queryEvents warning: $e');
      return const [];
    }
  }

  @override
  Future<bool> requestAccountSync({
    required String accountName,
    String accountType = 'com.google',
  }) async {
    if (!_isSupportedPlatform || accountName.trim().isEmpty) return false;
    try {
      return await _channel.invokeMethod<bool>(
            'requestAccountSync',
            <String, Object?>{
              'accountName': accountName.trim(),
              'accountType': accountType.trim(),
            },
          ) ??
          false;
    } catch (e) {
      debugPrint('CalendarBridge.requestAccountSync warning: $e');
      return false;
    }
  }
}
