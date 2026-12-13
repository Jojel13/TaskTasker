import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar/isar.dart';
import 'package:task_tasker/core/providers/core_providers.dart';
import 'package:task_tasker/core/services/alarm_service.dart';
import 'package:task_tasker/core/services/routine_service.dart';
import 'package:task_tasker/core/theme/theme_config.dart';
import 'package:task_tasker/features/routine/task_tree_screen.dart';
import 'package:task_tasker/features/routine/widgets/division_section.dart';
import 'package:task_tasker/shared/models/enums.dart';
import 'package:task_tasker/shared/models/mini_task.dart';
import 'package:task_tasker/shared/models/subtask.dart';
import 'package:task_tasker/shared/models/task.dart';

import 'helpers/test_env.dart';

AppThemeData _testTheme() {
  final base = AppThemeData.fromType(AppThemeType.cyberpunkDark);
  return AppThemeData(
    type: base.type,
    name: base.name,
    background: base.background,
    surface: base.surface,
    surfaceVariant: base.surfaceVariant,
    card: base.card,
    border: base.border,
    divider: base.divider,
    textPrimary: base.textPrimary,
    textSecondary: base.textSecondary,
    textMuted: base.textMuted,
    primary: base.primary,
    primaryDim: base.primaryDim,
    secondary: base.secondary,
    secondaryDim: base.secondaryDim,
    accent: base.accent,
    accentDim: base.accentDim,
    taskStandard: base.taskStandard,
    taskBlue: base.taskBlue,
    taskYellow: base.taskYellow,
    taskRed: base.taskRed,
    cardStandard: base.cardStandard,
    cardBlue: base.cardBlue,
    cardYellow: base.cardYellow,
    cardRed: base.cardRed,
    glowBlue: base.glowBlue,
    glowYellow: base.glowYellow,
    glowRed: base.glowRed,
    borderRadius: base.borderRadius,
    borderWidth: base.borderWidth,
    useGlowBorder: base.useGlowBorder,
    glowShadow: base.glowShadow,
    fontStyleBase: (b) => b,
    fontStyleMono: (b) => b,
    particleShape: base.particleShape,
    particleCount: base.particleCount,
    particleSpeed: base.particleSpeed,
    particleOpacity: base.particleOpacity,
    particleColors: base.particleColors,
    connectLines: base.connectLines,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Fase 6 — TT-04 Transferencia de tarefas de Fim de Semana', () {
    late TestEnv env;
    late DateTime currentNow;
    late RoutineService service;

    setUp(() async {
      currentNow = DateTime(2026, 12, 16, 10, 0);
      AlarmService.clock = () => currentNow;
      env = await TestEnv.create();
      service = RoutineService(env.isar, clock: () => currentNow);
    });

    tearDown(() async {
      AlarmService.clock = DateTime.now;
      await env.dispose();
    });

    test('moveWeekendTaskOut para Hoje preserva rootId e subtarefas sem duplicar', () async {
      final today = await service.ensureTodayRoutinePrepared();
      final weekendTask = await service.addWeekendTask('Arrumar escritorio');

      await env.isar.writeTxn(() async {
        final sub = Subtask()
          ..text = 'Organizar cabos'
          ..createdAt = DateTime(2026, 12, 16, 10, 1);
        weekendTask.subtasks = [...weekendTask.subtasks, sub];
        await env.isar.tasks.put(weekendTask);
      });

      final originalRootId = weekendTask.rootId;
      await service.moveWeekendTaskOut(weekendTask.id, targetDivision: DivisionType.afternoon);

      final remainingWeekend = await service.getWeekendBacklogTasks();
      expect(remainingWeekend, isEmpty);

      final allTasks = await env.isar.tasks.where().findAll();
      expect(allTasks.length, 1);
      final moved = allTasks.first;
      expect(moved.id, weekendTask.id);
      expect(moved.rootId, originalRootId);
      expect(moved.isWeekendTask, isFalse);
      expect(moved.isInboxTask, isFalse);

      expect(moved.subtasks.length, 1);
      expect(moved.subtasks.first.text, 'Organizar cabos');

      final days = await service.loadDays(today);
      final afternoon = days.firstWhere((d) => d.division == DivisionType.afternoon);
      expect(afternoon.tasks.any((t) => t.id == weekendTask.id), isTrue);
    });

    test('moveWeekendTaskOut para Caixa de Entrada (Inbox) remove flag de FDS', () async {
      final weekendTask = await service.addWeekendTask('Lavar carro');
      await service.moveWeekendTaskOut(weekendTask.id, toInbox: true);

      final weekend = await service.getWeekendBacklogTasks();
      expect(weekend, isEmpty);

      final inbox = await service.getInboxTasks();
      expect(inbox.length, 1);
      expect(inbox.first.id, weekendTask.id);
      expect(inbox.first.isInboxTask, isTrue);
      expect(inbox.first.isWeekendTask, isFalse);
    });
  });

  group('Fase 6 — TT-10, TT-12, TT-13 e TT-14 Widgets', () {
    testWidgets('TaskTreeScreen funciona em tarefa de FDS (sem RoutineDay) com botoes de edicao explicitos', (tester) async {
      final currentNow = DateTime(2026, 12, 16, 10, 0);
      AlarmService.clock = () => currentNow;
      late TestEnv env;
      late RoutineService service;
      late Task weekendTask;

      await tester.runAsync(() async {
        env = await TestEnv.create();
        service = RoutineService(env.isar, clock: () => currentNow);
        weekendTask = await service.addWeekendTask('Projeto FDS');
        await env.isar.writeTxn(() async {
          weekendTask.color = TaskColor.red;
          final mini = MiniTask()..text = 'Mini 1';
          final sub = Subtask()
            ..text = 'Subtarefa 1'
            ..createdAt = DateTime(2026, 12, 16, 10, 5)
            ..miniTasks = [mini];
          weekendTask.subtasks = [sub];
          await env.isar.tasks.put(weekendTask);
        });
      });

      try {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              isarProvider.overrideWithValue(env.isar),
              routineServiceProvider.overrideWithValue(service),
              currentThemeProvider.overrideWithValue(_testTheme()),
            ],
            child: MaterialApp(
              home: TaskTreeScreen(task: weekendTask),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));

        // TT-10: Exibe tarefa principal e subtarefa sem precisar de RoutineDay
        expect(find.text('Projeto FDS'), findsOneWidget);
        expect(find.text('Subtarefa 1'), findsOneWidget);

        // TT-13: Botao explicito de editar tarefa principal e subtarefa presentes
        expect(find.byTooltip('Editar tarefa principal'), findsOneWidget);
        expect(find.byTooltip('Editar subtarefa'), findsOneWidget);

        // Toca em editar tarefa principal e verifica abertura do dialogo de edicao
        await tester.tap(find.byTooltip('Editar tarefa principal'));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Editar Tarefa'), findsOneWidget);
        final dialogField = find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        );
        expect(dialogField, findsOneWidget);
        await tester.tap(find.text('Cancelar'));
        await tester.pump(const Duration(milliseconds: 300));

        // Verifica persistencia da renomeacao via RoutineService
        Task? reloaded;
        await tester.runAsync(() async {
          await service.renameTask(weekendTask.id, 'Projeto FDS Atualizado');
          reloaded = await env.isar.tasks.get(weekendTask.id);
        });
        expect(reloaded?.text, 'Projeto FDS Atualizado');
      } finally {
        AlarmService.clock = DateTime.now;
        await tester.runAsync(() => env.dispose());
      }
    });

    testWidgets('TT-12: Ultimo item da TaskTree e alcancavel em tela pequena com teclado simulado', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final currentNow = DateTime(2026, 12, 16, 10, 0);
      AlarmService.clock = () => currentNow;
      late TestEnv env;
      late RoutineService service;
      late Task task;

      await tester.runAsync(() async {
        env = await TestEnv.create();
        service = RoutineService(env.isar, clock: () => currentNow);
        task = await service.addWeekendTask('Arvore Grande');
        await env.isar.writeTxn(() async {
          final subs = <Subtask>[];
          for (int i = 1; i <= 12; i++) {
            subs.add(
              Subtask()
                ..text = 'Subtarefa item $i'
                ..createdAt = DateTime(2026, 12, 16, 10, i),
            );
          }
          task.subtasks = subs;
          await env.isar.tasks.put(task);
        });
      });

      try {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              isarProvider.overrideWithValue(env.isar),
              routineServiceProvider.overrideWithValue(service),
              currentThemeProvider.overrideWithValue(_testTheme()),
            ],
            child: MaterialApp(
              home: MediaQuery(
                data: const MediaQueryData(
                  size: Size(360, 640),
                  viewInsets: EdgeInsets.only(bottom: 240),
                  viewPadding: EdgeInsets.only(bottom: 24),
                ),
                child: TaskTreeScreen(task: task),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));

        final scrollable = find.byType(Scrollable).first;
        for (int i = 0; i < 8 && find.text('Subtarefa item 12').evaluate().isEmpty; i++) {
          await tester.drag(scrollable, const Offset(0, -250));
          await tester.pump(const Duration(milliseconds: 100));
        }

        expect(find.text('Subtarefa item 12'), findsOneWidget);
      } finally {
        AlarmService.clock = DateTime.now;
        await tester.runAsync(() => env.dispose());
      }
    });

    testWidgets('TT-14: Recolher divisao oculta cards sem alterar status/alarme e exibe resumo de vermelhas/atrasadas', (tester) async {
      final currentNow = DateTime(2026, 12, 16, 10, 0);
      AlarmService.clock = () => currentNow;
      late TestEnv env;
      late RoutineService service;
      late dynamic routine;
      late dynamic morning;
      late Task redOverdue;

      await tester.runAsync(() async {
        env = await TestEnv.create();
        service = RoutineService(env.isar, clock: () => currentNow);
        routine = await service.createRoutine();
        final days = await service.loadDays(routine);
        morning = days.firstWhere((d) => d.division == DivisionType.morning);
        redOverdue = await service.addTask(morning.id, 'Pagar boleto vencido');
        await env.isar.writeTxn(() async {
          redOverdue.color = TaskColor.red;
          redOverdue.dueDate = DateTime.now().subtract(const Duration(days: 3));
          redOverdue.alarmTime = DateTime(2026, 12, 16, 18, 0);
          await env.isar.tasks.put(redOverdue);
        });
        await morning.tasks.load();
      });

      try {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              isarProvider.overrideWithValue(env.isar),
              routineServiceProvider.overrideWithValue(service),
              currentThemeProvider.overrideWithValue(_testTheme()),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: DivisionSection(routine: routine, day: morning, isToday: true),
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));

        // Inicialmente expandida: mostra a tarefa
        expect(find.text('Pagar boleto vencido'), findsOneWidget);

        // Toca no botao de recolher
        await tester.tap(find.byIcon(Icons.expand_more_rounded));
        await tester.pump(const Duration(milliseconds: 400));

        // Tarefa oculta, mas indicadores criticos visiveis no cabecalho
        expect(find.text('Pagar boleto vencido'), findsNothing);
        expect(find.textContaining('pend.'), findsOneWidget);
        expect(find.textContaining('atras.'), findsOneWidget);

        // Status e alarme no Isar permanecem intactos
        Task? afterCollapse;
        await tester.runAsync(() async {
          afterCollapse = await env.isar.tasks.get(redOverdue.id);
        });
        expect(afterCollapse?.status, TaskStatus.active);
        expect(afterCollapse?.alarmTime, DateTime(2026, 12, 16, 18, 0));
      } finally {
        AlarmService.clock = DateTime.now;
        await tester.runAsync(() => env.dispose());
      }
    });
  });
}
