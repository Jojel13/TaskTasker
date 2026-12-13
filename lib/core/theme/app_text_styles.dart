import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Estilos base de texto do TaskTasker.
///
/// N-07: Usa `const TextStyle` sem requisicao HTTP direta no GoogleFonts,
/// evitando falhas em builds release offline (sem permissao INTERNET) e
/// duplicacao de fonte quando encapsulado por `theme.fontStyleBase(...)`.
class AppTextStyles {
  AppTextStyles._();

  // ─── Display ─────────────────────────────────────────────────
  static const TextStyle displayLarge = TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    letterSpacing: 1.5,
  );

  static const TextStyle displayMedium = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    letterSpacing: 1.2,
  );

  // ─── Títulos ─────────────────────────────────────────────────
  static const TextStyle titleLarge = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static const TextStyle titleMedium = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static const TextStyle titleSmall = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppColors.textSecondary,
  );

  // ─── Body ────────────────────────────────────────────────────
  static const TextStyle bodyLarge = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  static const TextStyle bodySmall = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: AppColors.textMuted,
  );

  // ─── Label ───────────────────────────────────────────────────
  static const TextStyle labelMedium = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: AppColors.textSecondary,
    letterSpacing: 0.8,
  );

  static const TextStyle labelSmall = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w500,
    color: AppColors.textMuted,
    letterSpacing: 1.0,
  );

  // ─── Monoespaçado (dados, XP, counters) ──────────────────────
  static const TextStyle monoLarge = TextStyle(
    fontFamily: 'monospace',
    fontSize: 20,
    color: AppColors.primary,
    letterSpacing: 2.5,
  );

  static const TextStyle monoMedium = TextStyle(
    fontFamily: 'monospace',
    fontSize: 15,
    color: AppColors.primary,
    letterSpacing: 1.8,
  );

  static const TextStyle monoSmall = TextStyle(
    fontFamily: 'monospace',
    fontSize: 12,
    color: AppColors.primaryDim,
    letterSpacing: 1.4,
  );

  static const TextStyle monoXSmall = TextStyle(
    fontFamily: 'monospace',
    fontSize: 10,
    color: AppColors.primaryDim,
    letterSpacing: 1.0,
  );
}
