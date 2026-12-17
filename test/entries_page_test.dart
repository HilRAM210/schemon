/// Harness render halaman Jadwal dengan service stub: memastikan kartu benar-
/// benar tampil (bukan hanya "ada" tapi tersembunyi animasi masuk).
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:schemon/controllers/entries_controller.dart';
import 'package:schemon/models/entry.dart';
import 'package:schemon/models/paged_result.dart';
import 'package:schemon/models/query_filters.dart';
import 'package:schemon/models/schedule_type.dart';
import 'package:schemon/services/dashboard_service.dart';
import 'package:schemon/services/entries_service.dart';
import 'package:schemon/services/history_service.dart';
import 'package:schemon/services/types_service.dart';
import 'package:schemon/views/entries/entries_page.dart';
import 'package:schemon/views/widgets/entry_card.dart';

Entry _entry(String name) => Entry.fromJson({
  'id': name,
  'typeId': 't1',
  'name': name,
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
});

class _StubEntries implements EntriesService {
  _StubEntries(this.items);

  final List<Entry> items;

  @override
  Future<PagedResult<Entry>> fetchAll(EntryFilter filter) async =>
      PagedResult(items: items, total: items.length, limit: 20, offset: 0);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StubTypes implements TypesService {
  @override
  Future<List<ScheduleType>> fetchAll() async => [];

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StubDashboard implements DashboardService {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StubHistory implements HistoryService {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  tearDown(Get.reset);

  testWidgets('kartu jadwal tampil di halaman Jadwal', (tester) async {
    Get.put<EntriesController>(
      EntriesController(
        _StubEntries([_entry('Tagihan Listrik'), _entry('Netflix')]),
        _StubTypes(),
        _StubDashboard(),
        _StubHistory(),
      ),
    );

    await tester.pumpWidget(
      const GetMaterialApp(home: Scaffold(body: EntriesPage())),
    );
    // Beri waktu load() selesai dan animasi masuk kartu berjalan penuh.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('Tagihan Listrik'), findsOneWidget);
    expect(find.text('Netflix'), findsOneWidget);

    // Pastikan animasi masuk benar-benar selesai (kartu tidak tersembunyi).
    final fades = tester
        .widgetList<FadeTransition>(
          find.descendant(
            of: find.byType(EntryCard),
            matching: find.byType(FadeTransition),
          ),
        )
        .where((f) => f.opacity is CurvedAnimation);
    expect(fades, isNotEmpty);
    for (final fade in fades) {
      expect((fade.opacity as CurvedAnimation).value, 1.0);
    }
  });
}
