/// Abstraksi snapshot lokal hasil sinkronisasi server (offline read).
///
/// Implementasi utama memakai tabel `snapshot_meta` + `snapshot_items` di
/// SQLite lewat [DbService]; test memakai versi in-memory.
library;

import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import 'db_service.dart';

abstract class OfflineStore {
  /// Ganti seluruh item satu resource secara atomik.
  Future<void> replaceResource(
    String resource,
    Map<String, Map<String, dynamic>> items, {
    bool complete = true,
  });

  /// Baca semua item satu resource (kosong bila belum pernah sinkron).
  Future<List<Map<String, dynamic>>> readResource(String resource);

  /// Waktu sinkron terakhir resource (null bila belum ada).
  Future<DateTime?> syncedAt(String resource);

  Future<void> clear();
}

class SqliteOfflineStore implements OfflineStore {
  SqliteOfflineStore(this._db);

  final DbService _db;

  @override
  Future<void> replaceResource(
    String resource,
    Map<String, Map<String, dynamic>> items, {
    bool complete = true,
  }) async {
    final db = await _db.database;
    final now = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      await txn.delete(
        'snapshot_items',
        where: 'resource = ?',
        whereArgs: [resource],
      );
      for (final entry in items.entries) {
        await txn.insert('snapshot_items', {
          'resource': resource,
          'id': entry.key,
          'payload': jsonEncode(entry.value),
          'updated_at': now,
        });
      }
      await txn.insert('snapshot_meta', {
        'resource': resource,
        'synced_at': now,
        'complete': complete ? 1 : 0,
        'count': items.length,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }

  @override
  Future<List<Map<String, dynamic>>> readResource(String resource) async {
    final db = await _db.database;
    final rows = await db.query(
      'snapshot_items',
      columns: ['payload'],
      where: 'resource = ?',
      whereArgs: [resource],
    );
    final result = <Map<String, dynamic>>[];
    for (final row in rows) {
      try {
        result.add(
          jsonDecode(row['payload'] as String) as Map<String, dynamic>,
        );
      } catch (_) {
        // Lewati baris rusak; resource lain tetap terbaca.
      }
    }
    return result;
  }

  @override
  Future<DateTime?> syncedAt(String resource) async {
    final db = await _db.database;
    final rows = await db.query(
      'snapshot_meta',
      columns: ['synced_at'],
      where: 'resource = ?',
      whereArgs: [resource],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return DateTime.tryParse(rows.first['synced_at'] as String? ?? '');
  }

  @override
  Future<void> clear() async {
    await _db.clear();
  }
}
