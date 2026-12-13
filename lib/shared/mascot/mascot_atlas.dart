import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

@immutable
class MascotFrameSpec {
  final int index;
  final int x;
  final int y;
  final int w;
  final int h;
  final int durationMs;

  const MascotFrameSpec({
    required this.index,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    required this.durationMs,
  });

  ui.Rect get srcRect => ui.Rect.fromLTWH(
        x.toDouble(),
        y.toDouble(),
        w.toDouble(),
        h.toDouble(),
      );

  factory MascotFrameSpec.fromJson(Map<String, dynamic> json) {
    return MascotFrameSpec(
      index: (json['index'] as num).toInt(),
      x: (json['x'] as num).toInt(),
      y: (json['y'] as num).toInt(),
      w: (json['w'] as num).toInt(),
      h: (json['h'] as num).toInt(),
      durationMs: (json['durationMs'] as num).toInt(),
    );
  }
}

@immutable
class MascotStateSpec {
  final String name;
  final int fromFrame;
  final int toFrame;
  final bool loop;
  final int priority;
  final int cooldownMs;
  final String nextState;
  final int defaultCycles;
  final int totalDurationMs;
  final List<MascotFrameSpec> frames;

  const MascotStateSpec({
    required this.name,
    required this.fromFrame,
    required this.toFrame,
    required this.loop,
    required this.priority,
    required this.cooldownMs,
    required this.nextState,
    required this.defaultCycles,
    required this.totalDurationMs,
    required this.frames,
  });

  factory MascotStateSpec.fromJson(String name, Map<String, dynamic> json) {
    final framesList = (json['frames'] as List<dynamic>)
        .map((e) => MascotFrameSpec.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    return MascotStateSpec(
      name: name,
      fromFrame: (json['fromFrame'] as num).toInt(),
      toFrame: (json['toFrame'] as num).toInt(),
      loop: json['loop'] as bool? ?? false,
      priority: (json['priority'] as num?)?.toInt() ?? 0,
      cooldownMs: (json['cooldownMs'] as num?)?.toInt() ?? 0,
      nextState: json['nextState'] as String? ?? 'idle',
      defaultCycles: (json['defaultCycles'] as num?)?.toInt() ?? 1,
      totalDurationMs: (json['totalDurationMs'] as num?)?.toInt() ??
          framesList.fold<int>(0, (acc, f) => acc + f.durationMs),
      frames: framesList,
    );
  }
}

@immutable
class MascotAtlas {
  static const String defaultAssetPath =
      'assets/pixel_art/mascot/animations/mascot_atlas.json';

  final int schemaVersion;
  final String characterId;
  final String spritesheetPath;
  final int sheetWidth;
  final int sheetHeight;
  final int frameWidth;
  final int frameHeight;
  final int columns;
  final int rows;
  final int totalFrames;
  final ui.Offset anchor;
  final Map<String, MascotStateSpec> states;

  const MascotAtlas({
    required this.schemaVersion,
    required this.characterId,
    required this.spritesheetPath,
    required this.sheetWidth,
    required this.sheetHeight,
    required this.frameWidth,
    required this.frameHeight,
    required this.columns,
    required this.rows,
    required this.totalFrames,
    required this.anchor,
    required this.states,
  });

  MascotStateSpec stateOrIdle(String stateName) {
    return states[stateName] ?? states['idle'] ?? states.values.first;
  }

  factory MascotAtlas.fromJson(Map<String, dynamic> json) {
    final rawStates = json['states'] as Map<String, dynamic>;
    final parsedStates = <String, MascotStateSpec>{};
    rawStates.forEach((key, value) {
      parsedStates[key] =
          MascotStateSpec.fromJson(key, value as Map<String, dynamic>);
    });
    final anchorMap = json['anchor'] as Map<String, dynamic>? ?? const {'x': 32, 'y': 55};
    return MascotAtlas(
      schemaVersion: (json['schemaVersion'] as num?)?.toInt() ?? 1,
      characterId: json['characterId'] as String? ?? 'sapo_mascot',
      spritesheetPath: json['spritesheet'] as String,
      sheetWidth: (json['sheetWidth'] as num).toInt(),
      sheetHeight: (json['sheetHeight'] as num).toInt(),
      frameWidth: (json['frameWidth'] as num).toInt(),
      frameHeight: (json['frameHeight'] as num).toInt(),
      columns: (json['columns'] as num).toInt(),
      rows: (json['rows'] as num).toInt(),
      totalFrames: (json['totalFrames'] as num).toInt(),
      anchor: ui.Offset(
        (anchorMap['x'] as num).toDouble(),
        (anchorMap['y'] as num).toDouble(),
      ),
      states: Map.unmodifiable(parsedStates),
    );
  }
}

@immutable
class PixelEffectSpec {
  final String name;
  final String spritesheetPath;
  final int sheetWidth;
  final int sheetHeight;
  final int frameWidth;
  final int frameHeight;
  final List<MascotFrameSpec> frames;

  const PixelEffectSpec({
    required this.name,
    required this.spritesheetPath,
    required this.sheetWidth,
    required this.sheetHeight,
    required this.frameWidth,
    required this.frameHeight,
    required this.frames,
  });

  factory PixelEffectSpec.fromJson(String name, Map<String, dynamic> json) {
    return PixelEffectSpec(
      name: name,
      spritesheetPath: json['spritesheet'] as String,
      sheetWidth: (json['sheetWidth'] as num).toInt(),
      sheetHeight: (json['sheetHeight'] as num).toInt(),
      frameWidth: (json['frameWidth'] as num).toInt(),
      frameHeight: (json['frameHeight'] as num).toInt(),
      frames: (json['frames'] as List<dynamic>)
          .map((e) => MascotFrameSpec.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }
}

@immutable
class LoadedMascotBundle {
  final MascotAtlas atlas;
  final ui.Image spritesheet;
  final Map<String, PixelEffectSpec> effects;
  final Map<String, ui.Image> effectSheets;

  const LoadedMascotBundle({
    required this.atlas,
    required this.spritesheet,
    required this.effects,
    required this.effectSheets,
  });
}

/// Shared memory cache that decodes the pixel-art spritesheets once per app session.
class MascotAssetCache {
  MascotAssetCache._();
  static final MascotAssetCache instance = MascotAssetCache._();

  static const String effectsAtlasPath =
      'assets/pixel_art/effects/effects_atlas.json';

  Future<LoadedMascotBundle>? _pendingBundle;
  LoadedMascotBundle? _cachedBundle;

  LoadedMascotBundle? get cachedSync => _cachedBundle;

  Future<LoadedMascotBundle> load({AssetBundle? bundle}) {
    if (_cachedBundle != null && bundle == null) {
      return Future<LoadedMascotBundle>.value(_cachedBundle!);
    }
    if (_pendingBundle != null && bundle == null) {
      return _pendingBundle!;
    }
    final future = _loadInternal(bundle ?? rootBundle);
    if (bundle == null) {
      _pendingBundle = future;
    }
    return future;
  }

  Future<LoadedMascotBundle> _loadInternal(AssetBundle bundle) async {
    final atlasRaw = await bundle.loadString(MascotAtlas.defaultAssetPath);
    final atlas =
        MascotAtlas.fromJson(jsonDecode(atlasRaw) as Map<String, dynamic>);
    final mascotImage = await _decodeImage(bundle, atlas.spritesheetPath);

    final effectsRaw = await bundle.loadString(effectsAtlasPath);
    final effectsMapJson =
        (jsonDecode(effectsRaw) as Map<String, dynamic>)['effects']
            as Map<String, dynamic>;

    final effects = <String, PixelEffectSpec>{};
    final effectSheets = <String, ui.Image>{};
    for (final entry in effectsMapJson.entries) {
      final spec = PixelEffectSpec.fromJson(
        entry.key,
        entry.value as Map<String, dynamic>,
      );
      effects[entry.key] = spec;
      effectSheets[entry.key] = await _decodeImage(bundle, spec.spritesheetPath);
    }

    final loaded = LoadedMascotBundle(
      atlas: atlas,
      spritesheet: mascotImage,
      effects: Map.unmodifiable(effects),
      effectSheets: Map.unmodifiable(effectSheets),
    );
    if (identical(bundle, rootBundle)) {
      _cachedBundle = loaded;
    }
    return loaded;
  }

  Future<ui.Image> _decodeImage(AssetBundle bundle, String assetPath) async {
    final data = await bundle.load(assetPath);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frameInfo = await codec.getNextFrame();
    return frameInfo.image;
  }

  @visibleForTesting
  void clearForTesting() {
    _pendingBundle = null;
    _cachedBundle = null;
  }
}
