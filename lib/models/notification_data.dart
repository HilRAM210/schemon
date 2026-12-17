/// Feed pengingat in-app (`GET /v1/notifications`), terbaru dulu.
library;

import '../utils/date_helper.dart';
import '../utils/json_helper.dart';
import 'enums.dart';

/// Satu item feed pengingat.
class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.entryId,
    required this.forPeriod,
    required this.readAt,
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
  final DateTime? readAt;
  final DateTime createdAt;

  bool get isUnread => readAt == null;

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    return NotificationItem(
      id: asString(json['id']),
      kind: NotificationKind.fromWire(json['kind'] as String?),
      title: asString(json['title']),
      body: asString(json['body']),
      entryId: json['entryId'] == null ? null : asString(json['entryId']),
      forPeriod: fromYmd(asString(json['forPeriod'])),
      readAt: asDateOrNull(json['readAt']),
      createdAt: asDate(json['createdAt']),
    );
  }

  NotificationItem copyWith({DateTime? readAt}) {
    return NotificationItem(
      id: id,
      kind: kind,
      title: title,
      body: body,
      entryId: entryId,
      forPeriod: forPeriod,
      readAt: readAt ?? this.readAt,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind.wire,
    'title': title,
    'body': body,
    'entryId': entryId,
    'forPeriod': toYmd(forPeriod),
    'readAt': readAt?.toIso8601String(),
    'createdAt': createdAt.toIso8601String(),
  };
}

/// Isi feed pengingat beserta badge belum dibaca.
class NotificationFeed {
  const NotificationFeed({
    required this.items,
    required this.unreadCount,
    required this.total,
  });

  final List<NotificationItem> items;
  final int unreadCount;
  final int total;

  factory NotificationFeed.fromJson(Map<String, dynamic> json) {
    return NotificationFeed(
      items: (json['items'] as List? ?? const [])
          .map((e) => NotificationItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      unreadCount: asInt(json['unreadCount']),
      total: asInt(json['total']),
    );
  }

  Map<String, dynamic> toJson() => {
    'items': items.map((e) => e.toJson()).toList(),
    'unreadCount': unreadCount,
    'total': total,
  };
}
