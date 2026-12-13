import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:task_tasker/core/providers/core_providers.dart';
import 'package:task_tasker/core/services/alarm_service.dart';
import 'package:task_tasker/core/services/routine_service.dart';
import 'package:task_tasker/core/services/share_export_service.dart';
import 'package:task_tasker/core/theme/theme_config.dart';
import 'package:task_tasker/features/radar/radar_screen.dart';
import 'package:task_tasker/shared/models/enums.dart';
import 'package:task_tasker/shared/models/mini_task.dart';
import 'package:task_tasker/shared/models/subtask.dart';
import 'package:task_tasker/shared/models/task.dart';

import 'helpers/test_env.dart';

double _contrastRatio(Color fg, Color bg) {
  final l1 = fg.computeLuminance();
  final l2 = bg.computeLuminance();
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

AppThemeData _noFontTheme(AppThemeType type) {
  final base = AppThemeData.fromType(type);
  return base.copyWith(
    fontStyleBase: (b) => b,
    fontStyleMono: (b) => b,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Fase 7 — TT-08 Radar independente de rotina e classificacao', () {
    late TestEnv env;
    late RoutineService service;

    setUp(() async {
      env = await TestEnv.create();
      service = RoutineService(env.isar);
    });

    tearDown(() async {
      AlarmService.clock = DateTime.now;
      await env.dispose();
    });

    test('radarProvider lista tarefas atrasadas, hoje, proximas e sem data mesmo sem rotina criada e deduplica por rootId', () async {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      await env.isar.writeTxn(() async {
        // 1. Vermelha atrasada (sem rotina alguma no banco!)
        final redOverdue = Task()
          ..text = 'Entregar relatorio critico'
          ..color = TaskColor.red
          ..rootId = 'root-overdue-1'
          ..dueDate = today.subtract(const Duration(days: 3))
          ..createdAt = now.subtract(const Duration(days: 4));

        // 2. Copia mais antiga com mesmo rootId (deve ser deduplicada!)
        final olderCopy = Task()
          ..text = 'Entregar relatorio critico (copia antiga)'
          ..color = TaskColor.red
          ..rootId = 'root-overdue-1'
          ..dueDate = today.subtract(const Duration(days: 3))
          ..createdAt = now.subtract(const Duration(days: 5));

        // 3. Para hoje
        final todayTask = Task()
          ..text = 'Consulta medica'
          ..color = TaskColor.red
          ..rootId = 'root-today'
          ..dueDate = today
          ..createdAt = now;

        // 4. Proxima
        final upcomingTask = Task()
          ..text = 'Prova de calculo'
          ..color = TaskColor.yellow
          ..rootId = 'root-upcoming'
          ..dueDate = today.add(const Duration(days: 2))
          ..createdAt = now;

        // 5. Importante sem data
        final noDateTask = Task()
          ..text = 'Revisar seguro do carro'
          ..color = TaskColor.yellow
          ..rootId = 'root-nodate'
          ..isInboxTask = true
          ..createdAt = now;

        await env.isar.tasks.putAll([redOverdue, olderCopy, todayTask, upcomingTask, noDateTask]);
      });

      final container = ProviderContainer(
        overrides: [
          isarProvider.overrideWithValue(env.isar),
          routineServiceProvider.overrideWithValue(service),
        ],
      );
      addTearDown(container.dispose);

      final items = await container.read(radarProvider.future);
      expect(items.length, 4); // 5 inseridas, 1 deduplicada por rootId

      expect(items[0].category, RadarCategory.overdue);
      expect(items[0].isCriticalOverdue, isTrue);
      expect(items[0].daysOverdue, 3);
      expect(items[0].task.text, 'Entregar relatorio critico');

      expect(items[1].category, RadarCategory.today);
      expect(items[2].category, RadarCategory.upcoming);
      expect(items[3].category, RadarCategory.importantNoDate);
      expect(items[3].divisionName, 'Caixa de Entrada');
    });

    testWidgets('N-09: RadarScreen mantem botao Tasks Azuis visivel mesmo quando Radar esta vazio', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            radarProvider.overrideWith((ref) => Stream.value(const <RadarTaskInfo>[])),
            currentThemeProvider.overrideWithValue(_noFontTheme(AppThemeType.cyberpunkDark)),
          ],
          child: const MaterialApp(home: Scaffold(body: RadarScreen())),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('RADAR'), findsOneWidget);
      expect(find.text('Tasks Azuis'), findsOneWidget);
      expect(find.text('Radar Limpo!'), findsOneWidget);
    });

    testWidgets('TT-08: RadarScreen destaca tarefa vermelha atrasada com badge e icone explicito', (tester) async {
      final overdueTask = Task()
        ..id = 99
        ..text = 'Pagar imposto atrasado'
        ..color = TaskColor.red
        ..dueDate = DateTime.now().subtract(const Duration(days: 2))
        ..createdAt = DateTime.now().subtract(const Duration(days: 3));

      final info = RadarTaskInfo(
        task: overdueTask,
        divisionName: 'Manhã',
        category: RadarCategory.overdue,
        daysOverdue: 2,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            radarProvider.overrideWith((ref) => Stream.value([info])),
            currentThemeProvider.overrideWithValue(_noFontTheme(AppThemeType.cyberpunkDark)),
          ],
          child: const MaterialApp(home: Scaffold(body: RadarScreen())),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Pagar imposto atrasado'), findsOneWidget);
      expect(find.text('CRÍTICA · ATRASADA 2d'), findsOneWidget);
      expect(find.byIcon(Icons.warning_amber_rounded), findsAtLeastNWidgets(1));
    });
  });

  group('Fase 7 — TT-09 Servico unificado de Compartilhamento e Exportacao', () {
    final exportService = ShareExportService();

    Task sampleTask() {
      final mini = MiniTask()
        ..text = 'Baixar comprovante'
        ..isCompleted = true;
      final sub = Subtask()
        ..text = 'Separar documentos'
        ..isCompleted = false
        ..createdAt = DateTime(2026, 12, 16, 9, 0)
        ..miniTasks = [mini];
      return Task()
        ..id = 42
        ..rootId = 'root-secret-42'
        ..text = 'Declaração anual'
        ..color = TaskColor.red
        ..dueDate = DateTime(2026, 12, 20)
        ..alarmTime = DateTime(2026, 12, 20, 8, 30)
        ..createdAt = DateTime(2026, 12, 16, 8, 0)
        ..subtasks = [sub];
    }

    test('Gera Texto, Markdown, JSON (com modo privacidade) e PDF 1.4 valido', () {
      final task = sampleTask();

      final plain = exportService.buildTaskText(task);
      expect(plain, contains('Declaração anual'));
      expect(plain, contains('CRÍTICA'));
      expect(plain, contains('Separar documentos'));
      expect(plain, contains('Baixar comprovante'));

      final md = exportService.buildTaskMarkdown(task);
      expect(md, contains('# Declaração anual'));
      expect(md, contains('## Árvore de Subtarefas'));
      expect(md, contains('[x] Baixar comprovante'));

      // JSON padrão inclui alarmTime e rootId
      final jsonStd = jsonDecode(
        exportService.buildStructuredJson(
          scope: 'task_tree',
          title: task.text,
          tasks: [task],
        ),
      ) as Map<String, dynamic>;
      expect(jsonStd['schema'], ShareExportService.exportSchemaVersion);
      expect(jsonStd['privacyMode'], 'standard');
      final firstStd = (jsonStd['tasks'] as List).first as Map<String, dynamic>;
      expect(firstStd['rootId'], 'root-secret-42');
      expect(firstStd['hasAlarm'], isTrue);

      // JSON com modo privacidade omite alarmTime, rootId e exportedAt
      final jsonRedacted = jsonDecode(
        exportService.buildStructuredJson(
          scope: 'task_tree',
          title: task.text,
          tasks: [task],
          options: const ShareExportOptions(excludePrivateDetails: true),
        ),
      ) as Map<String, dynamic>;
      expect(jsonRedacted['privacyMode'], 'redacted');
      expect(jsonRedacted.containsKey('exportedAt'), isFalse);
      final firstRedacted = (jsonRedacted['tasks'] as List).first as Map<String, dynamic>;
      expect(firstRedacted.containsKey('rootId'), isFalse);
      expect(firstRedacted.containsKey('alarmTime'), isFalse);

      // PDF 1.4 válido
      final pdfBytes = exportService.buildPdfBytes(
        title: task.text,
        plainTextContent: plain,
      );
      final pdfStr = latin1.decode(pdfBytes);
      expect(pdfStr.startsWith('%PDF-1.4\n'), isTrue);
      expect(pdfStr.trim().endsWith('%%EOF'), isTrue);
      expect(pdfStr, contains('Separar documentos'));
    });
  });

  group('Fase 7 — N-18 Contraste acessivel no tema Monochrome', () {
    test('Slate Monochrome atinge contraste >= 4.5:1 para textMuted, textSecondary e taskRed', () {
      final mono = AppThemeData.fromType(AppThemeType.monochrome);

      expect(_contrastRatio(mono.textPrimary, mono.background), greaterThanOrEqualTo(15.0));
      expect(_contrastRatio(mono.textSecondary, mono.background), greaterThanOrEqualTo(7.0));
      expect(_contrastRatio(mono.textMuted, mono.background), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(mono.taskRed, mono.cardRed), greaterThanOrEqualTo(10.0));
      expect(_contrastRatio(mono.taskYellow, mono.cardYellow), greaterThanOrEqualTo(10.0));
    });
  });
}
