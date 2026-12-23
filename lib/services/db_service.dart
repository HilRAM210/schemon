/// Akses SQLite lokal sebagai cache offline.
///
/// Selain tabel terstruktur (types/entries/history/meta), versi 2 menambah
/// tabel `api_cache` untuk menyimpan respons GET sehingga layar tetap terbaca
/// saat offline.
library;

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'api_cache.dart';

class DbService implements ApiCache {
  static const _dbName = 'schemon.db';
  static const _dbVersion = 3;

  Database? _database;

  Future<Database> get database async => _database ??= await _open();

  Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), _dbName);
    return openDatabase(
      path,
      version: _dbVersion,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        await _createSchema(db, version);
        await _createApiCache(db);
        await _createSnapshots(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) await _createApiCache(db);
        if (oldVersion < 3) await _createSnapshots(db);
      },
    );
  }

  Future<void> _createApiCache(Database db) => db.execute('''
      CREATE TABLE IF NOT EXISTS api_cache (
        key TEXT PRIMARY KEY,
        payload TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

  Future<void> _createSnapshots(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS snapshot_meta (
        resource TEXT PRIMARY KEY,
        synced_at TEXT NOT NULL,
        complete INTEGER NOT NULL,
        count INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS snapshot_items (
        resource TEXT NOT NULL,
        id TEXT NOT NULL,
        payload TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        PRIMARY KEY (resource, id)
      )
    ''');
  }

  @override
  Future<String?> read(String key) async {
    final rows = await (await database).query(
      'api_cache',
      columns: ['payload'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['payload'] as String?;
  }

  @override
  Future<void> write(String key, String payload) async {
    await (await database).insert('api_cache', {
      'key': key,
      'payload': payload,
      'updated_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> clear() async {
    final db = await database;
    await db.delete('api_cache');
    await db.delete('snapshot_items');
    await db.delete('snapshot_meta');
  }

  Future<void> _createSchema(Database db, int version) async {
    await db.execute('''
      CREATE TABLE types (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        icon TEXT NOT NULL,
        color TEXT NOT NULL,
        direction TEXT NOT NULL,
        mode TEXT NOT NULL,
        repeat INTEGER NOT NULL,
        unit TEXT NOT NULL,
        every INTEGER NOT NULL,
        tenor_on INTEGER NOT NULL,
        tenor INTEGER NOT NULL,
        rem TEXT NOT NULL,
        exec TEXT NOT NULL,
        active INTEGER NOT NULL,
        hint TEXT,
        sort_order INTEGER NOT NULL,
        usage_count INTEGER NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE entries (
        id TEXT PRIMARY KEY,
        type_id TEXT NOT NULL,
        name TEXT NOT NULL,
        amount REAL NOT NULL,
        currency TEXT NOT NULL,
        mode TEXT NOT NULL,
        exec TEXT NOT NULL,
        direction TEXT NOT NULL,
        due_date TEXT NOT NULL,
        repeat INTEGER NOT NULL,
        unit TEXT NOT NULL,
        every INTEGER NOT NULL,
        anchor_day INTEGER NOT NULL,
        tenor_total INTEGER,
        paid_count INTEGER NOT NULL,
        completed INTEGER NOT NULL,
        stopped TEXT,
        rem TEXT NOT NULL,
        notes TEXT,
        auto_from TEXT NOT NULL,
        auto_skip TEXT,
        status TEXT NOT NULL,
        open_amount INTEGER NOT NULL,
        payload TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE history (
        id TEXT PRIMARY KEY,
        entry_id TEXT NOT NULL,
        entry_name TEXT NOT NULL,
        type_id TEXT NOT NULL,
        type_name TEXT NOT NULL,
        direction TEXT NOT NULL,
        date TEXT NOT NULL,
        for_period TEXT,
        amount REAL NOT NULL,
        currency TEXT NOT NULL,
        idr_amount REAL,
        auto INTEGER NOT NULL,
        last INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE meta (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }
}
