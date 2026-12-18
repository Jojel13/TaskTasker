import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../mascot/mascot_atlas.dart';
import '../mascot/mascot_state_controller.dart';

/// Renders a crisp nearest-neighbor 16x16 pixel-art micro-sprite (`pixel_heart`,
/// `pixel_star`, `pixel_zzz`, `pixel_flame`) from the shared cached atlas.
///
/// Automatically pauses frame timers when offscreen (`TickerMode`), when the app
/// enters background (`AppLifecycleState`), or when reduce-motion is enabled.
class PixelEffectSprite extends ConsumerStatefulWidget {
  final String effectName;
  final double size;
  final bool playAnimation;
  final int staticFrameIndex;

  const PixelEffectSprite({
    super.key,
    required this.effectName,
    this.size = 16,
    this.playAnimation = true,
    this.staticFrameIndex = 0,
  });

  @override
  ConsumerState<PixelEffectSprite> createState() => _PixelEffectSpriteState();
}

class _PixelEffectSpriteState extends ConsumerState<PixelEffectSprite>
    with WidgetsBindingObserver {
  LoadedEffectsBundle? _bundle;
  int _frameIdx = 0;
  Timer? _frameTimer;
  AppLifecycleState _lifecycleState = AppLifecycleState.resumed;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _frameIdx = widget.staticFrameIndex;
    _loadAssets();
  }

  Future<void> _loadAssets() async {
    final cached = MascotAssetCache.instance.cachedEffectsSync;
    if (cached != null) {
      // Não chamar _syncPlayback() sincronamente dentro de initState() (TickerMode depende de InheritedWidget);
      // didChangeDependencies() roda imediatamente após initState() e inicia a animação com segurança.
      _bundle = cached;
      return;
    }
    final loaded = await MascotAssetCache.instance.loadEffects();
    if (!mounted) return;
    setState(() {
      _bundle = loaded;
    });
    _syncPlayback();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPlayback();
  }

  @override
  void didUpdateWidget(covariant PixelEffectSprite oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.effectName != widget.effectName ||
        oldWidget.playAnimation != widget.playAnimation) {
      _frameIdx = widget.staticFrameIndex;
      _syncPlayback();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _lifecycleState = state;
    _syncPlayback();
  }

  bool _shouldAnimate() {
    if (!mounted || !widget.playAnimation || _bundle == null) return false;
    if (_lifecycleState != AppLifecycleState.resumed) return false;
    if (!TickerMode.valuesOf(context).enabled) return false;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return false;
    if (ref.read(mascotReduceMotionProvider)) return false;
    final spec = _bundle!.effects[widget.effectName];
    return spec != null && spec.frames.length > 1;
  }

  void _syncPlayback() {
    _frameTimer?.cancel();
    _frameTimer = null;
    if (!_shouldAnimate()) return;

    final spec = _bundle!.effects[widget.effectName]!;
    final safeIdx = _frameIdx % spec.frames.length;
    final durMs = spec.frames[safeIdx].durationMs;
    _frameTimer = Timer(Duration(milliseconds: durMs), () {
      if (!mounted || !_shouldAnimate()) return;
      setState(() {
        _frameIdx = (_frameIdx + 1) % spec.frames.length;
      });
      _syncPlayback();
    });
  }

  @override
  void dispose() {
    _frameTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = ref.watch(mascotReduceMotionProvider);
    if (reduceMotion && _frameTimer != null) {
      _frameTimer?.cancel();
      _frameTimer = null;
    } else if (!reduceMotion && _frameTimer == null && _shouldAnimate()) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncPlayback();
      });
    }

    final bundle = _bundle;
    final spec = bundle?.effects[widget.effectName];
    final sheet = bundle?.effectSheets[widget.effectName];
    if (spec == null || sheet == null || spec.frames.isEmpty) {
      return SizedBox(width: widget.size, height: widget.size);
    }

    final displayIdx = (reduceMotion || !widget.playAnimation)
        ? (widget.staticFrameIndex % spec.frames.length)
        : (_frameIdx % spec.frames.length);
    final frame = spec.frames[displayIdx];

    return RepaintBoundary(
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: CustomPaint(
          painter: PixelRegionPainter(
            image: sheet,
            srcRect: frame.srcRect,
          ),
        ),
      ),
    );
  }
}

/// Nearest-neighbor sub-rectangle sprite painter (`FilterQuality.none`).
class PixelRegionPainter extends CustomPainter {
  final ui.Image image;
  final ui.Rect srcRect;

  const PixelRegionPainter({
    required this.image,
    required this.srcRect,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..filterQuality = FilterQuality.none
      ..isAntiAlias = false;
    final dstRect = ui.Rect.fromLTWH(0, 0, size.width, size.height);
    canvas.drawImageRect(image, srcRect, dstRect, paint);
  }

  @override
  bool shouldRepaint(covariant PixelRegionPainter oldDelegate) {
    return oldDelegate.image != image || oldDelegate.srcRect != srcRect;
  }
}
