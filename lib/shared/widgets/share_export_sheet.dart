import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/core_providers.dart';
import '../../core/services/share_export_service.dart';
import '../../core/theme/app_text_styles.dart';
import '../models/routine.dart';
import '../models/routine_day.dart';
import '../models/task.dart';

/// Modal unificado de compartilhamento e exportação (TT-09).
/// Permite escolher formato (Texto, Markdown, JSON ChatGPT, PDF e opcionalmente PNG)
/// e ativar o modo privacidade (omitindo horários/IDs internos).
class ShareExportSheet extends ConsumerStatefulWidget {
  final String title;
  final String scope;
  final Task? singleTask;
  final List<Task>? taskList;
  final Routine? routine;
  final List<RoutineDay>? routineDays;
  final Future<void> Function()? onExportPng;

  const ShareExportSheet({
    super.key,
    required this.title,
    required this.scope,
    this.singleTask,
    this.taskList,
    this.routine,
    this.routineDays,
    this.onExportPng,
  });

  static Future<void> showForTask(BuildContext context, Task task) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ShareExportSheet(
        title: task.text,
        scope: 'task_tree',
        singleTask: task,
      ),
    );
  }

  static Future<void> showForTaskList(
    BuildContext context, {
    required String title,
    required List<Task> tasks,
    String scope = 'task_list',
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ShareExportSheet(
        title: title,
        scope: scope,
        taskList: tasks,
      ),
    );
  }

  static Future<void> showForRoutine(
    BuildContext context, {
    required Routine routine,
    required List<RoutineDay> days,
    Future<void> Function()? onExportPng,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ShareExportSheet(
        title: routine.name,
        scope: 'routine',
        routine: routine,
        routineDays: days,
        onExportPng: onExportPng,
      ),
    );
  }

  @override
  ConsumerState<ShareExportSheet> createState() => _ShareExportSheetState();
}

class _ShareExportSheetState extends ConsumerState<ShareExportSheet> {
  final _service = ShareExportService();
  bool _includeSubtasks = true;
  bool _excludePrivateDetails = false;
  bool _busy = false;

  ShareExportOptions get _options => ShareExportOptions(
        includeSubtasks: _includeSubtasks,
        excludePrivateDetails: _excludePrivateDetails,
      );

  String _buildPlainText() {
    if (widget.singleTask != null) {
      return _service.buildTaskText(widget.singleTask!, options: _options);
    }
    if (widget.routine != null && widget.routineDays != null) {
      return _service.buildRoutineText(widget.routine!, widget.routineDays!, options: _options);
    }
    return _service.buildTaskListText(widget.title, widget.taskList ?? [], options: _options);
  }

  String _buildMarkdown() {
    if (widget.singleTask != null) {
      return _service.buildTaskMarkdown(widget.singleTask!, options: _options);
    }
    if (widget.routine != null && widget.routineDays != null) {
      return _service.buildRoutineMarkdown(widget.routine!, widget.routineDays!, options: _options);
    }
    return _service.buildTaskListMarkdown(widget.title, widget.taskList ?? [], options: _options);
  }

  String _buildJson() {
    return _service.buildStructuredJson(
      scope: widget.scope,
      title: widget.title,
      tasks: widget.singleTask != null ? [widget.singleTask!] : widget.taskList,
      routine: widget.routine,
      days: widget.routineDays,
      options: _options,
    );
  }

  Future<void> _execute(ShareExportFormat format) async {
    setState(() => _busy = true);
    try {
      final baseName = 'tasktasker_${widget.scope}_${DateTime.now().millisecondsSinceEpoch}';
      switch (format) {
        case ShareExportFormat.text:
          await _service.shareText(_buildPlainText(), subject: widget.title);
          break;
        case ShareExportFormat.markdown:
          final md = _buildMarkdown();
          await _service.shareFileBytes(
            filename: '$baseName.md',
            bytes: utf8.encode(md),
            mimeType: 'text/markdown',
            subject: widget.title,
          );
          break;
        case ShareExportFormat.json:
          final jsonStr = _buildJson();
          await _service.shareFileBytes(
            filename: '$baseName.json',
            bytes: utf8.encode(jsonStr),
            mimeType: 'application/json',
            subject: '${widget.title} (JSON)',
          );
          break;
        case ShareExportFormat.pdf:
          final pdfBytes = _service.buildPdfBytes(
            title: widget.title,
            plainTextContent: _buildPlainText(),
          );
          await _service.shareFileBytes(
            filename: '$baseName.pdf',
            bytes: pdfBytes,
            mimeType: 'application/pdf',
            subject: '${widget.title}.pdf',
          );
          break;
        case ShareExportFormat.png:
          if (widget.onExportPng != null && !_excludePrivateDetails) {
            if (mounted) Navigator.pop(context);
            await widget.onExportPng!();
            return;
          }
          final theme = ref.read(currentThemeProvider);
          final pngBytes = await _service.renderTextCardToPngBytes(
            title: widget.title,
            plainTextContent: _buildPlainText(),
            backgroundColor: theme.background,
            cardColor: theme.surface,
            accentColor: theme.primary,
            textColor: theme.textPrimary,
            mutedColor: theme.textSecondary,
          );
          await _service.shareFileBytes(
            filename: '$baseName.png',
            bytes: pngBytes,
            mimeType: 'image/png',
            subject: '${widget.title}.png',
          );
          break;
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao compartilhar: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(currentThemeProvider);
    final bottomInset = MediaQuery.of(context).viewPadding.bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(20, 16, 20, bottomInset + 20),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border(top: BorderSide(color: theme.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: theme.textMuted.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'COMPARTILHAR / EXPORTAR',
            style: theme.fontStyleBase(AppTextStyles.labelSmall).copyWith(
              color: theme.primary,
              letterSpacing: 2,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            widget.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.fontStyleBase(AppTextStyles.titleMedium).copyWith(color: theme.textPrimary),
          ),
          const SizedBox(height: 12),
          SwitchListTile.adaptive(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text(
              'Incluir subtarefas e mini-tarefas',
              style: theme.fontStyleBase(TextStyle(color: theme.textPrimary, fontSize: 13)),
            ),
            value: _includeSubtasks,
            activeTrackColor: theme.primary,
            onChanged: (v) => setState(() => _includeSubtasks = v),
          ),
          SwitchListTile.adaptive(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text(
              'Modo privacidade (omitir alarmes e IDs internos)',
              style: theme.fontStyleBase(TextStyle(color: theme.textPrimary, fontSize: 13)),
            ),
            value: _excludePrivateDetails,
            activeTrackColor: theme.secondary,
            onChanged: (v) => setState(() => _excludePrivateDetails = v),
          ),
          const SizedBox(height: 12),
          if (_busy)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: CircularProgressIndicator(color: theme.primary),
              ),
            )
          else
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _FormatChip(
                  icon: Icons.text_fields_rounded,
                  label: 'Texto',
                  color: theme.primary,
                  onTap: () => _execute(ShareExportFormat.text),
                ),
                _FormatChip(
                  icon: Icons.description_outlined,
                  label: 'Markdown',
                  color: theme.accent,
                  onTap: () => _execute(ShareExportFormat.markdown),
                ),
                _FormatChip(
                  icon: Icons.picture_as_pdf_rounded,
                  label: 'PDF',
                  color: theme.taskRed,
                  onTap: () => _execute(ShareExportFormat.pdf),
                ),
                _FormatChip(
                  icon: Icons.data_object_rounded,
                  label: 'JSON (IA)',
                  color: theme.secondary,
                  onTap: () => _execute(ShareExportFormat.json),
                ),
                _FormatChip(
                  icon: Icons.image_rounded,
                  label: 'Imagem PNG',
                  color: theme.taskYellow,
                  onTap: () => _execute(ShareExportFormat.png),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _FormatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _FormatChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: Icon(icon, size: 16, color: color),
      label: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12)),
      backgroundColor: color.withValues(alpha: 0.12),
      side: BorderSide(color: color.withValues(alpha: 0.4)),
      onPressed: onTap,
    );
  }
}
