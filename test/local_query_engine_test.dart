/// Query lokal: search/filter/sort/pagination jadwal & riwayat dari snapshot.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:schemon/models/query_filters.dart';
import 'package:schemon/services/local_query_engine.dart';

import 'support/offline_fixtures.dart';

void main() {
  const today = '2026-12-23';
  const rate = 16000.0;

  late List<Map<String, dynamic>> entries;

  setUp(() {
    entries = [
      entryJson(
        id: 'e-overdue',
        name: 'Listrik PLN',
        dueDate: '2026-12-20',
        amount: 350000,
        notes: 'token',
      ),
      entryJson(
        id: 'e-today',
        name: 'Wifi',
        dueDate: '2026-12-23',
        amount: 200000,
      ),
      entryJson(
        id: 'e-soon',
        name: 'Netflix',
        dueDate: '2026-12-25',
        typeId: 't2',
        typeName: 'Langganan',
        amount: 20,
        currency: 'USD',
      ),
      entryJson(
        id: 'e-upcoming',
        name: 'Gaji',
        dueDate: '2027-01-10',
        typeId: 't3',
        typeName: 'Gaji',
        direction: 'in',
        amount: 8500000,
        rem: const [3, 1],
      ),
      entryJson(
        id: 'e-stopped',
        name: 'Motor',
        dueDate: '2026-12-01',
        typeId: 't4',
        typeName: 'Cicilan',
        completed: true,
        stopped: '2026-12-10',
      ),
      entryJson(
        id: 'e-done',
        name: 'Selesai Lama',
        dueDate: '2026-12-05',
        completed: true,
      ),
    ];
  });

  test('todayInTz memakai offset zona waktu Indonesia', () {
    final utc = DateTime.utc(2026, 12, 22, 17, 30);
    expect(LocalQueryEngine.todayInTz('Asia/Jakarta', now: utc), '2026-12-23');
    expect(LocalQueryEngine.todayInTz('Asia/Makassar', now: utc), '2026-12-23');
    expect(LocalQueryEngine.todayInTz('Asia/Jayapura', now: utc), '2026-12-23');
    final before = DateTime.utc(2026, 12, 22, 16, 30);
    expect(
      LocalQueryEngine.todayInTz('Asia/Jakarta', now: before),
      '2026-12-22',
    );
  });

  test(
    'status all hanya jadwal aktif dan menghitung ulang status hari ini',
    () {
      final result = LocalQueryEngine.queryEntries(
        entries,
        const EntryFilter(status: 'all', sort: 'due', limit: 20, offset: 0),
        today: today,
        usdRate: rate,
      );
      expect(result.total, 4);
      expect(result.items.map((e) => e.id), [
        'e-overdue',
        'e-today',
        'e-soon',
        'e-upcoming',
      ]);
      expect(result.items[0].status.wire, 'overdue');
      expect(result.items[1].status.wire, 'today');
      expect(result.items[2].status.wire, 'soon');
      expect(result.items[3].status.wire, 'upcoming');
    },
  );

  test('filter status, direction, tipe, pencarian nama/tipe/catatan', () {
    List<String> ids(EntryFilter filter) => LocalQueryEngine.queryEntries(
      entries,
      filter,
      today: today,
      usdRate: rate,
    ).items.map((e) => e.id).toList();

    expect(ids(const EntryFilter(status: 'overdue')), ['e-overdue']);
    expect(ids(const EntryFilter(status: 'soon')), ['e-today', 'e-soon']);
    expect(ids(const EntryFilter(status: 'stopped')), ['e-stopped']);
    expect(ids(const EntryFilter(direction: 'in')), ['e-upcoming']);
    expect(ids(const EntryFilter(typeIds: ['t2', 't4'])), ['e-soon']);
    expect(ids(const EntryFilter(q: 'token')), ['e-overdue']);
    expect(ids(const EntryFilter(q: 'langganan')), ['e-soon']);
    expect(ids(const EntryFilter(q: 'wifi')), ['e-today']);
  });

  test('sort nominal memakai kurs dan pagination menghitung total/hasMore', () {
    final byAmount = LocalQueryEngine.queryEntries(
      entries,
      const EntryFilter(sort: 'amount', limit: 20, offset: 0),
      today: today,
      usdRate: rate,
    );
    expect(byAmount.items.map((e) => e.id), [
      'e-upcoming', // 8.500.000
      'e-overdue', // 350.000
      'e-soon', // 20 USD * 16.000 = 320.000
      'e-today', // 200.000
    ]);

    final byName = LocalQueryEngine.queryEntries(
      entries,
      const EntryFilter(sort: 'name', limit: 20, offset: 0),
      today: today,
      usdRate: rate,
    );
    expect(byName.items.map((e) => e.name), [
      'Gaji',
      'Listrik PLN',
      'Netflix',
      'Wifi',
    ]);

    final page = LocalQueryEngine.queryEntries(
      entries,
      const EntryFilter(sort: 'due', limit: 2, offset: 1),
      today: today,
      usdRate: rate,
    );
    expect(page.total, 4);
    expect(page.items.map((e) => e.id), ['e-today', 'e-soon']);
    expect(page.hasMore, isTrue);
    expect(page.limit, 2);
    expect(page.offset, 1);
  });

  test('countEntries & findEntry memakai status yang dihitung ulang', () {
    expect(
      LocalQueryEngine.countEntries(
        entries,
        const EntryFilter(status: 'all', sort: 'due'),
        today: today,
      ),
      4,
    );
    expect(
      LocalQueryEngine.countEntries(
        entries,
        const EntryFilter(status: 'stopped'),
        today: today,
      ),
      1,
    );
    final found = LocalQueryEngine.findEntry(
      entries,
      'e-overdue',
      today: today,
    );
    expect(found?.status.wire, 'overdue');
    expect(
      LocalQueryEngine.findEntry(entries, 'tidak-ada', today: today),
      isNull,
    );
  });

  group('history lokal', () {
    late List<Map<String, dynamic>> history;

    setUp(() {
      history = [
        historyJson(
          id: 'h1',
          entryId: 'e1',
          entryName: 'Listrik PLN',
          date: '2026-12-20',
          amount: 350000,
        ),
        historyJson(
          id: 'h2',
          entryId: 'e2',
          entryName: 'Netflix',
          date: '2026-12-19',
          typeId: 't2',
          typeName: 'Langganan',
          amount: 20,
          currency: 'USD',
        ),
        historyJson(
          id: 'h3',
          entryId: 'e3',
          entryName: 'Gaji',
          date: '2026-12-15',
          typeId: 't3',
          typeName: 'Gaji',
          direction: 'in',
          amount: 8500000,
        ),
      ];
    });

    test('filter, urut, dan pagination riwayat', () {
      final newest = LocalQueryEngine.queryHistory(
        history,
        const HistoryFilter(sort: 'new', limit: 20),
        usdRate: rate,
      );
      expect(newest.items.map((h) => h.id), ['h1', 'h2', 'h3']);

      final oldest = LocalQueryEngine.queryHistory(
        history,
        const HistoryFilter(sort: 'old', limit: 20),
        usdRate: rate,
      );
      expect(oldest.items.map((h) => h.id), ['h3', 'h2', 'h1']);

      final byAmount = LocalQueryEngine.queryHistory(
        history,
        const HistoryFilter(sort: 'amount', limit: 20),
        usdRate: rate,
      );
      expect(byAmount.items.map((h) => h.id), ['h3', 'h1', 'h2']);

      expect(
        LocalQueryEngine.queryHistory(
          history,
          const HistoryFilter(q: 'net', sort: 'new'),
          usdRate: rate,
        ).items.map((h) => h.id),
        ['h2'],
      );
      expect(
        LocalQueryEngine.queryHistory(
          history,
          const HistoryFilter(direction: 'in', sort: 'new'),
          usdRate: rate,
        ).items.map((h) => h.id),
        ['h3'],
      );
      final page = LocalQueryEngine.queryHistory(
        history,
        const HistoryFilter(sort: 'new', limit: 1, offset: 1),
        usdRate: rate,
      );
      expect(page.total, 3);
      expect(page.items.map((h) => h.id), ['h2']);
      expect(page.hasMore, isTrue);
    });

    test('countHistory dan historyForEntry', () {
      expect(
        LocalQueryEngine.countHistory(
          history,
          const HistoryFilter(sort: 'new'),
        ),
        3,
      );
      final forEntry = LocalQueryEngine.historyForEntry(history, 'e1');
      expect(forEntry.map((h) => h.id), ['h1']);
    });
  });
}
