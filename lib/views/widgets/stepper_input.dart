/// Stepper angka dengan tombol plus/minus, dipakai untuk tenor dan interval.
library;

import 'package:flutter/material.dart';

class StepperInput extends StatelessWidget {
  const StepperInput({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 1,
    this.max = 60,
    this.label,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final int min;
  final int max;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Widget button(IconData icon, VoidCallback? onPressed) {
      return SizedBox(
        width: 32,
        height: 32,
        child: IconButton(
          onPressed: onPressed,
          padding: EdgeInsets.zero,
          iconSize: 18,
          icon: Icon(icon),
          style: IconButton.styleFrom(
            backgroundColor: theme.colorScheme.surfaceContainerHighest
                .withValues(alpha: 0.5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(9),
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        if (label != null) ...[
          Expanded(child: Text(label!, style: theme.textTheme.bodyMedium)),
          const SizedBox(width: 12),
        ],
        button(Icons.remove, value > min ? () => onChanged(value - 1) : null),
        SizedBox(
          width: 44,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        button(Icons.add, value < max ? () => onChanged(value + 1) : null),
      ],
    );
  }
}
