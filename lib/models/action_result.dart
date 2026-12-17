/// Hasil aksi pada jadwal/riwayat (`ActionResult`, `HistoryActionResult`).
library;

import '../utils/json_helper.dart';
import 'entry.dart';

class ActionResult {
  const ActionResult({
    required this.entry,
    required this.historyIds,
    required this.message,
    required this.done,
    required this.undone,
  });

  /// Kondisi jadwal setelah aksi dijalankan.
  final Entry entry;

  /// ID riwayat yang baru dibuat, untuk aksi "Urungkan".
  final List<String> historyIds;

  /// Pesan siap tampil (toast), berbahasa Indonesia dari server.
  final String message;

  /// `true` bila tenor baru saja lunas.
  final bool done;

  /// `true` bila aksi ini adalah pembatalan.
  final bool undone;

  factory ActionResult.fromJson(Map<String, dynamic> json) {
    return ActionResult(
      entry: Entry.fromJson(json['entry'] as Map<String, dynamic>),
      historyIds: (json['historyIds'] as List)
          .map((e) => e.toString())
          .toList(),
      message: asString(json['message']),
      done: asBool(json['done']),
      undone: asBool(json['undone']),
    );
  }
}

class HistoryActionResult {
  const HistoryActionResult({
    required this.entry,
    required this.message,
    required this.undone,
  });

  /// Jadwal yang terpengaruh; `null` bila hanya catatan yang diedit.
  final Entry? entry;
  final String message;
  final bool undone;

  factory HistoryActionResult.fromJson(Map<String, dynamic> json) {
    final entry = json['entry'];
    return HistoryActionResult(
      entry: entry == null
          ? null
          : Entry.fromJson(entry as Map<String, dynamic>),
      message: asString(json['message']),
      undone: asBool(json['undone']),
    );
  }
}

/// Hasil penghapusan jadwal (soft delete): pesan + batas waktu restore.
class DeleteEntryResult {
  const DeleteEntryResult({required this.message, this.restoreUntil});

  /// Pesan siap tampil (toast), mis. "Jadwal dihapus, bisa diurungkan".
  final String message;

  /// Batas waktu restore (24 jam sejak dihapus).
  final DateTime? restoreUntil;

  factory DeleteEntryResult.fromJson(Map<String, dynamic> json) {
    return DeleteEntryResult(
      message: asString(json['message']),
      restoreUntil: asDateOrNull(json['restoreUntil']),
    );
  }
}

/// Hasil pengembalian jadwal yang dihapus (`POST /v1/entries/{id}/restore`).
class RestoreResult {
  const RestoreResult({required this.entry, required this.message});

  final Entry entry;
  final String message;

  factory RestoreResult.fromJson(Map<String, dynamic> json) {
    return RestoreResult(
      entry: Entry.fromJson(json['entry'] as Map<String, dynamic>),
      message: asString(json['message']),
    );
  }
}
