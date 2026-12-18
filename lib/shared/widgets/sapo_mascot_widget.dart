import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/core_providers.dart';
import '../mascot/mascot_atlas.dart';
import '../mascot/mascot_settings.dart';
import '../mascot/mascot_state_controller.dart';
import 'pixel_effect_sprite.dart';

/// Interactive pixel-art Frog Mascot ("Sapinho V00-B") widget powered by a single
/// cached deduplicated spritesheet (`sapo_mascot_sheet.png`) + variable-duration atlas JSON.
///
/// Key guarantees:
/// - Nearest-neighbor crisp pixel rendering (`FilterQuality.none`, zero blur/fade ghosting).
/// - Wrapped in `RepaintBoundary` to isolate repaints from the rest of the screen.
/// - Rebuilds NEVER reset the active animation frame (state lives in `MascotStateMachine`).
/// - Natural interactions: tap (playful bounce/wave/curious), long-press (affectionate pet),
///   horizontal stroke/swipe inside bounds (petting without conflicting with vertical scroll).
/// - Automatically pauses playback timers when offscreen (`TickerMode`), when the app is
///   not `AppLifecycleState.resumed`, or when static/reduce-motion mode is enabled.
/// - Strictly read-only / decoupled from Isar business logic.
class SapoMascotWidget extends ConsumerStatefulWidget {
  final double size;
  final bool isHeader;
  final bool showBorder;
  final bool interactive;

  /// Optional forced contextual state (e.g. `'focus'` on `FocusScreen` or `'celebrate'`
  /// on the Level-Up dialog). When set, uses a dedicated local state machine so it does
  /// not overwrite the global companion's state.
  final String? forcedState;

  /// When true, entering/exiting [forcedState] plays the registered semantic transition
  /// (e.g. `t03_idle_to_focus` / `t04_focus_to_idle`).
  final bool useTransitions;

  /// Playback speed multiplier (defaults to `1.0`; adjustable in Debug Lab).
  final double playbackSpeed;

  /// External pause control (used by Debug Lab).
  final bool paused;

  /// Optional override for tests or Debug Lab to inject a deterministic [MascotStateMachine].
  final MascotStateMachine? controllerOverride;

  /// Optional callback fired after any user interaction (e.g. to refresh Dashboard speech).
  final VoidCallback? onInteracted;

  const SapoMascotWidget({
    super.key,
    this.size = 96,
    this.isHeader = false,
    this.showBorder = true,
    this.interactive = true,
    this.forcedState,
    this.useTransitions = false,
    this.playbackSpeed = 1.0,
    this.paused = false,
    this.controllerOverride,
    this.onInteracted,
  });

  @override
  ConsumerState<SapoMascotWidget> createState() => _SapoMascotWidgetState();
}

class _SapoMascotWidgetState extends ConsumerState<SapoMascotWidget>
    with WidgetsBindingObserver {
  LoadedMascotBundle? _bundle;
  MascotStateMachine? _localMachine;
  Timer? _tickTimer;
  AppLifecycleState _lifecycleState = AppLifecycleState.resumed;
  double _swipeAccumulatedDx = 0.0;
  String? _lastScheduledStateName;

  bool get _usesLocalMachine =>
      widget.controllerOverride != null || widget.forcedState != null;

  MascotStateMachine get _activeMachine {
    if (widget.controllerOverride != null) return widget.controllerOverride!;
    if (_localMachine != null) return _localMachine!;
    return ref.read(mascotStateMachineProvider.notifier);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.controllerOverride == null && widget.forcedState != null) {
      _localMachine = MascotStateMachine()
        ..setForcedBaseState(
          widget.forcedState,
          useTransition: widget.useTransitions,
        );
    }
    _loadAssets();
  }

  Future<void> _loadAssets() async {
    final cached = MascotAssetCache.instance.cachedSync;
    if (cached != null) {
      _bundle = cached;
      _activeMachine.attachAtlas(cached.atlas);
      return;
    }
    final loaded = await MascotAssetCache.instance.load();
    if (!mounted) return;
    _activeMachine.attachAtlas(loaded.atlas);
    setState(() {
      _bundle = loaded;
    });
    _syncTimer();
  }

  @override
  void didUpdateWidget(covariant SapoMascotWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.forcedState != widget.forcedState &&
        widget.controllerOverride == null) {
      if (widget.forcedState != null) {
        _localMachine ??= MascotStateMachine();
        if (_bundle != null) {
          _localMachine!.attachAtlas(_bundle!.atlas);
        }
        _localMachine!.setForcedBaseState(
          widget.forcedState,
          useTransition: widget.useTransitions,
        );
      } else {
        if (widget.useTransitions && _localMachine != null) {
          _localMachine!.setForcedBaseState(null, useTransition: true);
        }
        _localMachine?.dispose();
        _localMachine = null;
        if (_bundle != null) {
          final global = ref.read(mascotStateMachineProvider.notifier);
          global.attachAtlas(_bundle!.atlas);
          if (widget.useTransitions && oldWidget.forcedState == 'focus') {
            global.requestState('t04_focus_to_idle', forceRestart: false);
          }
        }
      }
      _syncTimer();
    } else if (oldWidget.paused != widget.paused ||
        oldWidget.playbackSpeed != widget.playbackSpeed) {
      _syncTimer();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncTimer();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _lifecycleState = state;
    _syncTimer();
  }

  bool _canAnimate(bool reduceMotion) {
    if (!mounted || _bundle == null) return false;
    if (widget.paused) return false;
    if (reduceMotion) return false;
    if (_lifecycleState != AppLifecycleState.resumed) return false;
    if (!TickerMode.valuesOf(context).enabled) return false;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return false;
    return true;
  }

  void _syncTimer() {
    _tickTimer?.cancel();
    _tickTimer = null;
    if (!mounted) return;
    final reduceMotion = _isStaticMode();
    if (!_canAnimate(reduceMotion)) return;

    final machine = _activeMachine;
    if (_bundle != null) {
      machine.attachAtlas(_bundle!.atlas);
    }
    final rawWaitMs = machine.currentFrameRemainingMs;
    _lastScheduledStateName = machine.currentPlayback.stateName;
    final speed = widget.playbackSpeed.clamp(0.1, 4.0);
    final scaledWaitMs = (rawWaitMs / speed).round().clamp(16, 5000);

    _tickTimer = Timer(Duration(milliseconds: scaledWaitMs), () {
      if (!mounted) return;
      if (!_canAnimate(_isStaticMode())) return;
      machine.advanceBy(rawWaitMs);
      if (_usesLocalMachine && mounted) {
        setState(() {});
      }
      _syncTimer();
    });
  }

  bool _isStaticMode() {
    if (widget.controllerOverride != null) return false;
    final legacyReduce = ref.read(mascotReduceMotionProvider);
    final settings = ref.read(mascotSettingsProvider);
    return legacyReduce || settings.isStatic;
  }

  bool _interactionsAllowed() {
    if (!widget.interactive) return false;
    return ref.read(mascotSettingsProvider).touchInteractionsEnabled;
  }

  void _handleTap() {
    if (!_interactionsAllowed()) return;
    _activeMachine.triggerTap();
    _afterInteraction();
  }

  void _handleLongPress() {
    if (!_interactionsAllowed()) return;
    _activeMachine.triggerPet();
    _afterInteraction();
  }

  void _handleHorizontalDragStart(DragStartDetails details) {
    _swipeAccumulatedDx = 0.0;
  }

  void _handleHorizontalDragUpdate(DragUpdateDetails details) {
    if (!_interactionsAllowed()) return;
    _swipeAccumulatedDx += details.delta.dx.abs();
    if (_swipeAccumulatedDx >= 24.0) {
      _swipeAccumulatedDx = 0.0;
      _activeMachine.triggerSwipePet();
      _afterInteraction();
    }
  }

  void _afterInteraction() {
    widget.onInteracted?.call();
    if (_usesLocalMachine && mounted) {
      setState(() {});
    }
    _syncTimer();
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    _localMachine?.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  bool _isExcitedState(String name) {
    return name == 'pet' ||
        name == 'celebrate' ||
        name == 'task_complete' ||
        name == 'f01_pet_affection' ||
        name == 'f02_wave' ||
        name == 'f03_tap_react' ||
        name == 'f04_task_complete' ||
        name == 'f05_dance' ||
        name == 'f06_level_up' ||
        name == 'c01_happy' ||
        name == 'c02_excited';
  }

  bool _isSleepingState(String name) {
    return name == 'sleep' ||
        name == 'd03_sleep_seated' ||
        name == 'd04_sleep_lying' ||
        name == 'd05_dreaming';
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(currentThemeProvider);
    final legacyReduce = ref.watch(mascotReduceMotionProvider);
    final mascotSettings = ref.watch(mascotSettingsProvider);
    final reduceMotion = widget.controllerOverride != null
        ? false
        : (legacyReduce || mascotSettings.isStatic);

    if (_localMachine != null) {
      _localMachine!.updateSettings(mascotSettings);
    }

    if (!_usesLocalMachine) {
      ref.listen<String>(
        mascotStateMachineProvider.select((s) => s.stateName),
        (prev, next) {
          if (next != _lastScheduledStateName && mounted) {
            _syncTimer();
          }
        },
      );
    }

    final playbackState = _usesLocalMachine
        ? _activeMachine.currentPlayback
        : ref.watch(mascotStateMachineProvider);

    final allowed = _canAnimate(reduceMotion);
    if (!allowed && _tickTimer != null) {
      _tickTimer?.cancel();
      _tickTimer = null;
    } else if (allowed && _tickTimer == null && _bundle != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncTimer();
      });
    }

    final bundle = _bundle;
    MascotFrameSpec? frameSpec;
    MascotStateSpec? activeSpec;
    if (bundle != null) {
      activeSpec = bundle.atlas.stateOrIdle(playbackState.stateName);
      final idx = reduceMotion
          ? 0
          : playbackState.stepIndex.clamp(0, activeSpec.frames.length - 1);
      frameSpec = activeSpec.frames[idx];
    }

    final bool isExcited = _isExcitedState(playbackState.stateName);
    final bool isSleeping = _isSleepingState(playbackState.stateName);
    final bool hasEmbeddedSleepFx = activeSpec != null &&
        activeSpec.effects.any((e) => e == 'fx_zzz' || e == 'fx_dream_bubble');

    // Escala inteira nearest-neighbor exata (64px base): 128px (2.0x) ou 64px (1.0x)
    final double spriteSize = widget.showBorder
        ? (widget.size >= 132 ? 128.0 : (widget.size >= 68 ? 64.0 : widget.size))
        : widget.size;

    final Widget spriteCanvas = (bundle != null && frameSpec != null)
        ? SizedBox.square(
            dimension: spriteSize,
            child: CustomPaint(
              size: Size.square(spriteSize),
              painter: PixelRegionPainter(
                image: bundle.spritesheet,
                srcRect: frameSpec.srcRect,
              ),
            ),
          )
        : SizedBox.square(dimension: spriteSize);

    Widget sapo = RepaintBoundary(
      child: widget.showBorder
          ? Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.surface,
                border: Border.all(
                  color: isExcited ? theme.accent : theme.primary,
                  width: widget.isHeader ? 1.5 : 2.0,
                ),
                boxShadow: theme.useGlowBorder
                    ? theme.glowShadow(
                        isExcited ? theme.accent : theme.primary,
                        intensity: isExcited ? 0.65 : 0.32,
                      )
                    : null,
              ),
              child: ClipOval(
                child: Center(
                  child: spriteCanvas,
                ),
              ),
            )
          : SizedBox.square(
              dimension: widget.size,
              child: spriteCanvas,
            ),
    );

    final double particleSize = (widget.size * 0.22).clamp(14.0, 26.0);
    final bool canInteract =
        widget.interactive && mascotSettings.touchInteractionsEnabled;

    return GestureDetector(
      onTap: canInteract ? _handleTap : null,
      onLongPress: canInteract ? _handleLongPress : null,
      // Horizontal-only drag gesture prevents any conflict with vertical scrolling!
      onHorizontalDragStart: canInteract ? _handleHorizontalDragStart : null,
      onHorizontalDragUpdate: canInteract ? _handleHorizontalDragUpdate : null,
      behavior: HitTestBehavior.opaque,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          sapo,
          if (isSleeping && !hasEmbeddedSleepFx && !reduceMotion && !widget.isHeader)
            Positioned(
              top: -particleSize * 0.25,
              right: -particleSize * 0.15,
              child: IgnorePointer(
                child: PixelEffectSprite(
                  effectName: 'pixel_zzz',
                  size: particleSize,
                  playAnimation: true,
                ),
              ),
            ),
          if (!reduceMotion && playbackState.activeParticles.isNotEmpty)
            ...playbackState.activeParticles.map(
              (p) => Positioned(
                key: ValueKey<int>(p.id),
                top: widget.size * (0.12 + p.dyFactor),
                left: (widget.size * (0.5 + p.dxFactor)) - (particleSize / 2),
                child: IgnorePointer(
                  child: PixelEffectSprite(
                    effectName: p.effectName,
                    size: particleSize,
                    playAnimation: true,
                  )
                      .animate()
                      .fadeIn(duration: 180.ms)
                      .moveY(
                        begin: 0,
                        end: -widget.size * 0.28,
                        duration: 950.ms,
                        curve: Curves.easeOut,
                      )
                      .fadeOut(delay: 620.ms, duration: 330.ms),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
