/// Filter, urut, dan pagination lokal dari snapshot JSON agar daftar tetap
/// berfungsi offline dengan aturan yang sama seperti server.
library;

import 'dart:math' as math;

import '../models/entry.dart';
import '../models/enums.dart';
import '../models/history_item.dart';
import '../models/paged_result.dart';
import '../models/query_filters.dart';
import '../utils/date_helper.dart';

class LocalQueryEngine {
  const LocalQueryEngine();

  /// Tanggal hari ini (`YYYY-MM-DD`) di zona waktu user [tz].
  static String todayInTz(String tz, {DateTime? now}) {
    final utc = (now ?? DateTime.now()).toUtc();
    final offset = switch (tz) {
      'Asia/Makassar' => 8,
      'Asia/Jayapura' => 9,
      _ => 7,
    };
    return toYmd(utc.add(Duration(hours: offset)));
  }

  static double _toIdr(double amount, Currency currency, double usdRate) =>
      currency == Currency.usd ? (amount * usdRate).roundToDouble() : amount;

  static EntryStatus _statusOf(Entry e, String today) {
    if (e.completed) return EntryStatus.done;
    final d = diffDays(e.dueDate, fromYmd(today));
    if (d < 0) return EntryStatus.overdue;
    if (d == 0) return EntryStatus.today;
    final win = e.rem.isNotEmpty ? e.rem.reduce(math.max) : 3;
    return d <= win ? EntryStatus.soon : EntryStatus.upcoming;
  }

  static bool _matchesEntry(Entry e, EntryStatus status, EntryFilter filter) {
    final typeIds = filter.typeIds;
    if (typeIds != null && typeIds.isNotEmpty && !typeIds.contains(e.typeId)) {
      return false;
    }
    final direction = filter.direction ?? 'all';
    if (direction != 'all' && e.direction.wire != direction) return false;

    final s = status.wire;
    final statusFilter = filter.status ?? 'all';
    if (statusFilter == 'all' && s == 'done') return false;
    if (statusFilter == 'done' && s != 'done') return false;
    if (statusFilter == 'stopped' && !(s == 'done' && e.stopped != null)) {
      return false;
    }
    if (statusFilter == 'overdue' && s != 'overdue') return false;
    if (statusFilter == 'soon' && s != 'soon' && s != 'today') return false;

    final q = filter.q?.trim().toLowerCase();
    if (q != null && q.isNotEmpty) {
      final hay = '${e.name} ${e.type.name} ${e.notes ?? ''}'.toLowerCase();
      if (!hay.contains(q)) return false;
    }
    return true;
  }

  static List<Entry> _filterAndSortEntries(
    List<Entry> source,
    EntryFilter filter,
    String today,
    double usdRate,
  ) {
    final matched = <(Entry, EntryStatus)>[];
    for (final e in source) {
      final status = _statusOf(e, today);
      if (_matchesEntry(e, status, filter)) matched.add((e, status));
    }
    final sort = filter.sort ?? 'due';
    if (sort == 'due') {
      matched.sort((a, b) {
        final aEntry = a.$1;
        final bEntry = b.$1;
        final byCompleted =
            (aEntry.completed ? 1 : 0) - (bEntry.completed ? 1 : 0);
        if (byCompleted != 0) return byCompleted;
        if (aEntry.completed) {
          return diffDays(bEntry.dueDate, aEntry.dueDate);
        }
        return diffDays(
          aEntry.dueDate,
          fromYmd(today),
        ).compareTo(diffDays(bEntry.dueDate, fromYmd(today)));
      });
    } else if (sort == 'amount') {
      matched.sort((a, b) {
        final av = _toIdr(a.$1.amount, a.$1.currency, usdRate);
        final bv = _toIdr(b.$1.amount, b.$1.currency, usdRate);
        return bv.compareTo(av);
      });
    } else {
      matched.sort((a, b) => a.$1.name.compareTo(b.$1.name));
    }
    // Status dihitung ulang untuk tanggal lokal hari ini agar UI/chip tetap
    // akurat walau offline melewati ganti hari.
    return matched
        .map((m) => Entry.fromJson({...m.$1.toJson(), 'status': m.$2.wire}))
        .toList(growable: false);
  }

  static PagedResult<Entry> queryEntries(
    List<Map<String, dynamic>> raw,
    EntryFilter filter, {
    required String today,
    double usdRate = 0,
  }) {
    final entries = <Entry>[];
    for (final json in raw) {
      try {
        entries.add(Entry.fromJson(json));
      } catch (_) {
        // Lewati item rusak; item lain tetap terbaca.
      }
    }
    final filtered = _filterAndSortEntries(entries, filter, today, usdRate);
    final limit = filter.limit ?? 20;
    final offset = filter.offset ?? 0;
    final start = offset.clamp(0, filtered.length);
    final end = (start + limit).clamp(0, filtered.length);
    return PagedResult(
      items: filtered.sublist(start, end),
      total: filtered.length,
      limit: limit,
      offset: offset,
    );
  }

  static int countEntries(
    List<Map<String, dynamic>> raw,
    EntryFilter filter, {
    required String today,
    double usdRate = 0,
  }) => queryEntries(
    raw,
    EntryFilter(
      q: filter.q,
      status: filter.status,
      direction: filter.direction,
      typeIds: filter.typeIds,
      sort: filter.sort,
      limit: 1,
      offset: 0,
    ),
    today: today,
    usdRate: usdRate,
  ).total;

  static Entry? findEntry(
    List<Map<String, dynamic>> raw,
    String id, {
    required String today,
    double usdRate = 0,
  }) {
    for (final json in raw) {
      if (json['id']?.toString() != id) continue;
      try {
        final entry = Entry.fromJson(json);
        // Kembalikan dengan status yang dihitung ulang untuk hari ini.
        return Entry.fromJson({
          ...json,
          'status': _statusOf(entry, today).wire,
        });
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  static List<HistoryItem> _filterAndSortHistory(
    List<HistoryItem> source,
    HistoryFilter filter,
    double usdRate,
  ) {
    final q = filter.q?.trim().toLowerCase();
    final direction = filter.direction ?? 'all';
    final typeIds = filter.typeIds;
    final matched = source.where((item) {
      if (typeIds != null &&
          typeIds.isNotEmpty &&
          !typeIds.contains(item.typeId)) {
        return false;
      }
      if (direction != 'all' && item.direction.wire != direction) return false;
      if (q != null && q.isNotEmpty) {
        final hay = '${item.entryName} ${item.typeName}'.toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();

    int byDateDesc(HistoryItem a, HistoryItem b) => diffDays(b.date, a.date);
    final sort = filter.sort ?? 'new';
    if (sort == 'old') {
      matched.sort((a, b) => byDateDesc(b, a));
    } else if (sort == 'amount') {
      matched.sort((a, b) {
        final av = _toIdr(a.amount, a.currency, usdRate);
        final bv = _toIdr(b.amount, b.currency, usdRate);
        return bv.compareTo(av) != 0 ? bv.compareTo(av) : byDateDesc(a, b);
      });
    } else if (sort == 'name') {
      matched.sort((a, b) {
        final byName = a.entryName.compareTo(b.entryName);
        return byName != 0 ? byName : byDateDesc(a, b);
      });
    } else {
      matched.sort(byDateDesc);
    }
    return matched;
  }

  static PagedResult<HistoryItem> queryHistory(
    List<Map<String, dynamic>> raw,
    HistoryFilter filter, {
    double usdRate = 0,
  }) {
    final items = <HistoryItem>[];
    for (final json in raw) {
      try {
        items.add(HistoryItem.fromJson(json));
      } catch (_) {
        // Lewati item rusak.
      }
    }
    final filtered = _filterAndSortHistory(items, filter, usdRate);
    final limit = filter.limit ?? 20;
    final offset = filter.offset ?? 0;
    final start = offset.clamp(0, filtered.length);
    final end = (start + limit).clamp(0, filtered.length);
    return PagedResult(
      items: filtered.sublist(start, end),
      total: filtered.length,
      limit: limit,
      offset: offset,
    );
  }

  static int countHistory(
    List<Map<String, dynamic>> raw,
    HistoryFilter filter, {
    double usdRate = 0,
  }) => queryHistory(
    raw,
    HistoryFilter(
      q: filter.q,
      direction: filter.direction,
      typeIds: filter.typeIds,
      sort: filter.sort,
      limit: 1,
      offset: 0,
    ),
    usdRate: usdRate,
  ).total;

  static List<HistoryItem> historyForEntry(
    List<Map<String, dynamic>> raw,
    String entryId,
  ) {
    final items = <HistoryItem>[];
    for (final json in raw) {
      if (json['entryId']?.toString() != entryId) continue;
      try {
        items.add(HistoryItem.fromJson(json));
      } catch (_) {
        // Lewati item rusak.
      }
    }
    items.sort((a, b) => diffDays(b.date, a.date));
    return items;
  }
}
