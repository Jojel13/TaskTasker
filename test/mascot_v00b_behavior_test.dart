import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:task_tasker/core/theme/theme_config.dart';
import 'package:task_tasker/features/debug/mascot_debug_lab_screen.dart';
import 'package:task_tasker/shared/mascot/mascot_atlas.dart';
import 'package:task_tasker/shared/mascot/mascot_settings.dart';
import 'package:task_tasker/shared/mascot/mascot_speech_engine.dart';
import 'package:task_tasker/shared/mascot/mascot_state_controller.dart';
import 'package:task_tasker/shared/models/enums.dart';
import 'package:task_tasker/shared/widgets/sapo_mascot_widget.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MascotAtlas atlas;

  setUpAll(() {
    final raw = File('assets/pixel_art/mascot/animations/mascot_atlas.json')
        .readAsStringSync();
    atlas = MascotAtlas.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  });

  group('Comportamento autônomo, retorno de postura, fila e coalescência (Fase 4)', () {
    test('Retorna à postura persistente anterior (ex.: leitura e02_read_book) após comemoração', () {
      final machine = MascotStateMachine(
        atlas: atlas,
        random: math.Random(1),
        nowProvider: () => DateTime(2026, 12, 16, 15, 0),
      );

      // Coloca o Sapinho lendo um livro (estado persistente em loop)
      expect(machine.requestState('e02_read_book'), isTrue);
      expect(machine.state.stateName, 'e02_read_book');

      // Conclui uma tarefa enquanto lê -> comemora e deve voltar a ler!
      machine.notifyTaskCompleted();
      expect(atlas.resolveStateName(machine.state.stateName), 'f04_task_complete');

      // Avança até terminar f04_task_complete (~1560ms)
      machine.advanceBy(1800);
      expect(machine.state.stateName, 'e02_read_book');
    });

    test('Coalescência e fila limitada evitam spam quando múltiplas subtarefas são concluídas juntas', () {
      final machine = MascotStateMachine(
        atlas: atlas,
        random: math.Random(2),
      );
      // Celebração em andamento ocupa o slot ativo
      machine.notifyCelebration(cycles: 1);
      expect(atlas.resolveStateName(machine.state.stateName), 'f06_level_up');

      // 5 subtarefas concluídas rapidamente devem coalescer em apenas 1 item na fila!
      for (int i = 0; i < 5; i++) {
        machine.notifySubtaskCompleted();
      }
      expect(machine.queuedEvents.length, 1);

      // Mesmo enfileirando eventos distintos, nunca excede maxQueueLength (3)
      machine.notifyTaskCreated();
      machine.notifyRoutineStarted();
      machine.notifyTaskCompleted();
      machine.notifyTaskCompleted(isMajorMilestone: true);
      expect(machine.queuedEvents.length, lessThanOrEqualTo(MascotStateMachine.maxQueueLength));
    });

    test('Saudação de abertura dispara no máximo uma vez por sessão', () {
      final machine = MascotStateMachine(
        atlas: atlas,
        random: math.Random(5),
        nowProvider: () => DateTime(2026, 12, 16, 9, 0),
      );
      machine.notifyAppOpened();
      final greetingState = machine.state.stateName;
      expect(greetingState, anyOf('f02_wave', 'a07_stretch_arms'));

      // Avança de volta ao repouso e chama notifyAppOpened novamente -> NÃO repete
      machine.advanceBy(3000);
      expect(atlas.resolveStateName(machine.state.stateName), 'a01_idle_breathe');
      machine.notifyAppOpened();
      expect(atlas.resolveStateName(machine.state.stateName), 'a01_idle_breathe');
    });

    test('Período noturno adormece mais rápido e evolui de sentado -> deitado -> sonhando', () {
      final machine = MascotStateMachine(
        atlas: atlas,
        random: math.Random(4),
        nowProvider: () => DateTime(2026, 12, 16, 23, 15),
      );

      // À noite, 24s de quietude levam ao sono (mais cedo que os 48s diurnos)
      for (int i = 0; i < 65; i++) {
        machine.advanceBy(500);
      }
      expect(atlas.resolveStateName(machine.state.stateName), 'd03_sleep_seated');

      // Após sono profundo contínuo (>90s), deita-se (d04_sleep_lying / d05_dreaming)
      for (int i = 0; i < 105; i++) {
        machine.advanceBy(1000);
      }
      expect(
        atlas.resolveStateName(machine.state.stateName),
        anyOf('d04_sleep_lying', 'd05_dreaming'),
      );
    });

    test('Transições explícitas T03/T04 funcionam ao entrar e sair do modo foco', () {
      final machine = MascotStateMachine(atlas: atlas, random: math.Random(6));
      machine.setForcedBaseState('focus', useTransition: true);
      expect(machine.state.stateName, 't03_idle_to_focus');

      // Após T03 (~1080ms), entra automaticamente em e07_focus_hachimaki
      machine.advanceBy(1200);
      expect(atlas.resolveStateName(machine.state.stateName), 'e07_focus_hachimaki');

      // Ao sair do foco, toca T04 (retira Hachimaki) e volta para repouso
      machine.setForcedBaseState(null, useTransition: true);
      expect(machine.state.stateName, 't04_focus_to_idle');
      machine.advanceBy(1100);
      expect(atlas.resolveStateName(machine.state.stateName), 'a01_idle_breathe');
    });

    test('Toques repetidos alternam reações com proteção anti-spam e respeitam configuração de toque', () {
      final machine = MascotStateMachine(atlas: atlas, random: math.Random(8));

      machine.triggerTap();
      final first = machine.state.stateName;
      expect(first, 'f03_tap_react');

      // Toque imediato (<450ms) é ignorado pela proteção anti-spam
      machine.advanceBy(150);
      machine.triggerTap();
      expect(machine.state.stateName, first);

      // Após 1200ms (termina e passa janela anti-spam), próximo toque varia para b02_jump_small!
      machine.advanceBy(1200);
      machine.triggerTap();
      expect(machine.state.stateName, 'b02_jump_small');

      // Desativar interações por toque nas configurações bloqueia toques e carinho
      machine.updateSettings(const MascotSettings(touchInteractionsEnabled: false));
      machine.advanceBy(2000);
      final before = machine.state.stateName;
      machine.triggerTap();
      machine.triggerPet();
      machine.triggerSwipePet();
      expect(machine.state.stateName, before);
    });

    test('Modo reduzido suprime ações autônomas espontâneas mas preserva reações diretas', () {
      final machine = MascotStateMachine(
        atlas: atlas,
        random: math.Random(10),
        nowProvider: () => DateTime(2026, 12, 16, 14, 0),
        initialSettings: const MascotSettings(motionMode: MascotMotionMode.reduced),
      );
      // Avança 25 segundos em repouso: não deve disparar microações espontâneas
      for (int i = 0; i < 25; i++) {
        machine.advanceBy(1000);
      }
      expect(machine.recentAutonomousHistory, isEmpty);

      // Reação direta ao carinho continua funcionando
      machine.triggerPet();
      expect(atlas.resolveStateName(machine.state.stateName), 'f01_pet_affection');
    });

    test('Preocupação com atrasos é empática, não punitiva e respeita cooldown longo', () {
      final machine = MascotStateMachine(atlas: atlas, random: math.Random(12));
      machine.notifyOverdueAttention();
      expect(machine.state.stateName, 'c06_worried');
      expect(machine.state.queuedStateAfterCurrent, 'c08_determined');

      // Termina c06_worried + c08_determined
      machine.advanceBy(3500);
      expect(atlas.resolveStateName(machine.state.stateName), 'a01_idle_breathe');

      // Chamar novamente dentro do cooldown de 3 min não reativa ansiedade
      expect(machine.cooldownRemainingMs('c06_worried'), greaterThan(100000));
      machine.notifyOverdueAttention();
      expect(atlas.resolveStateName(machine.state.stateName), 'a01_idle_breathe');
    });
  });

  group('MascotSpeechEngine — frases contextuais honestas e variadas', () {
    test('Nunca inventa progresso quando não há tarefas concluídas nem streak', () {
      final msg = MascotSpeechEngine.pickMessage(
        const MascotSpeechContext(
          level: 1,
          streakDays: 0,
          completedToday: 0,
          totalToday: 0,
          hourOfDay: 10,
        ),
      );
      expect(msg.toLowerCase(), isNot(contains('progredindo')));
      expect(msg.toLowerCase(), isNot(contains('máquina')));
    });

    test('Informa dados reais de progresso, atrasos sem culpa e modo foco', () {
      final progressMsg = MascotSpeechEngine.pickMessage(
        const MascotSpeechContext(
          level: 3,
          streakDays: 2,
          completedToday: 2,
          totalToday: 5,
          hourOfDay: 14,
        ),
      );
      expect(progressMsg, contains('2 de 5'));

      final overdueMsg = MascotSpeechEngine.pickMessage(
        const MascotSpeechContext(
          level: 3,
          streakDays: 0,
          overdueCriticalCount: 2,
          hourOfDay: 15,
        ),
      );
      expect(overdueMsg, contains('2 tarefas críticas'));
      expect(overdueMsg.toLowerCase(), isNot(contains('falhou')));

      final focusMsg = MascotSpeechEngine.pickMessage(
        const MascotSpeechContext(
          level: 4,
          streakDays: 1,
          inFocusMode: true,
          hourOfDay: 16,
          currentStateName: 'e07_focus_hachimaki',
        ),
      );
      expect(focusMsg.toLowerCase(), contains('focar'));
    });
  });

  group('Homologação visual Flutter + Laboratório Debug + Gestos', () {
    testWidgets('Swipe horizontal aciona carinho sem conflitar com rolagem vertical', (
      WidgetTester tester,
    ) async {
      final machine = MascotStateMachine(atlas: atlas, random: math.Random(14));
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: Center(
                child: SapoMascotWidget(
                  size: 128,
                  controllerOverride: machine,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));

      await tester.drag(find.byType(SapoMascotWidget), const Offset(50, 0));
      await tester.pump();
      expect(
        atlas.resolveStateName(machine.state.stateName),
        anyOf('f01_pet_affection', 'c07_shy'),
      );
      // Permite que os timers das partículas pixel_heart concluam antes do teardown
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('MascotDebugLabScreen renderiza sem erros e simula eventos isoladamente', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: MascotDebugLabScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Laboratório Sapinho V00-B (Debug)'), findsOneWidget);
    });

    testWidgets('Renderização real Flutter (claro + escuro + estados chave) captura PNG de homologação', (
      WidgetTester tester,
    ) async {
      final boundaryKey = GlobalKey();
      final themes = [
        AppThemeData.fromType(AppThemeType.cyberpunkDark),
        AppThemeData.fromType(AppThemeType.cyberpunkDark).toLight(),
      ];
      final showcaseStates = [
        ('Repouso V00-B', 'a01_idle_breathe', 0),
        ('Foco Hachimaki', 'e07_focus_hachimaki', 2),
        ('Lendo Livro', 'e02_read_book', 0),
        ('Computador', 'e06_computer', 0),
        ('Dormindo Deitado', 'd04_sleep_lying', 2),
        ('Level-Up!', 'f06_level_up', 5),
      ];

      final machines = showcaseStates.map((s) {
        final m = MascotStateMachine(atlas: atlas, random: math.Random(1));
        m.requestState(s.$2, forceRestart: true);
        if (s.$3 > 0) m.stepFrameBy(s.$3);
        return m;
      }).toList();

      await tester.binding.setSurfaceSize(const Size(960, 440));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      // Decodifica o spritesheet real do disco e injeta no cache compartilhado (zero FakeAsync hang!)
      await tester.runAsync(() async {
        final sheetBytes = File(atlas.spritesheetPath).readAsBytesSync();
        final codec = await ui.instantiateImageCodec(sheetBytes);
        final sheetImg = (await codec.getNextFrame()).image;
        MascotAssetCache.instance.seedCacheForTesting(
          LoadedMascotBundle(
            atlas: atlas,
            spritesheet: sheetImg,
            effects: const {},
            effectSheets: const {},
          ),
        );
      });
      addTearDown(() => MascotAssetCache.instance.clearForTesting());

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              backgroundColor: const Color(0xFF0E131D),
              body: RepaintBoundary(
                key: boundaryKey,
                child: Container(
                  color: const Color(0xFF0E131D),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: themes.map((t) {
                      return Container(
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: t.background,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: t.border),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: List.generate(showcaseStates.length, (i) {
                            return Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 112,
                                  height: 112,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: t.surface,
                                    border: Border.all(color: t.primary, width: 2),
                                  ),
                                  child: ClipOval(
                                    child: Padding(
                                      padding: const EdgeInsets.all(3.5),
                                      child: SapoMascotWidget(
                                        size: 104,
                                        showBorder: false,
                                        interactive: false,
                                        paused: true,
                                        controllerOverride: machines[i],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  showcaseStates[i].$1,
                                  style: TextStyle(
                                    color: t.textPrimary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            );
                          }),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 100));

      // Valida que todos os 6 widgets renderizaram com CustomPaint + RepaintBoundary no engine Flutter
      expect(find.byType(SapoMascotWidget), findsNWidgets(12));
      expect(find.byType(CustomPaint), findsWidgets);
      expect(MascotAssetCache.instance.cachedSync, isNotNull);
      expect(MascotAssetCache.instance.cachedSync!.spritesheet.width, atlas.sheetWidth);
      expect(MascotAssetCache.instance.cachedSync!.spritesheet.height, atlas.sheetHeight);

      // Usa a API oficial `matchesGoldenFile` do Flutter test para gerar/comparar PNG real renderizado!
      await expectLater(
        find.byKey(boundaryKey),
        matchesGoldenFile(
          '../docs/art/v00_official/flutter_homologation/flutter_v00b_dark_light_capture.png',
        ),
      );
    });
  });
}
