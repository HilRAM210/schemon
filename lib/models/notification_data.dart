/// Isi pusat pengingat (`GET /v1/notifications`).
library;

import '../utils/json_helper.dart';
import 'entry.dart';
import 'history_item.dart';

class NotificationData {
  const NotificationData({
    required this.attention,
    required this.autoDone,
    required this.unreadCount,
  });

  /// Jadwal yang perlu perhatian (terlambat, hari ini, segera).
  final List<Entry> attention;

  /// Pembayaran yang tercatat otomatis kemarin dan hari ini.
  final List<AutoDoneItem> autoDone;
  final int unreadCount;

  factory NotificationData.fromJson(Map<String, dynamic> json) {
    return NotificationData(
      attention: (json['attention'] as List)
          .map((e) => Entry.fromJson(e as Map<String, dynamic>))
          .toList(),
      autoDone: (json['autoDone'] as List)
          .map((e) => AutoDoneItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      unreadCount: asInt(json['unreadCount']),
    );
  }
}
