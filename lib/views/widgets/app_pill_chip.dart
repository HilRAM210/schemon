/// Chip pil ala prototipe (.chip): teks kecil tebal dalam kapsul, dengan
/// varian warna neutral, primary, warn, danger, dan success.
library;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

enum PillChipVariant { neutral, primary, warn, danger, success }

class AppPillChip extends StatelessWidget {
  const AppPillChip({
    super.key,
    required this.label,
    this.variant = PillChipVariant.neutral,
    this.icon,
    this.iconColor,
    this.dot = false,
    this.fontSize = 11.5,
    this.padding = const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    this.onTap,
  });

  final String label;
  final PillChipVariant variant;
  final IconData? icon;

  /// Warna ikon sendiri (mis. warna tipe), default mengikuti warna teks.
  final Color? iconColor;

  /// Titik kecil berdenyut di depan teks (status Terlambat).
  final bool dot;
  final double fontSize;
  final EdgeInsetsGeometry padding;

  /// Bila diisi, chip bisa ditekan (dipakai di sheet filter).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.brightness == Brightness.dark
        ? AppColors.dark
        : AppColors.light;
    final isDark = theme.brightness == Brightness.dark;

    final (Color bg, Color fg) = switch (variant) {
      PillChipVariant.neutral => (
        palette.line.withValues(alpha: 0.55),
        palette.sub,
      ),
      PillChipVariant.primary => (palette.primarySoft, palette.primary),
      PillChipVariant.warn =>
        isDark
            ? (
                const Color(0xFFFBBF24).withValues(alpha: 0.14),
                const Color(0xFFFBBF24),
              )
            : (const Color(0xFFFEF3C7), const Color(0xFF92400E)),
      PillChipVariant.danger =>
        isDark
            ? (
                const Color(0xFFF87171).withValues(alpha: 0.15),
                const Color(0xFFF87171),
              )
            : (const Color(0xFFFEE2E2), const Color(0xFFB91C1C)),
      PillChipVariant.success =>
        isDark
            ? (
                const Color(0xFF34D399).withValues(alpha: 0.14),
                const Color(0xFF34D399),
              )
            : (const Color(0xFFD1FAE5), const Color(0xFF047857)),
    };

    final chip = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[PulseDot(color: fg), const SizedBox(width: 5)],
          if (icon != null) ...[
            Icon(icon, size: fontSize >= 12 ? 14 : 12, color: iconColor ?? fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w600,
              height: 1,
              color: fg,
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return chip;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: chip,
    );
  }
}

/// Titik 5px yang berdenyut (opacity 1 ke 0.35, 1.6 detik) seperti `.pulse`.
class PulseDot extends StatefulWidget {
  const PulseDot({super.key, required this.color});

  final Color color;

  @override
  State<PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<PulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: 0.35, end: 1.0).animate(_controller),
      child: Container(
        width: 5,
        height: 5,
        decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
      ),
    );
  }
}
