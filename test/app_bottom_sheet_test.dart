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
}
