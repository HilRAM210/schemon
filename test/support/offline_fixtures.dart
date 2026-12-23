/// Fixture & store in-memory untuk test offline snapshot.
library;

import 'package:schemon/models/entry.dart';
import 'package:schemon/models/history_item.dart';
import 'package:schemon/models/schedule_type.dart';
import 'package:schemon/services/offline_store.dart';

class MemoryOfflineStore implements OfflineStore {
  final resources = <String, List<Map<String, dynamic>>>{};
  final synced = <String, DateTime>{};
  int replaceCalls = 0;

  @override
  Future<void> replaceResource(
    String resource,
    Map<String, Map<String, dynamic>> items, {
    bool complete = true,
  }) async {
    replaceCalls++;
    resources[resource] = items.values.toList(growable: false);
    synced[resource] = DateTime.now();
  }

  @override
  Future<List<Map<String, dynamic>>> readResource(String resource) async =>
      resources[resource] ?? const [];

  @override
  Future<DateTime?> syncedAt(String resource) async => synced[resource];

  @override
  Future<void> clear() async {
    resources.clear();
    synced.clear();
  }

  void seed(String resource, List<Map<String, dynamic>> items) {
    resources[resource] = List.of(items);
    synced[resource] = DateTime(2026, 12, 23);
  }
}

Map<String, dynamic> entryJson({
  required String id,
  required String name,
  required String dueDate,
  String typeId = 't1',
  String typeName = 'Tagihan',
  String direction = 'out',
  double amount = 100000,
  String currency = 'IDR',
  String mode = 'fixed',
  String exec = 'manual',
  bool completed = false,
  String? stopped,
  List<int> rem = const [3, 1, 0],
  String? notes,
}) => {
  'id': id,
  'typeId': typeId,
  'name': name,
  'amount': amount,
  'currency': currency,
  'mode': mode,
  'exec': exec,
  'direction': direction,
  'dueDate': dueDate,
  'repeat': true,
  'unit': 'month',
  'every': 1,
  'anchorDay': 20,
  'tenorTotal': null,
  'paidCount': 0,
  'completed': completed,
  'stopped': stopped,
  'rem': rem,
  'notes': notes,
  'autoFrom': '2026-12-01',
  'autoSkip': null,
  'status': 'upcoming',
  'openAmount': false,
  'createdAt': '2026-12-01',
  'updatedAt': '2026-12-01',
  'type': {
    'id': typeId,
    'name': typeName,
    'icon': 'receipt-text',
    'color': 'teal',
    'direction': direction,
  },
  'skips': const [],
  'canUndoSkip': false,
};

Entry entryModel(Map<String, dynamic> json) => Entry.fromJson(json);

Map<String, dynamic> historyJson({
  String? id,
  required String entryId,
  required String entryName,
  required String date,
  String typeId = 't1',
  String typeName = 'Tagihan',
  String direction = 'out',
  double amount = 100000,
  String currency = 'IDR',
  double? idrAmount,
  String? forPeriod,
  bool last = true,
}) => {
  'id': id,
  'entryId': entryId,
  'entryName': entryName,
  'typeId': typeId,
  'typeName': typeName,
  'direction': direction,
  'date': date,
  'forPeriod': forPeriod ?? date,
  'amount': amount,
  'currency': currency,
  'idrAmount': idrAmount,
  'auto': false,
  'last': last,
};

HistoryItem historyModel(Map<String, dynamic> json) =>
    HistoryItem.fromJson(json);

Map<String, dynamic> typeJson({
  required String id,
  required String name,
  String direction = 'out',
  int sortOrder = 0,
}) => {
  'id': id,
  'name': name,
  'icon': 'receipt-text',
  'color': 'teal',
  'direction': direction,
  'mode': 'fixed',
  'repeat': true,
  'unit': 'month',
  'every': 1,
  'tenorOn': false,
  'tenor': 12,
  'rem': const [3, 1, 0],
  'exec': 'manual',
  'active': true,
  'hint': null,
  'sortOrder': sortOrder,
  'usageCount': 0,
};

ScheduleType typeModel(Map<String, dynamic> json) =>
    ScheduleType.fromJson(json);
