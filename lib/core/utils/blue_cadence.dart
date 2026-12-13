import '../../shared/models/blue_habit.dart';
import '../../shared/models/task.dart';
import '../../shared/models/enums.dart';

/// Regras de cadência de hábitos azuis, compartilhadas entre a geração de
/// rotinas e o agendamento antecipado de alarmes.
class BlueCadence {
  BlueCadence._();

  static DateTime _day(DateTime d) => DateTime.utc(d.year, d.month, d.day);

  /// Âncora usada para a cadência "dia sim, dia não" (instância Task).
  static DateTime anchorOf(Task t) => _day(t.cadenceAnchor ?? t.createdAt);

  /// Âncora usada para a cadência "dia sim, dia não" (entidade BlueHabit).
  static DateTime anchorOfHabit(BlueHabit h) =>
      _day(h.cadenceAnchor ?? h.createdAt);

  /// Indica se a tarefa [t] deve aparecer no dia [day].
  static bool isEligibleOn(Task t, DateTime day) {
    final d = _day(day);
    if (!t.isRecurrenceActive) return false;
    if (t.recurrenceEndDate != null && !d.isBefore(_day(t.recurrenceEndDate!))) {
      return false;
    }
    switch (t.frequency) {
      case FrequencyType.daily:
        return true;
      case FrequencyType.everyOtherDay:
        final diff = d.difference(anchorOf(t)).inDays;
        return diff % 2 == 0;
      case FrequencyType.custom:
        return t.frequencyDays.contains(d.weekday);
    }
  }

  /// Indica se o hábito mestre [h] deve ser gerado no dia [day].
  static bool isHabitEligibleOn(BlueHabit h, DateTime day) {
    final d = _day(day);
    if (!h.isActive) return false;
    if (h.recurrenceEndDate != null && !d.isBefore(_day(h.recurrenceEndDate!))) {
      return false;
    }
    switch (h.frequency) {
      case FrequencyType.daily:
        return true;
      case FrequencyType.everyOtherDay:
        final diff = d.difference(anchorOfHabit(h)).inDays;
        return diff % 2 == 0;
      case FrequencyType.custom:
        return h.frequencyDays.contains(d.weekday);
    }
  }
}

