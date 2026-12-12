/// Kejadian kalender per tanggal (`GET /v1/calendar`).
library;

import '../utils/json_helper.dart';
import 'enums.dart';

class OccurrenceItem {
  const OccurrenceItem({
    required this.entryId,
    required this.entryName,
    required this.typeId,
    required this.typeName,
    required this.direction,
    required this.kind,
    required this.amount,
    required this.currency,
    required this.historyId,
  });

  final String entryId;
  final String entryName;
  final String typeId;
  final String typeName;
  final Direction direction;
  final OccurrenceKind kind;
  final double amount;
  final Currency currency;

  /// Terisi bila kejadian ini berasal dari pembayaran yang sudah dicatat.
  final String? historyId;

  factory OccurrenceItem.fromJson(Map<String, dynamic> json) {
    return OccurrenceItem(
      entryId: asString(json['entryId']),
      entryName: asString(json['entryName']),
      typeId: asString(json['typeId']),
      typeName: asString(json['typeName']),
      direction: Direction.fromWire(json['direction'] as String?),
      kind: OccurrenceKind.fromWire(json['kind'] as String?),
      amount: asDouble(json['amount']),
      currency: Currency.fromWire(json['currency'] as String?),
      historyId: json['historyId'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'entryId': entryId,
    'entryName': entryName,
    'typeId': typeId,
    'typeName': typeName,
    'direction': direction.wire,
    'kind': kind.wire,
    'amount': amount,
    'currency': currency.wire,
    'historyId': historyId,
  };
}
