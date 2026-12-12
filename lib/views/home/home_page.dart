/// Beranda sementara: profil, statistik, dan pengaturan tema.
///
/// Layar penuh (dashboard, jadwal, kalender) menyusul di fase berikutnya.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_colors.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/home_controller.dart';
import '../../models/enums.dart';
import '../../utils/constants.dart';
import '../widgets/app_avatar.dart';
import '../widgets/app_bottom_sheet.dart';
import '../widgets/app_button.dart';
import '../widgets/skeleton.dart';
import '../widgets/state_view.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final home = Get.find<HomeController>();
    final auth = Get.find<AuthController>();

    Future<void> confirmSignOut() async {
      final confirmed = await showAppBottomSheet<bool>(
        context: context,
        title: 'Keluar dari akun?',
        subtitle: 'Kamu perlu masuk lagi untuk memakai Schemon.',
        builder: (sheetContext) => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.info_outline,
              color: Theme.of(sheetContext).colorScheme.primary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Jadwal dan riwayat tetap tersimpan di akun, kamu tidak '
                'kehilangan data.',
                style: Theme.of(sheetContext).textTheme.bodyMedium,
              ),
            ),
          ],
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
                  label: 'Keluar',
                  variant: AppButtonVariant.dangerSolid,
                  onPressed: () => Navigator.pop(sheetContext, true),
                ),
              ),
            ],
          ),
        ),
      );
      if (confirmed == true) await auth.signOut();
    }

    return Scaffold(
      body: SafeArea(
        child: Obx(() {
          if (home.isLoading.value) {
            return ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              children: [
                Skeleton(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      SkeletonLine(width: 120, height: 14),
                      SizedBox(height: 8),
                      SkeletonLine(width: 200, height: 22),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const SkeletonProfileCard(),
                const SizedBox(height: 12),
                const SkeletonStatsCard(),
                const SizedBox(height: 12),
                const Skeleton(
                  child: SkeletonBox(
                    width: double.infinity,
                    height: 120,
                    radius: 16,
                  ),
                ),
              ],
            );
          }

          final error = home.errorMessage.value;
          if (error != null && home.user == null) {
            return StateView.error(error, onRetry: home.load);
          }

          final user = home.user;
          final stats = home.stats;
          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            children: [
              _Header(onSignOut: confirmSignOut),
              const SizedBox(height: 20),
              Text(
                'Selamat datang',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              Text(
                user?.name ?? auth.user.value?.name ?? kAppName,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 16),
              _ProfileCard(
                name: user?.name,
                email: user?.email,
                imageUrl: user?.pictureUrl,
              ),
              if (stats != null) ...[
                const SizedBox(height: 12),
                _StatsCard(
                  activeSchedules: stats.activeSchedules,
                  types: stats.types,
                  history: stats.history,
                ),
              ],
              const SizedBox(height: 12),
              _ThemeCard(controller: home),
              const SizedBox(height: 20),
              Text(
                '$kAppName v$kAppVersion. Pengingat keuangan yang tenang dan teratur.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onSignOut});

  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            gradient: AppColors.brandGradient,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.event_note_rounded, color: Colors.white),
        ),
        const SizedBox(width: 10),
        Text(
          kAppName,
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const Spacer(),
        IconButton(
          onPressed: onSignOut,
          tooltip: 'Keluar',
          icon: const Icon(Icons.logout_rounded),
        ),
      ],
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({this.name, this.email, this.imageUrl});

  final String? name;
  final String? email;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            AppAvatar(imageUrl: imageUrl, name: name),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name ?? 'Pengguna',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (email != null)
                    Text(
                      email!,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatsCard extends StatelessWidget {
  const _StatsCard({
    required this.activeSchedules,
    required this.types,
    required this.history,
  });

  final int activeSchedules;
  final int types;
  final int history;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          children: [
            _stat(context, '$activeSchedules', 'Jadwal aktif'),
            _stat(context, '$types', 'Tipe'),
            _stat(context, '$history', 'Riwayat'),
          ],
        ),
      ),
    );
  }

  Widget _stat(BuildContext context, String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tampilan',
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Obx(
              () => SegmentedButton<ThemePref>(
                segments: const [
                  ButtonSegment(
                    value: ThemePref.light,
                    label: Text('Terang'),
                    icon: Icon(Icons.light_mode_outlined),
                  ),
                  ButtonSegment(
                    value: ThemePref.dark,
                    label: Text('Gelap'),
                    icon: Icon(Icons.dark_mode_outlined),
                  ),
                  ButtonSegment(
                    value: ThemePref.system,
                    label: Text('Sistem'),
                    icon: Icon(Icons.settings_suggest_outlined),
                  ),
                ],
                selected: {controller.theme.value},
                onSelectionChanged: (selection) async {
                  final messenger = ScaffoldMessenger.of(context);
                  final ok = await controller.setTheme(selection.first);
                  if (!ok) {
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text('Tema gagal disimpan. Coba lagi.'),
                      ),
                    );
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
