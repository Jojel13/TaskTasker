import 'package:isar/isar.dart';

part 'calendar_import_record.g.dart';

/// Registro de soberania local (Import-Once + Tombstone + Fila Diferida) para eventos
/// importados da agenda secundária do Google Calendar via Android `CalendarContract`.
@Collection()
class CalendarImportRecord {
  Id id = Isar.autoIncrement;

  /// Identificador global único (`gcal:<calendarScope>:<syncId_ou_uid2445>`).
  @Index(unique: true, replace: true)
  late String externalKey;

  /// ID local ou global da agenda de origem no momento da importação.
  late String calendarId;

  /// Hash SHA-256 determinístico dos campos relevantes do evento remoto
  /// (título, descrição, dtStart, allDay, rrule, colorKey) para detectar `update_event`.
  late String contentFingerprint;

  /// `rootId` da tarefa criada no TaskTasker (branca/amarela/vermelha/FDS/Inbox).
  @Index()
  String? linkedRootId;

  /// `habitId` do [BlueHabit] criado no catálogo mestre (séries recorrentes / `!cor:azul`).
  @Index()
  String? linkedHabitId;

  /// Verdadeiro quando o usuário editou, concluiu ou reconfigurou a entidade no app,
  /// impedindo que futuras edições do evento remoto sobrescrevam o estado local.
  bool locallyModified = false;

  /// Tombstone permanente: verdadeiro quando o usuário excluiu a tarefa ou encerrou o hábito
  /// no TaskTasker — impede que o evento reapareça em sincronizações futuras.
  @Index()
  bool userDeleted = false;

  /// Data normalizada (`yyyy-MM-dd`) para materializar tarefas `!cor:branca` agendadas
  /// para datas futuras somente no dia D (sem poluir a rotina atual ou sumir antes do prazo).
  @Index()
  DateTime? deferredUntilDate;

  /// Payload JSON serializado da tarefa `!cor:branca` diferida até [deferredUntilDate].
  String? deferredPayloadJson;

  DateTime importedAt = DateTime.now();
  DateTime updatedAt = DateTime.now();
}
