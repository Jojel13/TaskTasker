import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/core_providers.dart';
import '../mascot/mascot_atlas.dart';
import '../mascot/mascot_state_controller.dart';
import 'pixel_effect_sprite.dart';

/// Interactive pixel-art Frog Mascot ("Sapinho") widget powered by a single
/// cached spritesheet (`sapo_mascot_sheet.png`) + variable-duration atlas JSON.
///
/// Key guarantees:
/// - Nearest-neighbor crisp pixel rendering (`FilterQuality.none`, zero blur/fade ghosting).
/// - Wrapped in `RepaintBoundary` to isolate repaints from the rest of the screen.
/// - Rebuilds NEVER reset the active animation frame (state lives in `MascotStateMachine`).
/// - Automatically pauses playback timers when offscreen (`TickerMode`), when the app is
///   not `AppLifecycleState.resumed`, or when reduce-motion is enabled.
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

  /// Optional override for tests to inject a deterministic [MascotStateMachine].
  final MascotStateMachine? controllerOverride;

  const SapoMascotWidget({
    super.key,
    this.size = 96,
    this.isHeader = false,
    this.showBorder = true,
    this.interactive = true,
    this.forcedState,
    this.controllerOverride,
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
        ..setForcedBaseState(widget.forcedState);
    }
    _loadAssets();
  }

  Future<void> _loadAssets() async {
    final cached = MascotAssetCache.instance.cachedSync;
    if (cached != null) {
      // Não chamar _syncTimer() sincronamente dentro de initState() (TickerMode depende de InheritedWidget);
      // didChangeDependencies() roda imediatamente após initState() e inicia o timer com segurança.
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
        _localMachine!.setForcedBaseState(widget.forcedState);
      } else {
        _localMachine?.dispose();
        _localMachine = null;
        if (_bundle != null) {
          ref.read(mascotStateMachineProvider.notifier).attachAtlas(_bundle!.atlas);
        }
      }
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
    final reduceMotion = ref.read(mascotReduceMotionProvider);
    if (!_canAnimate(reduceMotion)) return;

    final machine = _activeMachine;
    if (_bundle != null) {
      machine.attachAtlas(_bundle!.atlas);
    }
    final waitMs = machine.currentFrameRemainingMs;
    _tickTimer = Timer(Duration(milliseconds: waitMs), () {
      if (!mounted) return;
      final stillAllowed = _canAnimate(ref.read(mascotReduceMotionProvider));
      if (!stillAllowed) return;
      machine.advanceBy(waitMs);
      if (_usesLocalMachine && mounted) {
        setState(() {});
      }
      _syncTimer();
    });
  }

  void _handleTap() {
    if (!widget.interactive) return;
    _activeMachine.triggerPet();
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

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(currentThemeProvider);
    final reduceMotion = ref.watch(mascotReduceMotionProvider);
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
    if (bundle != null) {
      final spec = bundle.atlas.stateOrIdle(playbackState.stateName);
      final idx = reduceMotion
          ? 0
          : playbackState.stepIndex.clamp(0, spec.frames.length - 1);
      frameSpec = spec.frames[idx];
    }

    final bool isExcited = playbackState.stateName == 'pet' ||
        playbackState.stateName == 'celebrate' ||
        playbackState.stateName == 'task_complete';
    final bool isSleeping = playbackState.stateName == 'sleep';

    final Widget spriteCanvas = (bundle != null && frameSpec != null)
        ? CustomPaint(
            size: Size.square(widget.size),
            painter: PixelRegionPainter(
              image: bundle.spritesheet,
              srcRect: frameSpec.srcRect,
            ),
          )
        : SizedBox.square(dimension: widget.size);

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
                child: Padding(
                  padding: EdgeInsets.all(widget.size * 0.04),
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

    return GestureDetector(
      onTap: widget.interactive ? _handleTap : null,
      behavior: HitTestBehavior.opaque,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          sapo,
          // Gentle pixel-art Zzz indicator while Sapinho is calmly sleeping
          if (isSleeping && !reduceMotion && !widget.isHeader)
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
          // Pixel-art floating particles (hearts on pet, stars on task/celebrate)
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
