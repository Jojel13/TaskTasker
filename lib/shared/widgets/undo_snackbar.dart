import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/theme/theme_config.dart';

/// Exibe um SnackBar de conclusão com botão "Desfazer" que SEMPRE fecha automaticamente.
///
/// No Android / Samsung One UI, serviços de acessibilidade, autofill ou recursos de sistema
/// frequentemente ativam [MediaQueryData.accessibleNavigation] = true, fazendo o Flutter
/// desativar indefinidamente o Timer interno de qualquer [SnackBar] que utilize [SnackBar.action].
/// Renderizar a ação dentro de [SnackBar.content] e agendar o fechamento explícito no
/// [ScaffoldFeatureController] garante desaparecimento automático em 4 segundos em qualquer aparelho.
void showAutoDismissUndoSnackBar({
  required BuildContext context,
  required AppThemeData theme,
  required String message,
  required Future<void> Function() onUndo,
  Duration duration = const Duration(seconds: 4),
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;

  messenger.hideCurrentSnackBar();

  bool handled = false;
  late final ScaffoldFeatureController<SnackBar, SnackBarClosedReason> controller;

  final actionColor = _ensureReadableOnSurface(theme.accent, theme.surfaceVariant);

  controller = messenger.showSnackBar(
    SnackBar(
      backgroundColor: theme.surfaceVariant,
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.border),
      ),
      duration: duration,
      content: Row(
        children: [
          Expanded(
            child: Text(
              message,
              style: theme.fontStyleBase(
                TextStyle(color: theme.textPrimary, fontSize: 13),
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: actionColor,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: const Size(0, 32),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: () async {
              if (handled) return;
              handled = true;
              try {
                controller.close();
              } catch (_) {}
              await onUndo();
            },
            child: Text(
              'DESFAZER',
              style: theme.fontStyleMono(
                TextStyle(
                  color: actionColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.close_rounded, size: 16, color: theme.textMuted),
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
            tooltip: 'Fechar',
            onPressed: () {
              if (handled) return;
              handled = true;
              try {
                controller.close();
              } catch (_) {}
            },
          ),
        ],
      ),
    ),
  );

  Timer(duration, () {
    if (handled) return;
    handled = true;
    try {
      controller.close();
    } catch (_) {}
  });
}

Color _ensureReadableOnSurface(Color fg, Color bg) {
  final bgLum = bg.computeLuminance();
  final hsl = HSLColor.fromColor(fg);
  if (bgLum > 0.5 && hsl.lightness > 0.40) {
    return hsl.withLightness(hsl.saturation < 0.05 ? 0.15 : 0.34).toColor();
  }
  if (bgLum <= 0.5 && hsl.lightness < 0.55) {
    return hsl.withLightness(0.68).toColor();
  }
  return fg;
}
