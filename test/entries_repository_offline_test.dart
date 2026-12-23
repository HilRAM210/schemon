/// Repository jadwal/riwayat saat offline memakai snapshot lokal, dan
/// meneruskan error bila snapshot belum ada.
library;

import 'package:flutter_test/flutter_test.dart';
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
import 'package:schemon/services/types_service.dart';

import 'support/offline_fixtures.dart';

const _network = ApiException(
  code: 'NETWORK_ERROR',
  message: 'Tidak ada koneksi.',
);

class _OfflineEntriesService implements EntriesService {
  Entry? onlineEntry;

  @override
  Future<PagedResult<Entry>> fetchAll(EntryFilter filter) async {
    if (onlineEntry != null) {
      return PagedResult(
        items: [onlineEntry!],
        total: 1,
        limit: filter.limit ?? 20,
        offset: filter.offset ?? 0,
      );
    }
    throw _network;
  }

  @override
  Future<Entry> fetch(String id) async {
    if (onlineEntry != null && onlineEntry!.id == id) return onlineEntry!;
    throw _network;
  }

  @override
  Future<EntryHistoryResult> fetchHistory(String id) async => throw _network;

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
  late MemoryOfflineStore store;
  late _OfflineEntriesService entriesService;
  late _OfflineHistoryService historyService;

  setUp(() {
    store = MemoryOfflineStore();
    entriesService = _OfflineEntriesService();
    historyService = _OfflineHistoryService();
  });

  EntriesRepository repo() => EntriesRepository(
    entriesService: entriesService,
    historyService: historyService,
    offlineStore: store,
    timezone: () => 'Asia/Jakarta',
    usdRate: () => 16000,
  );

  void seedSnapshots() {
    store.seed('entries', [
      entryJson(
        id: 'e1',
        name: 'Listrik PLN',
        dueDate: '2026-12-20',
        notes: 'token',
      ),
      entryJson(id: 'e2', name: 'Netflix', dueDate: '2026-12-30'),
      entryJson(
        id: 'e-done',
        name: 'Motor',
        dueDate: '2026-12-01',
        completed: true,
        stopped: '2026-12-02',
      ),
    ]);
    store.seed('history', [
      historyJson(
        id: 'h1',
        entryId: 'e1',
        entryName: 'Listrik PLN',
        date: '2026-12-20',
      ),
      historyJson(
        id: 'h2',
        entryId: 'e2',
        entryName: 'Netflix',
        date: '2026-12-18',
      ),
    ]);
    store.seed('types', [
      typeJson(id: 't1', name: 'Tagihan', sortOrder: 0),
      typeJson(id: 't2', name: 'Langganan', sortOrder: 1),
    ]);
  }

  test('fetchEntries offline: search, filter, status dihitung ulang', () async {
    seedSnapshots();
    // 23 Des 2026: e1 due 20 Des -> overdue; e2 due 30 Des -> upcoming/soon.
    final overdue = await repo().fetchEntries(
      const EntryFilter(status: 'overdue', limit: 20, offset: 0),
    );
    expect(overdue.total, 1);
    expect(overdue.items.single.id, 'e1');
    expect(overdue.items.single.status.wire, 'overdue');

    final search = await repo().fetchEntries(
      const EntryFilter(q: 'token', status: 'all', limit: 20, offset: 0),
    );
    expect(search.items.map((e) => e.id), ['e1']);

    final stopped = await repo().fetchEntries(
      const EntryFilter(status: 'stopped', limit: 20, offset: 0),
    );
    expect(stopped.items.map((e) => e.id), ['e-done']);
  });

  test('countEntries & countHistory offline dari snapshot', () async {
    seedSnapshots();
    expect(
      await repo().countEntries(
        filter: const EntryFilter(status: 'all', sort: 'due'),
      ),
      2, // e-done tidak ikut status all
    );
    expect(
      await repo().countHistory(
        filter: const HistoryFilter(q: 'listrik', sort: 'new'),
      ),
      1,
    );
  });

  test('fetchHistory offline: filter/urut/pagination lokal', () async {
    seedSnapshots();
    final page = await repo().fetchHistory(
      const HistoryFilter(sort: 'new', limit: 1, offset: 0),
    );
    expect(page.total, 2);
    expect(page.items.single.id, 'h1');

    final second = await repo().fetchHistory(
      const HistoryFilter(sort: 'new', limit: 1, offset: 1),
    );
    expect(second.items.single.id, 'h2');
  });

  test('fetchEntry & fetchEntryHistory memakai snapshot', () async {
    seedSnapshots();
    final entry = await repo().fetchEntry('e1');
    expect(entry.name, 'Listrik PLN');
    expect(entry.status.wire, 'overdue');

    final history = await repo().fetchEntryHistory('e2');
    expect(history.items.map((h) => h.id), ['h2']);
    expect(history.total, 1);
  });

  test('tanpa snapshot, error jaringan diteruskan', () async {
    await expectLater(
      repo().fetchEntries(const EntryFilter()),
      throwsA(isA<ApiException>()),
    );
    await expectLater(
      repo().fetchHistory(const HistoryFilter()),
      throwsA(isA<ApiException>()),
    );
    await expectLater(repo().fetchEntry('e1'), throwsA(isA<ApiException>()));
  });

  test('TypesRepository fallback snapshot saat offline', () async {
    final repo = TypesRepository(
      typesService: _OfflineTypesService(),
      offlineStore: MemoryOfflineStore(),
    );
    await expectLater(repo.fetchAll(), throwsA(isA<ApiException>()));

    store.seed('types', [
      typeJson(id: 't2', name: 'Langganan', sortOrder: 1),
      typeJson(id: 't1', name: 'Tagihan', sortOrder: 0),
    ]);
    final withSnapshot = TypesRepository(
      typesService: _OfflineTypesService(),
      offlineStore: store,
    );
    final types = await withSnapshot.fetchAll();
    expect(types.map((t) => t.id), ['t1', 't2']);
  });
}
