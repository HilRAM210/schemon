/// Layanan riwayat pembayaran global: list, edit, dan hapus/batalkan.
library;

import '../models/action_result.dart';
import '../models/history_item.dart';
import '../models/paged_result.dart';
import '../models/query_filters.dart';
import '../utils/date_helper.dart';
import 'api_client.dart';

class HistoryService {
  HistoryService(this._api);

  final ApiClient _api;

  Future<PagedResult<HistoryItem>> fetchAll(HistoryFilter filter) async {
    final data = await _api.get('/v1/history', query: filter.toQuery());
    return PagedResult.fromJson(
      data as Map<String, dynamic>,
      HistoryItem.fromJson,
    );
  }

  /// Edit catatan pembayaran (tidak mengubah jadwal yang berjalan).
  Future<HistoryActionResult> update(
    String id, {
    double? amount,
    DateTime? date,
  }) async {
    final dateValue = date == null ? null : toYmd(date);
    final data = await _api.patch(
      '/v1/history/$id',
      body: {'amount': ?amount, 'date': ?dateValue},
    );
    return HistoryActionResult.fromJson(data as Map<String, dynamic>);
  }

  /// Catatan terbaru = "Batalkan" (jadwal mundur satu periode); catatan lama
  /// hanya dihapus barisnya.
  Future<HistoryActionResult> remove(String id) async {
    final data = await _api.delete('/v1/history/$id');
    return HistoryActionResult.fromJson(data as Map<String, dynamic>);
  }
}
