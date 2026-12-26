import 'package:sqflite/sqflite.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/database.dart';
import '../core/models.dart';
import '../core/rules.dart';

class CargoRepositoryException implements Exception {
  const CargoRepositoryException(this.message);

  final String message;
}

abstract class AuthRepository {
  Future<String?> currentUserId();
  Future<void> signOut();
  Future<AppUser?> register({
    required String name,
    required String phone,
    required String password,
  });
  Future<AppUser?> login({required String phone, required String password});
  Future<AppUser?> findById(String id);
}

class SqliteAuthRepository implements AuthRepository {
  Future<Database> get _db => AppDatabase.instance.database;

  @override
  Future<String?> currentUserId() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getString('session_user_id');
  }

  @override
  Future<void> signOut() async {}

  @override
  Future<AppUser?> register({
    required String name,
    required String phone,
    required String password,
  }) async {
    final db = await _db;
    return db.transaction((txn) async {
      final exists = await txn.query(
        'users',
        where: 'phone = ?',
        whereArgs: [phone.trim()],
        limit: 1,
      );
      if (exists.isNotEmpty) return null;
      final salt = DateTime.now().microsecondsSinceEpoch.toString();
      final hash = AppDatabase.instance.hashPassword(salt, password);
      for (var attempt = 0; attempt < 10; attempt++) {
        final pricingId = CargoRules.generatePricingId();
        final duplicatePricingId = await txn.query(
          'users',
          columns: ['id'],
          where: 'pricing_id = ?',
          whereArgs: [pricingId],
          limit: 1,
        );
        if (duplicatePricingId.isNotEmpty) continue;
        final id = await txn.insert('users', {
          'name': name.trim(),
          'phone': phone.trim(),
          'pricing_id': pricingId,
          'password_hash': hash,
          'password_salt': salt,
          'role': 'user',
        });
        return AppUser(
          id: id.toString(),
          name: name.trim(),
          phone: phone.trim(),
          pricingId: pricingId,
          role: UserRole.user,
        );
      }
      throw StateError('Давхцаагүй хэрэглэгчийн ID үүсгэж чадсангүй');
    });
  }

  @override
  Future<AppUser?> login({
    required String phone,
    required String password,
  }) async {
    final db = await _db;
    final rows = await db.query(
      'users',
      where: 'phone = ?',
      whereArgs: [phone],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    final salt = row['password_salt'] as String;
    final hash = AppDatabase.instance.hashPassword(salt, password);
    if (hash != row['password_hash']) return null;
    return AppUser.fromMap(row);
  }

  @override
  Future<AppUser?> findById(String id) async {
    final db = await _db;
    final rows = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [int.tryParse(id)],
      limit: 1,
    );
    return rows.isEmpty ? null : AppUser.fromMap(rows.first);
  }
}

abstract class CargoRepository {
  Future<List<Cargo>> getForUser(String ownerId);
  Future<List<Cargo>> getAll({String query = '', CargoStatus? status});
  Future<Cargo?> getById(String id);
  Future<bool> createCargo({
    required AppUser owner,
    required String trackCode,
    required String description,
  });
  Future<bool> updateCargo({
    required String id,
    required String ownerId,
    required String trackCode,
    required String description,
  });
  Future<bool> deleteCargo(String id, String ownerId);
  Future<bool> setWeight(String cargoId, double weight, int tariff);
  Future<bool> advanceStatus(String cargoId);
  Future<List<StatusHistory>> getHistory(String cargoId);
  Future<Map<CargoStatus, int>> countByStatus();
}

class SqliteCargoRepository implements CargoRepository {
  Future<Database> get _db => AppDatabase.instance.database;

  Future<List<Cargo>> _joinRows(List<Map<String, Object?>> rows) async {
    return rows.map((row) => _cargoFromJoined(row)).toList();
  }

  Cargo _cargoFromJoined(Map<String, Object?> row) => Cargo(
    id: (row['id'] as Object).toString(),
    ownerId: (row['owner_id'] as Object).toString(),
    ownerName: row['owner_name'] as String,
    ownerPhone: row['owner_phone'] as String,
    ownerPricingId: row['owner_pricing_id'] as int,
    trackCode: row['track_code'] as String,
    description: row['description'] as String,
    status: CargoStatusText.fromString(row['status'] as String),
    weight: row['weight'] == null ? null : (row['weight'] as num).toDouble(),
    price: row['price'] == null ? null : row['price'] as int,
    createdAt: row['created_at'] as String,
    updatedAt: row['updated_at'] as String,
  );

  String get _join => '''
    SELECT c.*, u.name AS owner_name, u.phone AS owner_phone,
           u.pricing_id AS owner_pricing_id
    FROM cargos c JOIN users u ON u.id = c.owner_id
  ''';

  @override
  Future<List<Cargo>> getForUser(String ownerId) async {
    final db = await _db;
    final rows = await db.rawQuery(
      '$_join WHERE c.owner_id = ? ORDER BY c.created_at DESC',
      [int.tryParse(ownerId)],
    );
    return _joinRows(rows);
  }

  @override
  Future<List<Cargo>> getAll({String query = '', CargoStatus? status}) async {
    final db = await _db;
    final clauses = <String>[];
    final args = <Object?>[];
    if (query.trim().isNotEmpty) {
      clauses.add('(c.track_code LIKE ? OR u.phone LIKE ?)');
      final text = '%${query.trim().toUpperCase()}%';
      args.addAll([text, text]);
    }
    if (status != null) {
      clauses.add('c.status = ?');
      args.add(status.name);
    }
    final where = clauses.isEmpty ? '' : ' WHERE ${clauses.join(' AND ')}';
    final rows = await db.rawQuery(
      '$_join$where ORDER BY c.created_at DESC',
      args,
    );
    return _joinRows(rows);
  }

  @override
  Future<Cargo?> getById(String id) async {
    final db = await _db;
    final rows = await db.rawQuery('$_join WHERE c.id = ?', [int.tryParse(id)]);
    return rows.isEmpty ? null : _cargoFromJoined(rows.first);
  }

  @override
  Future<bool> createCargo({
    required AppUser owner,
    required String trackCode,
    required String description,
  }) async {
    final db = await _db;
    final code = trackCode.trim().toUpperCase();
    final duplicate = await db.query(
      'cargos',
      where: 'UPPER(track_code) = ?',
      whereArgs: [code],
      limit: 1,
    );
    if (duplicate.isNotEmpty) return false;
    final now = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      final id = await txn.insert('cargos', {
        'owner_id': int.tryParse(owner.id),
        'track_code': code,
        'description': description.trim(),
        'status': CargoStatus.registered.name,
        'weight': null,
        'price': null,
        'created_at': now,
        'updated_at': now,
      });
      await txn.insert('status_history', {
        'cargo_id': id,
        'status': CargoStatus.registered.name,
        'changed_at': now,
      });
    });
    return true;
  }

  @override
  Future<bool> updateCargo({
    required String id,
    required String ownerId,
    required String trackCode,
    required String description,
  }) async {
    final db = await _db;
    final code = trackCode.trim().toUpperCase();
    final current = await db.query(
      'cargos',
      where: 'id = ? AND owner_id = ? AND status = ?',
      whereArgs: [
        int.tryParse(id),
        int.tryParse(ownerId),
        CargoStatus.registered.name,
      ],
      limit: 1,
    );
    if (current.isEmpty) return false;
    final duplicate = await db.rawQuery(
      'SELECT id FROM cargos WHERE UPPER(track_code) = ? AND id != ? LIMIT 1',
      [code, int.tryParse(id)],
    );
    if (duplicate.isNotEmpty) return false;
    await db.update(
      'cargos',
      {
        'track_code': code,
        'description': description.trim(),
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [int.tryParse(id)],
    );
    return true;
  }

  @override
  Future<bool> deleteCargo(String id, String ownerId) async {
    final db = await _db;
    final deleted = await db.delete(
      'cargos',
      where: 'id = ? AND owner_id = ? AND status = ?',
      whereArgs: [
        int.tryParse(id),
        int.tryParse(ownerId),
        CargoStatus.registered.name,
      ],
    );
    return deleted == 1;
  }

  @override
  Future<bool> setWeight(String cargoId, double weight, int tariff) async {
    if (weight <= 0 || weight > 1000) return false;
    final db = await _db;
    final cargo = await db.query(
      'cargos',
      where: 'id = ?',
      whereArgs: [int.tryParse(cargoId)],
      limit: 1,
    );
    if (cargo.isEmpty ||
        cargo.first['status'] != CargoStatus.atWarehouse.name) {
      return false;
    }
    final price = CargoRules.calculatePrice(weight, tariff);
    await db.update(
      'cargos',
      {
        'weight': weight,
        'price': price,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [int.tryParse(cargoId)],
    );
    return true;
  }

  @override
  Future<bool> advanceStatus(String cargoId) async {
    final db = await _db;
    return db.transaction((txn) async {
      final rows = await txn.query(
        'cargos',
        where: 'id = ?',
        whereArgs: [int.tryParse(cargoId)],
        limit: 1,
      );
      if (rows.isEmpty) return false;
      final cargo = Cargo.fromMap({
        ...rows.first,
        'owner_name': '',
        'owner_phone': '',
        'owner_pricing_id': 10000000,
      });
      final next = CargoRules.nextStatus(cargo);
      if (next == null) return false;
      if (next == CargoStatus.inTransit && cargo.weight == null) return false;
      final now = DateTime.now().toIso8601String();
      await txn.update(
        'cargos',
        {'status': next.name, 'updated_at': now},
        where: 'id = ?',
        whereArgs: [cargoId],
      );
      await txn.insert('status_history', {
        'cargo_id': int.tryParse(cargoId),
        'status': next.name,
        'changed_at': now,
      });
      return true;
    });
  }

  @override
  Future<List<StatusHistory>> getHistory(String cargoId) async {
    final db = await _db;
    final rows = await db.query(
      'status_history',
      where: 'cargo_id = ?',
      whereArgs: [int.tryParse(cargoId)],
      orderBy: 'changed_at ASC',
    );
    return rows.map(StatusHistory.fromMap).toList();
  }

  @override
  Future<Map<CargoStatus, int>> countByStatus() async {
    final db = await _db;
    final rows = await db.rawQuery(
      'SELECT status, COUNT(*) AS count FROM cargos GROUP BY status',
    );
    final result = {for (final status in CargoStatus.values) status: 0};
    for (final row in rows) {
      final status = CargoStatusText.fromString(row['status'] as String);
      result[status] = row['count'] as int;
    }
    return result;
  }
}
