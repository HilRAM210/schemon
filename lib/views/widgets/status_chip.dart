/// Chip status jadwal dan tanda "Otomatis", lengkap dengan titik berdenyut
/// untuk status Terlambat.
library;

import 'package:flutter/material.dart';

import '../../models/enums.dart';

enum StatusChipKind { overdue, today, soon, upcoming, done, stopped, auto }

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.kind, this.label});

  final StatusChipKind kind;
  final String? label;

  /// Konversi status turunan API menjadi jenis chip.
  factory StatusChip.fromStatus(EntryStatus status, {Key? key}) {
    final kind = switch (status) {
      EntryStatus.overdue => StatusChipKind.overdue,
      EntryStatus.today => StatusChipKind.today,
      EntryStatus.soon => StatusChipKind.soon,
      EntryStatus.upcoming => StatusChipKind.upcoming,
      EntryStatus.done => StatusChipKind.done,
    };
    return StatusChip(key: key, kind: kind);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final (String text, Color bg, Color fg) = switch (kind) {
      StatusChipKind.overdue => (
        'Terlambat',
        const Color(0xFFFEE2E2),
        const Color(0xFFB91C1C),
      ),
      StatusChipKind.today => (
        'Hari ini',
        const Color(0xFFFEF3C7),
        const Color(0xFF92400E),
      ),
      StatusChipKind.soon => (
        'Segera',
        const Color(0xFFFEF3C7),
        const Color(0xFF92400E),
      ),
      StatusChipKind.upcoming => (
        'Terjadwal',
        theme.colorScheme.outlineVariant.withValues(alpha: 0.55),
        theme.colorScheme.onSurfaceVariant,
      ),
      StatusChipKind.done => (
        'Selesai',
        const Color(0xFFD1FAE5),
        const Color(0xFF047857),
      ),
      StatusChipKind.stopped => (
        'Dihentikan',
        theme.colorScheme.outlineVariant.withValues(alpha: 0.55),
        theme.colorScheme.onSurfaceVariant,
      ),
      StatusChipKind.auto => (
        'Otomatis',
        theme.colorScheme.primary.withValues(alpha: 0.12),
        theme.colorScheme.primary,
      ),
    };

    final (Color bgDark, Color fgDark) = switch (kind) {
      StatusChipKind.overdue => (
        const Color(0xFFF87171).withValues(alpha: 0.15),
        const Color(0xFFF87171),
      ),
      StatusChipKind.today || StatusChipKind.soon => (
        const Color(0xFFFBBF24).withValues(alpha: 0.14),
        const Color(0xFFFBBF24),
      ),
      StatusChipKind.done => (
        const Color(0xFF34D399).withValues(alpha: 0.14),
        const Color(0xFF34D399),
      ),
      _ => (bg, fg),
    };

    final background = isDark ? bgDark : bg;
    final foreground = isDark ? fgDark : fg;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (kind == StatusChipKind.overdue) ...[
            _PulseDot(color: foreground),
            const SizedBox(width: 5),
          ],
          Text(
            label ?? text,
            style: theme.textTheme.labelSmall?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w600,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _PulseDot extends StatefulWidget {
  const _PulseDot({required this.color});

  final Color color;

  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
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
        width: 6,
        height: 6,
        decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
      ),
    );
  }
}
