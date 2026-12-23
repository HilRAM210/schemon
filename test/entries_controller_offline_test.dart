/// EntriesController + repository: list, pagination, filter, pencarian, dan
/// riwayat tetap jalan dari snapshot saat seluruh request gagal jaringan.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:schemon/controllers/entries_controller.dart';
import 'package:schemon/controllers/types_controller.dart';
import 'package:schemon/models/api_error.dart';
import 'package:schemon/models/entry.dart';
import 'package:schemon/models/history_item.dart';
import 'package:schemon/models/paged_result.dart';
import 'package:schemon/models/query_filters.dart';
import 'package:schemon/models/schedule_type.dart';
import 'package:schemon/repositories/entries_repository.dart';
import 'package:schemon/repositories/types_repository.dart';
import 'package:schemon/services/entries_service.dart';
import 'package:schemon/services/history_service.dart';
import 'package:schemon/services/local_query_engine.dart';
import 'package:schemon/services/types_service.dart';
import 'package:schemon/utils/date_helper.dart';

import 'support/offline_fixtures.dart';

const _network = ApiException(
  code: 'NETWORK_ERROR',
  message: 'Tidak ada koneksi. Coba lagi setelah tersambung.',
);

class _OfflineEntriesService implements EntriesService {
  @override
  Future<PagedResult<Entry>> fetchAll(EntryFilter filter) async =>
      throw _network;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _OfflineHistoryService implements HistoryService {
  @override
  Future<PagedResult<HistoryItem>> fetchAll(HistoryFilter filter) async =>
      throw _network;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _OfflineTypesService implements TypesService {
  @override
  Future<List<ScheduleType>> fetchAll() async => throw _network;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  tearDown(Get.reset);

  test('offline: pagination, filter, search, count, dan riwayat', () async {
    final today = LocalQueryEngine.todayInTz('Asia/Jakarta');
    final base = fromYmd(today);
    String day(int delta) => toYmd(base.add(Duration(days: delta)));

    final store = MemoryOfflineStore();
    store.seed('types', [typeJson(id: 't1', name: 'Tagihan')]);
    store.seed('entries', [
      for (var i = 0; i < 21; i++)
        entryJson(
          id: 'e$i',
          name: 'Listrik $i',
          dueDate: day(-i - 1), // semua overdue
        ),
      entryJson(
        id: 'e-future',
        name: 'Netflix',
        typeId: 't2',
        typeName: 'Langganan',
        dueDate: day(2),
      ),
      entryJson(
        id: 'e-stop',
        name: 'Motor',
        dueDate: day(-30),
        completed: true,
        stopped: day(-29),
      ),
    ]);
    store.seed('history', [
      historyJson(id: 'h1', entryId: 'e0', entryName: 'Listrik 0', date: today),
      historyJson(
        id: 'h2',
        entryId: 'e1',
        entryName: 'Listrik 1',
        date: day(-1),
      ),
    ]);

    final entriesService = _OfflineEntriesService();
    final historyService = _OfflineHistoryService();
    final typesService = _OfflineTypesService();
    final repo = EntriesRepository(
      entriesService: entriesService,
      historyService: historyService,
      offlineStore: store,
      timezone: () => 'Asia/Jakarta',
      usdRate: () => 16000,
    );
    final typesRepo = TypesRepository(
      typesService: typesService,
      offlineStore: store,
    );
    final controller = EntriesController(
      entriesService,
      typesService,
      historyService,
      repository: repo,
      typesRepository: typesRepo,
    );

    await controller.load();
    expect(controller.errorMessage.value, isNull);
    expect(controller.types.map((t) => t.id), ['t1']);
    expect(controller.entries.length, 20);
    expect(controller.total.value, 22); // 21 overdue + 1 future
    expect(controller.hasMore.value, isTrue);
    expect(controller.entries.first.status.wire, 'overdue');

    await controller.load(reset: false);
    expect(controller.entries.length, 22);
    expect(controller.hasMore.value, isFalse);

    controller.applyQuickFilter('stopped');
    await Future<void>.delayed(Duration.zero);
    expect(controller.entries.map((e) => e.id), ['e-stop']);

    controller.applyQuickFilter('all');
    await Future<void>.delayed(Duration.zero);
    controller.setSearch('Netflix');
    await Future<void>.delayed(const Duration(milliseconds: 350));
    await Future<void>.delayed(Duration.zero);
    expect(controller.entries.map((e) => e.id), ['e-future']);

    controller.clearSearch();
    await Future<void>.delayed(Duration.zero);
    expect(await controller.countMatches(status: 'overdue'), 21);

    controller.applyQuickFilter('done');
    await Future<void>.delayed(Duration.zero);
    expect(controller.isHistory, isTrue);
    expect(controller.historyItems.map((h) => h.id), ['h1', 'h2']);
    expect(await controller.countMatches(status: 'done'), 2);

    controller.onClose();
  });

  test('TypesController memakai snapshot saat offline', () async {
    final store = MemoryOfflineStore();
    store.seed('types', [
      typeJson(id: 't2', name: 'Langganan', sortOrder: 1),
      typeJson(id: 't1', name: 'Tagihan', sortOrder: 0),
    ]);
    final controller = TypesController(
      _OfflineTypesService(),
      repository: TypesRepository(
        typesService: _OfflineTypesService(),
        offlineStore: store,
      ),
    );

    await controller.load();

    expect(controller.errorMessage.value, isNull);
    expect(controller.types.map((t) => t.id), ['t1', 't2']);
  });
}
