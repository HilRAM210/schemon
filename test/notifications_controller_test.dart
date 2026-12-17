/// Perilaku antrian pengingat: pemuatan, penanda halaman berikutnya,
/// konsumsi saat diklik, dan hapus semua.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:schemon/controllers/notifications_controller.dart';
import 'package:schemon/models/enums.dart';
import 'package:schemon/models/notification_data.dart';
import 'package:schemon/services/dashboard_service.dart';

NotificationItem _item(String id) => NotificationItem(
  id: id,
  kind: NotificationKind.reminder,
  title: 'Pengingat Schemon',
  body: 'Isi $id',
  entryId: 'e1',
  forPeriod: DateTime(2026, 12, 17),
  createdAt: DateTime(2026, 12, 17, 7),
);

class _StubDashboardService implements DashboardService {
  List<NotificationItem> items = [];
  int unreadCount = 0;
  final deleted = <String>[];
  int clearCalls = 0;

  @override
  Future<NotificationFeed> fetchNotifications({
    int limit = 50,
    int offset = 0,
  }) async {
    final page = items.skip(offset).take(limit).toList();
    return NotificationFeed(items: page, unreadCount: unreadCount);
  }

  @override
  Future<void> deleteNotification(String id) async {
    deleted.add(id);
  }

  @override
  Future<int> clearNotifications() async {
    clearCalls++;
    return items.length;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  late _StubDashboardService service;
  late NotificationsController controller;

  setUp(() {
    service = _StubDashboardService();
    controller = NotificationsController(service);
  });

  tearDown(() => controller.onClose());

  test('memuat antrian dan badge dari server', () async {
    service.items = [_item('n1'), _item('n2')];
    service.unreadCount = 2;

    await controller.load();

    expect(controller.items, hasLength(2));
    expect(controller.unreadCount.value, 2);
    expect(controller.hasMore, isFalse);
  });

  test('halaman penuh menandai masih ada halaman berikutnya', () async {
    service.items = [
      for (var i = 0; i < NotificationsController.pageSize; i++) _item('n$i'),
    ];

    await controller.load();

    expect(controller.hasMore, isTrue);
  });

  test('consume menghapus item dari antrian dan mengurangi badge', () async {
    service.items = [_item('n1'), _item('n2')];
    service.unreadCount = 2;
    await controller.load();

    await controller.consume(controller.items.first);

    expect(service.deleted, ['n1']);
    expect(controller.items.map((e) => e.id), ['n2']);
    expect(controller.unreadCount.value, 1);
  });

  test('clearAll mengosongkan antrian dan badge', () async {
    service.items = [_item('n1')];
    service.unreadCount = 1;
    await controller.load();

    await controller.clearAll();

    expect(service.clearCalls, 1);
    expect(controller.items, isEmpty);
    expect(controller.unreadCount.value, 0);
    expect(controller.hasMore, isFalse);
  });
}
