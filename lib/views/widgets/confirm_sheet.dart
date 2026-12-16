/// Sheet konfirmasi ringan: judul, pesan, tombol Batal dan tombol aksi.
library;

import 'package:flutter/material.dart';

import 'app_bottom_sheet.dart';
import 'app_button.dart';

/// Tampilkan konfirmasi; mengembalikan `true` bila aksi dikonfirmasi.
Future<bool> showConfirmSheet(
  BuildContext context, {
  required String title,
  required String message,
  required String okLabel,
  bool danger = false,
}) async {
  final result = await showAppBottomSheet<bool>(
    context: context,
    title: title,
    builder: (sheetContext) => Text(
      message,
      style: Theme.of(sheetContext).textTheme.bodyMedium?.copyWith(height: 1.5),
    ),
    footer: Builder(
      builder: (sheetContext) => Row(
        children: [
          Expanded(
            child: AppButton(
              label: 'Batal',
              variant: AppButtonVariant.ghost,
              onPressed: () => Navigator.pop(sheetContext, false),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: AppButton(
              label: okLabel,
              variant: danger
                  ? AppButtonVariant.dangerSolid
                  : AppButtonVariant.primary,
              onPressed: () => Navigator.pop(sheetContext, true),
            ),
          ),
        ],
      ),
    ),
  );
  return result == true;
}
