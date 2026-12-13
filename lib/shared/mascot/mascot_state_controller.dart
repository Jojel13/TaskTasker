import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/core_providers.dart';
import '../../shared/models/user_profile.dart';
import '../../shared/models/xp_event.dart';
import 'mascot_atlas.dart';

@immutable
class MascotParticleItem {
  final int id;
  final String effectName; // pixel_heart | pixel_star | pixel_zzz
  final double dxFactor;   // -0.5 .. 0.5 relative to mascot size
  final double dyFactor;   // -0.4 .. 0.0 relative to mascot size

  const MascotParticleItem({
    required this.id,
    required this.effectName,
    required this.dxFactor,
    required this.dyFactor,
  });
}

@immutable
class MascotPlaybackState {
  final String stateName;
  final int stepIndex;
  final int elapsedInFrameMs;
  final int remainingCycles;
  final String? queuedStateAfterCurrent;
  final String? forcedBaseState;
  final int idleQuietMs;
  final int burstGeneration;
  final List<MascotParticleItem> activeParticles;

  const MascotPlaybackState({
    this.stateName = 'idle',
    this.stepIndex = 0,
    this.elapsedInFrameMs = 0,
    this.remainingCycles = 1,
    this.queuedStateAfterCurrent,
    this.forcedBaseState,
    this.idleQuietMs = 0,
    this.burstGeneration = 0,
    this.activeParticles = const [],
  });

  MascotPlaybackState copyWith({
    String? stateName,
    int? stepIndex,
    int? elapsedInFrameMs,
    int? remainingCycles,
    String? queuedStateAfterCurrent,
    bool clearQueuedState = false,
    String? forcedBaseState,
    bool clearForcedBaseState = false,
    int? idleQuietMs,
    int? burstGeneration,
    List<MascotParticleItem>? activeParticles,
  }) {
    return MascotPlaybackState(
      stateName: stateName ?? this.stateName,
      stepIndex: stepIndex ?? this.stepIndex,
      elapsedInFrameMs: elapsedInFrameMs ?? this.elapsedInFrameMs,
      remainingCycles: remainingCycles ?? this.remainingCycles,
      queuedStateAfterCurrent: clearQueuedState
          ? null
          : (queuedStateAfterCurrent ?? this.queuedStateAfterCurrent),
      forcedBaseState: clearForcedBaseState
          ? null
          : (forcedBaseState ?? this.forcedBaseState),
      idleQuietMs: idleQuietMs ?? this.idleQuietMs,
      burstGeneration: burstGeneration ?? this.burstGeneration,
      activeParticles: activeParticles ?? this.activeParticles,
    );
  }
}

/// Pure, widget-rebuild-safe state machine for the Sapo Mascot.
///
/// Strictly isolated from business rules: never writes to Isar, modifies tasks,
/// alters XP, or touches alarms/notifications.
class MascotStateMachine extends StateNotifier<MascotPlaybackState> {
  static const int sleepAfterQuietMs = 48000;

  MascotAtlas? _atlas;
  final math.Random _random;
  int _clockMs = 0;
  int _nextParticleId = 1;
  int _idleCyclesUntilMicroAction = 2;
  final Map<String, int> _lastCompletedAtMs = {};

  MascotStateMachine({MascotAtlas? atlas, math.Random? random})
      : _atlas = atlas,
        _random = random ?? math.Random(),
        super(const MascotPlaybackState()) {
    _scheduleNextMicroCycleCount();
  }

  MascotAtlas? get atlas => _atlas;

  MascotPlaybackState get currentPlayback => state;

  void attachAtlas(MascotAtlas atlas) {
    if (_atlas != null) return;
    _atlas = atlas;
    final spec = atlas.stateOrIdle(state.stateName);
    if (state.stepIndex >= spec.frames.length) {
      state = state.copyWith(stepIndex: 0, elapsedInFrameMs: 0);
    }
  }

  MascotFrameSpec? get currentFrame {
    final a = _atlas;
    if (a == null) return null;
    final spec = a.stateOrIdle(state.stateName);
    final idx = state.stepIndex.clamp(0, spec.frames.length - 1);
    return spec.frames[idx];
  }

  int get currentFrameRemainingMs {
    final frame = currentFrame;
    if (frame == null) return 200;
    return math.max(16, frame.durationMs - state.elapsedInFrameMs);
  }

  /// Lock or unlock a contextual base state (e.g. 'focus' on FocusScreen).
  void setForcedBaseState(String? baseState) {
    if (state.forcedBaseState == baseState) return;
    if (baseState == null) {
      state = state.copyWith(
        clearForcedBaseState: true,
        stateName: state.stateName == 'focus' ? 'idle' : state.stateName,
        stepIndex: state.stateName == 'focus' ? 0 : state.stepIndex,
        elapsedInFrameMs: 0,
      );
      return;
    }
    state = state.copyWith(
      forcedBaseState: baseState,
      stateName: baseState,
      stepIndex: 0,
      elapsedInFrameMs: 0,
      idleQuietMs: 0,
      clearQueuedState: true,
      activeParticles: const [],
    );
  }

  /// User tapped directly on the mascot.
  void triggerPet() {
    if (state.stateName == 'sleep') {
      // Wake up gently first, then hop happily!
      _transitionTo(
        'wake',
        queuedAfter: 'pet',
        particles: _spawnParticles('pixel_heart', count: 3),
      );
      return;
    }
    requestState(
      'pet',
      particles: _spawnParticles('pixel_heart', count: 3),
    );
  }

  /// Proportional upbeat reaction to completing a task, subtask, or habit.
  void notifyTaskCompleted({bool isMajorMilestone = false}) {
    if (isMajorMilestone) {
      notifyCelebration();
      return;
    }
    if (state.stateName == 'sleep') {
      _transitionTo(
        'wake',
        queuedAfter: 'task_complete',
        particles: _spawnParticles('pixel_star', count: 2),
      );
      return;
    }
    requestState(
      'task_complete',
      particles: _spawnParticles('pixel_star', count: 2),
    );
  }

  /// Major milestone celebration (Level-Up or 100% daily routine completed).
  void notifyCelebration({int cycles = 2}) {
    requestState(
      'celebrate',
      cycles: cycles,
      forceRestart: false,
      particles: _spawnParticles('pixel_star', count: 4),
    );
  }

  /// Request a state respecting priority and cooldown arbitration.
  bool requestState(
    String targetState, {
    int? cycles,
    bool forceRestart = false,
    List<MascotParticleItem>? particles,
  }) {
    final a = _atlas;
    if (a != null && !a.states.containsKey(targetState)) {
      return false;
    }

    final currentSpec = a?.stateOrIdle(state.stateName);
    final targetSpec = a?.states[targetState];

    // Cooldown check (skip if forced)
    if (!forceRestart && targetSpec != null && targetSpec.cooldownMs > 0) {
      final lastAt = _lastCompletedAtMs[targetState];
      if (lastAt != null && (_clockMs - lastAt) < targetSpec.cooldownMs) {
        return false;
      }
    }

    // Do not restart an identical non-looping reaction already playing
    if (!forceRestart && state.stateName == targetState) {
      return false;
    }

    // Priority arbitration: do not interrupt a strictly higher-priority reaction
    if (!forceRestart && currentSpec != null && targetSpec != null) {
      if (!currentSpec.loop && targetSpec.priority < currentSpec.priority) {
        return false;
      }
    }

    _transitionTo(
      targetState,
      cycles: cycles ?? targetSpec?.defaultCycles ?? 1,
      particles: particles,
    );
    return true;
  }

  /// Advance playback clock deterministically by [deltaMs].
  void advanceBy(int deltaMs) {
    if (deltaMs <= 0) return;
    final a = _atlas;
    if (a == null) return;

    int remaining = deltaMs;
    _clockMs += deltaMs;

    while (remaining > 0) {
      final spec = a.stateOrIdle(state.stateName);
      final frameIdx = state.stepIndex.clamp(0, spec.frames.length - 1);
      final frame = spec.frames[frameIdx];
      final needed = math.max(1, frame.durationMs - state.elapsedInFrameMs);

      if (remaining < needed) {
        state = state.copyWith(
          elapsedInFrameMs: state.elapsedInFrameMs + remaining,
          idleQuietMs: _nextQuietMs(state.stateName, state.idleQuietMs + remaining),
        );
        remaining = 0;
      } else {
        remaining -= needed;
        final quietAfter = _nextQuietMs(state.stateName, state.idleQuietMs + needed);
        _advanceFrameStep(a, spec, quietAfter);
      }
    }
  }

  int _nextQuietMs(String activeState, int candidate) {
    if (activeState == 'idle' ||
        activeState == 'blink' ||
        activeState == 'curious_look' ||
        activeState == 'curious_scratch' ||
        activeState == 'sleep') {
      return candidate;
    }
    return 0;
  }

  void _advanceFrameStep(
    MascotAtlas atlas,
    MascotStateSpec spec,
    int quietAfterMs,
  ) {
    final nextIdx = state.stepIndex + 1;
    if (nextIdx < spec.frames.length) {
      state = state.copyWith(
        stepIndex: nextIdx,
        elapsedInFrameMs: 0,
        idleQuietMs: quietAfterMs,
      );
      return;
    }

    // Completed one full cycle of `spec`
    _lastCompletedAtMs[spec.name] = _clockMs;

    if (state.remainingCycles > 1) {
      state = state.copyWith(
        stepIndex: 0,
        elapsedInFrameMs: 0,
        remainingCycles: state.remainingCycles - 1,
        idleQuietMs: quietAfterMs,
      );
      return;
    }

    // Check queued follow-up (e.g. wake -> pet)
    if (state.queuedStateAfterCurrent != null) {
      final queued = state.queuedStateAfterCurrent!;
      final qSpec = atlas.stateOrIdle(queued);
      state = state.copyWith(
        stateName: qSpec.name,
        stepIndex: 0,
        elapsedInFrameMs: 0,
        remainingCycles: qSpec.defaultCycles,
        clearQueuedState: true,
        idleQuietMs: 0,
      );
      return;
    }

    if (spec.name == 'idle' && state.forcedBaseState == null) {
      // Evaluate natural sleep or varied micro-animation after finishing a breath cycle
      if (quietAfterMs >= sleepAfterQuietMs) {
        state = state.copyWith(
          stateName: 'sleep',
          stepIndex: 0,
          elapsedInFrameMs: 0,
          remainingCycles: 1,
          idleQuietMs: quietAfterMs,
          activeParticles: const [],
        );
        return;
      }

      _idleCyclesUntilMicroAction--;
      if (_idleCyclesUntilMicroAction <= 0) {
        _scheduleNextMicroCycleCount();
        final picked = _pickIdleVariation();
        if (picked != null && requestState(picked)) {
          state = state.copyWith(idleQuietMs: quietAfterMs);
          return;
        }
      }
    }

    if (spec.loop &&
        (state.forcedBaseState == null || state.forcedBaseState == spec.name)) {
      state = state.copyWith(
        stepIndex: 0,
        elapsedInFrameMs: 0,
        idleQuietMs: quietAfterMs,
      );
      return;
    }

    final fallback = state.forcedBaseState ?? spec.nextState;
    final fbSpec = atlas.stateOrIdle(fallback);
    state = state.copyWith(
      stateName: fbSpec.name,
      stepIndex: 0,
      elapsedInFrameMs: 0,
      remainingCycles: fbSpec.defaultCycles,
      idleQuietMs: quietAfterMs,
      activeParticles: const [],
    );
  }

  void _transitionTo(
    String targetState, {
    int cycles = 1,
    String? queuedAfter,
    List<MascotParticleItem>? particles,
  }) {
    state = state.copyWith(
      stateName: targetState,
      stepIndex: 0,
      elapsedInFrameMs: 0,
      remainingCycles: math.max(1, cycles),
      queuedStateAfterCurrent: queuedAfter,
      clearQueuedState: queuedAfter == null,
      idleQuietMs: 0,
      burstGeneration: particles != null && particles.isNotEmpty
          ? state.burstGeneration + 1
          : state.burstGeneration,
      activeParticles: particles ?? const [],
    );
  }

  void _scheduleNextMicroCycleCount() {
    // 1 to 3 breath cycles (~2s to ~6.2s) between subtle natural blinks/glances
    _idleCyclesUntilMicroAction = 1 + _random.nextInt(3);
  }

  String? _pickIdleVariation() {
    final roll = _random.nextDouble();
    if (roll < 0.60) return 'blink';
    if (roll < 0.84) return 'curious_look';
    return 'curious_scratch';
  }

  List<MascotParticleItem> _spawnParticles(String effectName, {required int count}) {
    final items = <MascotParticleItem>[];
    for (int i = 0; i < count; i++) {
      final spread = count == 1 ? 0.0 : ((i / (count - 1)) - 0.5) * 0.72;
      final jitterX = (_random.nextDouble() - 0.5) * 0.14;
      final jitterY = -0.10 - (_random.nextDouble() * 0.22);
      items.add(
        MascotParticleItem(
          id: _nextParticleId++,
          effectName: effectName,
          dxFactor: (spread + jitterX).clamp(-0.55, 0.55),
          dyFactor: jitterY,
        ),
      );
    }
    return List.unmodifiable(items);
  }
}

/// N-11 Isolation Guard: ensures Level-Up modal dialog / celebration triggers at most
/// ONCE per reached level, even when multiple `XpBar` widgets (`HomeScreen` +
/// `RoutineScreen`) are mounted simultaneously in the widget tree.
class LevelUpCelebrationGuard extends StateNotifier<int?> {
  LevelUpCelebrationGuard() : super(null);

  /// Returns `true` strictly once for a genuine upward level transition.
  bool tryClaimLevelUp({required int previousLevel, required int newLevel}) {
    if (newLevel <= previousLevel) return false;
    if (state != null && newLevel <= state!) return false;
    state = newLevel;
    return true;
  }

  void reset() {
    state = null;
  }
}

final levelUpCelebrationGuardProvider =
    StateNotifierProvider<LevelUpCelebrationGuard, int?>(
  (ref) => LevelUpCelebrationGuard(),
);

/// Session preference allowing users or tests to reduce mascot motion without DB writes.
final mascotReduceMotionProvider = StateProvider<bool>((ref) => false);

/// Global mascot playback state machine observing read-only XP & Level signals.
final mascotStateMachineProvider =
    StateNotifierProvider<MascotStateMachine, MascotPlaybackState>((ref) {
  final machine = MascotStateMachine();
  DateTime? lastObservedXpEarnedAt;
  bool initializedXpBaseline = false;

  // Observe read-only XP events to trigger proportional mascot reactions
  ref.listen<AsyncValue<List<XPEvent>>>(recentXpEventsProvider, (prev, next) {
    final events = next.valueOrNull;
    if (events == null) return;
    if (!initializedXpBaseline) {
      initializedXpBaseline = true;
      lastObservedXpEarnedAt = events.isNotEmpty ? events.first.earnedAt : null;
      return;
    }
    if (events.isEmpty) return;
    final newest = events.first;
    if (lastObservedXpEarnedAt != null &&
        !newest.earnedAt.isAfter(lastObservedXpEarnedAt!)) {
      return;
    }
    lastObservedXpEarnedAt = newest.earnedAt;
    if (newest.amount <= 0) return;

    final desc = newest.description.toLowerCase();
    final isRoutine100 =
        newest.amount >= 25 || desc.contains('100%') || desc.contains('rotina');
    machine.notifyTaskCompleted(isMajorMilestone: isRoutine100);
  }, fireImmediately: true);

  // Observe read-only UserProfile level increases for celebration reaction
  ref.listen<AsyncValue<UserProfile?>>(userProfileProvider, (prev, next) {
    final prevLevel = prev?.valueOrNull?.currentLevel;
    final nextLevel = next.valueOrNull?.currentLevel;
    if (prevLevel != null && nextLevel != null && nextLevel > prevLevel) {
      machine.notifyCelebration(cycles: 2);
    }
  });

  return machine;
});
