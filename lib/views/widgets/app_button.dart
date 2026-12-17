/// Tombol dengan varian mengikuti prototipe: primary, secondary, ghost,
/// danger (soft), dan dangerSolid.
library;

import 'package:flutter/material.dart';

enum AppButtonVariant { primary, secondary, ghost, danger, dangerSolid }

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.variant = AppButtonVariant.primary,
    this.expanded = false,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final AppButtonVariant variant;
  final bool expanded;

  /// Tampilkan spinner dan nonaktifkan tombol.
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final (
      Color background,
      Color foreground,
      BorderSide side,
    ) = switch (variant) {
      AppButtonVariant.primary => (
        palette.primary,
        isDark ? palette.onPrimary : Colors.white,
        BorderSide.none,
      ),
      AppButtonVariant.secondary => (
        palette.surfaceContainerHighest.withValues(alpha: 0.55),
        palette.onSurface,
        BorderSide.none,
      ),
      AppButtonVariant.ghost => (
        Colors.transparent,
        palette.onSurfaceVariant,
        BorderSide(color: palette.outlineVariant),
      ),
      AppButtonVariant.danger => (
        palette.error.withValues(alpha: 0.10),
        palette.error,
        BorderSide(color: palette.error.withValues(alpha: 0.30)),
      ),
      AppButtonVariant.dangerSolid => (
        palette.error,
        Colors.white,
        BorderSide.none,
      ),
    };

    final child = loading
        ? SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: foreground),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18),
                const SizedBox(width: 8),
              ],
              // Label mengecil sendiri bila ruang sempit, tidak terpotong.
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label, maxLines: 1, softWrap: false),
                ),
              ),
            ],
          );

    final button = ElevatedButton(
      onPressed: loading ? null : onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: background,
        foregroundColor: foreground,
        side: side,
        elevation: 0,
        disabledBackgroundColor: background.withValues(alpha: 0.5),
      ),
      child: child,
    );

    return expanded ? SizedBox(width: double.infinity, child: button) : button;
  }
}
