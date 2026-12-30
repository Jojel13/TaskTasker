import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/mascot/mascot_state_controller.dart';
import '../../../shared/models/calendar_import_record.dart';
import '../../../shared/widgets/undo_snackbar.dart';
import '../../providers/core_providers.dart';
import '../../theme/theme_config.dart';
import '../routine/calendar_sync_delegate.dart';

/// Executa a sincronização da agenda secundária e apresenta feedback visual coeso
/// (Sapinho `e05_organize_tasks` + SnackBar com auto-dismiss e botão `DESFAZER`).
Future<CalendarSyncReport> runCalendarSyncWithFeedback({
  required BuildContext context,
  required WidgetRef ref,
  bool manual = false,
}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  if (container.read(isCalendarSyncingProvider)) {
    return const CalendarSyncReport(throttled: true);
  }

  container.read(isCalendarSyncingProvider.notifier).state = true;
  try {
    final isar = container.read(isarProvider);
    final report = await CalendarSyncDelegate.sync(
      isar,
      force: manual,
      triggerAccountSync: manual,
    );

    if (report.hasAnyChange) {
      container.invalidate(routineDaysProvider);
      container.invalidate(heatmapProvider);
    }

    if (!context.mounted) return report;
    final theme = container.read(currentThemeProvider);

    if (report.totalNewVisibleCount > 0) {
      container.read(mascotStateMachineProvider.notifier).notifyTaskCreated();
      final count = report.totalNewVisibleCount;
      final label = count == 1
          ? '1 item importado da agenda TaskTasker'
          : '$count itens importados da agenda TaskTasker';
      final keysToUndo = List<String>.from(report.newlyImportedExternalKeys);

      showAutoDismissUndoSnackBar(
        context: context,
        theme: theme,
        duration: const Duration(seconds: 6),
        message: '📅 $label',
        onUndo: () async {
          await CalendarSyncDelegate.undoImportBatch(isar, keysToUndo);
          container.invalidate(routineDaysProvider);
          container.invalidate(heatmapProvider);
          container.read(mascotStateMachineProvider.notifier).notifyCompletionUndone();
        },
      );
      return report;
    }

    if (manual) {
      String? msg;
      Color bg = theme.surfaceVariant;
      if (report.bridgeDisabled) {
        msg = 'Ative a ponte com Google Agenda nas Configurações primeiro.';
      } else if (report.permissionMissing) {
        msg = 'Permissão de leitura da agenda pendente nas Configurações.';
        bg = theme.taskRed;
      } else if (report.primaryCalendarBlocked) {
        msg = 'Por segurança, selecione a agenda secundária "TaskTasker" (não a principal).';
        bg = theme.taskRed;
      } else if (report.calendarNotFound) {
        msg = 'Agenda vinculada não encontrada no aparelho. Verifique a sincronização no Google Agenda.';
        bg = theme.taskRed;
      } else if (report.deferredFutureWhiteTasks > 0) {
        final d = report.deferredFutureWhiteTasks;
        msg = d == 1
            ? '📅 1 tarefa branca agendada para entrar automaticamente no dia programado.'
            : '📅 $d tarefas brancas agendadas para entrar nos dias programados.';
      } else if (report.updatedEntities > 0) {
        msg = '📅 ${report.updatedEntities} tarefa(s) atualizada(s) pela agenda.';
      } else {
        msg = 'Agenda TaskTasker sincronizada — nenhuma novidade pendente.';
      }

      _showShortToast(context, theme, msg, backgroundColor: bg);
    }

    return report;
  } finally {
    container.read(isCalendarSyncingProvider.notifier).state = false;
  }
}

void _showShortToast(
  BuildContext context,
  AppThemeData theme,
  String text, {
  required Color backgroundColor,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      backgroundColor: backgroundColor,
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 3),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.border),
      ),
      content: Text(
        text,
        style: theme.fontStyleBase(
          TextStyle(color: theme.onColor(backgroundColor), fontSize: 13),
        ),
      ),
    ),
  );
}

/// Extrai o título legível de um [CalendarImportRecord] com tarefa branca futura diferida.
String extractDeferredRecordTitle(CalendarImportRecord record) {
  final raw = record.deferredPayloadJson;
  if (raw == null || raw.isEmpty) return 'Tarefa branca agendada';
  try {
    final map = jsonDecode(raw) as Map<String, dynamic>;
    final title = (map['cleanTitle'] ?? '').toString().trim();
    return title.isNotEmpty ? title : 'Tarefa branca agendada';
  } catch (_) {
    return 'Tarefa branca agendada';
  }
}
