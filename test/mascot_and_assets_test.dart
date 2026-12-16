import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:task_tasker/shared/mascot/mascot_atlas.dart';
import 'package:task_tasker/shared/mascot/mascot_state_controller.dart';
import 'package:task_tasker/shared/widgets/pixel_effect_sprite.dart';
import 'package:task_tasker/shared/widgets/sapo_mascot_widget.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Validação de assets de pixel art V00-B e spritesheets deduplicados', () {
    test('Todos os assets runtime existem, decodificam em PNG RGBA e respeitam o atlas v2', () async {
      final atlasFile = File('assets/pixel_art/mascot/animations/mascot_atlas.json');
      final paletteFile = File('assets/pixel_art/mascot/palettes/sapo_palette.json');
      final effectsAtlasFile = File('assets/pixel_art/effects/effects_atlas.json');

      expect(atlasFile.existsSync(), isTrue);
      expect(paletteFile.existsSync(), isTrue);
      expect(effectsAtlasFile.existsSync(), isTrue);

      final atlasJson = jsonDecode(atlasFile.readAsStringSync()) as Map<String, dynamic>;
      final atlas = MascotAtlas.fromJson(atlasJson);

      expect(atlas.schemaVersion, 2);
      expect(atlas.designVersion, 'V00-B');
      expect(atlas.filterQuality, 'none');
      expect(atlas.frameWidth, 64);
      expect(atlas.frameHeight, 64);
      expect(atlas.states.length, greaterThanOrEqualTo(51));
      expect(atlas.logicalFrameSlots, 445);
      expect(atlas.totalFrames, lessThan(atlas.logicalFrameSlots)); // deduplicado!
      expect(atlas.deduplicatedSavedFrames, greaterThan(100));
      expect(atlas.allDashboardCircleSafe, isTrue);
      expect(atlas.maxGlobalRadiusPx, lessThanOrEqualTo(29.45));

      // Todos os 10 estados legados obrigatórios continuam resolvendo perfeitamente
      const requiredStates = [
        'idle',
        'blink',
        'curious_look',
        'curious_scratch',
        'sleep',
        'wake',
        'pet',
        'task_complete',
        'celebrate',
        'focus',
      ];
      for (final stateName in requiredStates) {
        expect(atlas.hasState(stateName), isTrue,
            reason: 'Estado/alias obrigatório ausente: $stateName');
        final spec = atlas.stateByName(stateName);
        expect(spec, isNotNull);
        expect(spec!.frames, isNotEmpty);
        expect(atlas.hasState(spec.nextState), isTrue);
      }

      // Todas as 10 transições explícitas T01-T10 existem e apontam para estados válidos
      expect(atlas.transitions.length, greaterThanOrEqualTo(10));
      for (final entry in atlas.transitions.entries) {
        expect(atlas.hasState(entry.value), isTrue,
            reason: 'Transição inválida: ${entry.key} -> ${entry.value}');
      }

      // Durações variáveis entre quadros (não fixas em 1 único valor)
      final distinctDurations = <int>{};
      for (final spec in atlas.states.values) {
        for (final f in spec.frames) {
          expect(f.durationMs, inInclusiveRange(20, 5000));
          expect(f.x >= 0 && f.y >= 0, isTrue);
          expect(f.x + f.w <= atlas.sheetWidth, isTrue);
          expect(f.y + f.h <= atlas.sheetHeight, isTrue);
          distinctDurations.add(f.durationMs);
        }
      }
      expect(distinctDurations.length, greaterThanOrEqualTo(5));

      // Decodificar spritesheet real do mascote e validar dimensões + transparência
      final sheetFile = File(atlas.spritesheetPath);
      expect(sheetFile.existsSync(), isTrue);
      final sheetBytes = sheetFile.readAsBytesSync();
      final codec = await ui.instantiateImageCodec(sheetBytes);
      final img = (await codec.getNextFrame()).image;
      expect(img.width, atlas.sheetWidth);
      expect(img.height, atlas.sheetHeight);

      final rgba = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
      expect(rgba, isNotNull);
      expect(rgba!.getUint8(3), 0);

      // Validar efeitos 16x16
      final effectsJson =
          (jsonDecode(effectsAtlasFile.readAsStringSync()) as Map<String, dynamic>)['effects']
              as Map<String, dynamic>;
      for (final effectName in const ['pixel_heart', 'pixel_star', 'pixel_zzz', 'pixel_flame']) {
        final spec = PixelEffectSpec.fromJson(
          effectName,
          effectsJson[effectName] as Map<String, dynamic>,
        );
        final efFile = File(spec.spritesheetPath);
        expect(efFile.existsSync(), isTrue, reason: 'Spritesheet de efeito ausente: $effectName');
        final efCodec = await ui.instantiateImageCodec(efFile.readAsBytesSync());
        final efImg = (await efCodec.getNextFrame()).image;
        expect(efImg.width, spec.sheetWidth);
        expect(efImg.height, spec.sheetHeight);
        expect(spec.frameWidth, 16);
        expect(spec.frameHeight, 16);
      }
    });

    test('pubspec.yaml declara todos os diretórios de assets runtime existentes', () {
      final pubspecText = File('pubspec.yaml').readAsStringSync();
      expect(pubspecText, contains('assets/pixel_art/mascot/spritesheets/'));
      expect(pubspecText, contains('assets/pixel_art/mascot/animations/'));
      expect(pubspecText, contains('assets/pixel_art/mascot/palettes/'));
      expect(pubspecText, contains('assets/pixel_art/effects/'));
    });
  });

  group('MascotStateMachine — transições, prioridades, cooldowns e sono', () {
    late MascotAtlas atlas;

    setUpAll(() {
      final raw = File('assets/pixel_art/mascot/animations/mascot_atlas.json').readAsStringSync();
      atlas = MascotAtlas.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    });

    test('Avança quadros do idle respeitando durações variáveis e executa microvariação natural', () {
      final machine = MascotStateMachine(
        atlas: atlas,
        random: math.Random(42),
        nowProvider: () => DateTime(2026, 12, 16, 14, 0),
      );
      expect(machine.state.stateName, 'idle');
      expect(machine.state.stepIndex, 0);

      // Primeiro quadro de a01_idle_breathe dura 340ms
      machine.advanceBy(200);
      expect(machine.state.stepIndex, 0);
      machine.advanceBy(140);
      expect(machine.state.stepIndex, 1);

      // Avança ciclos suficientes para disparar microações variadas
      final visitedStates = <String>{machine.state.stateName};
      for (int i = 0; i < 60; i++) {
        machine.advanceBy(300);
        visitedStates.add(machine.state.stateName);
      }
      expect(visitedStates.length, greaterThan(1));
    });

    test('Transita para sleep após inatividade prolongada e acorda via transição -> pet ao tocar', () {
      final machine = MascotStateMachine(
        atlas: atlas,
        random: math.Random(7),
        nowProvider: () => DateTime(2026, 12, 16, 14, 0),
      );
      // Avança além do limite de inatividade (48s)
      for (int i = 0; i < 120; i++) {
        machine.advanceBy(500);
      }
      expect(atlas.resolveStateName(machine.state.stateName), 'd03_sleep_seated');

      // Carinho enquanto dorme inicia transição de despertar com pet na fila + partículas pixel_heart
      machine.triggerPet();
      expect(
        atlas.resolveStateName(machine.state.stateName),
        anyOf('t06_sleep_to_wake', 'd06_wake_up'),
      );
      expect(machine.state.queuedStateAfterCurrent, 'pet');
      expect(machine.state.activeParticles, isNotEmpty);
      expect(machine.state.activeParticles.first.effectName, 'pixel_heart');

      // Ao terminar transição de despertar (~1020ms), entra automaticamente em pet
      machine.advanceBy(1100);
      expect(atlas.resolveStateName(machine.state.stateName), 'f01_pet_affection');

      // Ao terminar pet (~1540ms), retorna para idle
      machine.advanceBy(1700);
      expect(atlas.resolveStateName(machine.state.stateName), 'a01_idle_breathe');
    });

    test('Prioridade e cooldown impedem interrupção de celebrate por eventos menores', () {
      final machine = MascotStateMachine(atlas: atlas, random: math.Random(3));
      machine.notifyCelebration(cycles: 2);
      expect(atlas.resolveStateName(machine.state.stateName), 'f06_level_up');

      // Blink (prioridade 1) e task_complete (prioridade 8) NÃO interrompem celebrate (prioridade 10)
      expect(machine.requestState('blink'), isFalse);
      expect(machine.requestState('task_complete'), isFalse);
      expect(atlas.resolveStateName(machine.state.stateName), 'f06_level_up');

      // Re-disparar celebrate enquanto já está celebrando não reinicia o passo
      machine.advanceBy(150);
      final stepBefore = machine.state.stepIndex;
      machine.notifyCelebration(cycles: 2);
      expect(machine.state.stepIndex, stepBefore);
    });

    test('Estado forçado focus mantém foco sem dormir e volta a idle ao desativar', () {
      final machine = MascotStateMachine(
        atlas: atlas,
        random: math.Random(1),
        nowProvider: () => DateTime(2026, 12, 16, 23, 30), // noite!
      );
      machine.setForcedBaseState('focus');
      expect(atlas.resolveStateName(machine.state.stateName), 'e07_focus_hachimaki');

      // Mesmo após 60s à noite, o mascote NUNCA dorme enquanto o usuário está em modo foco!
      for (int i = 0; i < 60; i++) {
        machine.advanceBy(1000);
      }
      expect(
        MascotStateMachine.focusActivityStates,
        contains(atlas.resolveStateName(machine.state.stateName)),
      );

      machine.setForcedBaseState(null);
      expect(atlas.resolveStateName(machine.state.stateName), 'a01_idle_breathe');
    });
  });

  group('N-11 — LevelUpCelebrationGuard contra celebrações duplicadas', () {
    test('Permite reivindicar a celebração estritamente uma vez por nível alcançado', () {
      final guard = LevelUpCelebrationGuard();

      expect(guard.tryClaimLevelUp(previousLevel: 1, newLevel: 2), isTrue);
      expect(guard.tryClaimLevelUp(previousLevel: 1, newLevel: 2), isFalse);
      expect(guard.tryClaimLevelUp(previousLevel: 2, newLevel: 2), isFalse);
      expect(guard.tryClaimLevelUp(previousLevel: 3, newLevel: 2), isFalse);
      expect(guard.tryClaimLevelUp(previousLevel: 2, newLevel: 3), isTrue);
      expect(guard.tryClaimLevelUp(previousLevel: 2, newLevel: 3), isFalse);

      guard.reset();
      expect(guard.tryClaimLevelUp(previousLevel: 1, newLevel: 2), isTrue);
    });
  });

  group('SapoMascotWidget — renderização, gestos, rebuild-safety, reduce-motion e ciclo de vida', () {
    testWidgets('Renderiza com RepaintBoundary, reage a toque/segurar e não reinicia quadro em rebuild', (
      WidgetTester tester,
    ) async {
      final atlasRaw =
          File('assets/pixel_art/mascot/animations/mascot_atlas.json').readAsStringSync();
      final atlas = MascotAtlas.fromJson(jsonDecode(atlasRaw) as Map<String, dynamic>);
      final machine = MascotStateMachine(atlas: atlas, random: math.Random(9));

      int rebuildCounter = 0;
      late StateSetter outerSetState;

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  outerSetState = setState;
                  return Column(
                    children: [
                      Text('rebuild:$rebuildCounter'),
                      SapoMascotWidget(
                        size: 128,
                        controllerOverride: machine,
                      ),
                      const PixelEffectSprite(
                        effectName: 'pixel_flame',
                        size: 16,
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byType(SapoMascotWidget), findsOneWidget);
      expect(find.byType(RepaintBoundary), findsWidgets);

      // Avança para frame 1 (após 340ms do frame 0 de a01_idle_breathe) e força rebuild do pai
      machine.advanceBy(360);
      expect(machine.state.stepIndex, 1);
      outerSetState(() => rebuildCounter++);
      await tester.pump();
      expect(machine.state.stepIndex, 1);

      // Toque simples dispara reação lúdica (f03_tap_react)
      await tester.tap(find.byType(SapoMascotWidget));
      await tester.pump();
      expect(atlas.resolveStateName(machine.state.stateName), 'f03_tap_react');

      // Toque prolongado (long press) dispara carinho (f01_pet_affection / pet)
      await tester.longPress(find.byType(SapoMascotWidget));
      await tester.pump();
      expect(atlas.resolveStateName(machine.state.stateName), 'f01_pet_affection');

      // Pausa limpa quando o app entra em background (paused)
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(milliseconds: 200));
      final stepWhilePaused = machine.state.stepIndex;
      await tester.pump(const Duration(milliseconds: 500));
      expect(machine.state.stepIndex, stepWhilePaused);

      // Retoma ao voltar para resumed
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(milliseconds: 50));
    });

    testWidgets('Reduce-motion pausa animações mantendo quadro estático limpo', (
      WidgetTester tester,
    ) async {
      final atlasRaw =
          File('assets/pixel_art/mascot/animations/mascot_atlas.json').readAsStringSync();
      final atlas = MascotAtlas.fromJson(jsonDecode(atlasRaw) as Map<String, dynamic>);
      final machine = MascotStateMachine(atlas: atlas, random: math.Random(11));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            mascotReduceMotionProvider.overrideWith((ref) => true),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: SapoMascotWidget(
                size: 128,
                controllerOverride: machine,
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      expect(machine.state.stateName, 'idle');
      expect(machine.state.stepIndex, 0);
    });
  });
}
