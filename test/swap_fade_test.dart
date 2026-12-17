/// SwapFade: fade hanya saat jenis konten (tag) berganti; ganti isi di tag
/// yang sama langsung tampil tanpa fase kosong.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schemon/views/widgets/swap_fade.dart';

double _opacity(WidgetTester tester) => tester
    .widget<FadeTransition>(
      find.descendant(
        of: find.byType(SwapFade),
        matching: find.byType(FadeTransition),
      ),
    )
    .opacity
    .value;

void main() {
  testWidgets('ganti isi di tag sama langsung tampil tanpa fade', (
    tester,
  ) async {
    final state = ValueNotifier((tag: 'list', text: 'A'));
    addTearDown(state.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ValueListenableBuilder(
          valueListenable: state,
          builder: (context, value, child) =>
              SwapFade(tag: value.tag, child: Text(value.text)),
        ),
      ),
    );
    expect(find.text('A'), findsOneWidget);
    expect(_opacity(tester), 1.0);

    state.value = (tag: 'list', text: 'B');
    await tester.pump();

    expect(find.text('B'), findsOneWidget);
    expect(find.text('A'), findsNothing);
    expect(_opacity(tester), 1.0);
  });

  testWidgets('ganti tag memudarkan konten lama lalu memunculkan yang baru', (
    tester,
  ) async {
    final state = ValueNotifier((tag: 'list', text: 'A'));
    addTearDown(state.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ValueListenableBuilder(
          valueListenable: state,
          builder: (context, value, child) =>
              SwapFade(tag: value.tag, child: Text(value.text)),
        ),
      ),
    );

    state.value = (tag: 'loading', text: 'Memuat');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    // Fase fade-out: konten lama masih tampil, belum berganti.
    expect(find.text('A'), findsOneWidget);
    expect(find.text('Memuat'), findsNothing);
    expect(_opacity(tester), lessThan(1.0));

    // Fade-out selesai -> konten baru menggantikan lalu fade-in.
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pump();
    expect(find.text('Memuat'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 200));
    expect(_opacity(tester), 1.0);
  });
}
