/// Repository jadwal & riwayat yang online-first namun punya fallback baca
/// dari snapshot [OfflineStore] saat jaringan gagal.
library;

import 'dart:async';

import '../models/api_error.dart';
import '../models/entry.dart';
import '../models/history_item.dart';
import '../models/paged_result.dart';
import '../models/query_filters.dart';
import '../services/entries_service.dart';
import '../services/history_service.dart';
import '../services/local_query_engine.dart';
import '../services/offline_store.dart';
import '../services/offline_sync_service.dart';

class EntriesRepository {
  EntriesRepository({
    required this.entriesService,
    required this.historyService,
    this.offlineStore,
    this.syncService,
    String Function()? timezone,
    double Function()? usdRate,
  }) : timezone = timezone ?? (() => 'Asia/Jakarta'),
       usdRate = usdRate ?? (() => 0);

  final EntriesService entriesService;
  final HistoryService historyService;
  final OfflineStore? offlineStore;
  final OfflineSyncService? syncService;
  final String Function() timezone;
  final double Function() usdRate;

  String get _today => LocalQueryEngine.todayInTz(timezone());
  double get _rate => usdRate();

  void _syncSoon() {
    final sync = syncService;
    if (sync == null) return;
    unawaited(sync.syncAll());
  }

  /// Paksa sinkron penuh setelah mutasi berhasil (online).
  Future<void> syncAfterMutation() async {
    final sync = syncService;
    if (sync == null) return;
    await sync.syncAll(force: true);
  }

  Future<PagedResult<Entry>> fetchEntries(EntryFilter filter) async {
    try {
      final result = await entriesService.fetchAll(filter);
      _syncSoon();
      return result;
    } on ApiException catch (error) {
      if (error.isNetworkError) {
        final local = await _localEntries(filter);
        if (local != null) return local;
      }
      rethrow;
    }
  }

  Future<PagedResult<HistoryItem>> fetchHistory(HistoryFilter filter) async {
    try {
      final result = await historyService.fetchAll(filter);
      _syncSoon();
      return result;
    } on ApiException catch (error) {
      if (error.isNetworkError) {
        final local = await _localHistory(filter);
        if (local != null) return local;
      }
      rethrow;
    }
  }

  Future<int> countEntries({required EntryFilter filter}) async {
    try {
      final result = await entriesService.fetchAll(
        EntryFilter(
          q: filter.q,
          status: filter.status,
          direction: filter.direction,
          typeIds: filter.typeIds,
          sort: filter.sort,
          limit: 1,
          offset: 0,
        ),
      );
      return result.total;
    } on ApiException catch (error) {
      if (error.isNetworkError) {
        final raw = await _readSnapshot(OfflineSyncService.entriesResource);
        if (raw != null) {
          return LocalQueryEngine.countEntries(
            raw,
            filter,
            today: _today,
            usdRate: _rate,
          );
        }
      }
      rethrow;
    }
  }

  Future<int> countHistory({required HistoryFilter filter}) async {
    try {
      final result = await historyService.fetchAll(
        HistoryFilter(
          q: filter.q,
          direction: filter.direction,
          typeIds: filter.typeIds,
          sort: filter.sort,
          limit: 1,
          offset: 0,
        ),
      );
      return result.total;
    } on ApiException catch (error) {
      if (error.isNetworkError) {
        final raw = await _readSnapshot(OfflineSyncService.historyResource);
        if (raw != null) {
          return LocalQueryEngine.countHistory(raw, filter, usdRate: _rate);
        }
      }
      rethrow;
    }
  }

  Future<Entry> fetchEntry(String id) async {
    try {
      return await entriesService.fetch(id);
    } on ApiException catch (error) {
      if (error.isNetworkError) {
        final raw = await _readSnapshot(OfflineSyncService.entriesResource);
        if (raw != null) {
          final local = LocalQueryEngine.findEntry(
            raw,
            id,
            today: _today,
            usdRate: _rate,
          );
          if (local != null) return local;
        }
      }
      rethrow;
    }
  }

  Future<EntryHistoryResult> fetchEntryHistory(String id) async {
    try {
      return await entriesService.fetchHistory(id);
    } on ApiException catch (error) {
      if (error.isNetworkError) {
        final raw = await _readSnapshot(OfflineSyncService.historyResource);
        if (raw != null) {
          final items = LocalQueryEngine.historyForEntry(raw, id);
          return EntryHistoryResult(items: items, total: items.length);
        }
      }
      rethrow;
    }
  }

  Future<PagedResult<Entry>?> _localEntries(EntryFilter filter) async {
    final raw = await _readSnapshot(OfflineSyncService.entriesResource);
    if (raw == null) return null;
    return LocalQueryEngine.queryEntries(
      raw,
      filter,
      today: _today,
      usdRate: _rate,
    );
  }

  Future<PagedResult<HistoryItem>?> _localHistory(HistoryFilter filter) async {
    final raw = await _readSnapshot(OfflineSyncService.historyResource);
    if (raw == null) return null;
    return LocalQueryEngine.queryHistory(raw, filter, usdRate: _rate);
  }

  Future<List<Map<String, dynamic>>?> _readSnapshot(String resource) async {
    final store = offlineStore;
    if (store == null) return null;
    try {
      // `syncedAt` non-null juga menandai snapshot kosong yang sah (user
      // memang belum punya data).
      if (await store.syncedAt(resource) == null) return null;
      return await store.readResource(resource);
    } catch (_) {
      return null;
    }
  }
}
