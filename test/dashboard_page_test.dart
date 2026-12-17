/// Harness render Beranda: memastikan kartu "Perlu disiapkan" dan kalender
/// tampil utuh tanpa exception layout di layar ponsel.
///
/// Catatan: chip "Terlambat" memakai PulseDot yang berdenyut terus, jadi test
/// memakai pump berbatas waktu alih-alih pumpAndSettle.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:schemon/controllers/auth_controller.dart';
import 'package:schemon/controllers/calendar_controller.dart';
import 'package:schemon/controllers/dashboard_controller.dart';
import 'package:schemon/controllers/entries_controller.dart';
import 'package:schemon/models/dashboard.dart';
import 'package:schemon/models/entry.dart';
import 'package:schemon/models/enums.dart';
import 'package:schemon/models/occurrence.dart';
import 'package:schemon/models/paged_result.dart';
import 'package:schemon/models/query_filters.dart';
import 'package:schemon/models/schedule_type.dart';
import 'package:schemon/services/api_client.dart';
import 'package:schemon/services/auth_service.dart';
import 'package:schemon/services/dashboard_service.dart';
import 'package:schemon/services/entries_service.dart';
import 'package:schemon/services/history_service.dart';
import 'package:schemon/services/token_storage.dart';
import 'package:schemon/services/types_service.dart';
import 'package:schemon/services/user_service.dart';
import 'package:schemon/utils/date_helper.dart';
import 'package:schemon/views/dashboard/dashboard_page.dart';
import 'package:schemon/views/widgets/dashboard_entry_card.dart';

Entry _entry(String name) => Entry.fromJson({
  'id': name,
  'typeId': 't1',
  'name': name,
  'amount': 350000,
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

DashboardData _data() => DashboardData(
  window: 14,
  totals: const DashboardTotals(
    out: 2500000,
    inn: 8500000,
    nOut: 4,
    nIn: 1,
    od: 1,
    usd: true,
  ),
  month: const DashboardMonth(out: 1200000, inn: 8500000),
  attentionCount: 1,
  attention: [_entry('Listrik PLN')],
  upcoming: [_entry('Listrik PLN')],
  autoDone: const [],
);

class _StubDashboardService implements DashboardService {
  @override
  Future<DashboardData> fetch({int window = 14}) async => _data();

  @override
  Future<Map<String, List<OccurrenceItem>>> fetchCalendar(
    DateTime from,
    DateTime to,
  ) async {
    return {
      toYmd(dateOnly(DateTime.now())): const [
        OccurrenceItem(
          entryId: 'Listrik PLN',
          entryName: 'Listrik PLN',
          typeId: 't1',
          typeName: 'Tagihan',
          direction: Direction.expense,
          kind: OccurrenceKind.overdue,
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

class _StubAuthService implements AuthService {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StubTokenStorage implements TokenStorage {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StubApiClient implements ApiClient {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StubUserService implements UserService {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  tearDown(Get.reset);

  testWidgets('kartu Perlu disiapkan dan kalender tampil di Beranda', (
    tester,
  ) async {
    // Ukuran ponsel 360dp: segmen rentang dan kalender harus tetap muat.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    Get.put<DashboardController>(DashboardController(_StubDashboardService()));
    Get.put<CalendarController>(CalendarController(_StubDashboardService()));
    Get.put<EntriesController>(
      EntriesController(
        _StubEntriesService(),
        _StubTypesService(),
        _StubHistoryService(),
      ),
    );
    Get.put<AuthController>(
      AuthController(
        _StubAuthService(),
        _StubTokenStorage(),
        _StubApiClient(),
        _StubUserService(),
      ),
    );

    await tester.pumpWidget(
      GetMaterialApp(
        home: Scaffold(body: DashboardPage(onOpenSchedules: (_, _) {})),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(tester.takeException(), isNull);
    expect(find.text('Perlu disiapkan'), findsOneWidget);
    expect(find.text('14 hari'), findsOneWidget);
    expect(find.text('Lihat sebulan'), findsOneWidget);
    expect(find.textContaining('Hari ini, '), findsOneWidget);

    // Buka grid sebulan: tombol berganti jadi "Ringkas" tanpa error layout.
    await tester.tap(find.text('Lihat sebulan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    expect(find.text('Ringkas'), findsOneWidget);

    // Daftar Jadwal Terdekat ada di bawah kalender (ListView dimuat malas).
    await tester.dragUntilVisible(
      find.text('Jadwal Terdekat'),
      find.byType(ListView).first,
      const Offset(0, -150),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Jadwal Terdekat'), findsOneWidget);

    // Kartu khusus Beranda menampilkan tanggal jatuh tempo utuh tanpa
    // terpotong ellipsis.
    await tester.drag(find.byType(ListView).first, const Offset(0, -300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    expect(find.byType(DashboardEntryCard), findsOneWidget);
    expect(
      find.textContaining(formatDayDate(DateTime(2026, 12, 20))),
      findsOneWidget,
    );
  });
}
