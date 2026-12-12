/// Pilihan pengingat H-0 sampai H-7 (multi-select, urut menurun).
library;

import 'package:flutter/material.dart';

import '../../utils/date_helper.dart';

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
    final theme = Theme.of(context);
    final days = [for (var d = 0; d <= max; d++) d];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final day in days.reversed)
          ChoiceChip(
            label: Text('H-$day'),
            selected: selected.contains(day),
            showCheckmark: false,
            onSelected: (isSelected) {
              final next = List<int>.from(selected);
              isSelected ? next.add(day) : next.remove(day);
              onChanged(clampRem(next, max));
            },
            selectedColor: theme.colorScheme.primary.withValues(alpha: 0.14),
            labelStyle: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: selected.contains(day)
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}
