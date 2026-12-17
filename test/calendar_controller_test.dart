/// Perilaku kalender Beranda: rentang seminggu / sebulan, navigasi, dan
/// pemilihan tanggal tanpa memuat ulang rentang yang sama.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:schemon/controllers/calendar_controller.dart';
import 'package:schemon/models/enums.dart';
import 'package:schemon/models/occurrence.dart';
import 'package:schemon/services/dashboard_service.dart';

class _StubDashboardService implements DashboardService {
  final calls = <(String, String)>[];
  Map<String, List<OccurrenceItem>> result = {};

  @override
  Future<Map<String, List<OccurrenceItem>>> fetchCalendar(
    DateTime from,
    DateTime to,
  ) async {
    calls.add((
      '${from.year}-${from.month}-${from.day}',
      '${to.year}-${to.month}-${to.day}',
    ));
    return result;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  late _StubDashboardService service;
  late CalendarController controller;

  setUp(() {
    service = _StubDashboardService();
    controller = CalendarController(service);
    // Kamis, 17 Desember 2026.
    controller.selected.value = DateTime(2026, 12, 17);
  });

  tearDown(() => controller.onClose());

  test('rentang awal adalah minggu berjalan Senin sampai Minggu', () async {
    await controller.load();

    expect(service.calls.single, ('2026-12-14', '2026-12-20'));
  });

  test('buka sebulan memuat grid penuh bulan dan menutup kembali', () async {
    await controller.load();
    controller.toggleExpanded();
    await Future<void>.delayed(Duration.zero);

    expect(controller.expanded.value, isTrue);
    expect(service.calls.last, ('2026-11-30', '2027-1-3'));

    controller.toggleExpanded();
    await Future<void>.delayed(Duration.zero);
    expect(service.calls.last, ('2026-12-14', '2026-12-20'));
  });

  test('pilih tanggal di rentang yang sama tidak memuat ulang', () async {
    await controller.load();
    controller.select(DateTime(2026, 12, 19));
    await Future<void>.delayed(Duration.zero);

    expect(service.calls, hasLength(1));
    expect(controller.selected.value, DateTime(2026, 12, 19));
  });

  test('geser minggu memindahkan tanggal terpilih 7 hari', () async {
    await controller.load();
    controller.nav(1);
    await Future<void>.delayed(Duration.zero);

    expect(controller.selected.value, DateTime(2026, 12, 24));
    expect(service.calls.last, ('2026-12-21', '2026-12-27'));
  });

  test('geser bulan memindahkan tampilan ke awal bulan berikutnya', () async {
    controller.select(DateTime(2026, 12, 1));
    await Future<void>.delayed(Duration.zero);
    controller.toggleExpanded();
    await Future<void>.delayed(Duration.zero);

    controller.nav(1);
    await Future<void>.delayed(Duration.zero);

    expect(controller.selected.value, DateTime(2027, 1, 1));
    expect(service.calls.last, ('2026-12-28', '2027-1-31'));
  });

  test('kejadian dibaca per tanggal terpilih', () async {
    service.result = {
      '2026-12-17': const [
        OccurrenceItem(
          entryId: 'e1',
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
    await controller.load();

    expect(controller.on(DateTime(2026, 12, 17)), hasLength(1));
    expect(controller.on(DateTime(2026, 12, 18)), isEmpty);
  });
}
