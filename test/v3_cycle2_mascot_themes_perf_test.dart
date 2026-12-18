import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:task_tasker/core/theme/theme_config.dart';
import 'package:task_tasker/shared/mascot/mascot_atlas.dart';
import 'package:task_tasker/shared/mascot/mascot_speech_engine.dart';
import 'package:task_tasker/shared/mascot/mascot_state_controller.dart';
import 'package:task_tasker/shared/models/enums.dart';

double _contrast(Color a, Color b, {Color? under}) {
  Color effA = a;
  Color effB = b;
  if (under != null) {
    if (effB.a < 1.0) effB = Color.alphaBlend(effB, under);
    if (effA.a < 1.0) effA = Color.alphaBlend(effA, effB);
  }
  final l1 = effA.computeLuminance();
  final l2 = effB.computeLuminance();
  final hi = math.max(l1, l2);
  final lo = math.min(l1, l2);
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  late MascotAtlas atlas;

  setUpAll(() async {
    final raw = await File('assets/pixel_art/mascot/animations/mascot_atlas.json').readAsString();
    atlas = MascotAtlas.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  });

  group('Ciclo 2.1 — Sapinho V00-B soft-locks e gatilhos contextuais', () {
    test('f05_dance possui loop=false no atlas runtime', () {
      expect(atlas.stateByName('f05_dance')!.loop, isFalse);
    });

    test('e03_write disparado diretamente ou por notifyTaskCreated() não entra em loop infinito', () {
      final m = MascotStateMachine(
        atlas: atlas,
        random: math.Random(42),
        nowProvider: () => DateTime(2026, 12, 18, 10, 0),
      );
      m.notifyTaskCreated();
      m.advanceBy(10000);
      expect(m.currentPlayback.stateName, isNot('e05_organize_tasks'));
      expect(m.currentPlayback.basePosture, MascotPersistentPosture.idle);

      m.requestState('e03_write', isTemporary: true);
      expect(m.currentPlayback.stateName, 'e03_write');
      m.advanceBy(10000);
      expect(
        m.currentPlayback.stateName,
        isNot('e03_write'),
        reason: 'e03_write temporário fora de foco jamais pode prender o Sapinho em loop infinito.',
      );
      expect(m.currentPlayback.basePosture, MascotPersistentPosture.idle);
    });

    test('f05_dance passa por t10_celebrate_to_idle e retorna ao repouso', () {
      final m = MascotStateMachine(
        atlas: atlas,
        random: math.Random(7),
        nowProvider: () => DateTime(2026, 12, 18, 10, 0),
      );
      m.notifyTaskCompleted(isMajorMilestone: true);
      expect(m.currentPlayback.stateName, 'f05_dance');
      final danceMs = atlas.stateByName('f05_dance')!.totalDurationMs;
      // 2 ciclos de dança -> deve transicionar para t10_celebrate_to_idle
      m.advanceBy(danceMs * 2 + 50);
      expect(m.currentPlayback.stateName, 't10_celebrate_to_idle');
      m.advanceBy(2000);
      expect(m.currentPlayback.stateName, anyOf('idle', 'a01_idle_breathe'));
    });

    test('notifyRoutineStarted, notifyCompletionUndone e notifyOverdueAttention usam estados ricos', () {
      final m = MascotStateMachine(
        atlas: atlas,
        random: math.Random(1),
        nowProvider: () => DateTime(2026, 12, 18, 10, 0),
      );
      m.notifyRoutineStarted();
      expect(m.currentPlayback.stateName, 'c08_determined');
      m.advanceBy(5000);

      m.notifyCompletionUndone();
      expect(m.currentPlayback.stateName, 'c05_confused');
      m.advanceBy(5000);

      m.notifyOverdueAttention();
      expect(m.currentPlayback.stateName, 'c06_worried');
    });

    test('resolveXpReaction mapeia blue->c02_excited, mini/subtask->c01_happy, 30XP red->b03_jump_high, 100%->f05_dance', () {
      final m = MascotStateMachine(
        atlas: atlas,
        random: math.Random(1),
        nowProvider: () => DateTime(2026, 12, 18, 10, 0),
      );
      m.notifyXpEvent(amount: 15, description: 'Task (blue)');
      expect(m.currentPlayback.stateName, 'c02_excited');
      m.advanceBy(6000);

      m.notifyXpEvent(amount: 5, description: 'Mini-tarefa concluída');
      expect(m.currentPlayback.stateName, 'c01_happy');
      m.advanceBy(6000);

      m.notifyXpEvent(amount: 30, description: 'Task (red)');
      expect(m.currentPlayback.stateName, 'b03_jump_high');
      m.advanceBy(6000);

      m.notifyXpEvent(amount: 25, description: 'Rotina 100% concluída');
      expect(m.currentPlayback.stateName, 'f05_dance');
    });

    test('mascotReduceMotionProvider é derivado somente leitura (Provider<bool>)', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(mascotReduceMotionProvider, isA<Provider<bool>>());
      expect(container.read(mascotReduceMotionProvider), isFalse);
    });

    test('MascotSpeechEngine só usa frases de foco quando inFocusMode=true', () {
      const ctx = MascotSpeechContext(
        level: 3,
        streakDays: 0,
        inFocusMode: false,
        hourOfDay: 14,
        currentStateName: 'e03_write',
      );
      final msg = MascotSpeechEngine.pickMessage(ctx);
      expect(msg.toLowerCase(), isNot(contains('hora de focar')));
    });
  });

  group('Ciclo 2.3 — Todos os 12 temas x 3 variantes atendem WCAG AA (>= 4.5:1)', () {
    test('textPrimary, textSecondary, textMuted e onColor() passam >= 4.5:1', () {
      final failures = <String>[];
      for (final type in AppThemeType.values) {
        final base = AppThemeData.fromType(type);
        final variants = <String, AppThemeData>{
          'base': base,
          'toLight': base.toLight(),
          'toDark': base.toDark(),
        };
        for (final entry in variants.entries) {
          final t = entry.value;
          final label = '${type.name}.${entry.key}';
          final effSurface = Color.alphaBlend(t.surface, t.background);

          void check(String field, Color fg, Color bg, {double min = 4.5}) {
            final ratio = _contrast(fg, bg, under: t.background);
            if (ratio < min) {
              failures.add('$label.$field: ${ratio.toStringAsFixed(2)}:1 (< $min)');
            }
          }

          check('textPrimary/surface', t.textPrimary, effSurface);
          check('textSecondary/surface', t.textSecondary, effSurface);
          check('textMuted/surface', t.textMuted, effSurface);
          check('textPrimary/card', t.textPrimary, Color.alphaBlend(t.card, t.background));
          check('onColor(primary)', t.onColor(t.primary), t.primary);
          check('onColor(secondary)', t.onColor(t.secondary), t.secondary);
          check('onColor(accent)', t.onColor(t.accent), t.accent);
        }
      }
      expect(failures, isEmpty, reason: failures.join('\n'));
    });
  });
}
