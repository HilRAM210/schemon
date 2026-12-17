/// Regresi kalender Beranda: hasil muat yang tiba setelah frame pertama
/// (ada jeda jaringan) harus memicu rebuild — skeleton hilang dan dot muncul.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:schemon/controllers/calendar_controller.dart';
import 'package:schemon/controllers/entries_controller.dart';
import 'package:schemon/models/entry.dart';
import 'package:schemon/models/enums.dart';
import 'package:schemon/models/occurrence.dart';
import 'package:schemon/models/paged_result.dart';
import 'package:schemon/models/query_filters.dart';
import 'package:schemon/models/schedule_type.dart';
import 'package:schemon/services/dashboard_service.dart';
import 'package:schemon/services/entries_service.dart';
import 'package:schemon/services/history_service.dart';
import 'package:schemon/services/types_service.dart';
import 'package:schemon/utils/date_helper.dart';
import 'package:schemon/views/dashboard/calendar_card.dart';
import 'package:schemon/views/widgets/skeleton.dart';

class _DelayedCalendarService implements DashboardService {
  _DelayedCalendarService({required this.empty});

  final bool empty;

  @override
  Future<Map<String, List<OccurrenceItem>>> fetchCalendar(
    DateTime from,
    DateTime to,
  ) async {
    // Jeda jaringan: respons tiba setelah frame pertama tampil.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (empty) return {};
    return {
      toYmd(dateOnly(DateTime.now())): const [
        OccurrenceItem(
          entryId: 'e1',
          entryName: 'Listrik PLN',
          typeId: 't1',
          typeName: 'Tagihan',
          direction: Direction.expense,
          kind: OccurrenceKind.today,
          amount: 350000,
          currency: Currency.idr,
          historyId: null,
        ),
      ],
    };
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StubEntriesService implements EntriesService {
  @override
  Future<PagedResult<Entry>> fetchAll(EntryFilter filter) async =>
      const PagedResult(items: [], total: 0, limit: 20, offset: 0);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StubTypesService implements TypesService {
  @override
  Future<List<ScheduleType>> fetchAll() async => [];

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StubHistoryService implements HistoryService {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  tearDown(Get.reset);

  Future<void> pumpCard(WidgetTester tester, bool empty) async {
    Get.put<EntriesController>(
      EntriesController(
        _StubEntriesService(),
        _StubTypesService(),
        _StubHistoryService(),
      ),
    );
    Get.put<CalendarController>(
      CalendarController(_DelayedCalendarService(empty: empty)),
    );
    await tester.pumpWidget(
      const GetMaterialApp(home: Scaffold(body: CalendarCard())),
    );
  }

  testWidgets('skeleton hilang dan agenda terisi setelah respons tiba', (
    tester,
  ) async {
    await pumpCard(tester, false);

    // Respons belum tiba: skeleton tampil.
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(Skeleton), findsOneWidget);

    // Respons tiba -> Obx harus rebuild: skeleton hilang, agenda muncul.
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(find.byType(Skeleton), findsNothing);
    expect(find.text('Listrik PLN'), findsOneWidget);
  });

  testWidgets('respons kosong menampilkan "Tidak ada jadwal."', (tester) async {
    await pumpCard(tester, true);

    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();

    expect(find.byType(Skeleton), findsNothing);
    expect(find.text('Tidak ada jadwal.'), findsOneWidget);
  });
}
