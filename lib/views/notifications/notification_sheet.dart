/// Sheet "Pengingat" dari lonceng header: feed notifikasi in-app terbaru,
/// bisa dibuka (deep-link ke jadwal), ditandai dibaca, dan dihapus.
library;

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
import '../widgets/state_view.dart';

Future<void> showNotificationSheet(BuildContext context) async {
  final controller = Get.find<NotificationsController>();
  await showAppBottomSheet<void>(
    context: context,
    title: 'Pengingat',
    subtitleWidget: Obx(
      () => Text(
        controller.unreadCount.value > 0
            ? '${controller.unreadCount.value} pengingat belum dibaca.'
            : 'Tidak ada yang mendesak.',
      ),
    ),
    builder: (sheetContext) =>
        _NotificationFeed(controller: controller, rootContext: sheetContext),
  );
}

class _NotificationFeed extends StatelessWidget {
  const _NotificationFeed({
    required this.controller,
    required this.rootContext,
  });

  final NotificationsController controller;

  /// Konteks sheet untuk toast dan sheet detail yang menumpuk di atasnya.
  final BuildContext rootContext;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isLoading.value && controller.items.isEmpty) {
        return const _SkeletonRows();
      }
      if (controller.errorMessage.value != null && controller.items.isEmpty) {
        return StateView.error(
          controller.errorMessage.value!,
          onRetry: controller.load,
        );
      }
      if (controller.items.isEmpty) return const _EmptyFeed();
      return ListView(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          // Aksi hanya muncul saat ada item; layar kosong jadi ringkas.
          _FeedActions(controller: controller),
          const SizedBox(height: 10),
          for (final item in controller.items)
            _FeedRow(
              item: item,
              onOpen: () => _openItem(item),
              onDelete: () => _deleteItem(item),
            ),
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

  Future<void> _openItem(NotificationItem item) async {
    final entryId = await controller.openItem(item);
    if (entryId == null || !rootContext.mounted) return;
    try {
      final entries = Get.find<EntriesController>();
      final entry = await entries.fetchEntry(entryId);
      if (!rootContext.mounted) return;
      await showEntryDetailSheet(
        rootContext,
        controller: entries,
        entry: entry,
      );
    } on ApiException catch (error) {
      if (rootContext.mounted) {
        showAppToast(rootContext, error.message, long: true);
      }
    } catch (_) {
      if (rootContext.mounted) {
        showAppToast(rootContext, 'Terjadi kesalahan. Coba lagi.', long: true);
      }
    }
  }

  Future<void> _deleteItem(NotificationItem item) async {
    try {
      await controller.deleteItem(item);
      if (rootContext.mounted) {
        showAppToast(rootContext, 'Pengingat dihapus');
      }
    } on ApiException catch (error) {
      if (rootContext.mounted) {
        showAppToast(rootContext, error.message, long: true);
      }
    } catch (_) {
      if (rootContext.mounted) {
        showAppToast(rootContext, 'Terjadi kesalahan. Coba lagi.', long: true);
      }
    }
  }
}

class _FeedRow extends StatelessWidget {
  const _FeedRow({
    required this.item,
    required this.onOpen,
    required this.onDelete,
  });

  final NotificationItem item;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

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
            padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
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
                          fontWeight: item.isUnread
                              ? FontWeight.w700
                              : FontWeight.w600,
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
                if (item.isUnread)
                  Padding(
                    padding: const EdgeInsets.only(top: 12, left: 6),
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: palette.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                IconButton(
                  onPressed: onDelete,
                  tooltip: 'Hapus pengingat',
                  iconSize: 16,
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    Icons.close,
                    size: 16,
                    color: theme.colorScheme.onSurfaceVariant,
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

class _FeedActions extends StatelessWidget {
  const _FeedActions({required this.controller});

  final NotificationsController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Row(
        children: [
          Expanded(
            child: AppButton(
              label: 'Tandai semua dibaca',
              variant: AppButtonVariant.ghost,
              onPressed: controller.unreadCount.value == 0
                  ? null
                  : () => _markAllRead(context),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: AppButton(
              label: 'Hapus semua',
              variant: AppButtonVariant.danger,
              onPressed: controller.items.isEmpty
                  ? null
                  : () => _confirmClear(context),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _markAllRead(BuildContext context) async {
    try {
      await controller.markAllRead();
      if (context.mounted) {
        showAppToast(context, 'Semua pengingat ditandai dibaca');
      }
    } on ApiException catch (error) {
      if (context.mounted) showAppToast(context, error.message, long: true);
    } catch (_) {
      if (context.mounted) {
        showAppToast(context, 'Terjadi kesalahan. Coba lagi.', long: true);
      }
    }
  }

  Future<void> _confirmClear(BuildContext context) async {
    final confirmed = await showConfirmSheet(
      context,
      title: 'Hapus semua pengingat?',
      message: 'Daftar pengingat dikosongkan. Jadwal dan riwayat tetap ada.',
      okLabel: 'Hapus',
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await controller.clearAll();
      if (context.mounted) showAppToast(context, 'Semua pengingat dihapus');
    } on ApiException catch (error) {
      if (context.mounted) showAppToast(context, error.message, long: true);
    } catch (_) {
      if (context.mounted) {
        showAppToast(context, 'Terjadi kesalahan. Coba lagi.', long: true);
      }
    }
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
