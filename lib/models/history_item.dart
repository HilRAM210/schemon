/// Catatan pembayaran/penerimaan per periode jadwal.
library;

import '../utils/date_helper.dart';
import '../utils/json_helper.dart';
import 'enums.dart';

class HistoryItem {
  const HistoryItem({
    required this.id,
    required this.entryId,
    required this.entryName,
    required this.typeId,
    required this.typeName,
    required this.direction,
    required this.date,
    required this.forPeriod,
    required this.amount,
    required this.currency,
    required this.idrAmount,
    required this.auto,
    required this.last,
  });

  /// `null` untuk baris sintetis jadwal selesai tanpa riwayat.
  final String? id;
  final String entryId;
  final String entryName;
  final String typeId;
  final String typeName;
  final Direction direction;

  /// Tanggal catatan dibuat.
  final DateTime date;
  final DateTime? forPeriod;
  final double amount;
  final Currency currency;
  final double? idrAmount;
  final bool auto;

  /// `true` untuk catatan terbaru jadwalnya — kandidat aksi "Batalkan".
  final bool last;

  factory HistoryItem.fromJson(Map<String, dynamic> json) {
    return HistoryItem(
      id: json['id'] as String?,
      entryId: asString(json['entryId']),
      entryName: asString(json['entryName']),
      typeId: asString(json['typeId']),
      typeName: asString(json['typeName']),
      direction: Direction.fromWire(json['direction'] as String?),
      date: fromYmd(asString(json['date'])),
      forPeriod: asDateOrNull(json['forPeriod']),
      amount: asDouble(json['amount']),
      currency: Currency.fromWire(json['currency'] as String?),
      idrAmount: json['idrAmount'] == null ? null : asDouble(json['idrAmount']),
      auto: asBool(json['auto']),
      last: asBool(json['last']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'entryId': entryId,
    'entryName': entryName,
    'typeId': typeId,
    'typeName': typeName,
    'direction': direction.wire,
    'date': toYmd(date),
    'forPeriod': forPeriod == null ? null : toYmd(forPeriod!),
    'amount': amount,
    'currency': currency.wire,
    'idrAmount': idrAmount,
    'auto': auto,
    'last': last,
  };
}

/// Item "tercatat otomatis" untuk pusat pengingat.
class AutoDoneItem {
  const AutoDoneItem({
    required this.id,
    required this.entryId,
    required this.entryName,
    required this.date,
    required this.amount,
    required this.currency,
    required this.direction,
  });

  final String id;
  final String entryId;
  final String entryName;
  final DateTime date;
  final double amount;
  final Currency currency;
  final Direction direction;

  factory AutoDoneItem.fromJson(Map<String, dynamic> json) {
    return AutoDoneItem(
      id: asString(json['id']),
      entryId: asString(json['entryId']),
      entryName: asString(json['entryName']),
      date: fromYmd(asString(json['date'])),
      amount: asDouble(json['amount']),
      currency: Currency.fromWire(json['currency'] as String?),
      direction: Direction.fromWire(json['direction'] as String?),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'entryId': entryId,
    'entryName': entryName,
    'date': toYmd(date),
    'amount': amount,
    'currency': currency.wire,
    'direction': direction.wire,
  };
}
