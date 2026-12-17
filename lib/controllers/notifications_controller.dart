/// Feed pengingat in-app (lonceng header) beserta badge belum dibaca.
library;

import 'package:get/get.dart';

import '../models/api_error.dart';
import '../models/notification_data.dart';
import '../services/dashboard_service.dart';

class NotificationsController extends GetxController {
  NotificationsController(this._dashboardService);

  final DashboardService _dashboardService;

  final items = <NotificationItem>[].obs;
  final unreadCount = 0.obs;
  final total = 0.obs;
  final isLoading = false.obs;
  final isLoadingMore = false.obs;
  final errorMessage = RxnString();

  static const pageSize = 50;

  bool get hasMore => items.length < total.value;

  @override
  void onInit() {
    super.onInit();
    // Badge lonceng cukup diambil bersama pemuatan awal.
    load();
  }

  Future<void> load({bool reset = true}) async {
    if (reset) {
      isLoadingMore.value = false;
      isLoading.value = true;
      errorMessage.value = null;
    } else {
      if (isLoading.value || isLoadingMore.value || !hasMore) return;
      isLoadingMore.value = true;
    }
    try {
      final feed = await _dashboardService.fetchNotifications(
        limit: pageSize,
        offset: reset ? 0 : items.length,
      );
      if (reset) {
        items.assignAll(feed.items);
      } else {
        items.addAll(feed.items);
      }
      unreadCount.value = feed.unreadCount;
      total.value = feed.total;
    } on ApiException catch (error) {
      errorMessage.value = error.message;
    } catch (_) {
      errorMessage.value = 'Terjadi kesalahan. Coba lagi.';
    } finally {
      isLoading.value = false;
      isLoadingMore.value = false;
    }
  }

  /// Item dibuka: tandai dibaca lalu kembalikan id jadwal untuk deep-link.
  /// Kegagalan penandaan tidak menghalangi pembacaan isi pengingat.
  Future<String?> openItem(NotificationItem item) async {
    if (item.isUnread) {
      try {
        _replace(await _dashboardService.markNotificationRead(item.id));
      } catch (_) {
        // Penandaan bisa dicoba lagi saat feed dimuat ulang.
      }
    }
    return item.entryId;
  }

  /// Tandai semua pengingat sudah dibaca; gagal akan diteruskan ke pemanggil.
  Future<void> markAllRead() async {
    await _dashboardService.markAllRead();
    final readAt = DateTime.now();
    items.assignAll([
      for (final item in items)
        item.isUnread ? item.copyWith(readAt: readAt) : item,
    ]);
    unreadCount.value = 0;
  }

  /// Hapus satu pengingat dari feed.
  Future<void> deleteItem(NotificationItem item) async {
    await _dashboardService.deleteNotification(item.id);
    items.removeWhere((e) => e.id == item.id);
    if (item.isUnread && unreadCount.value > 0) unreadCount.value--;
    if (total.value > 0) total.value--;
  }

  /// Hapus semua pengingat (clear all).
  Future<void> clearAll() async {
    await _dashboardService.clearNotifications();
    items.clear();
    unreadCount.value = 0;
    total.value = 0;
  }

  void _replace(NotificationItem updated) {
    final index = items.indexWhere((item) => item.id == updated.id);
    if (index < 0) return;
    final wasUnread = items[index].isUnread;
    items[index] = updated;
    if (wasUnread && updated.readAt != null && unreadCount.value > 0) {
      unreadCount.value--;
    }
  }
}
