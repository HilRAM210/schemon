/// Layar hapus akun permanen: peringatan data yang terhapus, konfirmasi
/// "HAPUS" (terkunci 10 detik), checkbox pemahaman, lalu menghapus akun.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/auth_controller.dart';
import '../../models/api_error.dart';
import '../widgets/app_button.dart';
import '../widgets/app_content_width.dart';
import '../widgets/app_text_field.dart';
import '../widgets/app_toast.dart';
import '../../utils/app_haptics.dart';

class DeleteAccountPage extends StatefulWidget {
  const DeleteAccountPage({super.key});

  @override
  State<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends State<DeleteAccountPage> {
  static const _waitSeconds = 10;

  final _confirm = TextEditingController();
  final _focus = FocusNode();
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
    _confirm.dispose();
    _focus.dispose();
    super.dispose();
  }

  bool get _locked => _secondsLeft > 0;
  bool get _typedConfirm => _confirm.text.trim().toUpperCase() == 'HAPUS';
  bool get _canSubmit => !_submitting && !_locked && _agreed && _typedConfirm;

  Future<void> _submit() async {
    if (!_canSubmit) return;
    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);
    try {
      await Get.find<AuthController>().deleteAccount('HAPUS');
      AppHaptics.success();
      // Sukses: AuthController sudah memindahkan ke halaman login.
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
        ? const Color(0xFFF87171)
        : theme.colorScheme.error;
    final email = Get.find<AuthController>().user.value?.email ?? '';

    return Scaffold(
      body: SafeArea(
        child: AppContentWidth(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              Row(
                children: [
                  _BackButton(onTap: () => Navigator.of(context).pop()),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hapus Akun',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                        Text(
                          '* Wajib diisi',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 12,
                            color: theme.colorScheme.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Center(
                child: Column(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: palette.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.person_off_outlined,
                        size: 28,
                        color: palette,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Hapus akun secara permanen?',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (email.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        email,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 13,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: palette.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: palette.withValues(alpha: 0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Yang akan terhapus',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: palette,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const _WarningItem(
                      icon: Icons.event_busy_outlined,
                      text: 'Semua jadwal dan riwayat pembayaran',
                    ),
                    const SizedBox(height: 10),
                    const _WarningItem(
                      icon: Icons.category_outlined,
                      text: 'Semua tipe jadwal',
                    ),
                    const SizedBox(height: 10),
                    const _WarningItem(
                      icon: Icons.cloud_off_outlined,
                      text: 'Profil dan seluruh data di akun ini',
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Tindakan ini tidak bisa diurungkan.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 12.5,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Text.rich(
                TextSpan(
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  children: [
                    const TextSpan(text: 'Ketik '),
                    TextSpan(
                      text: 'HAPUS',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.onSurface,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const TextSpan(text: ' untuk konfirmasi\u00A0'),
                    TextSpan(
                      text: '*',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Opacity(
                opacity: _locked ? 0.6 : 1,
                child: AppTextField(
                  controller: _confirm,
                  focusNode: _focus,
                  readOnly: _locked,
                  hintText: _locked ? 'Tunggu sebentar' : 'HAPUS',
                  onChanged: (_) => setState(() {}),
                ),
              ),
              if (_locked) ...[
                const SizedBox(height: 6),
                Text.rich(
                  TextSpan(
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 12,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    children: [
                      const TextSpan(text: 'Kolom ini terbuka dalam '),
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
              const SizedBox(height: 12),
              Row(
                children: [
                  Checkbox(
                    value: _agreed,
                    activeColor: theme.colorScheme.error,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                    onChanged: (value) {
                      AppHaptics.tap();
                      setState(() => _agreed = value ?? false);
                    },
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        AppHaptics.tap();
                        setState(() => _agreed = !_agreed);
                      },
                      child: Text(
                        'Saya mengerti data akan dihapus permanen\u00A0*',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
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
                      label: 'Hapus Akun',
                      variant: AppButtonVariant.dangerSolid,
                      loading: _submitting,
                      onPressed: _canSubmit ? _submit : null,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      tooltip: 'Kembali',
      icon: const Icon(Icons.arrow_back),
    );
  }
}

class _WarningItem extends StatelessWidget {
  const _WarningItem({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final danger = theme.brightness == Brightness.dark
        ? const Color(0xFFF87171)
        : theme.colorScheme.error;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 16, color: danger),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(fontSize: 13.5),
          ),
        ),
      ],
    );
  }
}
