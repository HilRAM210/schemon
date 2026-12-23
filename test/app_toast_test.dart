/// Toast: auto-dismiss, swipe ke bawah untuk menutup, snap-balik saat drag
/// kecil, dan tombol aksi tetap bekerja tanpa ketutup tap body.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:schemon/views/widgets/app_toast.dart';

void main() {
  tearDown(Get.reset);

  Future<void> openToast(
    WidgetTester tester, {
    String message = 'Pesan uji',
    String? actionLabel,
    VoidCallback? onAction,
    bool long = false,
  }) async {
    await tester.pumpWidget(
      GetMaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showAppToast(
                context,
                message,
                actionLabel: actionLabel,
                onAction: onAction,
                long: long,
              ),
              child: const Text('Buka'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Buka'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text(message), findsOneWidget);
  }

  testWidgets('swipe ke bawah menutup toast tanpa jeda awal dan tanpa aksi', (
    tester,
  ) async {
    var actionCalls = 0;
    await openToast(
      tester,
      actionLabel: 'Urungkan',
      onAction: () => actionCalls++,
    );

    await tester.drag(find.text('Pesan uji'), const Offset(0, 60));
    final releaseY = tester.getTopLeft(find.text('Pesan uji')).dy;

    // Beberapa saat setelah dilepas toast harus sudah bergerak turun, bukan
    // diam dulu karena kurva dibalik.
    await tester.pump(const Duration(milliseconds: 40));
    final movingY = tester.getTopLeft(find.text('Pesan uji')).dy;
    expect(movingY, greaterThan(releaseY + 4));

    await tester.pump(const Duration(milliseconds: 220));
    expect(find.text('Pesan uji'), findsNothing);
    expect(actionCalls, 0);
  });

  testWidgets('drag kecil tidak menutup lalu snap-balik', (tester) async {
    await openToast(tester);

    await tester.drag(find.text('Pesan uji'), const Offset(0, 8));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Pesan uji'), findsOneWidget);

    // Habiskan timer auto-dismiss setelah snap-balik.
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Pesan uji'), findsNothing);
  });

  testWidgets('tombol aksi tetap menjalankan Urungkan dan menutup toast', (
    tester,
  ) async {
    var actionCalls = 0;
    await openToast(
      tester,
      actionLabel: 'Urungkan',
      onAction: () => actionCalls++,
    );

    // Tap body tidak menutup toast (hanya swipe ke bawah).
    await tester.tap(find.text('Pesan uji'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Pesan uji'), findsOneWidget);
    expect(actionCalls, 0);

    await tester.tap(find.text('Urungkan'));
    await tester.pump();
    expect(actionCalls, 1);
    expect(find.text('Pesan uji'), findsNothing);
  });

  testWidgets('auto-dismiss setelah durasi', (tester) async {
    await openToast(tester, long: true);

    await tester.pump(const Duration(seconds: 6));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Pesan uji'), findsNothing);
  });
}
