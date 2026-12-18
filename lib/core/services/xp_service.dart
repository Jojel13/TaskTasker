import 'dart:math';
import 'package:isar/isar.dart';
import '../../shared/models/user_profile.dart';
import '../../shared/models/xp_event.dart';
import '../../shared/models/enums.dart';

class XpService {
  final Isar _isar;
  final DateTime Function() _clock;
  XpService(this._isar, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  // XP por ação
  static int xpForAction(TaskColor color, {bool isSubtask = false, bool isMiniTask = false}) {
    if (isMiniTask) return 5;
    if (isSubtask) return 3;
    return switch (color) {
      TaskColor.standard => 10,
      TaskColor.blue     => 15,
      TaskColor.yellow   => 20,
      TaskColor.red      => 30,
    };
  }

  // Fórmula exponencial: XP(n) = 100 × n^1.8
  static int xpRequiredForLevel(int level) => (100 * pow(level, 1.8)).round();

  static int xpAccumulatedForLevel(int level) {
    int accumulated = 0;
    for (int i = 1; i < level; i++) {
      accumulated += xpRequiredForLevel(i);
    }
    return accumulated;
  }

  static int levelFromTotalXp(int totalXp) {
    int level = 1;
    int accumulated = 0;
    while (true) {
      final needed = xpRequiredForLevel(level);
      if (accumulated + needed > totalXp) return level;
      accumulated += needed;
      level++;
    }
  }

  /// Aplica ganho (amount > 0) ou desconto (amount < 0) de XP dentro de uma
  /// [Isar.writeTxn] já ativa, gravando em `XPEvent.amount` o delta efetivamente
  /// aplicado após o clamp `max(0, totalXP + amount)`.
  Future<int> applyXpInTxn(int amount, String description) async {
    if (amount == 0) return 0;
    final profile = await _isar.userProfiles.get(1);
    if (profile == null) return 0;

    final previousXp = profile.totalXP;
    final nextXp = max(0, previousXp + amount);
    final appliedDelta = nextXp - previousXp;
    if (appliedDelta == 0) return 0;

    final event = XPEvent()
      ..earnedAt = _clock()
      ..amount = appliedDelta
      ..description = description;

    profile.totalXP = nextXp;
    profile.currentLevel = levelFromTotalXp(nextXp);
    await _isar.userProfiles.put(profile);
    await _isar.xPEvents.put(event);
    return appliedDelta;
  }

  Future<void> addXp(int amount, String description) async {
    await _isar.writeTxn(() => applyXpInTxn(amount, description));
  }

  Future<void> deductXp(int amount, String description) async {
    await _isar.writeTxn(() => applyXpInTxn(-amount, description));
  }

  Future<void> checkStreakBonus(UserProfile profile) async {
    if (profile.streakDays == 7)  await addXp(50,  'Streak de 7 dias!');
    if (profile.streakDays == 30) await addXp(200, 'Streak de 30 dias!');
  }
}
