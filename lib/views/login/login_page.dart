/// Layar login: identitas merek, ringkasan fitur, dan tombol Masuk dengan
/// Google, mengikuti bahasa visual aside prototipe.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../controllers/auth_controller.dart';
import '../widgets/app_content_width.dart';
import '../widgets/app_logo.dart';
import '../widgets/google_g.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = Get.find<AuthController>();

    Future<void> handleSignIn() async {
      final messenger = ScaffoldMessenger.of(context);
      final ok = await auth.signIn();
      if (ok) {
        Get.offAllNamed(AppRoutes.home);
      } else {
        messenger.showSnackBar(
          SnackBar(
            content: Text(auth.errorMessage ?? 'Login gagal. Coba lagi.'),
          ),
        );
      }
    }

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            // Blob gradien lembut ala latar prototipe.
            Positioned(
              top: -90,
              right: -70,
              child: _blob(
                260,
                AppColors.light.primary.withValues(alpha: 0.07),
              ),
            ),
            Positioned(
              bottom: 60,
              left: -110,
              child: _blob(280, AppColors.light.accent.withValues(alpha: 0.06)),
            ),
            SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: AppContentWidth(
                child: Column(
                  children: [
                    const SizedBox(height: 56),
                    const AppLogo(size: 88, radius: 24),
                    const SizedBox(height: 22),
                    // Satu unit yang mengecil utuh bila skala teks besar.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            'Schemon',
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.light.primarySoft,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'beta',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: AppColors.light.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Pengingat keuangan yang tenang dan teratur, '
                      'untuk tagihan, langganan, cicilan, dan gaji.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontSize: 15,
                        height: 1.5,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 32),
                    const _FeatureRow(
                      icon: Icons.category_outlined,
                      text:
                          'Semua tagihan, langganan, cicilan, dan pemasukan '
                          'di satu tempat.',
                    ),
                    const SizedBox(height: 18),
                    const _FeatureRow(
                      icon: Icons.notifications_active_outlined,
                      text:
                          'Pengingat sebelum jatuh tempo, dengan status yang '
                          'mudah dibaca.',
                    ),
                    const SizedBox(height: 18),
                    const _FeatureRow(
                      icon: Icons.undo,
                      text:
                          'Salah langkah? Hapus dan tandai bayar bisa '
                          'diurungkan.',
                    ),
                    const SizedBox(height: 48),
                    Obx(
                      () => SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: auth.isLoading.value
                            ? const Center(child: CircularProgressIndicator())
                            : _GoogleButton(onPressed: handleSignIn),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Masuk untuk mencadangkan jadwal dan memakainya di '
                      'perangkat lain.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 12,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 28),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _blob(double size, Color color) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, color: color),
  );
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.light.primarySoft,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 18, color: AppColors.light.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontSize: 14,
                height: 1.4,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _GoogleButton extends StatelessWidget {
  const _GoogleButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const GoogleG(size: 20),
            const SizedBox(width: 12),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'Masuk dengan Google',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1F1F1F),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
