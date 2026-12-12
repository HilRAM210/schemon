/// Bundel data layar beranda (`GET /v1/dashboard`).
library;

import '../utils/json_helper.dart';
import 'entry.dart';
import 'history_item.dart';

class DashboardTotals {
  const DashboardTotals({
    required this.out,
    required this.inn,
    required this.nOut,
    required this.nIn,
    required this.od,
    required this.usd,
  });

  final double out;

  /// Total pemasukan — sengaja bernama `inn` mengikuti wire API karena `in`
  /// adalah kata simpanan Dart.
  final double inn;
  final int nOut;
  final int nIn;

  /// Jumlah jadwal terlambat.
  final int od;

  /// `true` bila ada nominal USD yang dikonversi ke IDR.
  final bool usd;

  factory DashboardTotals.fromJson(Map<String, dynamic> json) {
    return DashboardTotals(
      out: asDouble(json['out']),
      inn: asDouble(json['inn']),
      nOut: asInt(json['nOut']),
      nIn: asInt(json['nIn']),
      od: asInt(json['od']),
      usd: asBool(json['usd']),
    );
  }

  Map<String, dynamic> toJson() => {
    'out': out,
    'inn': inn,
    'nOut': nOut,
    'nIn': nIn,
    'od': od,
    'usd': usd,
  };
}

class DashboardMonth {
  const DashboardMonth({required this.out, required this.inn});

  final double out;
  final double inn;

  factory DashboardMonth.fromJson(Map<String, dynamic> json) {
    return DashboardMonth(
      out: asDouble(json['out']),
      inn: asDouble(json['inn']),
    );
  }

  Map<String, dynamic> toJson() => {'out': out, 'inn': inn};
}

class DashboardData {
  const DashboardData({
    required this.window,
    required this.totals,
    required this.month,
    required this.attentionCount,
    required this.attention,
    required this.upcoming,
    required this.autoDone,
  });

  /// Rentang hari kartu "Perlu disiapkan": 7, 14, atau 30.
  final int window;
  final DashboardTotals totals;
  final DashboardMonth month;
  final int attentionCount;
  final List<Entry> attention;
  final List<Entry> upcoming;
  final List<AutoDoneItem> autoDone;

  factory DashboardData.fromJson(Map<String, dynamic> json) {
    return DashboardData(
      window: asInt(json['window']),
      totals: DashboardTotals.fromJson(json['totals'] as Map<String, dynamic>),
      month: DashboardMonth.fromJson(json['month'] as Map<String, dynamic>),
      attentionCount: asInt(json['attentionCount']),
      attention: (json['attention'] as List)
          .map((e) => Entry.fromJson(e as Map<String, dynamic>))
          .toList(),
      upcoming: (json['upcoming'] as List)
          .map((e) => Entry.fromJson(e as Map<String, dynamic>))
          .toList(),
      autoDone: (json['autoDone'] as List)
          .map((e) => AutoDoneItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'window': window,
    'totals': totals.toJson(),
    'month': month.toJson(),
    'attentionCount': attentionCount,
    'attention': attention.map((e) => e.toJson()).toList(),
    'upcoming': upcoming.map((e) => e.toJson()).toList(),
    'autoDone': autoDone.map((e) => e.toJson()).toList(),
  };
}
