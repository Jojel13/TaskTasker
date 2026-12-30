import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/core_providers.dart';
import '../../shared/models/user_profile.dart';
import '../../shared/models/xp_event.dart';
import 'mascot_atlas.dart';
import 'mascot_settings.dart';

/// Persistent high-level posture of the Sapinho virtual companion.
enum MascotPersistentPosture {
  idle,
  seated,
  sleep,
  focus,
}

@immutable
class MascotParticleItem {
  final int id;
  final String effectName; // pixel_heart | pixel_star | pixel_zzz
  final double dxFactor; // -0.5 .. 0.5 relative to mascot size
  final double dyFactor; // -0.4 .. 0.0 relative to mascot size

  const MascotParticleItem({
    required this.id,
    required this.effectName,
    required this.dxFactor,
    required this.dyFactor,
  });
}

@immutable
class MascotQueuedEvent {
  final String stateName;
  final int cycles;
  final int priority;
  final String? coalesceKey;
  final bool isTemporary;
  final List<MascotParticleItem> particles;

  const MascotQueuedEvent({
    required this.stateName,
    this.cycles = 1,
    this.priority = 0,
    this.coalesceKey,
    this.isTemporary = false,
    this.particles = const [],
  });
}

@immutable
class MascotPlaybackState {
  final String stateName;
  final MascotPersistentPosture basePosture;
  final String returnStateAfterReaction;
  final int stepIndex;
  final int elapsedInFrameMs;
  final int remainingCycles;
  final String? queuedStateAfterCurrent;
  final String? forcedBaseState;
  final int idleQuietMs;
  final int sleepElapsedMs;
  final int burstGeneration;
  final int interactionCount;
  final List<MascotParticleItem> activeParticles;
  final List<String> pendingQueueLabels;

  const MascotPlaybackState({
    this.stateName = 'idle',
    this.basePosture = MascotPersistentPosture.idle,
    this.returnStateAfterReaction = 'a01_idle_breathe',
    this.stepIndex = 0,
    this.elapsedInFrameMs = 0,
    this.remainingCycles = 1,
    this.queuedStateAfterCurrent,
    this.forcedBaseState,
    this.idleQuietMs = 0,
    this.sleepElapsedMs = 0,
    this.burstGeneration = 0,
    this.interactionCount = 0,
    this.activeParticles = const [],
    this.pendingQueueLabels = const [],
  });

  MascotPlaybackState copyWith({
    String? stateName,
    MascotPersistentPosture? basePosture,
    String? returnStateAfterReaction,
    int? stepIndex,
    int? elapsedInFrameMs,
    int? remainingCycles,
    String? queuedStateAfterCurrent,
    bool clearQueuedState = false,
    String? forcedBaseState,
    bool clearForcedBaseState = false,
    int? idleQuietMs,
    int? sleepElapsedMs,
    int? burstGeneration,
    int? interactionCount,
    List<MascotParticleItem>? activeParticles,
    List<String>? pendingQueueLabels,
  }) {
    return MascotPlaybackState(
      stateName: stateName ?? this.stateName,
      basePosture: basePosture ?? this.basePosture,
      returnStateAfterReaction:
          returnStateAfterReaction ?? this.returnStateAfterReaction,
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
      sleepElapsedMs: sleepElapsedMs ?? this.sleepElapsedMs,
      burstGeneration: burstGeneration ?? this.burstGeneration,
      interactionCount: interactionCount ?? this.interactionCount,
      activeParticles: activeParticles ?? this.activeParticles,
      pendingQueueLabels: pendingQueueLabels ?? this.pendingQueueLabels,
    );
  }
}

/// Hierarchical, Tamagotchi-style virtual companion behavior controller for
/// Sapinho V00-B.
///
/// Design invariants:
/// - Strictly read-only / decoupled from Isar, XP, tasks, and alarms.
/// - Deterministic clock (`nowProvider`) and `Random` for 100% repeatable tests.
/// - Bounded priority queue with event coalescing (prevents reaction spam).
/// - Anti-repeat history ring buffer for natural autonomous micro-behaviors.
/// - Semantic state transitions (`T01`–`T10`) and return to previous persistent
///   posture (focus/reading/rest) after interrupting reactions.
class MascotStateMachine extends StateNotifier<MascotPlaybackState> {
  static const int sleepAfterQuietMs = 48000;
  static const int nightSleepAfterQuietMs = 24000;
  static const int deepSleepAfterMs = 90000;
  static const int maxQueueLength = 3;
  static const int maxHistoryLength = 5;
  static const int maxTemporaryDurationMs = 8000;

  static const List<String> focusActivityStates = [
    'e07_focus_hachimaki',
    'e01_study',
    'e02_read_book',
    'e03_write',
    'e04_think',
    'e06_computer',
  ];

  MascotAtlas? _atlas;
  final math.Random _random;
  final DateTime Function() _nowProvider;

  int _clockMs = 0;
  int _nextParticleId = 1;
  int _idleCyclesUntilMicroAction = 2;
  int _focusCyclesUntilVariety = 4;
  int _tapComboCount = 0;
  int _lastTapAtMs = -100000;
  bool _hasGreetedSession = false;
  bool _currentReactionIsTemporary = false;
  int _currentReactionElapsedMs = 0;

  MascotSettings _settings = const MascotSettings();
  final Map<String, int> _lastCompletedAtMs = {};
  final List<MascotQueuedEvent> _eventQueue = [];
  final List<String> _recentAutonomousHistory = [];

  MascotStateMachine({
    MascotAtlas? atlas,
    math.Random? random,
    DateTime Function()? nowProvider,
    MascotSettings? initialSettings,
  })  : _atlas = atlas,
        _random = random ?? math.Random(),
        _nowProvider = nowProvider ?? DateTime.now,
        _settings = initialSettings ?? const MascotSettings(),
        super(const MascotPlaybackState()) {
    _scheduleNextMicroCycleCount();
  }

  MascotAtlas? get atlas => _atlas;
  MascotSettings get settings => _settings;
  MascotPlaybackState get currentPlayback => state;
  int get clockMs => _clockMs;
  List<String> get recentAutonomousHistory =>
      List.unmodifiable(_recentAutonomousHistory);
  List<MascotQueuedEvent> get queuedEvents => List.unmodifiable(_eventQueue);

  void updateSettings(MascotSettings newSettings) {
    _settings = newSettings;
    _scheduleNextMicroCycleCount();
  }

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

  MascotStateSpec? get currentStateSpec => _atlas?.stateOrIdle(state.stateName);

  int get currentFrameRemainingMs {
    final frame = currentFrame;
    if (frame == null) return 200;
    return math.max(16, frame.durationMs - state.elapsedInFrameMs);
  }

  /// Remaining cooldown in ms for a given state (used by tests & Debug Lab).
  int cooldownRemainingMs(String stateOrAlias) {
    final a = _atlas;
    if (a == null) return 0;
    final resolved = a.resolveStateName(stateOrAlias);
    final spec = a.stateByName(resolved);
    if (spec == null || spec.cooldownMs <= 0) return 0;
    final lastAt = _lastCompletedAtMs[resolved];
    if (lastAt == null) return 0;
    return math.max(0, spec.cooldownMs - (_clockMs - lastAt));
  }

  bool get _isNightTime {
    final h = _nowProvider().hour;
    return h >= 22 || h < 6;
  }

  bool get _isSleepingState {
    final r = _resolve(state.stateName);
    return r == 'd03_sleep_seated' ||
        r == 'd04_sleep_lying' ||
        r == 'd05_dreaming' ||
        r == 'sleep';
  }

  bool get _isFocusActivityState {
    final r = _resolve(state.stateName);
    return r == 'focus' || focusActivityStates.contains(r);
  }

  String _resolve(String nameOrAlias) {
    return _atlas?.resolveStateName(nameOrAlias) ?? nameOrAlias;
  }

  /// Lock or unlock a contextual persistent base state (e.g. `'focus'` on
  /// `FocusScreen`, or `'celebrate'` on Level-Up dialog).
  void setForcedBaseState(String? baseState, {bool useTransition = false}) {
    if (state.forcedBaseState == baseState) return;
    if (baseState == null) {
      final wasFocus = _isFocusActivityState || state.forcedBaseState == 'focus';
      final exitTransition =
          useTransition ? _atlas?.transitionBetween('focus', 'idle') : null;
      if (wasFocus && exitTransition != null) {
        state = state.copyWith(
          clearForcedBaseState: true,
          basePosture: MascotPersistentPosture.idle,
          returnStateAfterReaction: _resolve('idle'),
          stateName: exitTransition,
          stepIndex: 0,
          elapsedInFrameMs: 0,
          remainingCycles: 1,
          queuedStateAfterCurrent: _resolve('idle'),
        );
        return;
      }
      state = state.copyWith(
        clearForcedBaseState: true,
        basePosture: MascotPersistentPosture.idle,
        returnStateAfterReaction: _resolve('idle'),
        stateName: wasFocus ? 'idle' : state.stateName,
        stepIndex: wasFocus ? 0 : state.stepIndex,
        elapsedInFrameMs: 0,
      );
      return;
    }

    final isFocus = baseState == 'focus' || focusActivityStates.contains(baseState);
    final enterTransition = (useTransition && isFocus)
        ? _atlas?.transitionBetween('idle', 'focus')
        : null;

    if (enterTransition != null) {
      state = state.copyWith(
        forcedBaseState: baseState,
        basePosture: MascotPersistentPosture.focus,
        returnStateAfterReaction: _resolve(baseState),
        stateName: enterTransition,
        stepIndex: 0,
        elapsedInFrameMs: 0,
        remainingCycles: 1,
        queuedStateAfterCurrent: _resolve(baseState),
        idleQuietMs: 0,
        sleepElapsedMs: 0,
        activeParticles: const [],
      );
      return;
    }

    state = state.copyWith(
      forcedBaseState: baseState,
      basePosture: isFocus
          ? MascotPersistentPosture.focus
          : MascotPersistentPosture.idle,
      returnStateAfterReaction: _resolve(baseState),
      stateName: baseState,
      stepIndex: 0,
      elapsedInFrameMs: 0,
      idleQuietMs: 0,
      sleepElapsedMs: 0,
      clearQueuedState: true,
      activeParticles: const [],
    );
  }

  /// Session greeting triggered at most once when the user opens the app.
  void notifyAppOpened() {
    if (_hasGreetedSession) return;
    _hasGreetedSession = true;
    if (state.forcedBaseState != null) return;
    final greeting = _isNightTime
        ? (_has('a06_yawn') ? 'a06_yawn' : 'f02_wave')
        : (_random.nextBool() ? 'f02_wave' : 'a07_stretch_arms');
    if (_has(greeting)) {
      requestState(greeting);
    }
  }

  /// Contextual reaction when user creates or captures a new task.
  void notifyTaskCreated() {
    if (_isFocusActivityState) return;
    final slug = _has('e05_organize_tasks') ? 'e05_organize_tasks' : 'e03_write';
    if (_has(slug)) {
      _enqueueOrPlay(
        MascotQueuedEvent(
          stateName: slug,
          priority: 4,
          coalesceKey: 'task_created',
          isTemporary: true,
        ),
      );
    }
  }

  /// Contextual reaction when starting or reviewing daily routine.
  void notifyRoutineStarted() {
    if (_isFocusActivityState) return;
    final slug = _has('c08_determined') ? 'c08_determined' : 'e05_organize_tasks';
    if (_has(slug)) {
      _enqueueOrPlay(
        MascotQueuedEvent(
          stateName: slug,
          priority: 5,
          coalesceKey: 'routine_started',
          isTemporary: true,
        ),
      );
    }
  }

  /// Playful reaction when user undoes a task completion.
  void notifyCompletionUndone() {
    if (_isFocusActivityState) return;
    if (_has('c05_confused')) {
      requestState('c05_confused', forceRestart: false);
    }
  }

  /// Mapeia eventos de XP reais em reações proporcionais sem exagerar tarefas comuns.
  void notifyXpEvent({required int amount, required String description}) {
    if (amount <= 0) return;
    final desc = description.toLowerCase();
    // Remove o título livre da tarefa entre parênteses (ex.: "Sessão de foco concluída (Revisar rotina)")
    // para evitar falso positivo de "Rotina 100%" quando o título contém a palavra "rotina" ou "bônus".
    final descPrefix = desc.contains('(') ? desc.substring(0, desc.indexOf('(')) : desc;
    final isRoutine100 = descPrefix.contains('100%') ||
        descPrefix.contains('rotina') ||
        descPrefix.contains('bônus') ||
        descPrefix.contains('bonus') ||
        descPrefix.contains('streak');
    final isHabit = desc.contains('(blue)') ||
        desc.contains('hábito') ||
        desc.contains('habito');
    final isSubtask = desc.contains('subtarefa') ||
        desc.contains('subtask') ||
        desc.contains('mini') ||
        amount <= 5;
    final isRed = desc.contains('(red)') || (!isRoutine100 && amount >= 25);

    if (isRoutine100) {
      notifyTaskCompleted(isMajorMilestone: true);
    } else if (isSubtask) {
      notifySubtaskCompleted();
    } else if (isHabit) {
      notifyTaskCompleted(isHabit: true);
    } else if (isRed) {
      if (_has('b03_jump_high')) {
        _enqueueOrPlay(
          MascotQueuedEvent(
            stateName: 'b03_jump_high',
            priority: 8,
            coalesceKey: 'task_complete_red',
            particles: _spawnParticles('pixel_star', count: 3),
          ),
        );
      } else {
        notifyTaskCompleted();
      }
    } else {
      notifyTaskCompleted();
    }
  }

  /// Non-punitive empathetic glance when user visits Radar with overdue critical tasks.
  void notifyOverdueAttention() {
    if (_isFocusActivityState || _isSleepingState) return;
    if (!_has('c06_worried')) return;
    if (cooldownRemainingMs('c06_worried') > 0) return;
    requestState('c06_worried', queuedAfter: _has('c08_determined') ? 'c08_determined' : null);
  }

  /// Simple tap interaction: cycles natural playful reactions with anti-spam protection.
  void triggerTap() {
    if (!_settings.touchInteractionsEnabled) return;
    if (_isSleepingState) {
      triggerPet();
      return;
    }

    // Spam protection: if tapped within 450ms, ignore duplicate rapid bursts
    if ((_clockMs - _lastTapAtMs) < 450) return;
    _lastTapAtMs = _clockMs;

    final options = <String>[
      if (_has('f03_tap_react')) 'f03_tap_react',
      if (_has('b02_jump_small')) 'b02_jump_small',
      if (_has('f02_wave')) 'f02_wave',
      if (_has('c04_curious')) 'c04_curious',
      if (_has('c03_surprised')) 'c03_surprised',
    ];
    if (options.isEmpty) {
      triggerPet();
      return;
    }
    final nextIndex = _tapComboCount % options.length;
    final chosen = options[nextIndex];
    final particle = chosen == 'f02_wave' || chosen == 'b02_jump_small'
        ? _spawnParticles('pixel_star', count: 2)
        : const <MascotParticleItem>[];

    final accepted = requestState(chosen, forceRestart: true, particles: particle);
    if (accepted) {
      _tapComboCount++;
      state = state.copyWith(interactionCount: state.interactionCount + 1);
    }
  }

  /// Affectionate petting (long-press, swipe-pet, or legacy direct tap).
  void triggerPet() {
    if (!_settings.touchInteractionsEnabled) return;
    state = state.copyWith(interactionCount: state.interactionCount + 1);
    if (_isSleepingState) {
      final wakeState = _atlas?.transitionBetween('sleep', 'wake') ??
          (_has('wake') ? 'wake' : 'd06_wake_up');
      _transitionTo(
        wakeState,
        queuedAfter: _has('pet') ? 'pet' : 'f01_pet_affection',
        particles: _spawnParticles('pixel_heart', count: 3),
      );
      return;
    }
    final target = _has('pet') ? 'pet' : 'f01_pet_affection';
    requestState(
      target,
      particles: _spawnParticles('pixel_heart', count: 3),
    );
  }

  /// Gentle continuous stroke/swipe across the mascot triggers happy affection.
  void triggerSwipePet() {
    if (!_settings.touchInteractionsEnabled) return;
    if (cooldownRemainingMs('f01_pet_affection') > 0) return;
    state = state.copyWith(interactionCount: state.interactionCount + 1);
    final chosen = (_tapComboCount++ % 3 == 2 && _has('c07_shy'))
        ? 'c07_shy'
        : (_has('f01_pet_affection') ? 'f01_pet_affection' : 'pet');
    requestState(
      chosen,
      particles: _spawnParticles('pixel_heart', count: 3),
    );
  }

  /// Discrete, coalesced reaction for completing a small subtask.
  void notifySubtaskCompleted() {
    if (_isFocusActivityState) return; // Don't disrupt deep focus for micro-steps
    final target = _has('c01_happy') ? 'c01_happy' : 'task_complete';
    _enqueueOrPlay(
      MascotQueuedEvent(
        stateName: target,
        priority: 5,
        coalesceKey: 'subtask_complete',
        particles: _spawnParticles('pixel_star', count: 1),
      ),
    );
  }

  /// Proportional upbeat reaction to completing a task, habit, or 100% routine.
  void notifyTaskCompleted({
    bool isMajorMilestone = false,
    bool isHabit = false,
    bool isSubtask = false,
  }) {
    if (isMajorMilestone) {
      if (_has('f05_dance')) {
        _enqueueOrPlay(
          MascotQueuedEvent(
            stateName: 'f05_dance',
            cycles: 2,
            priority: 9,
            coalesceKey: 'routine_100',
            particles: _spawnParticles('pixel_star', count: 4),
          ),
        );
      } else {
        notifyCelebration();
      }
      return;
    }
    if (isSubtask) {
      notifySubtaskCompleted();
      return;
    }
    if (_isSleepingState) {
      final wakeState = _has('wake') ? 'wake' : 'd06_wake_up';
      _transitionTo(
        wakeState,
        queuedAfter: _has('task_complete') ? 'task_complete' : 'f04_task_complete',
        particles: _spawnParticles('pixel_star', count: 2),
      );
      return;
    }
    final target = (isHabit && _has('c02_excited'))
        ? 'c02_excited'
        : (_has('task_complete') ? 'task_complete' : 'f04_task_complete');
    _enqueueOrPlay(
      MascotQueuedEvent(
        stateName: target,
        priority: 7,
        coalesceKey: 'task_complete',
        particles: _spawnParticles('pixel_star', count: 2),
      ),
    );
  }

  /// Major milestone celebration (Level-Up -> F06 + confetti/stars).
  void notifyCelebration({int cycles = 2}) {
    final target = _has('celebrate') ? 'celebrate' : 'f06_level_up';
    requestState(
      target,
      cycles: cycles,
      forceRestart: false,
      particles: _spawnParticles('pixel_star', count: 4),
    );
  }

  /// Request a state respecting priority, cooldown arbitration, and return posture.
  bool requestState(
    String targetState, {
    int? cycles,
    bool forceRestart = false,
    bool isTemporary = false,
    String? queuedAfter,
    List<MascotParticleItem>? particles,
  }) {
    final a = _atlas;
    if (a != null && !a.hasState(targetState)) {
      return false;
    }

    final currentSpec = a?.stateOrIdle(state.stateName);
    final targetSpec = a?.stateByName(targetState);
    final resolvedCurrent = _resolve(state.stateName);
    final resolvedTarget = _resolve(targetState);

    // Cooldown check (skip if forced)
    if (!forceRestart && targetSpec != null && targetSpec.cooldownMs > 0) {
      final lastAt = _lastCompletedAtMs[resolvedTarget];
      if (lastAt != null && (_clockMs - lastAt) < targetSpec.cooldownMs) {
        return false;
      }
    }

    // Do not restart an identical non-looping reaction already playing
    if (!forceRestart && resolvedCurrent == resolvedTarget) {
      return false;
    }

    // Priority arbitration: do not interrupt a strictly higher-priority reaction
    if (!forceRestart && currentSpec != null && targetSpec != null) {
      if (!currentSpec.loop && targetSpec.priority < currentSpec.priority) {
        return false;
      }
    }

    // Remember persistent posture to return to after temporary reactions!
    String returnTo = state.returnStateAfterReaction;
    if (currentSpec != null &&
        currentSpec.loop &&
        !_currentReactionIsTemporary) {
      returnTo = state.forcedBaseState != null
          ? _resolve(state.forcedBaseState!)
          : resolvedCurrent;
    }

    final isTargetPersistent = !isTemporary &&
        targetSpec != null &&
        targetSpec.category == 'persistent' &&
        targetSpec.loop;
    _currentReactionIsTemporary = !isTargetPersistent;
    _currentReactionElapsedMs = 0;

    _transitionTo(
      targetState,
      cycles: cycles ?? targetSpec?.defaultCycles ?? 1,
      queuedAfter: queuedAfter,
      returnState: returnTo,
      particles: particles,
    );
    return true;
  }

  /// Enqueue or immediately play an event with bounded queue & coalescing.
  void _enqueueOrPlay(MascotQueuedEvent event) {
    if (requestState(
      event.stateName,
      cycles: event.cycles,
      isTemporary: event.isTemporary,
      particles: event.particles,
    )) {
      return;
    }
    // Coalesce identical event types already waiting in queue
    if (event.coalesceKey != null) {
      final existingIdx = _eventQueue
          .indexWhere((e) => e.coalesceKey == event.coalesceKey);
      if (existingIdx != -1) {
        if (event.priority > _eventQueue[existingIdx].priority) {
          _eventQueue[existingIdx] = event;
        }
        _syncQueueLabels();
        return;
      }
    }
    if (_eventQueue.length >= maxQueueLength) {
      // Drop lowest-priority queued item if incoming is higher priority
      _eventQueue.sort((a, b) => b.priority.compareTo(a.priority));
      if (event.priority <= _eventQueue.last.priority) return;
      _eventQueue.removeLast();
    }
    _eventQueue.add(event);
    _eventQueue.sort((a, b) => b.priority.compareTo(a.priority));
    _syncQueueLabels();
  }

  void _syncQueueLabels() {
    state = state.copyWith(
      pendingQueueLabels:
          List.unmodifiable(_eventQueue.map((e) => e.stateName)),
    );
  }

  /// Step forward or backward by [delta] frames (used by Debug Lab & tests).
  void stepFrameBy(int delta) {
    final a = _atlas;
    if (a == null) return;
    final spec = a.stateOrIdle(state.stateName);
    if (spec.frames.isEmpty) return;
    final nextIdx =
        (state.stepIndex + delta + spec.frames.length) % spec.frames.length;
    state = state.copyWith(stepIndex: nextIdx, elapsedInFrameMs: 0);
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

      if (_currentReactionIsTemporary &&
          _currentReactionElapsedMs >= maxTemporaryDurationMs) {
        _currentReactionIsTemporary = false;
        _currentReactionElapsedMs = 0;
        final safeDest = state.forcedBaseState ?? 'idle';
        state = state.copyWith(
          stateName: safeDest,
          basePosture: safeDest == 'focus'
              ? MascotPersistentPosture.focus
              : MascotPersistentPosture.idle,
          stepIndex: 0,
          elapsedInFrameMs: 0,
          remainingCycles: 1,
          clearQueuedState: true,
          activeParticles: const [],
        );
        continue;
      }

      if (remaining < needed) {
        if (_currentReactionIsTemporary) {
          _currentReactionElapsedMs += remaining;
        }
        state = state.copyWith(
          elapsedInFrameMs: state.elapsedInFrameMs + remaining,
          idleQuietMs:
              _nextQuietMs(state.stateName, state.idleQuietMs + remaining),
          sleepElapsedMs: _isSleepingState
              ? state.sleepElapsedMs + remaining
              : 0,
        );
        remaining = 0;
      } else {
        remaining -= needed;
        if (_currentReactionIsTemporary) {
          _currentReactionElapsedMs += needed;
        }
        final quietAfter =
            _nextQuietMs(state.stateName, state.idleQuietMs + needed);
        final sleepAfter =
            _isSleepingState ? state.sleepElapsedMs + needed : 0;
        _advanceFrameStep(a, spec, quietAfter, sleepAfter);
      }
    }
  }

  int _nextQuietMs(String activeState, int candidate) {
    final r = _resolve(activeState);
    if (r == 'a01_idle_breathe' ||
        r == 'a02_blink_single' ||
        r == 'a03_blink_double' ||
        r == 'a04_look_around' ||
        r == 'a05_scratch_belly' ||
        r == 'a06_yawn' ||
        r == 'a07_stretch_arms' ||
        r == 'c04_curious' ||
        r == 'b01_crouch' ||
        r == 'd01_sleepy' ||
        r == 'd03_sleep_seated' ||
        r == 'd04_sleep_lying' ||
        r == 'd05_dreaming' ||
        r == 'idle' ||
        r == 'blink' ||
        r == 'curious_look' ||
        r == 'curious_scratch' ||
        r == 'sleep') {
      return candidate;
    }
    return 0;
  }

  void _advanceFrameStep(
    MascotAtlas atlas,
    MascotStateSpec spec,
    int quietAfterMs,
    int sleepAfterMs,
  ) {
    final nextIdx = state.stepIndex + 1;
    if (nextIdx < spec.frames.length) {
      state = state.copyWith(
        stepIndex: nextIdx,
        elapsedInFrameMs: 0,
        idleQuietMs: quietAfterMs,
        sleepElapsedMs: sleepAfterMs,
      );
      return;
    }

    // Completed one full cycle of `spec`
    final resolvedCompleted = atlas.resolveStateName(spec.name);
    _lastCompletedAtMs[resolvedCompleted] = _clockMs;

    if (state.remainingCycles > 1) {
      state = state.copyWith(
        stepIndex: 0,
        elapsedInFrameMs: 0,
        remainingCycles: state.remainingCycles - 1,
        idleQuietMs: quietAfterMs,
        sleepElapsedMs: sleepAfterMs,
      );
      return;
    }

    // 1. Check explicit queued follow-up (e.g. wake -> pet, transition -> focus)
    if (state.queuedStateAfterCurrent != null) {
      final queued = state.queuedStateAfterCurrent!;
      final qSpec = atlas.stateOrIdle(queued);
      final resolvedQ = atlas.resolveStateName(queued);
      final isQPersistent = qSpec.category == 'persistent' &&
          (resolvedQ == 'a01_idle_breathe' ||
              resolvedQ == 'd03_sleep_seated' ||
              resolvedQ == 'd04_sleep_lying' ||
              resolvedQ == 'd05_dreaming' ||
              (state.forcedBaseState != null &&
                  atlas.resolveStateName(state.forcedBaseState!) == resolvedQ));
      _currentReactionIsTemporary = !isQPersistent;
      _currentReactionElapsedMs = 0;
      state = state.copyWith(
        stateName: queued,
        stepIndex: 0,
        elapsedInFrameMs: 0,
        remainingCycles: qSpec.defaultCycles,
        clearQueuedState: true,
        idleQuietMs: 0,
      );
      return;
    }

    // 2. Drain bounded priority event queue (rechecking cooldowns & preserving cycles)
    while (_eventQueue.isNotEmpty) {
      final nextEvent = _eventQueue.removeAt(0);
      final resolvedNext = atlas.resolveStateName(nextEvent.stateName);
      if (nextEvent.priority < 8 && cooldownRemainingMs(resolvedNext) > 0) {
        continue;
      }
      final qSpec = atlas.stateOrIdle(nextEvent.stateName);
      final isNextPersistent = !nextEvent.isTemporary &&
          qSpec.category == 'persistent' &&
          qSpec.loop;
      _currentReactionIsTemporary = !isNextPersistent;
      _currentReactionElapsedMs = 0;
      state = state.copyWith(
        stateName: nextEvent.stateName,
        stepIndex: 0,
        elapsedInFrameMs: 0,
        remainingCycles: math.max(1, nextEvent.cycles),
        idleQuietMs: 0,
        burstGeneration: nextEvent.particles.isNotEmpty
            ? state.burstGeneration + 1
            : state.burstGeneration,
        activeParticles: nextEvent.particles,
        pendingQueueLabels:
            List.unmodifiable(_eventQueue.map((e) => e.stateName)),
      );
      return;
    }
    if (state.pendingQueueLabels.isNotEmpty) {
      _syncQueueLabels();
    }

    // 3. Autonomous Focus Activity variety (never sleeps while focusing!)
    if (state.forcedBaseState == 'focus' && _isFocusActivityState) {
      if (_settings.allowSpontaneousActions) {
        _focusCyclesUntilVariety--;
        if (_focusCyclesUntilVariety <= 0) {
          _focusCyclesUntilVariety = 3 + _random.nextInt(3);
          final candidates = focusActivityStates
              .where((s) => atlas.hasState(s) && s != resolvedCompleted)
              .toList(growable: false);
          if (candidates.isNotEmpty) {
            final nextFocus = candidates[_random.nextInt(candidates.length)];
            state = state.copyWith(
              stateName: nextFocus,
              stepIndex: 0,
              elapsedInFrameMs: 0,
              idleQuietMs: 0,
              sleepElapsedMs: 0,
            );
            return;
          }
        }
      }
      state = state.copyWith(
        stepIndex: 0,
        elapsedInFrameMs: 0,
        idleQuietMs: 0,
        sleepElapsedMs: 0,
      );
      return;
    }

    // 4. Deep sleep progression (seated -> lying -> dreaming!)
    if (_isSleepingState &&
        state.forcedBaseState == null &&
        _settings.allowSpontaneousActions &&
        sleepAfterMs >= deepSleepAfterMs) {
      if (resolvedCompleted == 'd03_sleep_seated' && atlas.hasState('d04_sleep_lying')) {
        state = state.copyWith(
          stateName: 'd04_sleep_lying',
          stepIndex: 0,
          elapsedInFrameMs: 0,
          sleepElapsedMs: sleepAfterMs,
        );
        return;
      }
      if (resolvedCompleted == 'd04_sleep_lying' &&
          atlas.hasState('d05_dreaming') &&
          _random.nextDouble() < 0.45) {
        state = state.copyWith(
          stateName: 'd05_dreaming',
          stepIndex: 0,
          elapsedInFrameMs: 0,
          sleepElapsedMs: sleepAfterMs,
        );
        return;
      }
    }

    // 5. Autonomous Idle Director (natural sleep or varied non-repeating micro-action)
    if ((resolvedCompleted == 'a01_idle_breathe' || spec.name == 'idle') &&
        state.forcedBaseState == null) {
      final sleepThreshold =
          _isNightTime ? nightSleepAfterQuietMs : sleepAfterQuietMs;
      if (quietAfterMs >= sleepThreshold) {
        final sleepState = atlas.hasState('sleep') ? 'sleep' : 'd03_sleep_seated';
        final enterSleep = _isNightTime && atlas.hasState('d02_falling_asleep')
            ? 'd02_falling_asleep'
            : (atlas.hasState('t05_idle_to_sleep') ? 't05_idle_to_sleep' : sleepState);
        _currentReactionIsTemporary = false;
        _currentReactionElapsedMs = 0;
        state = state.copyWith(
          stateName: enterSleep,
          basePosture: MascotPersistentPosture.sleep,
          returnStateAfterReaction: atlas.resolveStateName(sleepState),
          stepIndex: 0,
          elapsedInFrameMs: 0,
          remainingCycles: 1,
          queuedStateAfterCurrent: enterSleep == sleepState ? null : sleepState,
          clearQueuedState: enterSleep == sleepState,
          idleQuietMs: quietAfterMs,
          sleepElapsedMs: 0,
          activeParticles: const [],
        );
        return;
      }

      if (_settings.allowSpontaneousActions) {
        _idleCyclesUntilMicroAction--;
        if (_idleCyclesUntilMicroAction <= 0) {
          _scheduleNextMicroCycleCount();
          final picked = _pickAutonomousIdleAction(atlas);
          if (picked == 't01_stand_to_sit' &&
              atlas.hasState('t01_stand_to_sit') &&
              atlas.hasState('t02_sit_to_stand')) {
            _recordHistory('t01_stand_to_sit');
            requestState(
              't01_stand_to_sit',
              queuedAfter: 't02_sit_to_stand',
            );
            state = state.copyWith(idleQuietMs: quietAfterMs);
            return;
          }
          if (picked != null && requestState(picked)) {
            _recordHistory(atlas.resolveStateName(picked));
            state = state.copyWith(idleQuietMs: quietAfterMs);
            return;
          }
        }
      }
    }

    // 6. Smooth exit after major celebration (T10) MUST run BEFORE persistent loop!
    if ((resolvedCompleted == 'f06_level_up' || resolvedCompleted == 'f05_dance') &&
        atlas.hasState('t10_celebrate_to_idle') &&
        state.forcedBaseState == null) {
      final dest = state.returnStateAfterReaction;
      _currentReactionIsTemporary = true;
      _currentReactionElapsedMs = 0;
      state = state.copyWith(
        stateName: 't10_celebrate_to_idle',
        stepIndex: 0,
        elapsedInFrameMs: 0,
        remainingCycles: 1,
        queuedStateAfterCurrent: atlas.hasState(dest) ? dest : 'idle',
        idleQuietMs: 0,
        activeParticles: const [],
      );
      return;
    }

    // 7. Continue looping persistent state ONLY if it is NOT a temporary reaction
    if (spec.loop &&
        !_currentReactionIsTemporary &&
        (state.forcedBaseState == null ||
            atlas.resolveStateName(state.forcedBaseState!) == resolvedCompleted)) {
      state = state.copyWith(
        stepIndex: 0,
        elapsedInFrameMs: 0,
        idleQuietMs: quietAfterMs,
        sleepElapsedMs: sleepAfterMs,
      );
      return;
    }
    final wasTemporary = _currentReactionIsTemporary;
    _currentReactionIsTemporary = false;
    _currentReactionElapsedMs = 0;

    // 8. Return to forced base state, previous persistent posture, or spec.nextState!
    final String fallback;
    if (state.forcedBaseState != null) {
      fallback = state.forcedBaseState!;
    } else if ((!spec.loop || wasTemporary) &&
        state.returnStateAfterReaction.isNotEmpty &&
        atlas.hasState(state.returnStateAfterReaction) &&
        resolvedCompleted != 't04_focus_to_idle' &&
        resolvedCompleted != 't06_sleep_to_wake' &&
        resolvedCompleted != 'd06_wake_up' &&
        resolvedCompleted != 't02_sit_to_stand' &&
        resolvedCompleted != 'b07_stand_up') {
      final retSpec = atlas.stateByName(state.returnStateAfterReaction);
      // Only restore non-sleep persistent posture (e.g. reading/focus/idle)
      if (retSpec != null &&
          retSpec.loop &&
          !retSpec.name.contains('sleep') &&
          !retSpec.name.contains('dream')) {
        fallback = state.returnStateAfterReaction == 'a01_idle_breathe'
            ? 'idle'
            : state.returnStateAfterReaction;
      } else {
        fallback = (spec.nextState == 'a01_idle_breathe' || wasTemporary)
            ? 'idle'
            : spec.nextState;
      }
    } else {
      fallback = (spec.nextState == 'a01_idle_breathe' ||
              (wasTemporary && spec.nextState == resolvedCompleted))
          ? 'idle'
          : spec.nextState;
    }

    final fbSpec = atlas.stateOrIdle(fallback);
    state = state.copyWith(
      stateName: fallback,
      basePosture: fallback == 'sleep' || fallback.contains('sleep')
          ? MascotPersistentPosture.sleep
          : (fallback == 'focus' || focusActivityStates.contains(fallback)
              ? MascotPersistentPosture.focus
              : MascotPersistentPosture.idle),
      stepIndex: 0,
      elapsedInFrameMs: 0,
      remainingCycles: fbSpec.defaultCycles,
      idleQuietMs: quietAfterMs,
      sleepElapsedMs: sleepAfterMs,
      activeParticles: const [],
    );
  }

  void _transitionTo(
    String targetState, {
    int cycles = 1,
    String? queuedAfter,
    String? returnState,
    List<MascotParticleItem>? particles,
  }) {
    state = state.copyWith(
      stateName: targetState,
      returnStateAfterReaction: returnState ?? state.returnStateAfterReaction,
      stepIndex: 0,
      elapsedInFrameMs: 0,
      remainingCycles: math.max(1, cycles),
      queuedStateAfterCurrent: queuedAfter,
      clearQueuedState: queuedAfter == null,
      idleQuietMs: 0,
      sleepElapsedMs: 0,
      burstGeneration: particles != null && particles.isNotEmpty
          ? state.burstGeneration + 1
          : state.burstGeneration,
      activeParticles: particles ?? const [],
    );
  }

  void _scheduleNextMicroCycleCount() {
    final (minC, maxC) = _settings.spontaneousCycleRange;
    _idleCyclesUntilMicroAction = minC + _random.nextInt(math.max(1, maxC - minC + 1));
  }

  void _recordHistory(String resolvedSlug) {
    _recentAutonomousHistory.add(resolvedSlug);
    if (_recentAutonomousHistory.length > maxHistoryLength) {
      _recentAutonomousHistory.removeAt(0);
    }
  }

  /// Weighted autonomous action picker with anti-repeat memory & time-of-day awareness.
  String? _pickAutonomousIdleAction(MascotAtlas atlas) {
    final weighted = <(String slug, double weight)>[
      ('a02_blink_single', 0.34),
      ('a03_blink_double', 0.12),
      ('a04_look_around', 0.16),
      ('a05_scratch_belly', 0.12),
      ('a06_yawn', _isNightTime ? 0.22 : 0.06),
      ('a07_stretch_arms', _isNightTime ? 0.03 : 0.08),
      ('c04_curious', 0.07),
      ('e04_think', 0.04),
      ('t01_stand_to_sit', 0.03),
      ('d01_sleepy', _isNightTime ? 0.18 : 0.02),
      ('b01_crouch', 0.03),
    ];

    final lastPicked =
        _recentAutonomousHistory.isNotEmpty ? _recentAutonomousHistory.last : null;
    final available = <(String slug, double weight)>[];
    double totalWeight = 0.0;

    for (final (slug, w) in weighted) {
      if (!atlas.hasState(slug)) continue;
      if (cooldownRemainingMs(slug) > 0) continue;
      // Strongly suppress back-to-back repetition (except occasional single blink)
      var adjustedW = w;
      if (slug == lastPicked && slug != 'a02_blink_single') {
        adjustedW *= 0.1;
      } else if (_recentAutonomousHistory.contains(slug) &&
          slug != 'a02_blink_single') {
        adjustedW *= 0.5;
      }
      if (adjustedW > 0) {
        available.add((slug, adjustedW));
        totalWeight += adjustedW;
      }
    }

    if (available.isEmpty || totalWeight <= 0) {
      return atlas.hasState('blink') ? 'blink' : null;
    }

    double roll = _random.nextDouble() * totalWeight;
    for (final (slug, w) in available) {
      roll -= w;
      if (roll <= 0) return slug;
    }
    return available.last.$1;
  }

  bool _has(String nameOrAlias) {
    final a = _atlas;
    if (a == null) return true; // Permissive prior to atlas attachment
    return a.hasState(nameOrAlias);
  }

  List<MascotParticleItem> _spawnParticles(String effectName,
      {required int count}) {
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

/// Legacy convenience toggle derived cleanly from [mascotSettingsProvider].
final mascotReduceMotionProvider = Provider<bool>((ref) {
  return ref.watch(mascotSettingsProvider.select((s) => s.isStatic));
});

/// Global mascot playback state machine observing read-only XP, Level & Settings signals.
final mascotStateMachineProvider =
    StateNotifierProvider<MascotStateMachine, MascotPlaybackState>((ref) {
  final machine = MascotStateMachine(
    initialSettings: ref.read(mascotSettingsProvider),
  );
  DateTime? lastObservedXpEarnedAt;
  bool initializedXpBaseline = false;

  ref.listen<MascotSettings>(mascotSettingsProvider, (_, next) {
    machine.updateSettings(next);
  });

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

    machine.notifyXpEvent(
      amount: newest.amount,
      description: newest.description,
    );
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
