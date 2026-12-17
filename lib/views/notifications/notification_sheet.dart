/// Sheet "Pengingat" dari lonceng header: antrian notifikasi in-app.
/// Item yang diklik langsung hilang (dikonsumsi); sheet ditutup lalu membuka
/// tujuan deep-link-nya. "Bersihkan semua" di header mengosongkan antrian.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_colors.dart';
import '../../controllers/entries_controller.dart';
import '../../controllers/notifications_controller.dart';
import '../../models/api_error.dart';
import '../../models/enums.dart';
import '../../models/notification_data.dart';
import '../../utils/date_helper.dart';
import '../entries/entry_detail_sheet.dart';
import '../widgets/app_bottom_sheet.dart';
import '../widgets/app_button.dart';
import '../widgets/app_toast.dart';
import '../widgets/confirm_sheet.dart';
import '../widgets/skeleton.dart';

/// [onOpenOverdue] dipanggil untuk `overdue_digest` tanpa `entryId` setelah
/// sheet ditutup: pindah ke tab Jadwal dengan filter "Terlambat".
Future<void> showNotificationSheet(
  BuildContext context, {
  VoidCallback? onOpenOverdue,
}) async {
  final controller = Get.find<NotificationsController>();
  // Segarkan antrian saat dibuka agar item baru (termasuk pengingat langsung
  // dari buat/edit jadwal) sudah tampil.
  unawaited(controller.load(reset: true));
  await showAppBottomSheet<void>(
    context: context,
    title: 'Pengingat',
    subtitleWidget: Obx(
      () => Text(
        controller.unreadCount.value > 0
            ? '${controller.unreadCount.value} pengingat.'
            : 'Tidak ada yang mendesak.',
      ),
    ),
    headerAction: _ClearAllAction(controller: controller),
    builder: (sheetContext) => _NotificationFeed(
      controller: controller,
      sheetContext: sheetContext,
      parentContext: context,
      onOpenOverdue: onOpenOverdue,
    ),
  );
}

class _NotificationFeed extends StatelessWidget {
  const _NotificationFeed({
    required this.controller,
    required this.sheetContext,
    required this.parentContext,
    required this.onOpenOverdue,
  });

  final NotificationsController controller;

  /// Konteks sheet ini, untuk menutupnya sebelum membuka tujuan item.
  final BuildContext sheetContext;

  /// Konteks pemanggil (shell) untuk membuka sheet detail & toast setelah
  /// sheet pengingat ditutup.
  final BuildContext parentContext;

  final VoidCallback? onOpenOverdue;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isLoading.value && controller.items.isEmpty) {
        return const _SkeletonRows();
      }
      if (controller.errorMessage.value != null && controller.items.isEmpty) {
        return _InlineError(
          message: controller.errorMessage.value!,
          onRetry: controller.load,
        );
      }
      if (controller.items.isEmpty) return const _EmptyFeed();
      return ListView(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          for (final item in controller.items)
            _FeedRow(item: item, onOpen: () => _openItem(item)),
          if (controller.hasMore)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: AppButton(
                label: controller.isLoadingMore.value
                    ? 'Memuat…'
                    : 'Muat lebih banyak',
                icon: Icons.keyboard_arrow_down,
                variant: AppButtonVariant.ghost,
                expanded: true,
                loading: controller.isLoadingMore.value,
                onPressed: () => controller.load(reset: false),
              ),
            ),
        ],
      );
    });
  }

  /// Item diklik: konsumsi (langsung hilang dari antrian), tutup sheet ini,
  /// lalu buka tujuan deep-link-nya.
  Future<void> _openItem(NotificationItem item) async {
    await controller.consume(item);
    if (!sheetContext.mounted) return;
    final navigator = Navigator.of(sheetContext);
    if (navigator.canPop()) navigator.pop();
    if (!parentContext.mounted) return;

    final entryId = item.entryId;
    if (entryId == null) {
      // Ringkasan lintas jadwal: arahkan ke tab Jadwal filter "Terlambat".
      if (item.kind == NotificationKind.overdueDigest) onOpenOverdue?.call();
      return;
    }

    try {
      final entries = Get.find<EntriesController>();
      final entry = await entries.fetchEntry(entryId);
      if (!parentContext.mounted) return;
      await showEntryDetailSheet(
        parentContext,
        controller: entries,
        entry: entry,
      );
    } on ApiException catch (error) {
      if (parentContext.mounted) {
        showAppToast(parentContext, error.message, long: true);
      }
    } catch (_) {
      if (parentContext.mounted) {
        showAppToast(
          parentContext,
          'Terjadi kesalahan. Coba lagi.',
          long: true,
        );
      }
    }
  }
}

/// Aksi kecil di header sheet: hanya tampil saat antrian berisi item.
class _ClearAllAction extends StatelessWidget {
  const _ClearAllAction({required this.controller});

  final NotificationsController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Obx(() {
      if (controller.items.isEmpty) return const SizedBox.shrink();
      return TextButton(
        onPressed: () => _confirmClear(context),
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.compact,
        ),
        child: Text(
          'Bersihkan semua',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.primary,
          ),
        ),
      );
    });
  }

  Future<void> _confirmClear(BuildContext context) async {
    final confirmed = await showConfirmSheet(
      context,
      title: 'Bersihkan semua pengingat?',
      message: 'Daftar pengingat dikosongkan. Jadwal dan riwayat tetap ada.',
      okLabel: 'Bersihkan',
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await controller.clearAll();
      if (context.mounted) {
        showAppToast(context, 'Semua pengingat dibersihkan');
      }
    } on ApiException catch (error) {
      if (context.mounted) showAppToast(context, error.message, long: true);
    } catch (_) {
      if (context.mounted) {
        showAppToast(context, 'Terjadi kesalahan. Coba lagi.', long: true);
      }
    }
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.cloud_off_outlined,
            size: 32,
            color: theme.colorScheme.outline,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
        ],
      ),
    );
  }
}

class _FeedRow extends StatelessWidget {
  const _FeedRow({required this.item, required this.onOpen});

  final NotificationItem item;
  final VoidCallback onOpen;

  (IconData, Color) _kindStyle(Palette palette) => switch (item.kind) {
    NotificationKind.autoRecorded => (Icons.bolt, palette.success),
    NotificationKind.overdueDigest => (Icons.alarm_on_outlined, palette.danger),
    NotificationKind.reminder => (Icons.notifications_none, palette.primary),
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.brightness == Brightness.dark
        ? AppColors.dark
        : AppColors.light;
    final (icon, tint) = _kindStyle(palette);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: palette.line.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: tint.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 18, color: tint),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 11.5,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        historyGroupLabel(item.createdAt),
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: tint,
                        ),
                      ),
                    ],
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

class _EmptyFeed extends StatelessWidget {
  const _EmptyFeed();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.brightness == Brightness.dark
        ? AppColors.dark
        : AppColors.light;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: palette.success.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.event_available_outlined,
              size: 20,
              color: palette.success,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Semua aman',
            style: theme.textTheme.titleMedium?.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Tidak ada jadwal yang perlu diingatkan.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 13,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _SkeletonRows extends StatelessWidget {
  const _SkeletonRows();

  @override
  Widget build(BuildContext context) {
    return Skeleton(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 4; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  const SkeletonBox(width: 36, height: 36, radius: 10),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        SkeletonLine(widthFactor: 0.55, height: 12),
                        SizedBox(height: 8),
                        SkeletonLine(widthFactor: 0.9, height: 10),
                      ],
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
