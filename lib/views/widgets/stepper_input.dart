/// Stepper angka ala prototipe (.stepper): kotak berisi tombol kurang/tambah
/// berikon chevron dengan nilai 44px di tengah, dipakai untuk tenor dan
/// interval.
library;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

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
    final palette = theme.brightness == Brightness.dark
        ? AppColors.dark
        : AppColors.light;

    Widget button(IconData icon, VoidCallback? onPressed) {
      return InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(9),
        child: SizedBox(
          // Area sentuh 44px; ikon tetap kecil di tengah.
          width: 44,
          height: 44,
          child: Icon(
            icon,
            size: 16,
            color: onPressed == null
                ? palette.sub.withValues(alpha: 0.4)
                : palette.sub,
          ),
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          Text(label!, style: theme.textTheme.bodyMedium),
          const SizedBox(width: 10),
        ],
        Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: palette.base,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: palette.line),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              button(
                Icons.chevron_left,
                value > min ? () => onChanged(value - 1) : null,
              ),
              SizedBox(
                width: 44,
                child: Text(
                  '$value',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: palette.ink,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              button(
                Icons.chevron_right,
                value < max ? () => onChanged(value + 1) : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
