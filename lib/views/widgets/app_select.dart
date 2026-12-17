/// Pilihan nilai dalam kotak bergaya input ala prototipe. Tap membuka daftar
/// opsi sebagai sheet bawah, jadi tidak ada menu dropdown yang mudah macet.
library;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import 'app_bottom_sheet.dart';
import 'app_segmented.dart';
import '../../utils/app_haptics.dart';

class AppSelect<T> extends StatelessWidget {
  const AppSelect({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
    this.label,
  });

  /// Nilai terpilih saat ini.
  final T value;

  /// Daftar opsi; `enabled: false` tampil redup dan tidak bisa dipilih.
  final List<AppSegmentedOption<T>> options;
  final ValueChanged<T> onChanged;

  /// Judul sheet pemilih; juga jadi label aksesibilitas.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.brightness == Brightness.dark
        ? AppColors.dark
        : AppColors.light;
    final current = options.where((o) => o.value == value).firstOrNull;

    return Semantics(
      button: true,
      label: label ?? 'Pilih nilai',
      child: InkWell(
        onTap: () async {
          final selected = await showAppBottomSheet<T>(
            context: context,
            title: label,
            builder: (sheetContext) => ListView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (final option in options)
                  ListTile(
                    enabled: option.enabled,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    title: Text(
                      option.label,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontSize: 13.5,
                        fontWeight: option.value == value
                            ? FontWeight.w700
                            : FontWeight.w600,
                        color: option.value == value
                            ? palette.primary
                            : palette.ink,
                      ),
                    ),
                    trailing: option.value == value
                        ? Icon(Icons.check, size: 18, color: palette.primary)
                        : null,
                    onTap: () {
                      AppHaptics.tap();
                      Navigator.pop(sheetContext, option.value);
                    },
                  ),
              ],
            ),
          );
          if (selected != null) onChanged(selected);
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: palette.line),
            color: palette.base,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  current?.label ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: palette.ink,
                  ),
                ),
              ),
              Icon(Icons.keyboard_arrow_down, size: 18, color: palette.sub),
            ],
          ),
        ),
      ),
    );
  }
}
