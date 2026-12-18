import '../../../shared/models/user_profile.dart';

/// Fonte única de verdade para avaliação de Horário de Silêncio (`quietHours`)
/// compartilhada entre [AlarmReconciler], [AlarmService], [RoutineService] e [WorkManager].
class QuietHoursHelper {
  QuietHoursHelper._();

  /// Retorna `true` se [hour] (0..23) estiver dentro da janela de silêncio.
  /// Quando `start == end`, o horário de silêncio é considerado inativo (`false`),
  /// evitando o bug anterior que silenciava o app 24h/dia no WorkManager.
  static bool isHourInQuietHours(UserProfile? profile, int hour) {
    if (profile == null || !profile.quietHoursEnabled) return false;
    final start = profile.quietHoursStartHour;
    final end = profile.quietHoursEndHour;
    if (start == end) return false;
    if (start < end) {
      return hour >= start && hour < end;
    }
    // Faixa que cruza a meia-noite (ex.: 22h -> 07h)
    return hour >= start || hour < end;
  }

  /// Determina se uma notificação/alarme deve tocar som às [at].
  /// Alarmes críticos (ex.: tarefa vermelha ou tela cheia) preservam a preferência
  /// global de som mesmo durante o horário de silêncio (R-12).
  static bool effectiveSound({
    required UserProfile? profile,
    required DateTime at,
    required bool isCritical,
    bool? baseSoundEnabled,
  }) {
    final enabled = baseSoundEnabled ?? (profile?.alarmSoundEnabled ?? true);
    if (!enabled) return false;
    if (isCritical) return true;
    return !isHourInQuietHours(profile, at.hour);
  }
}
