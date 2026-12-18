import 'dart:math' as math;
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/core_providers.dart';

class FloatingBottomBar extends ConsumerWidget {
  final int currentIndex;
  final ValueChanged<int> onNavTap;
  final VoidCallback onPlusTap;

  const FloatingBottomBar({
    super.key,
    required this.currentIndex,
    required this.onNavTap,
    required this.onPlusTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(currentThemeProvider);

    // Ajusta dinamicamente para respeitar os botões/gestos de navegação do sistema Android (navigationBar insets)
    final systemBottomPadding = MediaQuery.paddingOf(context).bottom;
    final double bottomMargin = math.max(20.0, 10.0 + systemBottomPadding);

    return Padding(
      padding: EdgeInsets.fromLTRB(32, 0, 32, bottomMargin),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: theme.surface.a < 0.92 ? 12 : 0,
            sigmaY: theme.surface.a < 0.92 ? 12 : 0,
          ),
          child: Container(
            height: 68,
            decoration: BoxDecoration(
              color: theme.surface.a < 0.92 ? theme.modalSurface : theme.surface,
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: theme.border, width: 0.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.5),
                  blurRadius: 24,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            // Home
            Semantics(
              label: 'Aba Início',
              selected: currentIndex == 0,
              button: true,
              child: _NavItem(
                icon: Icons.home_rounded,
                label: 'Início',
                isActive: currentIndex == 0,
                activeColor: theme.primary,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onNavTap(0);
                },
                textSecondaryColor: theme.textSecondary,
              ),
            ),

            // Botão + central
            Semantics(
              label: 'Nova Rotina',
              button: true,
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.mediumImpact();
                  onPlusTap();
                },
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: theme.primary,
                    boxShadow: theme.glowShadow(theme.primary, intensity: 1.5),
                  ),
                  child: Icon(
                    Icons.add_rounded,
                    color: theme.onColor(theme.primary),
                    size: 28,
                  ),
                ),
              ),
            ),

            // Radar
            Semantics(
              label: 'Aba Radar',
              selected: currentIndex == 1,
              button: true,
              child: _NavItem(
                icon: Icons.radar_rounded,
                label: 'Radar',
                isActive: currentIndex == 1,
                activeColor: theme.taskYellow,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onNavTap(1);
                },
                textSecondaryColor: theme.textSecondary,
              ),
            ),
          ],
        ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final Color activeColor;
  final VoidCallback onTap;
  final Color textSecondaryColor;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.activeColor,
    required this.onTap,
    required this.textSecondaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: isActive
                ? BoxDecoration(
                    color: activeColor.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: activeColor.withValues(alpha: 0.35),
                      width: 1,
                    ),
                  )
                : null,
            child: Icon(
              icon,
              color: isActive ? activeColor : textSecondaryColor,
              size: 22,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 9,
              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
              color: isActive ? activeColor : textSecondaryColor.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }
}
