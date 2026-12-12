/// Hasil list ber-pagination (`{items, total, limit, offset}`).
library;

import '../utils/json_helper.dart';

class PagedResult<T> {
  const PagedResult({
    required this.items,
    required this.total,
    required this.limit,
    required this.offset,
  });

  final List<T> items;
  final int total;
  final int limit;
  final int offset;

  bool get hasMore => offset + items.length < total;

  factory PagedResult.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) itemFromJson,
  ) {
    return PagedResult(
      items: (json['items'] as List)
          .map((e) => itemFromJson(e as Map<String, dynamic>))
          .toList(),
      total: asInt(json['total']),
      limit: asInt(json['limit']),
      offset: asInt(json['offset']),
    );
  }
}
