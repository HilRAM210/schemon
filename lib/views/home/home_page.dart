/// Tab Pengaturan sesuai prototipe: profil Google + statistik, nama
/// panggilan, tema, kurs USD (read-only), zona waktu, pengingat bawaan,
/// hapus semua jadwal, hapus akun, dan keluar akun.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/home_controller.dart';
import '../../services/connectivity_state.dart';
import '../../models/enums.dart';
import '../../models/user.dart';
import '../../utils/constants.dart';
import '../../utils/date_helper.dart';
import '../../utils/formatters.dart';
import '../widgets/app_avatar.dart';
import '../widgets/app_bottom_sheet.dart';
import '../widgets/app_button.dart';
import '../widgets/app_content_width.dart';
import '../widgets/app_logo.dart';
import '../widgets/app_pill_chip.dart';
import '../widgets/app_segmented.dart';
import '../widgets/app_select.dart';
import '../widgets/app_text_field.dart';
import '../widgets/app_toast.dart';
import '../widgets/google_g.dart';
import '../widgets/reminder_chips.dart';
import '../widgets/skeleton.dart';
import '../widgets/state_view.dart';
import 'clear_schedules_sheet.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final home = Get.find<HomeController>();

    return Scaffold(
      body: SafeArea(
        child: AppContentWidth(
          child: RefreshIndicator(
            onRefresh: home.load,
            child: Obx(() {
              if (home.isLoading.value && home.user.value == null) {
                return ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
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
              if (error != null && home.user.value == null) {
                return StateView.error(error, onRetry: home.load);
              }

              final user = home.user.value;
              final stats = home.stats.value;
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                children: [
                  Text(
                    'Pengaturan',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  Text(
                    'Atur Schemon sesuai kebutuhanmu.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 12.5,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const _SectionTitle('Profil'),
                  _ProfileCard(
                    user: user,
                    stats: stats,
                    controller: home,
                    onSignOut: () => _confirmSignOut(context),
                  ),
                  const SizedBox(height: 20),
                  const _SectionTitle('Tampilan'),
                  _AppearanceCard(controller: home, user: user),
                  const SizedBox(height: 20),
                  const _SectionTitle('Pengingat'),
                  _ReminderCard(controller: home, user: user),
                  const SizedBox(height: 20),
                  const _SectionTitle('Aksi Berbahaya'),
                  _DangerZoneCard(
                    controller: home,
                    canDeleteAccount: user != null,
                  ),
                  const SizedBox(height: 20),
                  const _AppFooter(),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final auth = Get.find<AuthController>();
    final offline =
        Get.isRegistered<ConnectivityState>() &&
        Get.find<ConnectivityState>().isOffline.value;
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
              offline
                  ? 'Jadwal dan riwayat tetap tersimpan di akun. Kamu akan '
                        'keluar dari perangkat ini sekarang; sesi di server '
                        'dicabut saat tersambung ke internet.'
                  : 'Jadwal dan riwayat tetap tersimpan di akun, kamu tidak '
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
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// Kartu profil: sampul gradien, avatar, statistik, nama panggilan, keluar.
class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.user,
    required this.stats,
    required this.controller,
    required this.onSignOut,
  });

  final User? user;
  final UserStats? stats;
  final HomeController controller;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final stats = this.stats;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          SizedBox(
            height: 84,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const DecoratedBox(
                  decoration: BoxDecoration(gradient: AppColors.brandGradient),
                ),
                Positioned(
                  top: -40,
                  right: -20,
                  child: Container(
                    width: 140,
                    height: 140,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.18),
                    ),
                  ),
                ),
                Positioned(
                  bottom: -60,
                  left: -30,
                  child: Container(
                    width: 130,
                    height: 130,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -42),
            child: Column(
              children: [
                SizedBox(
                  width: 84,
                  height: 84,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: theme.colorScheme.surface,
                            width: 4,
                          ),
                        ),
                        child: AppAvatar(
                          imageUrl: user?.pictureUrl,
                          name: user?.name,
                          size: 76,
                        ),
                      ),
                      Positioned(
                        right: -2,
                        bottom: -2,
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surface,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: theme.colorScheme.outlineVariant,
                            ),
                          ),
                          child: const Center(child: GoogleG(size: 16)),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  user?.name ?? 'Pengguna',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                if (user?.email != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      user!.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 13,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                const SizedBox(height: 10),
                const AppPillChip(
                  label: 'Terhubung dengan Google',
                  variant: PillChipVariant.success,
                  icon: Icons.cloud_done_outlined,
                ),
              ],
            ),
          ),
          if (stats != null)
            Container(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: theme.colorScheme.outlineVariant),
                ),
              ),
              child: Row(
                children: [
                  _stat(context, '${stats.activeSchedules}', 'Jadwal aktif'),
                  _statDivider(context),
                  _stat(context, '${stats.types}', 'Tipe'),
                  _statDivider(context),
                  _stat(context, '${stats.history}', 'Riwayat'),
                ],
              ),
            ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
            ),
            child: _NicknameField(controller: controller, user: user),
          ),
          InkWell(
            onTap: onSignOut,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: theme.colorScheme.outlineVariant),
                ),
              ),
              child: Row(
                children: [
                  const _SettingIcon(icon: Icons.logout_rounded),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Keluar',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          'Data di perangkat ini tetap tersimpan.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 12,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: theme.colorScheme.onSurfaceVariant.withValues(
                      alpha: 0.6,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(BuildContext context, String value, String label) {
    final theme = Theme.of(context);
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          children: [
            Text(
              value,
              style: theme.textTheme.titleMedium?.copyWith(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 11.5,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statDivider(BuildContext context) => Container(
    width: 1,
    height: 34,
    color: Theme.of(context).colorScheme.outlineVariant,
  );
}

/// Input nama panggilan yang tersimpan otomatis setelah jeda ketik.
/// Nama panggilan: mode lihat (ikon pensil untuk mengubah) dan mode edit
/// (ikon centang untuk menyimpan, silang untuk batal).
class _NicknameField extends StatefulWidget {
  const _NicknameField({required this.controller, required this.user});

  final HomeController controller;
  final User? user;

  @override
  State<_NicknameField> createState() => _NicknameFieldState();
}

class _NicknameFieldState extends State<_NicknameField> {
  late final TextEditingController _text = TextEditingController();
  bool _editing = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _text.text = widget.user?.nickname ?? '';
  }

  @override
  void didUpdateWidget(_NicknameField oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nickname = widget.user?.nickname ?? '';
    if (!_editing && nickname != _text.text) _text.text = nickname;
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final ok = await widget.controller.setNickname(_text.text.trim());
    if (!mounted) return;
    setState(() {
      _saving = false;
      _editing = false;
    });
    if (ok) {
      showAppToast(context, 'Nama panggilan disimpan.');
    } else {
      showAppToast(
        context,
        widget.controller.errorMessage.value ??
            'Nama panggilan gagal disimpan. Coba lagi.',
        long: true,
      );
    }
  }

  void _cancel() {
    setState(() {
      _text.text = widget.user?.nickname ?? '';
      _editing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final nickname = widget.user?.nickname ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Nama panggilan',
          style: theme.textTheme.bodySmall?.copyWith(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 6),
        if (!_editing)
          Row(
            children: [
              Expanded(
                child: Text(
                  nickname.isEmpty ? 'Belum diatur' : nickname,
                  style: nickname.isEmpty
                      ? theme.textTheme.bodyMedium?.copyWith(
                          fontSize: 15,
                          fontStyle: FontStyle.italic,
                          color: theme.colorScheme.onSurfaceVariant,
                        )
                      : theme.textTheme.bodyMedium?.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                ),
              ),
              IconButton(
                tooltip: 'Ubah nama panggilan',
                onPressed: () => setState(() => _editing = true),
                icon: const Icon(Icons.edit_outlined, size: 20),
              ),
            ],
          )
        else
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  controller: _text,
                  maxLength: 30,
                  hintText: 'Nama kamu',
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _save(),
                ),
              ),
              IconButton(
                tooltip: 'Simpan nama panggilan',
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        Icons.check_circle_outline,
                        size: 22,
                        color: theme.colorScheme.primary,
                      ),
              ),
              IconButton(
                tooltip: 'Batal',
                onPressed: _saving ? null : _cancel,
                icon: const Icon(Icons.close, size: 20),
              ),
            ],
          ),
        const SizedBox(height: 6),
        Text(
          'Dipakai untuk sapaan di Beranda.',
          style: theme.textTheme.bodySmall?.copyWith(
            fontSize: 12,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// Kartu Tampilan: tema dan kurs USD (read-only, diperbarui server).
class _AppearanceCard extends StatelessWidget {
  const _AppearanceCard({required this.controller, required this.user});

  final HomeController controller;
  final User? user;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final updated = controller.stats.value?.usdRateUpdatedAt;
    return Card(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tema',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                Obx(
                  () => AppSegmented<ThemePref>(
                    options: const [
                      AppSegmentedOption(
                        value: ThemePref.light,
                        label: 'Terang',
                        icon: Icons.light_mode_outlined,
                      ),
                      AppSegmentedOption(
                        value: ThemePref.dark,
                        label: 'Gelap',
                        icon: Icons.dark_mode_outlined,
                      ),
                      AppSegmentedOption(
                        value: ThemePref.system,
                        label: 'Sistem',
                        icon: Icons.settings_suggest_outlined,
                      ),
                    ],
                    selected: controller.theme.value,
                    onChanged: (value) async {
                      final messenger = ScaffoldMessenger.of(context);
                      final ok = await controller.setTheme(value);
                      if (!context.mounted) return;
                      if (!ok) {
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              controller.errorMessage.value ??
                                  'Tema gagal disimpan. Coba lagi.',
                            ),
                          ),
                        );
                      } else if (controller.themePending.value) {
                        showAppToast(
                          context,
                          'Tema tersimpan di perangkat, akan disinkronkan '
                          'saat online.',
                          long: true,
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
            ),
            child: Row(
              children: [
                const _SettingIcon(icon: Icons.attach_money_rounded),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kurs USD',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        updated == null
                            ? 'Belum diperbarui'
                            : 'Diperbarui ${formatShortDate(updated)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 12,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    formatAmount(user?.usdRate ?? 0, 'IDR'),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
            ),
            child: Row(
              children: [
                const _SettingIcon(icon: Icons.public),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Zona waktu',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'Pengingat dikirim 07.00 waktu ini.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 12,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 124,
                  child: Builder(
                    builder: (context) {
                      final current = user?.tz ?? 'Asia/Jakarta';
                      final known = _timezones.any((z) => z.$1 == current);
                      return AppSelect<String>(
                        label: 'Zona waktu',
                        value: current,
                        options: [
                          for (final zone in _timezones)
                            AppSegmentedOption(value: zone.$1, label: zone.$2),
                          if (!known)
                            AppSegmentedOption(
                              value: current,
                              label: current.split('/').last,
                            ),
                        ],
                        onChanged: (value) async {
                          final ok = await controller.setTimezone(value);
                          if (!ok && context.mounted) {
                            showAppToast(
                              context,
                              controller.errorMessage.value ??
                                  'Zona waktu gagal disimpan. Coba lagi.',
                              long: true,
                            );
                          }
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Pilihan zona waktu Indonesia utama (`tz` IANA).
const _timezones = [
  ('Asia/Jakarta', 'WIB'),
  ('Asia/Makassar', 'WITA'),
  ('Asia/Jayapura', 'WIT'),
];

/// Kartu Aksi Berbahaya: hapus semua jadwal dan hapus akun.
class _DangerZoneCard extends StatelessWidget {
  const _DangerZoneCard({
    required this.controller,
    required this.canDeleteAccount,
  });

  final HomeController controller;
  final bool canDeleteAccount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Column(
        children: [
          _DangerRow(
            icon: Icons.delete_sweep_outlined,
            title: 'Hapus semua jadwal',
            subtitle: 'Seluruh jadwal dan riwayat dihapus. Tipe tetap ada.',
            onTap: () =>
                showClearSchedulesSheet(context, controller: controller),
          ),
          if (canDeleteAccount) ...[
            Divider(height: 1, color: theme.colorScheme.outlineVariant),
            _DangerRow(
              icon: Icons.person_off_outlined,
              title: 'Hapus akun',
              subtitle: 'Hapus akun dan semua datanya secara permanen.',
              onTap: () => Get.toNamed(AppRoutes.deleteAccount),
            ),
          ],
        ],
      ),
    );
  }
}

class _DangerRow extends StatelessWidget {
  const _DangerRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final danger = theme.colorScheme.error;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            _SettingIcon(icon: icon, tint: danger),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: danger,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 12,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              size: 20,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu Pengingat: pengingat bawaan untuk tipe baru.
class _ReminderCard extends StatelessWidget {
  const _ReminderCard({required this.controller, required this.user});

  final HomeController controller;
  final User? user;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pengingat bawaan',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Berlaku untuk tipe baru. Boleh pilih beberapa.',
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 12,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            ReminderChips(
              selected: List<int>.from(user?.defaultRem ?? const [3, 1, 0]),
              onChanged: (value) async {
                final ok = await controller.setDefaultRem(value);
                if (!context.mounted) return;
                if (ok) {
                  showAppToast(context, 'Pengingat bawaan disimpan.');
                } else {
                  showAppToast(
                    context,
                    controller.errorMessage.value ??
                        'Pengingat bawaan gagal disimpan. Coba lagi.',
                    long: true,
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingIcon extends StatelessWidget {
  const _SettingIcon({required this.icon, this.tint});

  final IconData icon;

  /// Warna ikon khusus (mis. merah untuk aksi bahaya).
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: (tint ?? theme.colorScheme.outlineVariant).withValues(
          alpha: tint == null ? 0.5 : 0.12,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        icon,
        size: 18,
        color: tint ?? theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _AppFooter extends StatelessWidget {
  const _AppFooter();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            const AppLogo(size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          'Schemon',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Versi $kAppVersion',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    'Pengingat keuangan yang tenang dan teratur.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 12,
                      color: theme.colorScheme.onSurfaceVariant,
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
