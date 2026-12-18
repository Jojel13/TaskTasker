import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

@immutable
class MascotFrameSpec {
  final int index;
  final int step;
  final int x;
  final int y;
  final int w;
  final int h;
  final int durationMs;
  final String keyPose;

  const MascotFrameSpec({
    required this.index,
    this.step = 0,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    required this.durationMs,
    this.keyPose = '',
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
      step: (json['step'] as num?)?.toInt() ?? 0,
      x: (json['x'] as num).toInt(),
      y: (json['y'] as num).toInt(),
      w: (json['w'] as num).toInt(),
      h: (json['h'] as num).toInt(),
      durationMs: (json['durationMs'] as num).toInt(),
      keyPose: json['keyPose'] as String? ?? '',
    );
  }
}

@immutable
class MascotStateSpec {
  final String name;
  final String id;
  final String group;
  final String title;
  final String category;
  final int fromFrame;
  final int toFrame;
  final bool loop;
  final int priority;
  final int cooldownMs;
  final String nextState;
  final int defaultCycles;
  final int totalDurationMs;
  final bool usesV00eSparkle;
  final List<String> accessories;
  final List<String> effects;
  final double maxRadiusFromCenterPx;
  final bool dashboardCircleSafe;
  final List<MascotFrameSpec> frames;

  const MascotStateSpec({
    required this.name,
    this.id = '',
    this.group = '',
    this.title = '',
    this.category = 'temporary',
    required this.fromFrame,
    required this.toFrame,
    required this.loop,
    required this.priority,
    required this.cooldownMs,
    required this.nextState,
    required this.defaultCycles,
    required this.totalDurationMs,
    this.usesV00eSparkle = false,
    this.accessories = const [],
    this.effects = const [],
    this.maxRadiusFromCenterPx = 0,
    this.dashboardCircleSafe = true,
    required this.frames,
  });

  factory MascotStateSpec.fromJson(String name, Map<String, dynamic> json) {
    final framesList = (json['frames'] as List<dynamic>)
        .map((e) => MascotFrameSpec.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    return MascotStateSpec(
      name: name,
      id: json['id'] as String? ?? name,
      group: json['group'] as String? ?? '',
      title: json['title'] as String? ?? name,
      category: json['category'] as String? ??
          ((json['loop'] as bool? ?? false) ? 'persistent' : 'temporary'),
      fromFrame: (json['fromFrame'] as num).toInt(),
      toFrame: (json['toFrame'] as num).toInt(),
      loop: json['loop'] as bool? ?? false,
      priority: (json['priority'] as num?)?.toInt() ?? 0,
      cooldownMs: (json['cooldownMs'] as num?)?.toInt() ?? 0,
      nextState: json['nextState'] as String? ?? 'a01_idle_breathe',
      defaultCycles: (json['defaultCycles'] as num?)?.toInt() ?? 1,
      totalDurationMs: (json['totalDurationMs'] as num?)?.toInt() ??
          framesList.fold<int>(0, (acc, f) => acc + f.durationMs),
      usesV00eSparkle: json['usesV00eSparkle'] as bool? ?? false,
      accessories: (json['accessories'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(growable: false),
      effects: (json['effects'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(growable: false),
      maxRadiusFromCenterPx:
          (json['maxRadiusFromCenterPx'] as num?)?.toDouble() ?? 0.0,
      dashboardCircleSafe: json['dashboardCircleSafe'] as bool? ?? true,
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
  final String designVersion;
  final String filterQuality;
  final String spritesheetPath;
  final int sheetWidth;
  final int sheetHeight;
  final int frameWidth;
  final int frameHeight;
  final int columns;
  final int rows;
  final int totalFrames;
  final int logicalFrameSlots;
  final int deduplicatedSavedFrames;
  final int decodedRgbaBytes;
  final ui.Offset anchor;
  final int groundY;
  final double dashboardSafeRadiusPx;
  final double maxGlobalRadiusPx;
  final bool allDashboardCircleSafe;
  final Map<String, String> aliases;
  final Map<String, String> transitions;
  final Map<String, MascotStateSpec> states;

  const MascotAtlas({
    required this.schemaVersion,
    required this.characterId,
    this.designVersion = 'V00-B',
    this.filterQuality = 'none',
    required this.spritesheetPath,
    required this.sheetWidth,
    required this.sheetHeight,
    required this.frameWidth,
    required this.frameHeight,
    required this.columns,
    required this.rows,
    required this.totalFrames,
    this.logicalFrameSlots = 0,
    this.deduplicatedSavedFrames = 0,
    this.decodedRgbaBytes = 0,
    required this.anchor,
    this.groundY = 58,
    this.dashboardSafeRadiusPx = 29.44,
    this.maxGlobalRadiusPx = 0,
    this.allDashboardCircleSafe = true,
    this.aliases = const {},
    this.transitions = const {},
    required this.states,
  });

  /// Resolves either a canonical V00-B slug (e.g. `a01_idle_breathe`) or a
  /// legacy alias (e.g. `idle`, `focus`, `celebrate`) to a canonical state key.
  String resolveStateName(String nameOrAlias) {
    if (states.containsKey(nameOrAlias)) return nameOrAlias;
    final aliased = aliases[nameOrAlias];
    if (aliased != null && states.containsKey(aliased)) return aliased;
    if (states.containsKey('a01_idle_breathe')) return 'a01_idle_breathe';
    if (states.containsKey('idle')) return 'idle';
    return states.keys.first;
  }

  bool hasState(String nameOrAlias) {
    if (states.containsKey(nameOrAlias)) return true;
    final aliased = aliases[nameOrAlias];
    return aliased != null && states.containsKey(aliased);
  }

  MascotStateSpec? stateByName(String nameOrAlias) {
    if (states.containsKey(nameOrAlias)) return states[nameOrAlias];
    final aliased = aliases[nameOrAlias];
    if (aliased != null) return states[aliased];
    return null;
  }

  MascotStateSpec stateOrIdle(String stateName) {
    return stateByName(stateName) ??
        stateByName('a01_idle_breathe') ??
        stateByName('idle') ??
        states.values.first;
  }

  /// Looks up a registered transition slug between semantic postures, e.g.
  /// `transitionBetween('idle', 'focus')` -> `'t03_idle_to_focus'`.
  String? transitionBetween(String fromPosture, String toPosture) {
    final key = '$fromPosture->$toPosture';
    final slug = transitions[key];
    if (slug != null && hasState(slug)) return resolveStateName(slug);
    return null;
  }

  factory MascotAtlas.fromJson(Map<String, dynamic> json) {
    final rawStates = json['states'] as Map<String, dynamic>;
    final parsedStates = <String, MascotStateSpec>{};
    rawStates.forEach((key, value) {
      parsedStates[key] =
          MascotStateSpec.fromJson(key, value as Map<String, dynamic>);
    });
    final rawAliases = json['aliases'] as Map<String, dynamic>? ?? const {};
    final parsedAliases = <String, String>{
      for (final e in rawAliases.entries) e.key: e.value.toString(),
    };
    final rawTransitions =
        json['transitions'] as Map<String, dynamic>? ?? const {};
    final parsedTransitions = <String, String>{
      for (final e in rawTransitions.entries) e.key: e.value.toString(),
    };
    final anchorMap =
        json['anchor'] as Map<String, dynamic>? ?? const {'x': 32, 'y': 58};
    final totalF = (json['totalFrames'] as num).toInt();
    final sheetW = (json['sheetWidth'] as num).toInt();
    final sheetH = (json['sheetHeight'] as num).toInt();

    return MascotAtlas(
      schemaVersion: (json['schemaVersion'] as num?)?.toInt() ?? 1,
      characterId: json['characterId'] as String? ?? 'sapinho_v00_b_official',
      designVersion: json['designVersion'] as String? ?? 'V00-B',
      filterQuality: json['filterQuality'] as String? ?? 'none',
      spritesheetPath: json['spritesheet'] as String,
      sheetWidth: sheetW,
      sheetHeight: sheetH,
      frameWidth: (json['frameWidth'] as num).toInt(),
      frameHeight: (json['frameHeight'] as num).toInt(),
      columns: (json['columns'] as num).toInt(),
      rows: (json['rows'] as num).toInt(),
      totalFrames: totalF,
      logicalFrameSlots:
          (json['logicalFrameSlots'] as num?)?.toInt() ?? totalF,
      deduplicatedSavedFrames:
          (json['deduplicatedSavedFrames'] as num?)?.toInt() ?? 0,
      decodedRgbaBytes:
          (json['decodedRgbaBytes'] as num?)?.toInt() ?? (sheetW * sheetH * 4),
      anchor: ui.Offset(
        (anchorMap['x'] as num).toDouble(),
        (anchorMap['y'] as num).toDouble(),
      ),
      groundY: (json['groundY'] as num?)?.toInt() ?? 58,
      dashboardSafeRadiusPx:
          (json['dashboardSafeRadiusPx'] as num?)?.toDouble() ?? 29.44,
      maxGlobalRadiusPx:
          (json['maxGlobalRadiusPx'] as num?)?.toDouble() ?? 0.0,
      allDashboardCircleSafe: json['allDashboardCircleSafe'] as bool? ?? true,
      aliases: Map.unmodifiable(parsedAliases),
      transitions: Map.unmodifiable(parsedTransitions),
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
class LoadedEffectsBundle {
  final Map<String, PixelEffectSpec> effects;
  final Map<String, ui.Image> effectSheets;

  const LoadedEffectsBundle({
    required this.effects,
    required this.effectSheets,
  });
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

/// Shared memory cache that decodes the deduplicated V00-B spritesheet once per app session,
/// while allowing tiny 16x16 micro-effects (~13 KiB) to load independently via [loadEffects].
class MascotAssetCache {
  MascotAssetCache._();
  static final MascotAssetCache instance = MascotAssetCache._();

  static const String effectsAtlasPath =
      'assets/pixel_art/effects/effects_atlas.json';

  Future<LoadedMascotBundle>? _pendingBundle;
  LoadedMascotBundle? _cachedBundle;
  Future<LoadedEffectsBundle>? _pendingEffects;
  LoadedEffectsBundle? _cachedEffects;

  LoadedMascotBundle? get cachedSync => _cachedBundle;
  LoadedEffectsBundle? get cachedEffectsSync =>
      _cachedEffects ??
      (_cachedBundle != null
          ? LoadedEffectsBundle(
              effects: _cachedBundle!.effects,
              effectSheets: _cachedBundle!.effectSheets,
            )
          : null);

  /// Loads ONLY the 16x16 micro-effects (~13 KiB RGBA) without decoding the 4.50 MiB mascot sheet.
  Future<LoadedEffectsBundle> loadEffects({AssetBundle? bundle}) {
    final sync = cachedEffectsSync;
    if (sync != null && bundle == null) {
      return Future<LoadedEffectsBundle>.value(sync);
    }
    if (_pendingEffects != null && bundle == null) {
      return _pendingEffects!;
    }
    final future = _loadEffectsInternal(bundle ?? rootBundle);
    if (bundle == null) {
      _pendingEffects = future;
      future.whenComplete(() {
        if (identical(_pendingEffects, future)) {
          _pendingEffects = null;
        }
      });
    }
    return future;
  }

  Future<LoadedEffectsBundle> _loadEffectsInternal(AssetBundle bundle) async {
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
    final loaded = LoadedEffectsBundle(
      effects: Map.unmodifiable(effects),
      effectSheets: Map.unmodifiable(effectSheets),
    );
    if (identical(bundle, rootBundle)) {
      _cachedEffects = loaded;
    }
    return loaded;
  }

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
      future.whenComplete(() {
        if (identical(_pendingBundle, future)) {
          _pendingBundle = null;
        }
      });
    }
    return future;
  }

  Future<LoadedMascotBundle> _loadInternal(AssetBundle bundle) async {
    final atlasRaw = await bundle.loadString(MascotAtlas.defaultAssetPath);
    final atlas =
        MascotAtlas.fromJson(jsonDecode(atlasRaw) as Map<String, dynamic>);
    final mascotImage = await _decodeImage(bundle, atlas.spritesheetPath);
    final effectsBundle = identical(bundle, rootBundle) && _cachedEffects != null
        ? _cachedEffects!
        : await _loadEffectsInternal(bundle);

    final loaded = LoadedMascotBundle(
      atlas: atlas,
      spritesheet: mascotImage,
      effects: effectsBundle.effects,
      effectSheets: effectsBundle.effectSheets,
    );
    if (identical(bundle, rootBundle)) {
      _cachedBundle = loaded;
      _cachedEffects = effectsBundle;
    }
    return loaded;
  }

  Future<ui.Image> _decodeImage(AssetBundle bundle, String assetPath) async {
    final data = await bundle.load(assetPath);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    try {
      final frameInfo = await codec.getNextFrame();
      return frameInfo.image;
    } finally {
      codec.dispose();
    }
  }

  @visibleForTesting
  void seedCacheForTesting(LoadedMascotBundle bundle) {
    _pendingBundle = null;
    _pendingEffects = null;
    _cachedBundle = bundle;
    _cachedEffects = LoadedEffectsBundle(
      effects: bundle.effects,
      effectSheets: bundle.effectSheets,
    );
  }

  @visibleForTesting
  void clearForTesting() {
    _pendingBundle = null;
    _pendingEffects = null;
    _cachedBundle = null;
    _cachedEffects = null;
  }
}
