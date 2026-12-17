/// Jadwal: satu item tagihan/langganan/cicilan/gaji yang berulang.
library;

import '../utils/date_helper.dart';
import '../utils/json_helper.dart';
import 'enums.dart';
import 'schedule_type.dart';

class Entry {
  const Entry({
    required this.id,
    required this.typeId,
    required this.name,
    required this.amount,
    required this.currency,
    required this.mode,
    required this.exec,
    required this.direction,
    required this.dueDate,
    required this.repeat,
    required this.unit,
    required this.every,
    required this.anchorDay,
    required this.tenorTotal,
    required this.paidCount,
    required this.completed,
    required this.stopped,
    required this.rem,
    required this.notes,
    required this.autoFrom,
    required this.autoSkip,
    required this.status,
    required this.openAmount,
    required this.createdAt,
    required this.updatedAt,
    required this.type,
    this.skips = const [],
    this.canUndoSkip = false,
  });

  final String id;
  final String typeId;
  final String name;

  /// 0 untuk mode `open` (nominal diisi saat jadwal diselesaikan).
  final double amount;
  final Currency currency;
  final EntryMode mode;
  final Exec exec;
  final Direction direction;
  final DateTime dueDate;
  final bool repeat;
  final ScheduleUnit unit;
  final int every;

  /// Tanggal asli jatuh tempo; dipakai server menghitung periode bulanan
  /// (mis. tanggal 31 → 28 Feb → 31 Mar).
  final int anchorDay;
  final int? tenorTotal;
  final int paidCount;
  final bool completed;
  final DateTime? stopped;
  final List<int> rem;
  final String? notes;
  final DateTime autoFrom;

  /// Periode yang menunggu konfirmasi manual setelah aksi undo pada jadwal auto.
  final DateTime? autoSkip;

  /// Status turunan dari server (overdue/today/soon/upcoming/done).
  final EntryStatus status;
  final bool openAmount;
  final DateTime createdAt;
  final DateTime updatedAt;
  final TypeSummary type;

  /// Periode yang dilewati, terbaru dulu. Detail biasanya menampilkan
  /// maksimal 2 baris "Dilewati".
  final List<EntrySkip> skips;

  /// `true` bila tombol "Batalkan" pada baris Dilewati teratas boleh tampil
  /// (skip terbaru, jadwal belum dihentikan, dan periode berikutnya masih
  /// tepat setelahnya).
  final bool canUndoSkip;

  /// Jatuh tempo periode berikutnya sesuai interval dan anchorDay.
  DateTime get nextDueDate =>
      addInterval(dueDate, unit, every, anchorDay: anchorDay);

  /// Jadwal memenuhi syarat dicatat otomatis oleh server.
  bool get canAutoRun =>
      stopped == null &&
      exec == Exec.auto &&
      mode == EntryMode.fixed &&
      amount > 0;

  /// Periode saat ini akan dicatat otomatis saat jatuh tempo tiba.
  bool get willAutoRun {
    if (!canAutoRun || completed) return false;
    final due = dateOnly(dueDate);
    final from = dateOnly(autoFrom);
    final skip = autoSkip;
    return !due.isBefore(from) && (skip == null || !isSameDay(due, skip));
  }

  /// Toggle Otomatis tampil hanya untuk jadwal tetap yang masih aktif.
  bool get canToggleAuto =>
      mode == EntryMode.fixed && amount > 0 && stopped == null && !completed;

  /// Jadwal boleh dilewati atau dihentikan.
  bool get canSkip => !completed && repeat && tenorTotal == null;

  /// Resume butuh jatuh tempo baru: jadwal sudah berstatus selesai dan periode
  /// berjalan sudah lewat (aturan `POST /v1/entries/{id}/resume`). Di luar itu
  /// cukup diaktifkan lagi dan jadwal dilanjutkan apa adanya.
  bool needsResumeDate(DateTime today) =>
      completed && dueDate.isBefore(dateOnly(today));

  factory Entry.fromJson(Map<String, dynamic> json) {
    return Entry(
      id: asString(json['id']),
      typeId: asString(json['typeId']),
      name: asString(json['name']),
      amount: asDouble(json['amount']),
      currency: Currency.fromWire(json['currency'] as String?),
      mode: EntryMode.fromWire(json['mode'] as String?),
      exec: Exec.fromWire(json['exec'] as String?),
      direction: Direction.fromWire(json['direction'] as String?),
      dueDate: fromYmd(asString(json['dueDate'])),
      repeat: asBool(json['repeat']),
      unit: ScheduleUnit.fromWire(json['unit'] as String?),
      every: asInt(json['every']),
      anchorDay: asInt(json['anchorDay']),
      tenorTotal: json['tenorTotal'] == null ? null : asInt(json['tenorTotal']),
      paidCount: asInt(json['paidCount']),
      completed: asBool(json['completed']),
      stopped: asDateOrNull(json['stopped']),
      rem: asIntList(json['rem']),
      notes: json['notes'] as String?,
      autoFrom: asDate(asString(json['autoFrom'])),
      autoSkip: asDateOrNull(json['autoSkip']),
      status: EntryStatus.fromWire(json['status'] as String?),
      openAmount: asBool(json['openAmount']),
      createdAt: asDate(json['createdAt']),
      updatedAt: asDate(json['updatedAt']),
      type: TypeSummary.fromJson(json['type'] as Map<String, dynamic>),
      skips: (json['skips'] as List? ?? const [])
          .map((e) => EntrySkip.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      canUndoSkip: asBool(json['canUndoSkip']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'typeId': typeId,
    'name': name,
    'amount': amount,
    'currency': currency.wire,
    'mode': mode.wire,
    'exec': exec.wire,
    'direction': direction.wire,
    'dueDate': toYmd(dueDate),
    'repeat': repeat,
    'unit': unit.wire,
    'every': every,
    'anchorDay': anchorDay,
    'tenorTotal': tenorTotal,
    'paidCount': paidCount,
    'completed': completed,
    'stopped': stopped == null ? null : toYmd(stopped!),
    'rem': rem,
    'notes': notes,
    'autoFrom': toYmd(autoFrom),
    'autoSkip': autoSkip == null ? null : toYmd(autoSkip!),
    'status': status.wire,
    'openAmount': openAmount,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'type': type.toJson(),
    'skips': skips.map((e) => e.toJson()).toList(),
    'canUndoSkip': canUndoSkip,
  };
}

/// Satu periode yang dilewati (`Entry.skips`).
class EntrySkip {
  const EntrySkip({required this.id, required this.period, required this.date});

  final String id;

  /// Periode yang dilewati (tanggal jatuh tempo yang dilewati).
  final DateTime period;

  /// Tanggal saat periode itu dilewati.
  final DateTime date;

  factory EntrySkip.fromJson(Map<String, dynamic> json) {
    return EntrySkip(
      id: asString(json['id']),
      period: fromYmd(asString(json['period'])),
      date: fromYmd(asString(json['date'])),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'period': toYmd(period),
    'date': toYmd(date),
  };
}
