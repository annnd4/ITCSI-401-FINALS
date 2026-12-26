import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();
  static Database? _database;

  Future<Database> get database async {
    _database ??= await _open();
    return _database!;
  }

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'cargo_app.db');
    return openDatabase(
      path,
      version: 5,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            phone TEXT NOT NULL UNIQUE,
            pricing_id INTEGER NOT NULL UNIQUE,
            password_hash TEXT NOT NULL,
            password_salt TEXT NOT NULL,
            role TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE cargos (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            owner_id INTEGER NOT NULL,
            track_code TEXT NOT NULL UNIQUE,
            description TEXT NOT NULL,
            status TEXT NOT NULL,
            weight REAL,
            price INTEGER,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            FOREIGN KEY(owner_id) REFERENCES users(id)
          )
        ''');
        await db.execute('''
          CREATE TABLE status_history (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            cargo_id INTEGER NOT NULL,
            status TEXT NOT NULL,
            changed_at TEXT NOT NULL,
            FOREIGN KEY(cargo_id) REFERENCES cargos(id) ON DELETE CASCADE
          )
        ''');
        await db.execute('''
          CREATE TABLE firebase_cargo_cache (
            track_code TEXT PRIMARY KEY,
            payload TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');
        await _seedAdmin(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 3) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS firebase_cargo_cache (
              track_code TEXT PRIMARY KEY,
              payload TEXT NOT NULL,
              updated_at TEXT NOT NULL
            )
          ''');
        }
        if (oldVersion < 4) {
          final columns = await db.rawQuery('PRAGMA table_info(users)');
          if (columns.any((column) => column['name'] == 'student_code')) {
            await db.execute('ALTER TABLE users DROP COLUMN student_code');
          }
        }
        if (oldVersion < 5) {
          final columns = await db.rawQuery('PRAGMA table_info(users)');
          final hasPricingId = columns.any(
            (column) => column['name'] == 'pricing_id',
          );
          if (!hasPricingId) {
            await db.execute('ALTER TABLE users ADD COLUMN pricing_id INTEGER');
          }
          final users = await db.query('users', columns: ['id', 'pricing_id']);
          final random = Random.secure();
          for (final user in users) {
            if (user['pricing_id'] != null) continue;
            int pricingId;
            do {
              pricingId = 10000000 + random.nextInt(90000000);
              final existing = await db.query(
                'users',
                columns: ['id'],
                where: 'pricing_id = ?',
                whereArgs: [pricingId],
                limit: 1,
              );
              if (existing.isEmpty) break;
            } while (true);
            await db.update(
              'users',
              {'pricing_id': pricingId},
              where: 'id = ?',
              whereArgs: [user['id']],
            );
          }
          await db.execute(
            'CREATE UNIQUE INDEX IF NOT EXISTS users_pricing_id_unique ON users(pricing_id)',
          );
        }
      },
    );
  }

  Future<void> _seedAdmin(Database db) async {
    const phone = '90000000';
    const password = '123456';
    final salt = 'cargo-admin-salt';
    final hash = sha256.convert(utf8.encode('$salt$password')).toString();
    final pricingId = 10000000 + Random.secure().nextInt(90000000);
    await db.insert('users', {
      'name': 'Админ',
      'phone': phone,
      'pricing_id': pricingId,
      'password_hash': hash,
      'password_salt': salt,
      'role': 'admin',
    });
  }

  String hashPassword(String salt, String password) =>
      sha256.convert(utf8.encode('$salt$password')).toString();
}
