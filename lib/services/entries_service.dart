/// Layanan jadwal: list ber-filter, CRUD, dan aksi (bayar, skip, stop, dll).
library;

import '../models/action_result.dart';
import '../models/entry.dart';
import '../models/enums.dart';
import '../models/history_item.dart';
import '../models/inputs.dart';
import '../models/paged_result.dart';
import '../models/query_filters.dart';
import '../utils/date_helper.dart';
import 'api_client.dart';

/// Riwayat satu jadwal (`GET /v1/entries/{id}/history`), tanpa pagination.
class EntryHistoryResult {
  const EntryHistoryResult({required this.items, required this.total});

  final List<HistoryItem> items;
  final int total;

  factory EntryHistoryResult.fromJson(Map<String, dynamic> json) {
    return EntryHistoryResult(
      items: (json['items'] as List)
          .map((e) => HistoryItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      total: json['total'] as int? ?? 0,
    );
  }
}

class EntriesService {
  EntriesService(this._api);

  final ApiClient _api;

  Future<PagedResult<Entry>> fetchAll(EntryFilter filter) async {
    final data = await _api.get('/v1/entries', query: filter.toQuery());
    return PagedResult.fromJson(data as Map<String, dynamic>, Entry.fromJson);
  }

  Future<Entry> create(EntryInput input) async {
    final data = await _api.post('/v1/entries', body: input.toJson());
    return Entry.fromJson((data as Map)['entry'] as Map<String, dynamic>);
  }

  Future<Entry> fetch(String id) async {
    final data = await _api.get('/v1/entries/$id');
    return Entry.fromJson((data as Map)['entry'] as Map<String, dynamic>);
  }

  Future<Entry> update(String id, EntryUpdate update) async {
    final data = await _api.patch('/v1/entries/$id', body: update.toJson());
    return Entry.fromJson((data as Map)['entry'] as Map<String, dynamic>);
  }

  /// Hapus jadwal (soft delete, masih bisa dikembalikan dalam 24 jam).
  Future<DeleteEntryResult> remove(String id) async {
    final data = await _api.delete('/v1/entries/$id');
    return DeleteEntryResult.fromJson(data as Map<String, dynamic>);
  }

  /// Kembalikan jadwal yang dihapus beserta seluruh riwayatnya.
  Future<RestoreResult> restore(String id) async {
    final data = await _api.post('/v1/entries/$id/restore');
    return RestoreResult.fromJson(data as Map<String, dynamic>);
  }

  /// Tandai satu periode lunas/diterima. [amount] wajib untuk mode Terbuka.
  Future<ActionResult> pay(String id, {double? amount}) async {
    final data = await _api.post(
      '/v1/entries/$id/pay',
      body: amount == null ? null : {'amount': amount},
    );
    return ActionResult.fromJson(data as Map<String, dynamic>);
  }

  /// Bayar beberapa periode sekaligus; total dibagi rata per periode.
  Future<ActionResult> multiPay(
    String id, {
    required int periods,
    required double total,
  }) async {
    final data = await _api.post(
      '/v1/entries/$id/multi-pay',
      body: {'periods': periods, 'total': total},
    );
    return ActionResult.fromJson(data as Map<String, dynamic>);
  }

  Future<ActionResult> skip(String id) async {
    final data = await _api.post('/v1/entries/$id/skip');
    return ActionResult.fromJson(data as Map<String, dynamic>);
  }

  /// Urungkan skip terakhir.
  Future<ActionResult> undoSkip(String id) async {
    final data = await _api.delete('/v1/entries/$id/skip');
    return ActionResult.fromJson(data as Map<String, dynamic>);
  }

  Future<ActionResult> stop(String id, {bool? keepOverdue}) async {
    final data = await _api.post(
      '/v1/entries/$id/stop',
      body: keepOverdue == null ? null : {'keepOverdue': keepOverdue},
    );
    return ActionResult.fromJson(data as Map<String, dynamic>);
  }

  /// Aktifkan lagi jadwal yang dihentikan. [dueDate] wajib bila sudah selesai.
  Future<ActionResult> resume(String id, {DateTime? dueDate}) async {
    final data = await _api.post(
      '/v1/entries/$id/resume',
      body: dueDate == null ? null : {'dueDate': toYmd(dueDate)},
    );
    return ActionResult.fromJson(data as Map<String, dynamic>);
  }

  /// Ganti mode pencatatan manual/otomatis.
  Future<ActionResult> setAuto(String id, Exec exec) async {
    final data = await _api.patch(
      '/v1/entries/$id/auto',
      body: {'exec': exec.wire},
    );
    return ActionResult.fromJson(data as Map<String, dynamic>);
  }

  Future<EntryHistoryResult> fetchHistory(String id) async {
    final data = await _api.get('/v1/entries/$id/history');
    return EntryHistoryResult.fromJson(data as Map<String, dynamic>);
  }
}
