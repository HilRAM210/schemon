/// Layanan beranda, kalender, dan pusat pengingat.
library;

import '../models/dashboard.dart';
import '../models/notification_data.dart';
import '../models/occurrence.dart';
import '../utils/date_helper.dart';
import 'api_client.dart';

class DashboardService {
  DashboardService(this._api);

  final ApiClient _api;

  /// [window] = rentang hari kartu "Perlu disiapkan": 7, 14, atau 30.
  Future<DashboardData> fetch({int window = 14}) async {
    final data = await _api.get('/v1/dashboard', query: {'window': window});
    return DashboardData.fromJson(data as Map<String, dynamic>);
  }

  /// Kejadian kalender per tanggal. Rentang [from]..[to] maksimal 366 hari.
  Future<Map<String, List<OccurrenceItem>>> fetchCalendar(
    DateTime from,
    DateTime to,
  ) async {
    final data = await _api.get(
      '/v1/calendar',
      query: {'from': toYmd(from), 'to': toYmd(to)},
    );
    final occurrences = (data as Map)['occurrences'] as Map<String, dynamic>;
    return occurrences.map(
      (date, items) => MapEntry(
        date,
        (items as List)
            .map((e) => OccurrenceItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      ),
    );
  }

  Future<NotificationData> fetchNotifications() async {
    final data = await _api.get('/v1/notifications');
    return NotificationData.fromJson(data as Map<String, dynamic>);
  }

  /// Tandai semua pengingat sudah dibaca, mengembalikan jumlah yang diperbarui.
  Future<int> markRead() async {
    final data = await _api.patch('/v1/notifications/read');
    return ((data as Map)['updated'] as num?)?.toInt() ?? 0;
  }
}
