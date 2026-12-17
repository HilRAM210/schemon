/// Antrian pengingat in-app (`GET /v1/notifications`): ada di daftar berarti
/// belum diklik, diklik berarti langsung hilang (dikonsumsi).
library;

import '../utils/date_helper.dart';
import '../utils/json_helper.dart';
import 'enums.dart';

/// Satu item antrian pengingat.
class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.entryId,
    required this.forPeriod,
    required this.createdAt,
  });

  final String id;
  final NotificationKind kind;
  final String title;
  final String body;

  /// Target deep-link ke detail jadwal; `null` untuk ringkasan lintas jadwal
  /// (`overdue_digest`).
  final String? entryId;

  /// Periode jadwal yang dimaksud pengingat.
  final DateTime forPeriod;
  final DateTime createdAt;

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    return NotificationItem(
      id: asString(json['id']),
      kind: NotificationKind.fromWire(json['kind'] as String?),
      title: asString(json['title']),
      body: asString(json['body']),
      entryId: json['entryId'] == null ? null : asString(json['entryId']),
      forPeriod: fromYmd(asString(json['forPeriod'])),
      createdAt: asDate(json['createdAt']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind.wire,
    'title': title,
    'body': body,
    'entryId': entryId,
    'forPeriod': toYmd(forPeriod),
    'createdAt': createdAt.toIso8601String(),
  };
}

/// Isi antrian pengingat beserta jumlah yang belum diklik (badge).
class NotificationFeed {
  const NotificationFeed({required this.items, required this.unreadCount});

  final List<NotificationItem> items;
  final int unreadCount;

  factory NotificationFeed.fromJson(Map<String, dynamic> json) {
    return NotificationFeed(
      items: (json['items'] as List? ?? const [])
          .map((e) => NotificationItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      unreadCount: asInt(json['unreadCount']),
    );
  }

  Map<String, dynamic> toJson() => {
    'items': items.map((e) => e.toJson()).toList(),
    'unreadCount': unreadCount,
  };
}
