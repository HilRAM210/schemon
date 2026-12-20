/// Uji render kartu jadwal: animasi masuk tidak boleh menyembunyikan kartu,
/// termasuk saat animasi dimulai saat tab sedang tidak aktif (ticker mati),
/// dan border kiri status Terlambat tidak boleh merusak render konten.
library;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schemon/models/entry.dart';
import 'package:schemon/views/widgets/entry_card.dart';

final Map<String, dynamic> _baseJson = {
  'id': 'e1',
  'typeId': 't1',
  'name': 'Tagihan Listrik',
  'amount': 1250000,
  'currency': 'IDR',
  'mode': 'fixed',
  'exec': 'manual',
  'direction': 'out',
  'dueDate': '2026-12-20',
  'repeat': true,
  'unit': 'month',
  'every': 1,
  'anchorDay': 20,
  'tenorTotal': null,
  'paidCount': 0,
  'completed': false,
  'stopped': null,
  'rem': [3, 1, 0],
  'notes': null,
  'autoFrom': '2026-12-16',
  'autoSkip': null,
  'status': 'upcoming',
  'openAmount': false,
  'createdAt': '2026-12-16',
  'updatedAt': '2026-12-16',
  'type': {
    'id': 't1',
    'name': 'Tagihan',
    'icon': 'receipt-text',
    'color': 'teal',
    'direction': 'out',
  },
};

Entry _entry({String name = 'Tagihan Listrik', String status = 'upcoming'}) =>
    Entry.fromJson({..._baseJson, 'name': name, 'status': status});

double _fadeValue(WidgetTester tester) {
  // FadeUp memakai CurvedAnimation; AnimatedOpacity di dalam kartu juga
  // membangun FadeTransition, jadi ambil yang milik animasi masuk saja.
  final fades = tester
      .widgetList<FadeTransition>(
        find.descendant(
          of: find.byType(EntryCard),
          matching: find.byType(FadeTransition),
        ),
      )
      .where((f) => f.opacity is CurvedAnimation);
  return (fades.single.opacity as CurvedAnimation).value;
}

Future<void> _pumpSettled(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 900));
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('kartu tampil setelah animasi masuk selesai', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: EntryCard(entry: _entry(), index: 0)),
      ),
    );
    await _pumpSettled(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('Tagihan Listrik'), findsOneWidget);
    expect(_fadeValue(tester), 1.0);
  });

  testWidgets('kartu terlambat: konten tetap render dengan border kiri', (
    tester,
  ) async {
    // Konfigurasi persis kartu yang blank di laporan bug: status overdue di
    // grup tanggal (chip disembunyikan, tanggal tampil).
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EntryCard(
            entry: _entry(status: 'overdue'),
            index: 0,
            hideChip: true,
          ),
        ),
      ),
    );
    await _pumpSettled(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('Tagihan Listrik'), findsOneWidget);
    expect(_fadeValue(tester), 1.0);
  });

  testWidgets('kartu terlambat: tanggal utuh di layar sempit dan teks besar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.3)),
          child: child!,
        ),
        home: Scaffold(
          body: EntryCard(
            entry: _entry(status: 'overdue'),
            index: 0,
            hideChip: true,
          ),
        ),
      ),
    );
    await _pumpSettled(tester);

    expect(tester.takeException(), isNull);
    final meta = find.byWidgetPredicate(
      (w) => w is RichText && w.text.toPlainText().contains('20 Des'),
    );
    expect(meta, findsOneWidget);
    // Kolom kanan dibatasi 40% sehingga baris meta tetap punya ruang layak
    // (bukan tersisa ~8px seperti saat kolom kanan merebut hampir semua).
    final paragraph = tester.renderObject<RenderParagraph>(meta);
    expect(paragraph.size.width, greaterThan(100));
    // Tanggal jadi span pertama; ellipsis hanya boleh memakan tipe/label
    // sesudahnya.
    final rich = tester.widget<RichText>(meta);
    final spans = (rich.text as TextSpan).children!;
    expect(spans.first.toPlainText(), contains('20 Des'));
  });

  testWidgets('kartu tetap tampil walau animasi dimulai saat ticker tab mati', (
    tester,
  ) async {
    Widget frame({required bool enabled}) => MaterialApp(
      home: Scaffold(
        body: TickerMode(
          enabled: enabled,
          child: EntryCard(entry: _entry(), index: 3),
        ),
      ),
    );

    // Kartu dibangun saat tab lain sedang aktif (ticker mati), seperti
    // IndexedStack di shell.
    await tester.pumpWidget(frame(enabled: false));
    await tester.pump(const Duration(milliseconds: 900));

    // Pengguna berpindah tab: ticker hidup lagi.
    await tester.pumpWidget(frame(enabled: true));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('Tagihan Listrik'), findsOneWidget);
    expect(_fadeValue(tester), 1.0);
  });
}
