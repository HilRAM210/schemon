/// Aksi jadwal (bayar, lewati, hentikan, aktifkan, otomatis) dan riwayat,
/// termasuk undo, dengan pembaruan lokal dan refresh daftar di latar.
library;

import 'dart:async';

import 'package:get/get.dart';

import '../models/action_result.dart';
import '../models/api_error.dart';
import '../models/entry.dart';
import '../models/enums.dart';
import '../models/history_item.dart';
import '../services/entries_service.dart';
import '../services/history_service.dart';
import '../services/offline_sync_service.dart';
import '../utils/date_helper.dart';
import 'dashboard_controller.dart';
import 'entries_controller.dart';
import 'notifications_controller.dart';

class EntryActionsController extends GetxController {
  EntryActionsController(
    this._entriesService,
    this._historyService,
    this._entries,
    this._dashboard,
  );

  final EntriesService _entriesService;
  final HistoryService _historyService;
  final EntriesController _entries;
  final DashboardController _dashboard;

  void _syncOffline() {
    if (Get.isRegistered<OfflineSyncService>()) {
      unawaited(Get.find<OfflineSyncService>().syncAll(force: true));
    }
  }

  void _refresh(Entry entry) {
    _entries.updateLocalEntry(entry);
    unawaited(_entries.load());
    unawaited(_dashboard.load());
    _refreshNotifications();
    _syncOffline();
  }

  /// Antrian pengingat ikut disegarkan setelah aksi jadwal: server otomatis
  /// menghapus pengingat periode yang selesai atau jadwal yang dihapus.
  void _refreshNotifications() {
    if (Get.isRegistered<NotificationsController>()) {
      unawaited(Get.find<NotificationsController>().load());
    }
  }

  Future<ActionResult> pay(Entry entry, {double? amount}) async {
    final result = await _entriesService.pay(entry.id, amount: amount);
    _refresh(result.entry);
    return result;
  }

  Future<ActionResult> multiPay(
    Entry entry, {
    required int periods,
    required double total,
  }) async {
    final result = await _entriesService.multiPay(
      entry.id,
      periods: periods,
      total: total,
    );
    _refresh(result.entry);
    return result;
  }

  Future<ActionResult> skip(Entry entry) async {
    final result = await _entriesService.skip(entry.id);
    _refresh(result.entry);
    return result;
  }

  Future<ActionResult> stop(Entry entry, {bool? keepOverdue}) async {
    final result = await _entriesService.stop(
      entry.id,
      keepOverdue: keepOverdue,
    );
    _refresh(result.entry);
    return result;
  }

  /// Aktifkan lagi jadwal yang dihentikan. Jadwal selesai memakai [dueDate]
  /// baru (minimal hari ini); bila tanggal lampau, pakai hari ini.
  Future<ActionResult> resume(Entry entry, {DateTime? dueDate}) async {
    DateTime? effectiveDueDate;
    if (entry.completed) {
      final today = dateOnly(DateTime.now());
      final requested = dateOnly(dueDate ?? entry.dueDate);
      effectiveDueDate = requested.isBefore(today) ? today : requested;
    }
    final result = await _entriesService.resume(
      entry.id,
      dueDate: effectiveDueDate,
    );
    _refresh(result.entry);
    return result;
  }

  Future<ActionResult> setAuto(Entry entry, Exec exec) async {
    final result = await _entriesService.setAuto(entry.id, exec);
    _refresh(result.entry);
    return result;
  }

  /// Urungkan pembayaran: hapus riwayat dari yang terbaru. Mengembalikan
  /// pesan API terakhir untuk toast.
  Future<String?> undoPay(ActionResult result) async {
    String? message;
    Entry? latestEntry;
    for (final id in result.historyIds.reversed) {
      final outcome = await _historyService.remove(id);
      message = outcome.message;
      if (outcome.entry != null) latestEntry = outcome.entry;
    }
    if (latestEntry != null) {
      _refresh(latestEntry);
    } else {
      unawaited(_entries.load());
      unawaited(_dashboard.load());
      _refreshNotifications();
      _syncOffline();
    }
    return message;
  }

  Future<ActionResult> undoSkip(Entry entry) async {
    final result = await _entriesService.undoSkip(entry.id);
    _refresh(result.entry);
    return result;
  }

  /// Urungkan penghentian: aktifkan lagi jadwal.
  Future<ActionResult> undoStop(Entry entry) => resume(entry);

  Future<EntryHistoryResult> fetchHistory(String entryId) =>
      _entries.fetchEntryHistory(entryId);

  Future<HistoryActionResult> updateHistory(
    HistoryItem item, {
    required double amount,
    required DateTime date,
  }) async {
    final id = _requireId(item);
    final result = await _historyService.update(id, amount: amount, date: date);
    _afterHistoryChange(result);
    return result;
  }

  Future<HistoryActionResult> deleteHistory(HistoryItem item) async {
    final id = _requireId(item);
    final result = await _historyService.remove(id);
    _afterHistoryChange(result);
    return result;
  }

  String _requireId(HistoryItem item) {
    final id = item.id;
    if (id == null) {
      throw const ApiException(
        code: 'INVALID_HISTORY',
        message: 'Catatan ini tidak dapat diubah.',
      );
    }
    return id;
  }

  void _afterHistoryChange(HistoryActionResult result) {
    final entry = result.entry;
    if (entry != null) _entries.updateLocalEntry(entry);
    unawaited(_entries.load());
    unawaited(_dashboard.load());
    _refreshNotifications();
    _syncOffline();
  }
}
