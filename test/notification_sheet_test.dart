/// Perilaku sheet pengingat: kondisi kosong tetap ringkas, aksi "Bersihkan
/// semua" ada di header, dan item yang diklik dikonsumsi lalu sheet ditutup.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:schemon/controllers/notifications_controller.dart';
import 'package:schemon/models/enums.dart';
import 'package:schemon/models/notification_data.dart';
import 'package:schemon/services/dashboard_service.dart';
import 'package:schemon/views/notifications/notification_sheet.dart';

NotificationItem _item(
  String id, {
  NotificationKind kind = NotificationKind.reminder,
  String? entryId = 'e1',
}) => NotificationItem(
  id: id,
  kind: kind,
  title: 'Pengingat Schemon',
  body: 'Isi $id',
  entryId: entryId,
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
    return NotificationFeed(
      items: items.skip(offset).take(limit).toList(),
      unreadCount: unreadCount,
    );
  }

  @override
  Future<void> deleteNotification(String id) async {
    deleted.add(id);
    items = items.where((e) => e.id != id).toList();
  }

  @override
  Future<int> clearNotifications() async {
    clearCalls++;
    final count = items.length;
    items = [];
    unreadCount = 50; // nilai server tidak dipakai setelah clear lokal.
    return count;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  tearDown(Get.reset);

  Future<void> openSheet(
    WidgetTester tester,
    _StubDashboardService service, {
    VoidCallback? onOpenOverdue,
  }) async {
    Get.put<NotificationsController>(NotificationsController(service));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () => showNotificationSheet(
                  context,
                  onOpenOverdue: onOpenOverdue,
                ),
                child: const Text('Buka'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Buka'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('sheet kosong tetap ringkas dan tanpa aksi bersihkan', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    final service = _StubDashboardService();
    await openSheet(tester, service);

    expect(tester.takeException(), isNull);
    expect(find.text('Semua aman'), findsOneWidget);
    expect(find.text('Bersihkan semua'), findsNothing);
    // Jauh di bawah tinggi layar (800dp): tidak lagi full height.
    final sheetHeight = tester.getSize(find.byType(BottomSheet)).height;
    expect(sheetHeight, lessThan(320));
  });

  testWidgets('item diklik: dikonsumsi, sheet ditutup, lalu deep-link', (
    tester,
  ) async {
    final service = _StubDashboardService()
      ..items = [
        _item('n1'),
        _item('n2', kind: NotificationKind.overdueDigest, entryId: null),
      ]
      ..unreadCount = 2;
    var overdueOpened = 0;
    await openSheet(tester, service, onOpenOverdue: () => overdueOpened++);

    expect(find.text('Bersihkan semua'), findsOneWidget);
    expect(find.text('Isi n2'), findsOneWidget);

    await tester.tap(find.text('Isi n2'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(service.deleted, ['n2']);
    expect(overdueOpened, 1);
    // Sheet pengingat sudah tertutup sebelum pindah tujuan.
    expect(find.text('Pengingat'), findsNothing);
  });

  testWidgets('bersihkan semua lewat konfirmasi', (tester) async {
    final service = _StubDashboardService()
      ..items = [_item('n1')]
      ..unreadCount = 1;
    await openSheet(tester, service);

    await tester.tap(find.text('Bersihkan semua'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Bersihkan semua pengingat?'), findsOneWidget);

    await tester.tap(find.text('Bersihkan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(service.clearCalls, 1);
    expect(find.text('Semua aman'), findsOneWidget);
    expect(find.text('Bersihkan semua'), findsNothing);

    // Tunggu toast konfirmasi habis agar tidak ada timer menggantung.
    await tester.pump(const Duration(seconds: 4));
  });
}
