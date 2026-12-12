/// Parameter query untuk list jadwal dan riwayat.
library;

class EntryFilter {
  const EntryFilter({
    this.q,
    this.status,
    this.direction,
    this.typeIds,
    this.sort,
    this.limit,
    this.offset,
  });

  /// Pencarian nama jadwal, nama tipe, atau catatan (maks 60 karakter).
  final String? q;

  /// `all`, `overdue`, `soon`, `done`, atau `stopped`.
  final String? status;

  /// `all`, `in`, atau `out`.
  final String? direction;
  final List<String>? typeIds;

  /// `due`, `amount`, atau `name`.
  final String? sort;
  final int? limit;
  final int? offset;

  Map<String, dynamic> toQuery() => {
    if (q != null && q!.isNotEmpty) 'q': q,
    if (status != null) 'status': status,
    if (direction != null) 'direction': direction,
    if (typeIds != null && typeIds!.isNotEmpty) 'typeId': typeIds!.join(','),
    if (sort != null) 'sort': sort,
    if (limit != null) 'limit': limit,
    if (offset != null) 'offset': offset,
  };
}

class HistoryFilter {
  const HistoryFilter({
    this.q,
    this.direction,
    this.typeIds,
    this.sort,
    this.limit,
    this.offset,
  });

  final String? q;
  final String? direction;
  final List<String>? typeIds;

  /// `new`, `old`, `amount`, atau `name`.
  final String? sort;
  final int? limit;
  final int? offset;

  Map<String, dynamic> toQuery() => {
    if (q != null && q!.isNotEmpty) 'q': q,
    if (direction != null) 'direction': direction,
    if (typeIds != null && typeIds!.isNotEmpty) 'typeId': typeIds!.join(','),
    if (sort != null) 'sort': sort,
    if (limit != null) 'limit': limit,
    if (offset != null) 'offset': offset,
  };
}
