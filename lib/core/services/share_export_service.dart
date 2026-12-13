import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../shared/models/enums.dart';
import '../../shared/models/routine.dart';
import '../../shared/models/routine_day.dart';
import '../../shared/models/task.dart';

enum ShareExportFormat {
  text,
  markdown,
  json,
  pdf,
  png,
}

class ShareExportOptions {
  final bool includeSubtasks;
  final bool excludePrivateDetails;

  const ShareExportOptions({
    this.includeSubtasks = true,
    this.excludePrivateDetails = false,
  });
}

/// Serviço unificado de compartilhamento e exportação (TT-09).
///
/// Suporta Texto, Markdown, JSON estruturado (pronto para futura integração
/// com ChatGPT e distinto do backup integral do Isar), PDF 1.4 offline e PNG.
class ShareExportService {
  static const String exportSchemaVersion = 'tasktasker.export.v1';

  String _priorityLabel(TaskColor color) => switch (color) {
        TaskColor.red => 'CRÍTICA',
        TaskColor.yellow => 'IMPORTANTE',
        TaskColor.blue => 'HÁBITO',
        TaskColor.standard => 'NORMAL',
      };

  String _statusMark(bool done) => done ? '[x]' : '[ ]';

  String _formatDate(DateTime? d) =>
      d == null ? '' : DateFormat('dd/MM/yyyy').format(d);

  String _formatDateTime(DateTime? d) =>
      d == null ? '' : DateFormat('dd/MM/yyyy HH:mm').format(d);

  // ── Texto Plano ──────────────────────────────────────────────────────────

  String buildTaskText(Task task, {ShareExportOptions options = const ShareExportOptions()}) {
    final buf = StringBuffer();
    buf.writeln('TaskTasker — Tarefa');
    buf.writeln('${_statusMark(task.status == TaskStatus.completed)} ${task.text} [${_priorityLabel(task.color)}]');
    final due = task.dueDate ?? task.scheduledDate;
    if (due != null) {
      buf.writeln('Prazo: ${_formatDate(due)}');
    }
    if (!options.excludePrivateDetails && task.hasAlarm && task.alarmTime != null) {
      buf.writeln('Alarme: ${_formatDateTime(task.alarmTime)}');
    }
    if (options.includeSubtasks && task.subtasks.isNotEmpty) {
      buf.writeln('Subtarefas:');
      for (final sub in task.subtasks) {
        buf.writeln('  ${_statusMark(sub.isCompleted)} ${sub.text}');
        for (final mini in sub.miniTasks) {
          buf.writeln('    ${_statusMark(mini.isCompleted)} ${mini.text}');
        }
      }
    }
    return buf.toString().trimRight();
  }

  String buildTaskListText(
    String title,
    List<Task> tasks, {
    ShareExportOptions options = const ShareExportOptions(),
  }) {
    final buf = StringBuffer();
    buf.writeln('TaskTasker — $title');
    buf.writeln('Total: ${tasks.length} tarefa(s)');
    buf.writeln('');
    for (final t in tasks) {
      final due = t.dueDate ?? t.scheduledDate;
      final dueSuffix = due != null ? ' (${_formatDate(due)})' : '';
      buf.writeln('${_statusMark(t.status == TaskStatus.completed)} ${t.text} [${_priorityLabel(t.color)}]$dueSuffix');
      if (options.includeSubtasks && t.subtasks.isNotEmpty) {
        for (final sub in t.subtasks) {
          buf.writeln('  - ${_statusMark(sub.isCompleted)} ${sub.text}');
          for (final mini in sub.miniTasks) {
            buf.writeln('    * ${_statusMark(mini.isCompleted)} ${mini.text}');
          }
        }
      }
    }
    return buf.toString().trimRight();
  }

  String buildRoutineText(
    Routine routine,
    List<RoutineDay> days, {
    ShareExportOptions options = const ShareExportOptions(),
  }) {
    final buf = StringBuffer();
    buf.writeln('TaskTasker — ${routine.name} (${_formatDate(routine.date)})');
    buf.writeln('');
    for (final day in days) {
      final tasks = day.tasks.toList();
      if (tasks.isEmpty) continue;
      buf.writeln('== ${day.customName.toUpperCase()} ==');
      for (final t in tasks) {
        final due = t.dueDate ?? t.scheduledDate;
        final dueSuffix = due != null ? ' · ${_formatDate(due)}' : '';
        buf.writeln('${_statusMark(t.status == TaskStatus.completed)} ${t.text} [${_priorityLabel(t.color)}]$dueSuffix');
        if (options.includeSubtasks && t.subtasks.isNotEmpty) {
          for (final sub in t.subtasks) {
            buf.writeln('  - ${_statusMark(sub.isCompleted)} ${sub.text}');
            for (final mini in sub.miniTasks) {
              buf.writeln('    * ${_statusMark(mini.isCompleted)} ${mini.text}');
            }
          }
        }
      }
      buf.writeln('');
    }
    return buf.toString().trimRight();
  }

  // ── Markdown ─────────────────────────────────────────────────────────────

  String buildTaskMarkdown(Task task, {ShareExportOptions options = const ShareExportOptions()}) {
    final buf = StringBuffer();
    buf.writeln('# ${task.text}');
    buf.writeln('');
    buf.writeln('- **Status:** ${task.status == TaskStatus.completed ? 'Concluída' : 'Pendente'}');
    buf.writeln('- **Prioridade:** ${_priorityLabel(task.color)}');
    final due = task.dueDate ?? task.scheduledDate;
    if (due != null) {
      buf.writeln('- **Prazo:** ${_formatDate(due)}');
    }
    if (!options.excludePrivateDetails && task.hasAlarm && task.alarmTime != null) {
      buf.writeln('- **Alarme:** ${_formatDateTime(task.alarmTime)}');
    }
    if (options.includeSubtasks && task.subtasks.isNotEmpty) {
      buf.writeln('');
      buf.writeln('## Árvore de Subtarefas');
      for (final sub in task.subtasks) {
        buf.writeln('- ${_statusMark(sub.isCompleted)} ${sub.text}');
        for (final mini in sub.miniTasks) {
          buf.writeln('  - ${_statusMark(mini.isCompleted)} ${mini.text}');
        }
      }
    }
    return buf.toString().trimRight();
  }

  String buildTaskListMarkdown(
    String title,
    List<Task> tasks, {
    ShareExportOptions options = const ShareExportOptions(),
  }) {
    final buf = StringBuffer();
    buf.writeln('# $title');
    buf.writeln('');
    for (final t in tasks) {
      final due = t.dueDate ?? t.scheduledDate;
      final dueSuffix = due != null ? ' — *${_formatDate(due)}*' : '';
      buf.writeln('- ${_statusMark(t.status == TaskStatus.completed)} **${t.text}** (`${_priorityLabel(t.color)}`)$dueSuffix');
      if (options.includeSubtasks && t.subtasks.isNotEmpty) {
        for (final sub in t.subtasks) {
          buf.writeln('  - ${_statusMark(sub.isCompleted)} ${sub.text}');
          for (final mini in sub.miniTasks) {
            buf.writeln('    - ${_statusMark(mini.isCompleted)} ${mini.text}');
          }
        }
      }
    }
    return buf.toString().trimRight();
  }

  String buildRoutineMarkdown(
    Routine routine,
    List<RoutineDay> days, {
    ShareExportOptions options = const ShareExportOptions(),
  }) {
    final buf = StringBuffer();
    buf.writeln('# ${routine.name} (${_formatDate(routine.date)})');
    buf.writeln('');
    for (final day in days) {
      final tasks = day.tasks.toList();
      if (tasks.isEmpty) continue;
      buf.writeln('## ${day.customName}');
      for (final t in tasks) {
        final due = t.dueDate ?? t.scheduledDate;
        final dueSuffix = due != null ? ' — *${_formatDate(due)}*' : '';
        buf.writeln('- ${_statusMark(t.status == TaskStatus.completed)} **${t.text}** (`${_priorityLabel(t.color)}`)$dueSuffix');
        if (options.includeSubtasks && t.subtasks.isNotEmpty) {
          for (final sub in t.subtasks) {
            buf.writeln('  - ${_statusMark(sub.isCompleted)} ${sub.text}');
            for (final mini in sub.miniTasks) {
              buf.writeln('    - ${_statusMark(mini.isCompleted)} ${mini.text}');
            }
          }
        }
      }
      buf.writeln('');
    }
    return buf.toString().trimRight();
  }

  // ── JSON Estruturado (ChatGPT-ready, distinto do backup do banco) ────────

  Map<String, dynamic> _taskToExportMap(Task t, ShareExportOptions options) {
    final map = <String, dynamic>{
      'title': t.text,
      'priority': t.color.name,
      'status': t.status.name,
      'dueDate': (t.dueDate ?? t.scheduledDate)?.toIso8601String().split('T').first,
      'isWeekendTask': t.isWeekendTask,
      'isInboxTask': t.isInboxTask,
    };

    if (!options.excludePrivateDetails) {
      map['rootId'] = t.rootId;
      map['hasAlarm'] = t.hasAlarm;
      map['alarmTime'] = t.alarmTime?.toIso8601String();
      map['completedAt'] = t.completedAt?.toIso8601String();
    }

    if (options.includeSubtasks) {
      map['subtasks'] = t.subtasks
          .map((s) => {
                'title': s.text,
                'completed': s.isCompleted,
                'miniTasks': s.miniTasks
                    .map((m) => {
                          'title': m.text,
                          'completed': m.isCompleted,
                        })
                    .toList(),
              })
          .toList();
    }
    return map;
  }

  String buildStructuredJson({
    required String scope,
    required String title,
    List<Task>? tasks,
    Routine? routine,
    List<RoutineDay>? days,
    ShareExportOptions options = const ShareExportOptions(),
  }) {
    final payload = <String, dynamic>{
      'schema': exportSchemaVersion,
      'kind': scope,
      'title': title,
      'privacyMode': options.excludePrivateDetails ? 'redacted' : 'standard',
      if (!options.excludePrivateDetails) 'exportedAt': DateTime.now().toIso8601String(),
    };

    if (routine != null && days != null) {
      payload['routineDate'] = routine.date.toIso8601String().split('T').first;
      payload['divisions'] = days
          .map((d) => {
                'division': d.division.name,
                'name': d.customName,
                'tasks': d.tasks.map((t) => _taskToExportMap(t, options)).toList(),
              })
          .toList();
    } else if (tasks != null) {
      payload['tasks'] = tasks.map((t) => _taskToExportMap(t, options)).toList();
    }

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  // ── Gerador PDF 1.4 offline (sem dependências externas pagas/pesadas) ───

  Uint8List buildPdfBytes({
    required String title,
    required String plainTextContent,
  }) {
    final rawLines = plainTextContent.split('\n');
    final wrappedLines = <String>[];
    const maxCharsPerLine = 82;
    for (final line in rawLines) {
      if (line.length <= maxCharsPerLine) {
        wrappedLines.add(line);
      } else {
        var remaining = line;
        while (remaining.length > maxCharsPerLine) {
          wrappedLines.add(remaining.substring(0, maxCharsPerLine));
          remaining = remaining.substring(maxCharsPerLine);
        }
        if (remaining.isNotEmpty) wrappedLines.add(remaining);
      }
    }

    const linesPerPage = 44;
    final pages = <List<String>>[];
    for (int i = 0; i < wrappedLines.length; i += linesPerPage) {
      final end = (i + linesPerPage < wrappedLines.length)
          ? i + linesPerPage
          : wrappedLines.length;
      pages.add(wrappedLines.sublist(i, end));
    }
    if (pages.isEmpty) pages.add([title]);

    final objects = <String>[];
    // 1: Catalog, 2: Pages, 3: Font Helvetica, 4: Font Helvetica-Bold
    objects.add('1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n');

    final pageObjectIds = <int>[];
    int nextId = 5;
    final pageDefs = <String>[];

    for (int p = 0; p < pages.length; p++) {
      final contentId = nextId++;
      final pageId = nextId++;
      pageObjectIds.add(pageId);

      final stream = StringBuffer();
      stream.writeln('BT');
      stream.writeln('/F2 15 Tf');
      stream.writeln('48 790 Td');
      stream.writeln('(${_escapePdfText(p == 0 ? title : '$title (p. ${p + 1})')}) Tj');
      stream.writeln('/F1 10 Tf');
      stream.writeln('0 -24 Td');
      stream.writeln('15 TL');
      for (final line in pages[p]) {
        stream.writeln('(${_escapePdfText(line)}) Tj T*');
      }
      stream.writeln('ET');

      final contentBytes = latin1.encode(stream.toString());
      pageDefs.add(
        '$contentId 0 obj\n<< /Length ${contentBytes.length} >>\nstream\n${stream.toString()}endstream\nendobj\n',
      );
      pageDefs.add(
        '$pageId 0 obj\n<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Resources << /Font << /F1 3 0 R /F2 4 0 R >> >> /Contents $contentId 0 R >>\nendobj\n',
      );
    }

    final kidsStr = pageObjectIds.map((id) => '$id 0 R').join(' ');
    objects.add('2 0 obj\n<< /Type /Pages /Kids [$kidsStr] /Count ${pageObjectIds.length} >>\nendobj\n');
    objects.add('3 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>\nendobj\n');
    objects.add('4 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold /Encoding /WinAnsiEncoding >>\nendobj\n');
    objects.addAll(pageDefs);

    final out = BytesBuilder();
    void writeStr(String s) => out.add(latin1.encode(s));

    writeStr('%PDF-1.4\n');
    final offsets = <int>[0];
    for (final obj in objects) {
      offsets.add(out.length);
      writeStr(obj);
    }

    final xrefPos = out.length;
    writeStr('xref\n0 ${objects.length + 1}\n');
    writeStr('0000000000 65535 f \n');
    for (int i = 1; i < offsets.length; i++) {
      writeStr('${offsets[i].toString().padLeft(10, '0')} 00000 n \n');
    }
    writeStr('trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\nstartxref\n$xrefPos\n%%EOF\n');
    return out.toBytes();
  }

  String _escapePdfText(String input) {
    final buf = StringBuffer();
    for (final rune in input.runes) {
      // Substitui caracteres fora do Latin-1 (ex: emojis) por ASCII seguro
      final code = rune <= 0xFF ? rune : 0x3F;
      final ch = String.fromCharCode(code);
      if (ch == '\\' || ch == '(' || ch == ')') {
        buf.write('\\$ch');
      } else {
        buf.write(ch);
      }
    }
    return buf.toString();
  }

  // ── Compartilhamento Nativo Android (share_plus) ─────────────────────────

  Future<void> shareText(String text, {String? subject}) async {
    await SharePlus.instance.share(
      ShareParams(text: text, subject: subject),
    );
  }

  Future<File> _writeTempFile(String filename, List<int> bytes) async {
    final dir = await getTemporaryDirectory();
    final safeName = filename.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final file = File('${dir.path}/$safeName');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  Future<void> shareFileBytes({
    required String filename,
    required List<int> bytes,
    required String mimeType,
    String? subject,
  }) async {
    final file = await _writeTempFile(filename, bytes);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: mimeType)],
        subject: subject,
      ),
    );
  }
}
