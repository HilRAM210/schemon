/// Objek request body untuk mutasi API (buat/ubah data).
library;

import '../utils/date_helper.dart';
import '../utils/json_helper.dart';
import 'backup.dart';
import 'enums.dart';

/// `POST /v1/types`. Field selain `name` memakai bawaan server bila kosong.
class TypeInput {
  const TypeInput({
    required this.name,
    this.icon,
    this.color,
    this.direction,
    this.mode,
    this.exec,
    this.repeat,
    this.unit,
    this.every,
    this.tenorOn,
    this.tenor,
    this.rem,
    this.hint,
  });

  final String name;
  final String? icon;
  final TypeColor? color;
  final Direction? direction;
  final EntryMode? mode;
  final Exec? exec;
  final bool? repeat;
  final ScheduleUnit? unit;
  final int? every;
  final bool? tenorOn;
  final int? tenor;
  final List<int>? rem;
  final String? hint;

  Map<String, dynamic> toJson() => {
    'name': name,
    if (icon != null) 'icon': icon,
    if (color != null) 'color': color!.wire,
    if (direction != null) 'direction': direction!.wire,
    if (mode != null) 'mode': mode!.wire,
    if (exec != null) 'exec': exec!.wire,
    if (repeat != null) 'repeat': repeat,
    if (unit != null) 'unit': unit!.wire,
    if (every != null) 'every': every,
    if (tenorOn != null) 'tenorOn': tenorOn,
    if (tenor != null) 'tenor': tenor,
    if (rem != null) 'rem': rem,
    if (hint != null) 'hint': hint,
  };
}

/// `PATCH /v1/types/{id}`. Semua field opsional, kirim yang berubah saja.
class TypeUpdate {
  const TypeUpdate({
    this.name,
    this.icon,
    this.color,
    this.direction,
    this.mode,
    this.exec,
    this.repeat,
    this.unit,
    this.every,
    this.tenorOn,
    this.tenor,
    this.rem,
    this.hint,
  });

  final String? name;
  final String? icon;
  final TypeColor? color;
  final Direction? direction;
  final EntryMode? mode;
  final Exec? exec;
  final bool? repeat;
  final ScheduleUnit? unit;
  final int? every;
  final bool? tenorOn;
  final int? tenor;
  final List<int>? rem;
  final String? hint;

  Map<String, dynamic> toJson() => {
    if (name != null) 'name': name,
    if (icon != null) 'icon': icon,
    if (color != null) 'color': color!.wire,
    if (direction != null) 'direction': direction!.wire,
    if (mode != null) 'mode': mode!.wire,
    if (exec != null) 'exec': exec!.wire,
    if (repeat != null) 'repeat': repeat,
    if (unit != null) 'unit': unit!.wire,
    if (every != null) 'every': every,
    if (tenorOn != null) 'tenorOn': tenorOn,
    if (tenor != null) 'tenor': tenor,
    if (rem != null) 'rem': rem,
    if (hint != null) 'hint': hint,
  };
}

/// `POST /v1/entries`.
class EntryInput {
  const EntryInput({
    required this.typeId,
    required this.name,
    required this.dueDate,
    this.mode,
    this.currency,
    this.amount,
    this.exec,
    this.repeat,
    this.unit,
    this.every,
    this.tenorTotal,
    this.rem,
    this.notes,
  });

  final String typeId;
  final String name;
  final DateTime dueDate;
  final EntryMode? mode;
  final Currency? currency;
  final double? amount;
  final Exec? exec;
  final bool? repeat;
  final ScheduleUnit? unit;
  final int? every;
  final int? tenorTotal;
  final List<int>? rem;
  final String? notes;

  Map<String, dynamic> toJson() => {
    'typeId': typeId,
    'name': name,
    'dueDate': toYmd(dueDate),
    if (mode != null) 'mode': mode!.wire,
    if (currency != null) 'currency': currency!.wire,
    if (amount != null) 'amount': amount,
    if (exec != null) 'exec': exec!.wire,
    if (repeat != null) 'repeat': repeat,
    if (unit != null) 'unit': unit!.wire,
    if (every != null) 'every': every,
    if (tenorTotal != null) 'tenorTotal': tenorTotal,
    if (rem != null) 'rem': rem,
    if (notes != null) 'notes': notes,
  };
}

/// `PATCH /v1/entries/{id}`. Semua field opsional; field yang tidak diisi
/// dibiarkan apa adanya di server.
class EntryUpdate {
  const EntryUpdate({
    this.typeId,
    this.name,
    this.dueDate,
    this.mode,
    this.currency,
    this.amount,
    this.exec,
    this.repeat,
    this.unit,
    this.every,
    this.tenorTotal,
    this.rem,
    this.notes,
    this.clearTenorTotal = false,
  });

  final String? typeId;
  final String? name;
  final DateTime? dueDate;
  final EntryMode? mode;
  final Currency? currency;
  final double? amount;
  final Exec? exec;
  final bool? repeat;
  final ScheduleUnit? unit;
  final int? every;
  final int? tenorTotal;
  final List<int>? rem;
  final String? notes;

  /// Kirim `tenorTotal: null` untuk menghapus tenor jadwal. Tanpa flag ini
  /// field null tidak dikirim, jadi tenor lama tetap tersimpan di server.
  final bool clearTenorTotal;

  Map<String, dynamic> toJson() => {
    if (typeId != null) 'typeId': typeId,
    if (name != null) 'name': name,
    if (dueDate != null) 'dueDate': toYmd(dueDate!),
    if (mode != null) 'mode': mode!.wire,
    if (currency != null) 'currency': currency!.wire,
    if (amount != null) 'amount': amount,
    if (exec != null) 'exec': exec!.wire,
    if (repeat != null) 'repeat': repeat,
    if (unit != null) 'unit': unit!.wire,
    if (every != null) 'every': every,
    if (clearTenorTotal)
      'tenorTotal': null
    else if (tenorTotal != null)
      'tenorTotal': tenorTotal,
    if (rem != null) 'rem': rem,
    if (notes != null) 'notes': notes,
  };
}

/// `PATCH /v1/me`. `nickname` bernilai `''` berarti menghapus nama panggilan.
/// Kurs USD bersifat read-only dan tidak dapat diubah user.
class UpdateMeRequest {
  const UpdateMeRequest({this.nickname, this.theme, this.defaultRem, this.tz});

  final String? nickname;
  final ThemePref? theme;
  final List<int>? defaultRem;
  final String? tz;

  Map<String, dynamic> toJson() => {
    if (nickname != null) 'nickname': nickname,
    if (theme != null) 'theme': theme!.wire,
    if (defaultRem != null) 'defaultRem': defaultRem,
    if (tz != null) 'tz': tz,
  };
}

/// `POST /v1/me/devices`.
class RegisterDeviceRequest {
  const RegisterDeviceRequest({
    required this.token,
    this.kind = 'fid',
    this.platform = 'android',
  });

  /// Identifier push (diperlakukan server sebagai string opaque): FID dari
  /// callback `onRegistered`, atau registration token legacy.
  final String token;

  /// `fid` = Firebase Installation ID (default), `token` = registration token
  /// legacy yang deprecated.
  final String kind;
  final String platform;

  Map<String, dynamic> toJson() => {
    'token': token,
    'kind': kind,
    'platform': platform,
  };
}

/// `POST /v1/data/import`.
class ImportRequest {
  const ImportRequest({required this.payload, this.mode = 'replace'});

  final Backup payload;

  /// `'replace'` menimpa semua data, `'merge'` menggabungkan.
  final String mode;

  Map<String, dynamic> toJson() => {'mode': mode, 'payload': payload.toJson()};
}

/// Hasil `POST /v1/data/import`.
class ImportResult {
  const ImportResult({
    required this.message,
    required this.types,
    required this.entries,
    required this.history,
    required this.skipped,
  });

  final String message;
  final int types;
  final int entries;
  final int history;
  final int skipped;

  factory ImportResult.fromJson(Map<String, dynamic> json) {
    final imported = json['imported'] as Map<String, dynamic>? ?? const {};
    return ImportResult(
      message: asString(json['message']),
      types: asInt(imported['types']),
      entries: asInt(imported['entries']),
      history: asInt(imported['history']),
      skipped: asInt(json['skipped']),
    );
  }
}
