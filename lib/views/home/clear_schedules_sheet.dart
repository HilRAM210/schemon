/// Sheet konfirmasi "Hapus semua jadwal": peringatan data yang terhapus dan
/// checkbox persetujuan yang baru terbuka setelah hitung mundur 10 detik.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../controllers/home_controller.dart';
import '../../models/api_error.dart';
import '../widgets/app_bottom_sheet.dart';
import '../widgets/app_button.dart';
import '../widgets/app_toast.dart';
import '../../utils/app_haptics.dart';

Future<void> showClearSchedulesSheet(
  BuildContext context, {
  required HomeController controller,
}) {
  return showAppBottomSheet<void>(
    context: context,
    title: 'Hapus semua jadwal?',
    builder: (_) =>
        _ClearSchedulesBody(controller: controller, rootContext: context),
  );
}

class _ClearSchedulesBody extends StatefulWidget {
  const _ClearSchedulesBody({
    required this.controller,
    required this.rootContext,
  });

  final HomeController controller;

  /// Konteks pemanggil untuk toast setelah sheet ditutup.
  final BuildContext rootContext;

  @override
  State<_ClearSchedulesBody> createState() => _ClearSchedulesBodyState();
}

class _ClearSchedulesBodyState extends State<_ClearSchedulesBody> {
  static const _waitSeconds = 10;

  bool _agreed = false;
  bool _submitting = false;
  int _secondsLeft = _waitSeconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) {
        timer.cancel();
        _timer = null;
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  bool get _locked => _secondsLeft > 0;
  bool get _canSubmit => !_submitting && !_locked && _agreed;

  void _toggleAgreement() {
    if (_locked || _submitting) return;
    AppHaptics.tap();
    setState(() => _agreed = !_agreed);
  }

  Future<void> _submit() async {
    if (!_canSubmit) return;
    setState(() => _submitting = true);
    try {
      final message = await widget.controller.clearAllSchedules();
      AppHaptics.warning();
      if (!mounted) return;
      final root = widget.rootContext;
      Navigator.of(context).pop();
      if (root.mounted) showAppToast(root, message);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _submitting = false);
      showAppToast(context, error.message, long: true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitting = false);
      showAppToast(context, 'Terjadi kesalahan. Coba lagi.', long: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.brightness == Brightness.dark
        ? AppColors.dark
        : AppColors.light;
    final danger = palette.danger;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: danger.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: danger.withValues(alpha: 0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Yang akan terhapus',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: danger,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Icon(
                      Icons.event_busy_outlined,
                      size: 16,
                      color: danger,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Semua jadwal dan riwayat pembayaran',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Tipe jadwal tetap tersimpan. Tindakan ini tidak bisa '
                'diurungkan.',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 12.5,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Checkbox(
              value: _agreed,
              activeColor: danger,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
              onChanged: _locked || _submitting
                  ? null
                  : (value) {
                      AppHaptics.tap();
                      setState(() => _agreed = value ?? false);
                    },
            ),
            const SizedBox(width: 8),
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _toggleAgreement,
                child: Text(
                  'Saya mengerti semua jadwal dan riwayat akan dihapus '
                  'permanen\u00A0*',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: 13.5,
                    color: _locked ? theme.colorScheme.onSurfaceVariant : null,
                  ),
                ),
              ),
            ),
          ],
        ),
        if (_locked) ...[
          const SizedBox(height: 4),
          Text.rich(
            TextSpan(
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 12,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              children: [
                const TextSpan(text: 'Centang terbuka dalam '),
                TextSpan(
                  text: '$_secondsLeft',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.onSurface,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const TextSpan(text: ' detik.'),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: AppButton(
                label: 'Batal',
                variant: AppButtonVariant.ghost,
                onPressed: _submitting
                    ? null
                    : () => Navigator.of(context).pop(),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AppButton(
                label: 'Hapus Semua',
                variant: AppButtonVariant.dangerSolid,
                loading: _submitting,
                onPressed: _canSubmit ? _submit : null,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
