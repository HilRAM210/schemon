/// Segmented control ala prototipe (.seg): pilihan berjajar dalam kotak
/// membulat dengan satu pill yang meluncur mulus ke segmen terpilih.
library;

import 'package:flutter/material.dart';

import '../../utils/app_haptics.dart';

class AppSegmentedOption<T> {
  const AppSegmentedOption({
    required this.value,
    required this.label,
    this.icon,
    this.enabled = true,
  });

  final T value;
  final String label;
  final IconData? icon;

  /// Opsi nonaktif tampil redup dan tidak bisa dipilih.
  final bool enabled;
}

class AppSegmented<T> extends StatelessWidget {
  const AppSegmented({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.compact = false,
  });

  final List<AppSegmentedOption<T>> options;
  final T selected;
  final ValueChanged<T>? onChanged;

  /// Varian `seg-fit` dari prototipe: font lebih kecil untuk baris sempit.
  final bool compact;

  void _select(T value) {
    AppHaptics.tap();
    onChanged?.call(value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const gap = 2.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        // Pill meluncur butuh lebar pasti; di ruang tak terbatas tampil tanpa
        // pill (segmen tetap bisa dipilih).
        final finite = constraints.maxWidth.isFinite;
        final segmentWidth = finite
            ? (constraints.maxWidth - 6 - gap * (options.length - 1)) /
                  options.length
            : 0.0;
        final index = options.indexWhere((o) => o.value == selected);
        return Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Stack(
            children: [
              if (finite && index >= 0)
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  left: index * (segmentWidth + gap),
                  top: 0,
                  bottom: 0,
                  width: segmentWidth,
                  child: Container(
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(9),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x1F0F172A),
                          blurRadius: 4,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
                  ),
                ),
              Row(
                mainAxisSize: finite ? MainAxisSize.max : MainAxisSize.min,
                children: [
                  for (final (index, option) in options.indexed)
                    // Saat ruang tak terbatas (mis. di dalam Row tanpa lebar
                    // tetap) segmen menyusut longgar agar tidak overflow.
                    if (finite)
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            right: index == options.length - 1 ? 0 : gap,
                          ),
                          child: _Segment<T>(
                            option: option,
                            selected: option.value == selected,
                            compact: compact,
                            onTap: option.enabled && onChanged != null
                                ? () => _select(option.value)
                                : null,
                          ),
                        ),
                      )
                    else
                      Flexible(
                        child: Padding(
                          padding: EdgeInsets.only(
                            right: index == options.length - 1 ? 0 : gap,
                          ),
                          child: _Segment<T>(
                            option: option,
                            selected: option.value == selected,
                            compact: compact,
                            onTap: option.enabled && onChanged != null
                                ? () => _select(option.value)
                                : null,
                          ),
                        ),
                      ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Segment<T> extends StatelessWidget {
  const _Segment({
    required this.option,
    required this.selected,
    required this.compact,
    required this.onTap,
  });

  final AppSegmentedOption<T> option;
  final bool selected;
  final bool compact;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final enabled = onTap != null;
    final color = selected
        ? theme.colorScheme.primary
        : enabled
        ? theme.colorScheme.onSurfaceVariant
        : theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.45);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedDefaultTextStyle(
        duration: const Duration(milliseconds: 150),
        style: TextStyle(
          fontSize: compact ? 12.5 : 13,
          fontWeight: FontWeight.w600,
          color: color,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 4 : 6,
            vertical: compact ? 6 : 8,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (option.icon != null) ...[
                Icon(option.icon, size: 14, color: color),
                const SizedBox(width: 4),
              ],
              Flexible(
                child: Text(
                  option.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  softWrap: false,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
