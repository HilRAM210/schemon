import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:schemon/controllers/entries_controller.dart';
import 'package:schemon/models/entry.dart';
import 'package:schemon/models/history_item.dart';
import 'package:schemon/models/paged_result.dart';
import 'package:schemon/models/query_filters.dart';
import 'package:schemon/models/schedule_type.dart';
import 'package:schemon/services/dashboard_service.dart';
import 'package:schemon/services/entries_service.dart';
import 'package:schemon/services/history_service.dart';
import 'package:schemon/services/types_service.dart';

class _StubEntriesService implements EntriesService {
  int fetchCount = 0;
  List<Entry> items = [];

  @override
  Future<PagedResult<Entry>> fetchAll(EntryFilter filter) async {
    fetchCount++;
    return PagedResult(items: items, total: items.length, limit: 20, offset: 0);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StubTypesService implements TypesService {
  @override
  Future<List<ScheduleType>> fetchAll() async => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StubHistoryService implements HistoryService {
  int fetchCount = 0;

  @override
  Future<PagedResult<HistoryItem>> fetchAll(HistoryFilter filter) async {
    fetchCount++;
    return const PagedResult(items: [], total: 0, limit: 20, offset: 0);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StubDashboardService implements DashboardService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _StubEntriesService entriesService;
  late _StubHistoryService historyService;
  late EntriesController controller;

  setUp(() {
    entriesService = _StubEntriesService();
    historyService = _StubHistoryService();
    controller = EntriesController(
      entriesService,
      _StubTypesService(),
      _StubDashboardService(),
      historyService,
    );
  });

  tearDown(() => controller.onClose());

  /// Tunggu semua rantai microtask (termasuk muatan yang tidak di-await).
  Future<void> flush() => Future<void>.delayed(Duration.zero);

  group('EntriesController', () {
    test('applyQuickFilter memuat langsung tanpa jeda pencarian', () async {
      await controller.load();
      final before = entriesService.fetchCount;

      controller.applyQuickFilter('overdue');
      await flush();

      expect(entriesService.fetchCount, before + 1);
      expect(controller.status.value, 'overdue');
      expect(controller.listEpoch.value, 1);
    });

    test('pencarian di-debounce dan hanya memuat sekali', () async {
      await controller.load();
      final before = entriesService.fetchCount;

      controller.setSearch('mo');
      controller.setSearch('mot');
      await flush();
      expect(entriesService.fetchCount, before);

      await Future<void>.delayed(const Duration(milliseconds: 350));
      await flush();
      expect(entriesService.fetchCount, before + 1);
    });

    test('dataStale menandai data yang belum sesuai filter', () async {
      expect(controller.dataStale, isTrue);
      await controller.load();
      expect(controller.dataStale, isFalse);

      controller.status.value = 'overdue';
      expect(controller.dataStale, isTrue);
      await controller.load();
      expect(controller.dataStale, isFalse);
    });

    test('listEpoch hanya naik untuk pergantian yang dianimasikan', () async {
      await controller.load(animate: true);
      expect(controller.listEpoch.value, 1);

      // Tarik-refresh tidak perlu animasi gantian.
      await controller.load();
      expect(controller.listEpoch.value, 1);

      controller.applyQuickFilter('stopped');
      await flush();
      expect(controller.listEpoch.value, 2);
    });

    test('filter "Selesai" memakai sumber riwayat', () async {
      await controller.load();
      expect(historyService.fetchCount, 0);

      controller.applyQuickFilter('done');
      await flush();

      expect(controller.isHistory, isTrue);
      expect(historyService.fetchCount, 1);
      expect(entriesService.fetchCount, 1);
    });

    test('clearFilters mengembalikan semua filter ke awal', () async {
      controller.status.value = 'done';
      controller.direction.value = 'in';
      controller.sort.value = 'amount';
      controller.selectedTypeIds.assignAll(['t1']);
      controller.setSearch('motor');

      controller.clearFilters();
      await flush();

      expect(controller.status.value, 'all');
      expect(controller.direction.value, 'all');
      expect(controller.sort.value, 'due');
      expect(controller.selectedTypeIds, isEmpty);
      expect(controller.hasQuery.value, isFalse);
      expect(controller.isFiltered, isFalse);
      expect(controller.search, isEmpty);
    });
  });
}
