import 'dart:convert';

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
      version: 2,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            phone TEXT NOT NULL UNIQUE,
            student_code TEXT NOT NULL DEFAULT '',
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
        await _seedAdmin(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          final columns = await db.rawQuery('PRAGMA table_info(users)');
          final hasStudentCode =
              columns.any((column) => column['name'] == 'student_code');
          if (!hasStudentCode) {
            await db.execute(
              "ALTER TABLE users ADD COLUMN student_code TEXT NOT NULL DEFAULT ''",
            );
          }
        }
      },
    );
  }

  Future<void> _seedAdmin(Database db) async {
    const phone = '90000000';
    const password = '123456';
    final salt = 'cargo-admin-salt';
    final hash = sha256.convert(utf8.encode('$salt$password')).toString();
    await db.insert('users', {
      'name': 'Админ',
      'phone': phone,
      'student_code': 'ADMIN',
      'password_hash': hash,
      'password_salt': salt,
      'role': 'admin',
    });
  }

  String hashPassword(String salt, String password) =>
      sha256.convert(utf8.encode('$salt$password')).toString();
}
