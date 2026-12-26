import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:sqflite/sqflite.dart';

import 'dart:convert';

import '../core/models.dart';
import '../core/rules.dart';
import '../core/database.dart';
import 'repositories.dart';

String phoneEmail(String phone) => '${phone.trim()}@cargo.app';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  @override
  Future<String?> currentUserId() async => _auth.currentUser?.uid;

  @override
  Future<void> signOut() => _auth.signOut();

  Future<int> _assignPricingId(
    DocumentReference<Map<String, dynamic>> profileRef,
    String uid,
  ) {
    return _firestore.runTransaction<int>((transaction) async {
      final profile = await transaction.get(profileRef);
      final currentId = profile.data()?['pricing_id'] as int?;
      if (currentId != null) return currentId;
      for (var attempt = 0; attempt < 10; attempt++) {
        final candidate = CargoRules.generatePricingId();
        final reservationRef = _firestore
            .collection('pricing_ids')
            .doc('$candidate');
        final reservation = await transaction.get(reservationRef);
        if (reservation.exists) continue;
        transaction.set(reservationRef, {'uid': uid});
        transaction.update(profileRef, {'pricing_id': candidate});
        return candidate;
      }
      throw StateError('Давхцаагүй хэрэглэгчийн ID үүсгэж чадсангүй');
    });
  }

  @override
  Future<AppUser?> register({
    required String name,
    required String phone,
    required String password,
  }) async {
    final email = phoneEmail(phone);
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final uid = credential.user!.uid;
      final profileRef = _firestore.collection('users').doc(uid);
      final pricingId = await _firestore.runTransaction<int>((
        transaction,
      ) async {
        for (var attempt = 0; attempt < 10; attempt++) {
          final candidate = CargoRules.generatePricingId();
          final reservationRef = _firestore
              .collection('pricing_ids')
              .doc('$candidate');
          final reservation = await transaction.get(reservationRef);
          if (reservation.exists) continue;
          transaction.set(reservationRef, {'uid': uid});
          transaction.set(profileRef, {
            'name': name.trim(),
            'phone': phone.trim(),
            'pricing_id': candidate,
            'role': 'user',
          });
          return candidate;
        }
        throw StateError('Давхцаагүй хэрэглэгчийн ID үүсгэж чадсангүй');
      });
      await credential.user!.updateDisplayName(name.trim());
      return AppUser(
        id: uid,
        name: name.trim(),
        phone: phone.trim(),
        pricingId: pricingId,
        role: UserRole.user,
      );
    } on FirebaseAuthException {
      return null;
    }
  }

  @override
  Future<AppUser?> login({
    required String phone,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: phoneEmail(phone),
        password: password,
      );
      final uid = credential.user!.uid;
      return await findById(uid);
    } on FirebaseAuthException {
      return null;
    }
  }

  @override
  Future<AppUser?> findById(String id) async {
    final snapshot = await _firestore.collection('users').doc(id).get();
    if (!snapshot.exists) return null;
    final data = snapshot.data()!;
    final pricingId =
        data['pricing_id'] as int? ??
        await _assignPricingId(snapshot.reference, id);
    return AppUser(
      id: id,
      name: data['name'] as String,
      phone: data['phone'] as String,
      pricingId: pricingId,
      role: data['role'] == 'admin' ? UserRole.admin : UserRole.user,
    );
  }
}

class FirestoreCargoRepository implements CargoRepository {
  FirestoreCargoRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Future<void> _mirrorUpsert(Cargo cargo) async {
    final db = await AppDatabase.instance.database;
    await db.insert('firebase_cargo_cache', {
      'track_code': cargo.trackCode,
      'payload': jsonEncode({
        'id': cargo.id,
        'owner_uid': cargo.ownerId,
        'owner_name': cargo.ownerName,
        'owner_phone': cargo.ownerPhone,
        'owner_pricing_id': cargo.ownerPricingId,
        'description': cargo.description,
        'status': cargo.status.name,
        'weight': cargo.weight,
        'price': cargo.price,
        'created_at': cargo.createdAt,
        'updated_at': cargo.updatedAt,
      }),
      'updated_at': cargo.updatedAt,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> _mirrorDelete(String trackCode) async {
    final db = await AppDatabase.instance.database;
    await db.delete(
      'firebase_cargo_cache',
      where: 'track_code = ?',
      whereArgs: [trackCode.toUpperCase()],
    );
  }

  Future<List<Cargo>> _readMirror() async {
    final db = await AppDatabase.instance.database;
    final rows = await db.query(
      'firebase_cargo_cache',
      orderBy: 'updated_at DESC',
    );
    return rows.map((row) {
      final data = jsonDecode(row['payload'] as String) as Map<String, dynamic>;
      return Cargo(
        id: data['id'] as String,
        ownerId: data['owner_uid'] as String,
        ownerName: data['owner_name'] as String,
        ownerPhone: data['owner_phone'] as String,
        ownerPricingId: data['owner_pricing_id'] as int? ?? 10000000,
        trackCode: data['id'] as String,
        description: data['description'] as String,
        status: CargoStatusText.fromString(data['status'] as String),
        weight: (data['weight'] as num?)?.toDouble(),
        price: data['price'] as int?,
        createdAt: data['created_at'] as String,
        updatedAt: data['updated_at'] as String,
      );
    }).toList();
  }

  Cargo _cargoFromDocument(DocumentSnapshot<Map<String, dynamic>> document) {
    final data = document.data()!;
    return Cargo(
      id: document.id,
      ownerId: data['owner_uid'] as String,
      ownerName: data['owner_name'] as String,
      ownerPhone: data['owner_phone'] as String,
      ownerPricingId: data['owner_pricing_id'] as int? ?? 10000000,
      trackCode: document.id,
      description: data['description'] as String,
      status: CargoStatusText.fromString(data['status'] as String),
      weight: (data['weight'] as num?)?.toDouble(),
      price: data['price'] as int?,
      createdAt: data['created_at'] as String,
      updatedAt: data['updated_at'] as String,
    );
  }

  @override
  Future<List<Cargo>> getForUser(String ownerId) async {
    try {
      final snapshot = await _firestore
          .collection('cargos')
          .where('owner_uid', isEqualTo: ownerId)
          .get();
      final result = snapshot.docs.map(_cargoFromDocument).toList();
      for (final cargo in result) {
        await _mirrorUpsert(cargo);
      }
      result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return result;
    } on FirebaseException {
      final cached = await _readMirror();
      return cached.where((cargo) => cargo.ownerId == ownerId).toList();
    }
  }

  @override
  Future<List<Cargo>> getAll({String query = '', CargoStatus? status}) async {
    try {
      Query<Map<String, dynamic>> request = _firestore.collection('cargos');
      if (status != null) {
        request = request.where('status', isEqualTo: status.name);
      }
      final snapshot = await request.get();
      var result = snapshot.docs.map(_cargoFromDocument).toList();
      for (final cargo in result) {
        await _mirrorUpsert(cargo);
      }
      final search = query.trim().toUpperCase();
      if (search.isNotEmpty) {
        result = result.where((cargo) {
          return cargo.trackCode.toUpperCase().contains(search) ||
              cargo.ownerPhone.contains(search);
        }).toList();
      }
      result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return result;
    } on FirebaseException {
      var result = await _readMirror();
      if (status != null) {
        result = result.where((cargo) => cargo.status == status).toList();
      }
      final search = query.trim().toUpperCase();
      if (search.isNotEmpty) {
        result = result.where((cargo) {
          return cargo.trackCode.toUpperCase().contains(search) ||
              cargo.ownerPhone.contains(search);
        }).toList();
      }
      return result;
    }
  }

  @override
  Future<Cargo?> getById(String id) async {
    try {
      final document = await _firestore
          .collection('cargos')
          .doc(id.toUpperCase())
          .get();
      if (!document.exists) return null;
      final cargo = _cargoFromDocument(document);
      await _mirrorUpsert(cargo);
      return cargo;
    } on FirebaseException {
      final cached = await _readMirror();
      for (final cargo in cached) {
        if (cargo.id == id.toUpperCase()) return cargo;
      }
      return null;
    }
  }

  @override
  Future<bool> createCargo({
    required AppUser owner,
    required String trackCode,
    required String description,
  }) async {
    final code = trackCode.trim().toUpperCase();
    final cargoRef = _firestore.collection('cargos').doc(code);
    final now = DateTime.now().toIso8601String();
    try {
      await _firestore.runTransaction((transaction) async {
        final existing = await transaction.get(cargoRef);
        if (existing.exists) throw StateError('duplicate');
        transaction.set(cargoRef, {
          'owner_uid': owner.id,
          'owner_name': owner.name,
          'owner_phone': owner.phone,
          'owner_pricing_id': owner.pricingId,
          'description': description.trim(),
          'status': CargoStatus.registered.name,
          'weight': null,
          'price': null,
          'created_at': now,
          'updated_at': now,
        });
        final historyRef = cargoRef
            .collection('history')
            .doc('${now}_registered');
        transaction.set(historyRef, {
          'status': CargoStatus.registered.name,
          'changed_at': now,
        });
      });
      final snapshot = await cargoRef.get();
      await _mirrorUpsert(_cargoFromDocument(snapshot));
      return true;
    } on StateError {
      return false;
    } on FirebaseException catch (error) {
      if (error.code == 'permission-denied') {
        throw const CargoRepositoryException(
          'Firestore зөвшөөрөл дутуу байна. firestore.rules-ийг Firebase төсөлд нийтэлнэ үү.',
        );
      }
      throw CargoRepositoryException(
        'Ачааг Firestore-д хадгалж чадсангүй (${error.code}).',
      );
    }
  }

  @override
  Future<bool> updateCargo({
    required String id,
    required String ownerId,
    required String trackCode,
    required String description,
  }) async {
    final oldCode = id.toUpperCase();
    final newCode = trackCode.trim().toUpperCase();
    final oldRef = _firestore.collection('cargos').doc(oldCode);
    try {
      await _firestore.runTransaction((transaction) async {
        final existing = await transaction.get(oldRef);
        if (!existing.exists) throw StateError('missing');
        final data = existing.data()!;
        if (data['owner_uid'] != ownerId ||
            data['status'] != CargoStatus.registered.name) {
          throw StateError('forbidden');
        }
        if (newCode != oldCode) {
          final duplicate = await transaction.get(
            _firestore.collection('cargos').doc(newCode),
          );
          if (duplicate.exists) throw StateError('duplicate');
        }
      });

      if (newCode != oldCode) {
        final snapshot = await oldRef.get();
        final data = snapshot.data()!;
        data['description'] = description.trim();
        data['updated_at'] = DateTime.now().toIso8601String();
        await _firestore.runTransaction((transaction) async {
          final duplicate = await transaction.get(
            _firestore.collection('cargos').doc(newCode),
          );
          if (duplicate.exists) throw StateError('duplicate');
          transaction.set(_firestore.collection('cargos').doc(newCode), data);
          transaction.delete(oldRef);
          for (final history
              in await oldRef
                  .collection('history')
                  .get()
                  .then((value) => value.docs)) {
            transaction.set(
              _firestore
                  .collection('cargos')
                  .doc(newCode)
                  .collection('history')
                  .doc(history.id),
              history.data(),
            );
          }
        });
      } else {
        await oldRef.update({
          'description': description.trim(),
          'updated_at': DateTime.now().toIso8601String(),
        });
      }
      await _mirrorDelete(oldCode);
      final updatedRef = _firestore.collection('cargos').doc(newCode);
      final updated = await updatedRef.get();
      if (updated.exists) {
        await _mirrorUpsert(_cargoFromDocument(updated));
      }
      return true;
    } on StateError {
      return false;
    } on FirebaseException {
      return false;
    }
  }

  @override
  Future<bool> deleteCargo(String id, String ownerId) async {
    final ref = _firestore.collection('cargos').doc(id.toUpperCase());
    try {
      await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(ref);
        if (!snapshot.exists) throw StateError('missing');
        final data = snapshot.data()!;
        if (data['owner_uid'] != ownerId ||
            data['status'] != CargoStatus.registered.name) {
          throw StateError('forbidden');
        }
        transaction.delete(ref);
      });
      await _mirrorDelete(id.toUpperCase());
      return true;
    } on StateError {
      return false;
    }
  }

  @override
  Future<bool> setWeight(String cargoId, double weight, int tariff) async {
    if (weight <= 0 || weight > 1000) return false;
    final ref = _firestore.collection('cargos').doc(cargoId.toUpperCase());
    final price = CargoRules.calculatePrice(weight, tariff);
    try {
      await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(ref);
        if (!snapshot.exists ||
            snapshot.data()!['status'] != CargoStatus.atWarehouse.name) {
          throw StateError('forbidden');
        }
        transaction.update(ref, {
          'weight': weight,
          'price': price,
          'updated_at': DateTime.now().toIso8601String(),
        });
      });
      final updated = await ref.get();
      if (updated.exists) {
        await _mirrorUpsert(_cargoFromDocument(updated));
      }
      return true;
    } on StateError {
      return false;
    }
  }

  @override
  Future<bool> advanceStatus(String cargoId) async {
    final ref = _firestore.collection('cargos').doc(cargoId.toUpperCase());
    try {
      await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(ref);
        if (!snapshot.exists) throw StateError('missing');
        final data = snapshot.data()!;
        final cargo = Cargo(
          id: ref.id,
          ownerId: data['owner_uid'] as String,
          ownerName: data['owner_name'] as String,
          ownerPhone: data['owner_phone'] as String,
          ownerPricingId: data['owner_pricing_id'] as int? ?? 10000000,
          trackCode: ref.id,
          description: data['description'] as String,
          status: CargoStatusText.fromString(data['status'] as String),
          weight: (data['weight'] as num?)?.toDouble(),
          price: data['price'] as int?,
          createdAt: data['created_at'] as String,
          updatedAt: data['updated_at'] as String,
        );
        final next = CargoRules.nextStatus(cargo);
        if (next == null) throw StateError('forbidden');
        if (next == CargoStatus.inTransit && cargo.weight == null) {
          throw StateError('weight');
        }
        final now = DateTime.now().toIso8601String();
        transaction.update(ref, {'status': next.name, 'updated_at': now});
        transaction.set(ref.collection('history').doc('${now}_${next.name}'), {
          'status': next.name,
          'changed_at': now,
        });
      });
      final updated = await ref.get();
      if (updated.exists) {
        await _mirrorUpsert(_cargoFromDocument(updated));
      }
      return true;
    } on StateError {
      return false;
    }
  }

  @override
  Future<List<StatusHistory>> getHistory(String cargoId) async {
    final snapshot = await _firestore
        .collection('cargos')
        .doc(cargoId.toUpperCase())
        .collection('history')
        .orderBy('changed_at')
        .get();
    return snapshot.docs
        .map(
          (document) => StatusHistory(
            id: document.id,
            cargoId: cargoId.toUpperCase(),
            status: CargoStatusText.fromString(
              document.data()['status'] as String,
            ),
            changedAt: document.data()['changed_at'] as String,
          ),
        )
        .toList();
  }

  @override
  Future<Map<CargoStatus, int>> countByStatus() async {
    final snapshot = await _firestore.collection('cargos').get();
    final result = {for (final status in CargoStatus.values) status: 0};
    for (final document in snapshot.docs) {
      final status = CargoStatusText.fromString(
        document.data()['status'] as String,
      );
      result[status] = (result[status] ?? 0) + 1;
    }
    return result;
  }
}
