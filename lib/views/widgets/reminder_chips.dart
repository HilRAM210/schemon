/// Pilihan pengingat H-0 sampai H-7 dalam grid 4 kolom ala prototipe.
/// Nilai yang melebihi batas interval tampil redup dan tidak bisa dipilih.
library;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

class ReminderChips extends StatelessWidget {
  const ReminderChips({
    super.key,
    required this.selected,
    required this.onChanged,
    this.max = 7,
  });

  /// Daftar hari pengingat, mis. `[3, 1, 0]`.
  final List<int> selected;
  final ValueChanged<List<int>> onChanged;

  /// Hari pengingat terjauh yang boleh dipilih (lihat `remMax`).
  final int max;

  @override
  Widget build(BuildContext context) {
    // Tinggi chip mengikuti skala teks (terbatas) dan kolom menambah di layar
    // lebar: 4 kolom di ponsel, sampai 8 kolom di tablet.
    final scale = MediaQuery.textScalerOf(context)
        .scale(1)
        .clamp(1.0, 1.3)
        .toDouble();
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = (constraints.maxWidth / 64).floor().clamp(4, 8);
        return GridView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            mainAxisExtent: 36 * scale,
          ),
          children: [
            for (var day = 0; day <= 7; day++)
              _RemChip(
                day: day,
                selected: selected.contains(day),
                enabled: day <= max,
                onTap: () {
                  final next = List<int>.from(selected);
                  next.contains(day) ? next.remove(day) : next.add(day);
                  next.sort((a, b) => b.compareTo(a));
                  onChanged(next);
                },
              ),
          ],
        );
      },
    );
  }
}

class _RemChip extends StatelessWidget {
  const _RemChip({
    required this.day,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final int day;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.brightness == Brightness.dark
        ? AppColors.dark
        : AppColors.light;

    return Opacity(
      opacity: enabled ? 1 : 0.3,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? palette.primarySoft : null,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected
                  ? palette.primary.withValues(alpha: 0.55)
                  : palette.line,
            ),
          ),
          child: Text(
            'H-$day',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: selected ? palette.primary : palette.sub,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }
}
