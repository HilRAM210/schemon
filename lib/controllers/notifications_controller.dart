/// Antrian pengingat in-app (lonceng header) beserta badge jumlah yang belum
/// diklik.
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
  final isLoading = false.obs;
  final isLoadingMore = false.obs;
  final errorMessage = RxnString();

  static const pageSize = 50;

  final _hasMore = false.obs;

  /// Masih ada halaman berikutnya bila halaman terakhir terisi penuh.
  bool get hasMore => _hasMore.value;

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
      _hasMore.value = feed.items.length == pageSize;
    } on ApiException catch (error) {
      errorMessage.value = error.message;
    } catch (_) {
      errorMessage.value = 'Terjadi kesalahan. Coba lagi.';
    } finally {
      isLoading.value = false;
      isLoadingMore.value = false;
    }
  }

  /// Item diklik: konsumsi (langsung hilang dari antrian) lalu kembalikan item
  /// untuk deep-link. Kegagalan jaringan tidak menghalangi navigasi; antrian
  /// disegarkan lagi saat sheet dibuka berikutnya.
  Future<void> consume(NotificationItem item) async {
    try {
      await _dashboardService.deleteNotification(item.id);
    } catch (_) {
      // Biarkan pemuatan ulang berikutnya menyelaraskan dengan server.
    }
    items.removeWhere((e) => e.id == item.id);
    if (unreadCount.value > 0) unreadCount.value--;
  }

  /// Hapus semua pengingat (clear all).
  Future<void> clearAll() async {
    await _dashboardService.clearNotifications();
    items.clear();
    unreadCount.value = 0;
    _hasMore.value = false;
  }
}
