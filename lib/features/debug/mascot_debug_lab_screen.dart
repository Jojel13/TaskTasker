import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/core_providers.dart';
import '../../core/theme/theme_config.dart';
import '../../core/theme/app_text_styles.dart';
import '../../shared/mascot/mascot_atlas.dart';
import '../../shared/mascot/mascot_state_controller.dart';
import '../../shared/widgets/sapo_mascot_widget.dart';

/// Isolated in-app experimental Animation Lab for Sapinho V00-B (Section 15).
///
/// Strictly sandboxed: uses a dedicated local [MascotStateMachine] instance so
/// simulated events NEVER touch Isar, XP, levels, tasks, routines, or alarms.
/// Exposed in the UI exclusively in `kDebugMode`.
class MascotDebugLabScreen extends ConsumerStatefulWidget {
  const MascotDebugLabScreen({super.key});

  @override
  ConsumerState<MascotDebugLabScreen> createState() =>
      _MascotDebugLabScreenState();
}

class _MascotDebugLabScreenState extends ConsumerState<MascotDebugLabScreen> {
  late final MascotStateMachine _labMachine;
  void Function()? _labUnsubscribe;
  LoadedMascotBundle? _bundle;
  bool _paused = false;
  double _speed = 1.0;
  String _selectedGroup = 'ALL';

  static const _groups = ['ALL', 'A', 'B', 'C', 'D', 'E', 'F', 'T'];

  @override
  void initState() {
    super.initState();
    _labMachine = MascotStateMachine();
    _labUnsubscribe = _labMachine.addListener((_) {
      if (mounted) setState(() {});
    });
    _loadBundle();
  }

  Future<void> _loadBundle() async {
    final loaded = await MascotAssetCache.instance.load();
    if (!mounted) return;
    _labMachine.attachAtlas(loaded.atlas);
    setState(() => _bundle = loaded);
  }

  @override
  void dispose() {
    _labUnsubscribe?.call();
    _labMachine.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _playState(String slug) {
    _labMachine.setForcedBaseState(null);
    _labMachine.requestState(slug, forceRestart: true);
    setState(() => _paused = false);
  }

  void _stepFrame(int delta) {
    setState(() {
      _paused = true;
      _labMachine.stepFrameBy(delta);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(currentThemeProvider);
    final atlas = _bundle?.atlas;
    final playback = _labMachine.currentPlayback;
    final activeSpec = atlas?.stateOrIdle(playback.stateName);
    final activeFrame = _labMachine.currentFrame;

    final filteredStates = atlas == null
        ? const <MascotStateSpec>[]
        : atlas.states.values
            .where((s) => _selectedGroup == 'ALL' || s.group == _selectedGroup)
            .toList(growable: false);

    return Scaffold(
      backgroundColor: theme.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Laboratório Sapinho V00-B (Debug)',
          style: theme
              .fontStyleBase(AppTextStyles.titleMedium)
              .copyWith(color: theme.textPrimary),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded,
              color: theme.primary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: atlas == null
          ? Center(child: CircularProgressIndicator(color: theme.primary))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Stage & Live Telemetry
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: theme.border),
                  ),
                  child: Column(
                    children: [
                      SapoMascotWidget(
                        size: 160,
                        controllerOverride: _labMachine,
                        playbackSpeed: _speed,
                        paused: _paused,
                        onInteracted: _refresh,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '${activeSpec?.id ?? ''} · ${activeSpec?.title ?? playback.stateName}',
                        style: theme.fontStyleBase(TextStyle(
                          color: theme.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        )),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        alignment: WrapAlignment.center,
                        children: [
                          _chip(theme, 'Quadro ${playback.stepIndex + 1}/${activeSpec?.frames.length ?? 0}'),
                          _chip(theme, '${activeFrame?.durationMs ?? 0}ms'),
                          _chip(theme, 'Prioridade ${activeSpec?.priority ?? 0}'),
                          _chip(theme, 'Cooldown ${_labMachine.cooldownRemainingMs(playback.stateName)}ms'),
                          _chip(theme, 'Postura ${playback.basePosture.name}'),
                          _chip(theme, 'Fila ${playback.pendingQueueLabels.length}'),
                          if (activeSpec != null && activeSpec.accessories.isNotEmpty)
                            _chip(theme, 'Acessório: ${activeSpec.accessories.join(", ")}'),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Atlas Runtime: ${atlas.sheetWidth}×${atlas.sheetHeight} · '
                        '${atlas.totalFrames} tiles únicos (${atlas.logicalFrameSlots} slots) · '
                        '${(atlas.decodedRgbaBytes / (1024 * 1024)).toStringAsFixed(2)} MiB RGBA',
                        style: theme.fontStyleMono(TextStyle(
                          color: theme.textMuted,
                          fontSize: 10,
                        )),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // Playback controls
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () => setState(() => _paused = !_paused),
                      icon: Icon(_paused ? Icons.play_arrow_rounded : Icons.pause_rounded, size: 18),
                      label: Text(_paused ? 'Reproduzir' : 'Pausar'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () {
                        _labMachine.requestState(playback.stateName, forceRestart: true);
                        setState(() => _paused = false);
                      },
                      icon: const Icon(Icons.replay_rounded, size: 18),
                      label: const Text('Reiniciar'),
                    ),
                    OutlinedButton(
                      onPressed: () => _stepFrame(-1),
                      child: const Text('◀ -1'),
                    ),
                    OutlinedButton(
                      onPressed: () => _stepFrame(1),
                      child: const Text('+1 ▶'),
                    ),
                    DropdownButton<double>(
                      value: _speed,
                      dropdownColor: theme.surfaceVariant,
                      items: const [0.25, 0.5, 1.0, 1.5, 2.0]
                          .map((v) => DropdownMenuItem(
                                value: v,
                                child: Text('${v}x', style: TextStyle(color: theme.textPrimary)),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _speed = v);
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Simulated Events (zero DB / XP side effects!)
                Text(
                  'SIMULAR EVENTOS (ISOLADO — ZERO ALTERAÇÃO EM XP/ISAR)',
                  style: theme.fontStyleMono(TextStyle(
                    color: theme.textMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  )),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _simBtn(theme, 'Foco ON', () {
                      _labMachine.setForcedBaseState('focus', useTransition: true);
                      _refresh();
                    }),
                    _simBtn(theme, 'Foco OFF', () {
                      _labMachine.setForcedBaseState(null, useTransition: true);
                      _refresh();
                    }),
                    _simBtn(theme, 'Sono', () => _playState('t05_idle_to_sleep')),
                    _simBtn(theme, 'Subtarefa', () {
                      _labMachine.notifySubtaskCompleted();
                      _refresh();
                    }),
                    _simBtn(theme, 'Tarefa', () {
                      _labMachine.notifyTaskCompleted();
                      _refresh();
                    }),
                    _simBtn(theme, 'Hábito', () {
                      _labMachine.notifyTaskCompleted(isHabit: true);
                      _refresh();
                    }),
                    _simBtn(theme, 'Rotina 100%', () {
                      _labMachine.notifyTaskCompleted(isMajorMilestone: true);
                      _refresh();
                    }),
                    _simBtn(theme, 'Level-Up', () {
                      _labMachine.notifyCelebration(cycles: 2);
                      _refresh();
                    }),
                    _simBtn(theme, 'Carinho', () {
                      _labMachine.triggerPet();
                      _refresh();
                    }),
                    _simBtn(theme, 'Atraso', () {
                      _labMachine.notifyOverdueAttention();
                      _refresh();
                    }),
                  ],
                ),

                const SizedBox(height: 16),

                // Group Filter + Catalog Selector
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _groups.map((g) {
                      final sel = _selectedGroup == g;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(g),
                          selected: sel,
                          onSelected: (_) => setState(() => _selectedGroup = g),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 8),
                ...filteredStates.map((spec) {
                  final active = atlas.resolveStateName(playback.stateName) == spec.name;
                  return ListTile(
                    dense: true,
                    selected: active,
                    selectedTileColor: theme.primary.withValues(alpha: 0.14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    leading: Text(
                      spec.id,
                      style: theme.fontStyleMono(TextStyle(
                        color: theme.primary,
                        fontWeight: FontWeight.bold,
                      )),
                    ),
                    title: Text(
                      spec.title,
                      style: theme.fontStyleBase(TextStyle(color: theme.textPrimary, fontSize: 13)),
                    ),
                    subtitle: Text(
                      '${spec.frames.length} quadros · ${spec.totalDurationMs}ms · ${spec.loop ? "Loop" : "One-shot"} · prio ${spec.priority}',
                      style: theme.fontStyleMono(TextStyle(color: theme.textMuted, fontSize: 10)),
                    ),
                    onTap: () => _playState(spec.name),
                  );
                }),
              ],
            ),
    );
  }

  Widget _chip(AppThemeData theme, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: theme.surfaceVariant,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.border),
      ),
      child: Text(
        label,
        style: theme.fontStyleMono(TextStyle(color: theme.textSecondary, fontSize: 10)),
      ),
    );
  }

  Widget _simBtn(AppThemeData theme, String label, VoidCallback onTap) {
    return ActionChip(
      label: Text(label, style: TextStyle(color: theme.textPrimary, fontSize: 11)),
      backgroundColor: theme.surfaceVariant,
      side: BorderSide(color: theme.border),
      onPressed: onTap,
    );
  }
}
