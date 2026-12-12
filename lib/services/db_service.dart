/// Akses SQLite lokal sebagai cache offline.
///
/// Skema tabel memirror model API; sinkronisasi data menyusul di fase offline.
/// Sementara database dibuka di awal agar skema dan migrasi siap dipakai.
library;

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class DbService {
  static const _dbName = 'schemon.db';
  static const _dbVersion = 1;

  Database? _database;

  Future<Database> get database async => _database ??= await _open();

  Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), _dbName);
    return openDatabase(
      path,
      version: _dbVersion,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _createSchema,
    );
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
