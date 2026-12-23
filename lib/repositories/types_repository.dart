/// Repository tipe jadwal: online first, fallback snapshot lokal.
library;

import 'dart:async';

import '../models/api_error.dart';
import '../models/schedule_type.dart';
import '../services/offline_store.dart';
import '../services/offline_sync_service.dart';
import '../services/types_service.dart';

class TypesRepository {
  TypesRepository({
    required this.typesService,
    this.offlineStore,
    this.syncService,
  });

  final TypesService typesService;
  final OfflineStore? offlineStore;
  final OfflineSyncService? syncService;

  Future<List<ScheduleType>> fetchAll() async {
    try {
      final types = await typesService.fetchAll();
      final sync = syncService;
      if (sync != null) unawaited(sync.syncAll());
      return types;
    } on ApiException catch (error) {
      if (error.isNetworkError) {
        final local = await _readSnapshot();
        if (local != null) return local;
      }
      rethrow;
    }
  }

  Future<void> syncAfterMutation() async {
    final sync = syncService;
    if (sync == null) return;
    await sync.syncAll(force: true);
  }

  Future<List<ScheduleType>?> _readSnapshot() async {
    final store = offlineStore;
    if (store == null) return null;
    try {
      if (await store.syncedAt(OfflineSyncService.typesResource) == null) {
        return null;
      }
      final raw = await store.readResource(OfflineSyncService.typesResource);
      final types = <ScheduleType>[];
      for (final json in raw) {
        try {
          types.add(ScheduleType.fromJson(json));
        } catch (_) {
          // Lewati item rusak.
        }
      }
      types.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      return types;
    } catch (_) {
      return null;
    }
  }
}
