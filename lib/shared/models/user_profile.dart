import 'package:isar/isar.dart';
import 'enums.dart';

part 'user_profile.g.dart';

/// Singleton do perfil do usuário (id fixo = 1)
@Collection()
class UserProfile {
  Id id = 1;

  String routineName = 'Minha Rotina';
  int totalXP = 0;
  int currentLevel = 1;
  int streakDays = 0;
  int streakRecord = 0;
  DateTime? lastOpenedDate;
  DateTime? lastRoutineDate; // Data da última rotina criada
  DateTime? lastWeekendInjection;

  // ─── Nomes customizáveis das divisões ────────────────────────
  String divisionMorningName   = 'Manhã';
  String divisionAfternoonName = 'Tarde';
  String divisionNightName     = 'Noite';
  String divisionTomorrowName  = 'Para Amanhã';

  // ─── Configurações de notificação (minutos antes da divisão) ─
  int notifMorningOffsetMin   = 0; // às 07:00
  int notifAfternoonOffsetMin = 0; // às 13:00
  int notifNightOffsetMin     = 0; // às 19:00
  
  int notificationFrequencyHours = 6; // Frequência do Workmanager

  @enumerated
  AppThemeType appTheme = AppThemeType.cyberpunkDark;

  // ─── Novas Configurações (Notificações & Tema) ───────────────
  bool notifEnabled = true;
  bool alarmSoundEnabled = true;
  bool brightnessOverride = false;
  bool useBrightnessOverride = false;

  // ─── Lembrete de Planejamento Diário (TT-02 / Fase 5) ────────
  bool planningReminderEnabled = true;
  int planningReminderHour = 8;
  int planningReminderMinute = 0;
  List<int> planningReminderDays = [1, 2, 3, 4, 5, 6, 7];
  bool planningReminderSound = true;

  // ─── Revisão Noturna Opcional (Fase 5) ───────────────────────
  bool eveningReviewEnabled = false;
  int eveningReviewHour = 21;
  int eveningReviewMinute = 0;

  // ─── Horário de Silêncio e Adiamento (Fase 4) ────────────────
  bool quietHoursEnabled = false;
  int quietHoursStartHour = 22;
  int quietHoursEndHour = 7;
  int defaultSnoozeMinutes = 15;

  // ─── Preferências do Mascote Sapinho V00-B (Ciclo 2.2) ───────
  int mascotMotionModeIndex = 0; // 0=full, 1=reduced, 2=staticOnly
  bool mascotTouchEnabled = true;
  int mascotSpontaneityIndex = 1; // 0=calm, 1=balanced, 2=lively

  // ─── Ponte ChatGPT Plus ↔ Google Calendar (Schema v6) ────────
  bool calendarBridgeEnabled = false;
  String? linkedCalendarId;
  String? linkedCalendarName;
  String? linkedCalendarAccount;
  String? linkedCalendarAccountType;
  String? linkedCalendarOwnerAccount;
  DateTime? lastCalendarSyncAt;

  // ─── Migrações ───────────────────────────────────────────────
  int schemaVersion = 1;
}
