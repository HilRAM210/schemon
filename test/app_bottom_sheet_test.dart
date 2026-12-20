/// Bottom sheet harus menghindari navigation bar sistem di bagian bawah.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schemon/views/widgets/app_bottom_sheet.dart';

void main() {
  testWidgets('footer sheet berada di atas safe area bawah', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) {
          final media = MediaQuery.of(context);
          return MediaQuery(
            data: media.copyWith(
              padding: const EdgeInsets.only(bottom: 48),
              viewPadding: const EdgeInsets.only(bottom: 48),
            ),
            child: child!,
          );
        },
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showAppBottomSheet<void>(
                context: context,
                title: 'Judul',
                footer: const Text('Footer'),
                builder: (_) => const Text('Isi'),
              ),
              child: const Text('Buka'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();

    final screenHeight =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    final footerBottom = tester.getBottomLeft(find.text('Footer')).dy;
    // Footer harus berhenti sebelum area navigation bar (48 dp di bawah).
    expect(footerBottom, lessThanOrEqualTo(screenHeight - 48));
    expect(find.text('Isi'), findsOneWidget);
  });

  testWidgets('sheet tidak menembus header saat keyboard terbuka', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) {
          final media = MediaQuery.of(context);
          return MediaQuery(
            data: media.copyWith(
              padding: const EdgeInsets.only(top: 24, bottom: 48),
              viewPadding: const EdgeInsets.only(top: 24, bottom: 48),
              viewInsets: const EdgeInsets.only(bottom: 300),
            ),
            child: child!,
          );
        },
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showAppBottomSheet<void>(
                context: context,
                title: 'Judul',
                footer: const Text('Footer'),
                builder: (_) => ListView(
                  shrinkWrap: true,
                  children: [for (var i = 0; i < 30; i++) Text('Isi $i')],
                ),
              ),
              child: const Text('Buka'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();

    // Dengan keyboard 300dp, ruang di atas keyboard 500dp; sheet dibatasi dan
    // harus mulai di bawah status bar + header (24 + 60), bukan di y=0.
    final titleTop = tester.getTopLeft(find.text('Judul')).dy;
    expect(titleTop, greaterThanOrEqualTo(24 + 60));
    expect(find.text('Footer'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
