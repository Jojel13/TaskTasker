import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  MascotSettingsNotifier() : super(const MascotSettings());

  void setMotionMode(MascotMotionMode mode) {
    state = state.copyWith(motionMode: mode);
  }

  void setTouchInteractionsEnabled(bool enabled) {
    state = state.copyWith(touchInteractionsEnabled: enabled);
  }

  void setSpontaneity(MascotSpontaneityLevel level) {
    state = state.copyWith(spontaneity: level);
  }

  void toggleStaticQuick() {
    state = state.copyWith(
      motionMode: state.isStatic
          ? MascotMotionMode.full
          : MascotMotionMode.staticOnly,
    );
  }
}

final mascotSettingsProvider =
    StateNotifierProvider<MascotSettingsNotifier, MascotSettings>(
  (ref) => MascotSettingsNotifier(),
);
