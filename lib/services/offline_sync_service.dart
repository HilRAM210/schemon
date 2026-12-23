/// Sinkronisasi snapshot read-only (entries, history, types) ke [OfflineStore]
/// agar search/filter/sort/pagination lokal bisa dipakai saat offline.
///
/// Setiap resource disinkron penuh halaman demi halaman (limit 100) lalu
/// di-replace atomik. Bila satu halaman gagal, snapshot lama dibiarkan utuh.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/query_filters.dart';
import '../utils/date_helper.dart';
import 'entries_service.dart';
import 'history_service.dart';
import 'offline_store.dart';
import 'types_service.dart';

class OfflineSyncService {
  OfflineSyncService({
    required this.entriesService,
    required this.historyService,
    required this.typesService,
    required this.store,
    this.minInterval = const Duration(seconds: 60),
  });

  static const entriesResource = 'entries';
  static const historyResource = 'history';
  static const typesResource = 'types';
  static const pageLimit = 100;

  final EntriesService entriesService;
  final HistoryService historyService;
  final TypesService typesService;
  final OfflineStore store;
  final Duration minInterval;

  final Map<String, DateTime> _lastAttempt = {};
  final Map<String, bool> _running = {};

  bool _shouldSkip(String resource, bool force) {
    if (_running[resource] ?? false) return true;
    if (force) return false;
    final last = _lastAttempt[resource];
    if (last != null && DateTime.now().difference(last) < minInterval) {
      return true;
    }
    return false;
  }

  /// Sinkron semua resource; tiap resource diam-diam dilewati bila masih
  /// dalam jendela throttle atau sedang berjalan.
  Future<void> syncAll({bool force = false}) async {
    await Future.wait([
      syncEntries(force: force),
      syncHistory(force: force),
      syncTypes(force: force),
    ]);
  }

  Future<void> syncEntries({bool force = false}) async {
    if (_shouldSkip(entriesResource, force)) return;
    _running[entriesResource] = true;
    _lastAttempt[entriesResource] = DateTime.now();
    try {
      final items = <String, Map<String, dynamic>>{};
      // `status=all` tidak mengembalikan jadwal selesai/dihentikan, jadi
      // done diambil terpisah agar filter "Dihentikan" & detail riwayat ikut
      // punya data lokal.
      for (final status in const ['all', 'done']) {
        var offset = 0;
        while (true) {
          final result = await entriesService.fetchAll(
            EntryFilter(
              status: status,
              sort: 'due',
              limit: pageLimit,
              offset: offset,
            ),
          );
          for (final entry in result.items) {
            items[entry.id] = entry.toJson();
          }
          offset += result.items.length;
          if (result.items.isEmpty || offset >= result.total) break;
        }
      }
      await store.replaceResource(entriesResource, items);
    } catch (e) {
      debugPrint(
        '[offline-sync] entries gagal, snapshot lama dipertahankan: $e',
      );
    } finally {
      _running[entriesResource] = false;
    }
  }

  Future<void> syncHistory({bool force = false}) async {
    if (_shouldSkip(historyResource, force)) return;
    _running[historyResource] = true;
    _lastAttempt[historyResource] = DateTime.now();
    try {
      final items = <String, Map<String, dynamic>>{};
      var offset = 0;
      while (true) {
        final result = await historyService.fetchAll(
          HistoryFilter(sort: 'new', limit: pageLimit, offset: offset),
        );
        for (final item in result.items) {
          final key =
              item.id ??
              'synthetic-${item.entryId}-${toYmd(item.date)}-${item.forPeriod == null ? '' : toYmd(item.forPeriod!)}';
          items[key] = item.toJson();
        }
        offset += result.items.length;
        if (result.items.isEmpty || offset >= result.total) break;
      }
      await store.replaceResource(historyResource, items);
    } catch (e) {
      debugPrint(
        '[offline-sync] history gagal, snapshot lama dipertahankan: $e',
      );
    } finally {
      _running[historyResource] = false;
    }
  }

  Future<void> syncTypes({bool force = false}) async {
    if (_shouldSkip(typesResource, force)) return;
    _running[typesResource] = true;
    _lastAttempt[typesResource] = DateTime.now();
    try {
      final types = await typesService.fetchAll();
      await store.replaceResource(typesResource, {
        for (final type in types) type.id: type.toJson(),
      });
    } catch (e) {
      debugPrint('[offline-sync] types gagal, snapshot lama dipertahankan: $e');
    } finally {
      _running[typesResource] = false;
    }
  }
}
