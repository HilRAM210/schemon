/// Struktur cadangan JSON (`GET /v1/data/export`, `POST /v1/data/import`).
///
/// Nama field di sini mengikuti wire API yang dikompres (`cur`, `idr`, `pa`,
/// `prev`) agar bisa dibaca dan ditulis ulang apa adanya.
library;

import '../utils/json_helper.dart';

class Backup {
  const Backup({
    required this.app,
    required this.version,
    required this.exportedAt,
    required this.types,
    required this.entries,
    required this.settings,
  });

  /// Selalu `'schemon'`.
  final String app;

  /// Versi skema cadangan, saat ini `1`.
  final int version;
  final DateTime exportedAt;
  final List<BackupType> types;
  final List<BackupEntry> entries;
  final BackupSettings settings;

  factory Backup.fromJson(Map<String, dynamic> json) {
    return Backup(
      app: asString(json['app']),
      version: asInt(json['version']),
      exportedAt: asDate(json['exportedAt']),
      types: (json['types'] as List)
          .map((e) => BackupType.fromJson(e as Map<String, dynamic>))
          .toList(),
      entries: (json['entries'] as List)
          .map((e) => BackupEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
      settings: BackupSettings.fromJson(
        json['settings'] as Map<String, dynamic>,
      ),
    );
  }

  Map<String, dynamic> toJson() => {
    'app': app,
    'version': version,
    'exportedAt': exportedAt.toIso8601String(),
    'types': types.map((e) => e.toJson()).toList(),
    'entries': entries.map((e) => e.toJson()).toList(),
    'settings': settings.toJson(),
  };
}

class BackupType {
  const BackupType({
    required this.id,
    required this.name,
    this.icon,
    this.color,
    this.direction,
    this.mode,
    this.repeat,
    this.unit,
    this.every,
    this.tenorOn,
    this.tenor,
    this.remOn,
    this.rem,
    this.exec,
    this.active,
    this.hint,
  });

  final String id;
  final String name;
  final String? icon;
  final String? color;
  final String? direction;
  final String? mode;
  final bool? repeat;
  final String? unit;
  final int? every;
  final bool? tenorOn;
  final int? tenor;
  final bool? remOn;
  final List<int>? rem;
  final String? exec;
  final bool? active;
  final String? hint;

  factory BackupType.fromJson(Map<String, dynamic> json) {
    return BackupType(
      id: asString(json['id']),
      name: asString(json['name']),
      icon: json['icon'] as String?,
      color: json['color'] as String?,
      direction: json['direction'] as String?,
      mode: json['mode'] as String?,
      repeat: json['repeat'] as bool?,
      unit: json['unit'] as String?,
      every: json['every'] == null ? null : asInt(json['every']),
      tenorOn: json['tenorOn'] as bool?,
      tenor: json['tenor'] == null ? null : asInt(json['tenor']),
      remOn: json['remOn'] as bool?,
      rem: json['rem'] == null ? null : asIntList(json['rem']),
      exec: json['exec'] as String?,
      active: json['active'] as bool?,
      hint: json['hint'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'icon': icon,
    'color': color,
    'direction': direction,
    'mode': mode,
    'repeat': repeat,
    'unit': unit,
    'every': every,
    'tenorOn': tenorOn,
    'tenor': tenor,
    'remOn': remOn,
    'rem': rem,
    'exec': exec,
    'active': active,
    'hint': hint,
  };
}

class BackupEntry {
  const BackupEntry({
    required this.id,
    required this.typeId,
    required this.name,
    required this.dueDate,
    required this.history,
    this.amount,
    this.direction,
    this.mode,
    this.currency,
    this.exec,
    this.repeat,
    this.unit,
    this.every,
    this.anchorDay,
    this.tenorTotal,
    this.paidCount,
    this.completed,
    this.stopped,
    this.remOn,
    this.rem,
    this.notes,
    this.autoFrom,
    this.autoSkip,
  });

  final String id;
  final String typeId;
  final String name;
  final String dueDate;
  final double? amount;
  final String? direction;
  final String? mode;
  final String? currency;
  final String? exec;
  final bool? repeat;
  final String? unit;
  final int? every;
  final int? anchorDay;
  final int? tenorTotal;
  final int? paidCount;
  final bool? completed;
  final String? stopped;
  final bool? remOn;
  final List<int>? rem;
  final String? notes;
  final String? autoFrom;
  final String? autoSkip;
  final List<BackupHistory> history;

  factory BackupEntry.fromJson(Map<String, dynamic> json) {
    return BackupEntry(
      id: asString(json['id']),
      typeId: asString(json['typeId']),
      name: asString(json['name']),
      dueDate: asString(json['dueDate']),
      amount: json['amount'] == null ? null : asDouble(json['amount']),
      direction: json['direction'] as String?,
      mode: json['mode'] as String?,
      currency: json['currency'] as String?,
      exec: json['exec'] as String?,
      repeat: json['repeat'] as bool?,
      unit: json['unit'] as String?,
      every: json['every'] == null ? null : asInt(json['every']),
      anchorDay: json['anchorDay'] == null ? null : asInt(json['anchorDay']),
      tenorTotal: json['tenorTotal'] == null ? null : asInt(json['tenorTotal']),
      paidCount: json['paidCount'] == null ? null : asInt(json['paidCount']),
      completed: json['completed'] as bool?,
      stopped: json['stopped'] as String?,
      remOn: json['remOn'] as bool?,
      rem: json['rem'] == null ? null : asIntList(json['rem']),
      notes: json['notes'] as String?,
      autoFrom: json['autoFrom'] as String?,
      autoSkip: json['autoSkip'] as String?,
      history: (json['history'] as List)
          .map((e) => BackupHistory.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'typeId': typeId,
    'name': name,
    'dueDate': dueDate,
    'amount': amount,
    'direction': direction,
    'mode': mode,
    'currency': currency,
    'exec': exec,
    'repeat': repeat,
    'unit': unit,
    'every': every,
    'anchorDay': anchorDay,
    'tenorTotal': tenorTotal,
    'paidCount': paidCount,
    'completed': completed,
    'stopped': stopped,
    'remOn': remOn,
    'rem': rem,
    'notes': notes,
    'autoFrom': autoFrom,
    'autoSkip': autoSkip,
    'history': history.map((e) => e.toJson()).toList(),
  };
}

class BackupHistory {
  const BackupHistory({
    required this.id,
    required this.name,
    required this.date,
    required this.amount,
    this.forPeriod,
    this.cur,
    this.idr,
    this.auto,
    this.prev,
    this.pa,
  });

  final String id;
  final String name;
  final String date;
  final double amount;
  final String? forPeriod;
  final String? cur;
  final double? idr;
  final bool? auto;
  final BackupHistoryPrev? prev;

  /// Nominal jadwal sebelum perubahan (untuk keperluan undo).
  final double? pa;

  factory BackupHistory.fromJson(Map<String, dynamic> json) {
    return BackupHistory(
      id: asString(json['id']),
      name: asString(json['name']),
      date: asString(json['date']),
      amount: asDouble(json['amount']),
      forPeriod: json['forPeriod'] as String?,
      cur: json['cur'] as String?,
      idr: json['idr'] == null ? null : asDouble(json['idr']),
      auto: json['auto'] as bool?,
      prev: json['prev'] == null
          ? null
          : BackupHistoryPrev.fromJson(json['prev'] as Map<String, dynamic>),
      pa: json['pa'] == null ? null : asDouble(json['pa']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'date': date,
    'amount': amount,
    'forPeriod': forPeriod,
    'cur': cur,
    'idr': idr,
    'auto': auto,
    'prev': prev?.toJson(),
    'pa': pa,
  };
}

class BackupHistoryPrev {
  const BackupHistoryPrev({this.dueDate, this.paidCount});

  final String? dueDate;
  final int? paidCount;

  factory BackupHistoryPrev.fromJson(Map<String, dynamic> json) {
    return BackupHistoryPrev(
      dueDate: json['dueDate'] as String?,
      paidCount: json['paidCount'] == null ? null : asInt(json['paidCount']),
    );
  }

  Map<String, dynamic> toJson() => {'dueDate': dueDate, 'paidCount': paidCount};
}

class BackupSettings {
  const BackupSettings({
    required this.theme,
    required this.defaultRem,
    required this.name,
    required this.usdRate,
  });

  final String theme;
  final List<int> defaultRem;
  final String? name;
  final double usdRate;

  factory BackupSettings.fromJson(Map<String, dynamic> json) {
    return BackupSettings(
      theme: asString(json['theme']),
      defaultRem: asIntList(json['defaultRem']),
      name: json['name'] as String?,
      usdRate: asDouble(json['usdRate']),
    );
  }

  Map<String, dynamic> toJson() => {
    'theme': theme,
    'defaultRem': defaultRem,
    'name': name,
    'usdRate': usdRate,
  };
}
