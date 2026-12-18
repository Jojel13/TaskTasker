import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import '../../core/providers/core_providers.dart';
import '../models/user_profile.dart';

/// Animation intensity mode for Sapinho V00-B (Section 17).
enum MascotMotionMode {
  /// Full frame-by-frame animations, transitions, and autonomous micro-actions.
  full,

  /// Gentle breathing and direct reactions only; suppresses spontaneous leaps/idle actions.
  reduced,

  /// Completely static canonical V00-B frame (respects reduce-motion & battery saver).
  staticOnly,
}

/// Frequency of spontaneous Tamagotchi-style micro-actions while idle.
enum MascotSpontaneityLevel {
  calm,
  balanced,
  lively,
}

@immutable
class MascotSettings {
  final MascotMotionMode motionMode;
  final bool touchInteractionsEnabled;
  final MascotSpontaneityLevel spontaneity;

  const MascotSettings({
    this.motionMode = MascotMotionMode.full,
    this.touchInteractionsEnabled = true,
    this.spontaneity = MascotSpontaneityLevel.balanced,
  });

  bool get isStatic => motionMode == MascotMotionMode.staticOnly;
  bool get allowSpontaneousActions => motionMode == MascotMotionMode.full;

  /// Range of breath cycles between spontaneous idle actions.
  (int minCycles, int maxCycles) get spontaneousCycleRange {
    switch (spontaneity) {
      case MascotSpontaneityLevel.calm:
        return (4, 6);
      case MascotSpontaneityLevel.balanced:
        return (2, 4);
      case MascotSpontaneityLevel.lively:
        return (1, 2);
    }
  }

  MascotSettings copyWith({
    MascotMotionMode? motionMode,
    bool? touchInteractionsEnabled,
    MascotSpontaneityLevel? spontaneity,
  }) {
    return MascotSettings(
      motionMode: motionMode ?? this.motionMode,
      touchInteractionsEnabled:
          touchInteractionsEnabled ?? this.touchInteractionsEnabled,
      spontaneity: spontaneity ?? this.spontaneity,
    );
  }
}

class MascotSettingsNotifier extends StateNotifier<MascotSettings> {
  final Isar? _isar;
  bool _hydrated = false;

  MascotSettingsNotifier({Isar? isar, MascotSettings? initial})
      : _isar = isar,
        super(initial ?? const MascotSettings());

  void hydrateFromProfile(UserProfile? profile) {
    if (profile == null) return;
    final motionIdx =
        profile.mascotMotionModeIndex.clamp(0, MascotMotionMode.values.length - 1);
    final spontIdx = profile.mascotSpontaneityIndex
        .clamp(0, MascotSpontaneityLevel.values.length - 1);
    final next = MascotSettings(
      motionMode: MascotMotionMode.values[motionIdx],
      touchInteractionsEnabled: profile.mascotTouchEnabled,
      spontaneity: MascotSpontaneityLevel.values[spontIdx],
    );
    if (!_hydrated ||
        state.motionMode != next.motionMode ||
        state.touchInteractionsEnabled != next.touchInteractionsEnabled ||
        state.spontaneity != next.spontaneity) {
      _hydrated = true;
      state = next;
    }
  }

  Future<void> _persist(MascotSettings next) async {
    final isar = _isar;
    if (isar == null || !isar.isOpen) return;
    try {
      await isar.writeTxn(() async {
        final profile = await isar.userProfiles.get(1);
        if (profile == null) return;
        profile.mascotMotionModeIndex = next.motionMode.index;
        profile.mascotTouchEnabled = next.touchInteractionsEnabled;
        profile.mascotSpontaneityIndex = next.spontaneity.index;
        await isar.userProfiles.put(profile);
      });
    } catch (e) {
      debugPrint('MascotSettings persist warning: $e');
    }
  }

  void setMotionMode(MascotMotionMode mode) {
    final next = state.copyWith(motionMode: mode);
    state = next;
    _persist(next);
  }

  void setTouchInteractionsEnabled(bool enabled) {
    final next = state.copyWith(touchInteractionsEnabled: enabled);
    state = next;
    _persist(next);
  }

  void setSpontaneity(MascotSpontaneityLevel level) {
    final next = state.copyWith(spontaneity: level);
    state = next;
    _persist(next);
  }

  void toggleStaticQuick() {
    final next = state.copyWith(
      motionMode: state.isStatic
          ? MascotMotionMode.full
          : MascotMotionMode.staticOnly,
    );
    state = next;
    _persist(next);
  }
}

final mascotSettingsProvider =
    StateNotifierProvider<MascotSettingsNotifier, MascotSettings>((ref) {
  Isar? isar;
  try {
    isar = ref.read(isarProvider);
  } catch (_) {
    isar = null; // Permite ProviderContainer() isolado em testes unitários
  }
  final notifier = MascotSettingsNotifier(isar: isar);
  if (isar != null) {
    final initial = ref.read(userProfileProvider).valueOrNull;
    if (initial != null) notifier.hydrateFromProfile(initial);
    ref.listen<AsyncValue<UserProfile?>>(userProfileProvider, (_, next) {
      final profile = next.valueOrNull;
      if (profile != null) notifier.hydrateFromProfile(profile);
    });
  }
  return notifier;
});
