/// Sinkronisasi snapshot offline: multi-halaman, gabungan status, atomik saat
/// gagal, dan throttle.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:schemon/models/api_error.dart';
import 'package:schemon/models/entry.dart';
import 'package:schemon/models/history_item.dart';
import 'package:schemon/models/paged_result.dart';
import 'package:schemon/models/query_filters.dart';
import 'package:schemon/models/schedule_type.dart';
import 'package:schemon/services/entries_service.dart';
import 'package:schemon/services/history_service.dart';
import 'package:schemon/services/offline_sync_service.dart';
import 'package:schemon/services/types_service.dart';

import 'support/offline_fixtures.dart';

class _FakeEntriesService implements EntriesService {
  _FakeEntriesService(this.byStatus);
  final Map<String, List<Entry>> byStatus;
  int fetchCalls = 0;
  int? failAtOffset;
  String? failStatus;

  @override
  Future<PagedResult<Entry>> fetchAll(EntryFilter filter) async {
    fetchCalls++;
    final status = filter.status ?? 'all';
    final offset = filter.offset ?? 0;
    if (failStatus == status && failAtOffset == offset) {
      throw const ApiException(
        code: 'NETWORK_ERROR',
        message: 'Tidak ada koneksi.',
      );
    }
    final all = byStatus[status] ?? const [];
    final limit = filter.limit ?? 20;
    final page = all.skip(offset).take(limit).toList();
    return PagedResult(
      items: page,
      total: all.length,
      limit: limit,
      offset: offset,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeHistoryService implements HistoryService {
  _FakeHistoryService(this.items);
  final List<HistoryItem> items;
  int fetchCalls = 0;

  @override
  Future<PagedResult<HistoryItem>> fetchAll(HistoryFilter filter) async {
    fetchCalls++;
    final offset = filter.offset ?? 0;
    final limit = filter.limit ?? 20;
    return PagedResult(
      items: items.skip(offset).take(limit).toList(),
      total: items.length,
      limit: limit,
      offset: offset,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeTypesService implements TypesService {
  _FakeTypesService(this.types);
  final List<ScheduleType> types;
  int fetchCalls = 0;

  @override
  Future<List<ScheduleType>> fetchAll() async {
    fetchCalls++;
    return types;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  late _FakeEntriesService entries;
  late _FakeHistoryService history;
  late _FakeTypesService types;
  late MemoryOfflineStore store;

  setUp(() {
    final active = [
      for (var i = 0; i < 130; i++)
        entryModel(
          entryJson(id: 'e$i', name: 'Jadwal $i', dueDate: '2026-12-30'),
        ),
    ];
    final done = [
      entryModel(
        entryJson(
          id: 'stop1',
          name: 'Dihentikan',
          dueDate: '2026-12-01',
          completed: true,
          stopped: '2026-12-02',
        ),
      ),
      entryModel(
        entryJson(
          id: 'done1',
          name: 'Selesai',
          dueDate: '2026-12-03',
          completed: true,
        ),
      ),
    ];
    entries = _FakeEntriesService({'all': active, 'done': done});
    history = _FakeHistoryService([
      for (var i = 0; i < 103; i++)
        historyModel(
          historyJson(
            id: i == 0 ? null : 'h$i',
            entryId: i == 0 ? 'syn-e' : 'e$i',
            entryName: 'Jadwal $i',
            date: '2026-12-${(i % 20 + 1).toString().padLeft(2, '0')}',
            forPeriod: '2026-12-20',
          ),
        ),
    ]);
    types = _FakeTypesService([
      typeModel(typeJson(id: 't1', name: 'Tagihan', sortOrder: 0)),
      typeModel(typeJson(id: 't2', name: 'Langganan', sortOrder: 1)),
    ]);
    store = MemoryOfflineStore();
  });

  OfflineSyncService syncService() => OfflineSyncService(
    entriesService: entries,
    historyService: history,
    typesService: types,
    store: store,
    minInterval: const Duration(seconds: 60),
  );

  test(
    'syncAll mengambil semua halaman dan status lalu menggabungkan',
    () async {
      final sync = syncService();
      await sync.syncAll(force: true);

      expect(store.readResource('entries'), completion(hasLength(132)));
      expect(store.readResource('history'), completion(hasLength(103)));
      expect(store.readResource('types'), completion(hasLength(2)));
      expect(store.syncedAt('entries'), completion(isNotNull));

      final savedEntries = await store.readResource('entries');
      expect(savedEntries.any((e) => e['id'] == 'stop1'), isTrue);
      expect(entries.fetchCalls, 3); // 2 halaman all + 1 halaman done
      expect(history.fetchCalls, 2);
      expect(types.fetchCalls, 1);
    },
  );

  test('throttle melewati sinkron ulang sampai force', () async {
    final sync = syncService();
    await sync.syncAll(force: true);
    final entriesCalls = entries.fetchCalls;

    await sync.syncAll();
    expect(entries.fetchCalls, entriesCalls);

    await sync.syncAll(force: true);
    expect(entries.fetchCalls, greaterThan(entriesCalls));
  });

  test('gagal di halaman kedua mempertahankan snapshot lama', () async {
    store.seed('entries', [
      entryJson(id: 'old', name: 'Lama', dueDate: '2026-12-01'),
    ]);
    entries.failStatus = 'all';
    entries.failAtOffset = 100;
    final sync = syncService();

    await sync.syncAll(force: true);

    final saved = await store.readResource('entries');
    expect(saved.map((e) => e['id']), ['old']);
  });
}
