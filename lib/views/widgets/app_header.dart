/// Header global aplikasi (sama di semua tab): logo, nama merek, tombol
/// perbarui, dan lonceng pengingat berbadge yang membuka pusat pengingat.
library;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import 'app_logo.dart';

class AppHeader extends StatelessWidget {
  const AppHeader({
    super.key,
    required this.onRefresh,
    required this.onNotifications,
    this.badgeCount = 0,
    this.refreshing = false,
  });

  /// Muat ulang tab yang sedang aktif.
  final VoidCallback onRefresh;

  /// `true` selama pemuatan ulang: ikon tombol berputar.
  final bool refreshing;

  /// Buka sheet "Pengingat" dari lonceng.
  final VoidCallback onNotifications;

  /// Jumlah pengingat yang belum dibaca; badge hilang bila 0.
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.brightness == Brightness.dark
        ? AppColors.dark
        : AppColors.light;

    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: palette.base,
        border: Border(bottom: BorderSide(color: palette.line)),
      ),
      child: Row(
        children: [
          const AppLogo(size: 36),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              'Schemon',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleLarge?.copyWith(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: palette.primarySoft,
              borderRadius: BorderRadius.circular(7),
            ),
            child: Text(
              'beta',
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: palette.primary,
              ),
            ),
          ),
          const Spacer(),
          _HeaderButton(
            tooltip: 'Perbarui',
            icon: Icons.rotate_left,
            onTap: onRefresh,
            loading: refreshing,
          ),
          _HeaderButton(
            tooltip: 'Pengingat',
            icon: Icons.notifications_none,
            badgeCount: badgeCount,
            onTap: onNotifications,
          ),
        ],
      ),
    );
  }
}

class _HeaderButton extends StatelessWidget {
  const _HeaderButton({
    required this.tooltip,
    required this.icon,
    this.onTap,
    this.badgeCount = 0,
    this.loading = false,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onTap;
  final int badgeCount;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.brightness == Brightness.dark
        ? AppColors.dark
        : AppColors.light;

    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: SizedBox(
            // Area sentuh 44px di header setinggi 60px.
            width: 44,
            height: 44,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Center(
                  child: loading
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: palette.sub,
                          ),
                        )
                      : Icon(icon, size: 20, color: palette.sub),
                ),
                if (badgeCount > 0)
                  Positioned(
                    top: 4,
                    right: 2,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 16),
                      height: 16,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: palette.danger,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        badgeCount > 9 ? '9+' : '$badgeCount',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          height: 1.6,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
