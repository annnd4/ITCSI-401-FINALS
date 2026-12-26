enum UserRole { user, admin }

enum CargoStatus { registered, atWarehouse, inTransit, arrivedAtUb, delivered }

extension CargoStatusText on CargoStatus {
  String get label {
    switch (this) {
      case CargoStatus.registered:
        return 'Бүртгүүлсэн';
      case CargoStatus.atWarehouse:
        return 'Агуулахад ирсэн';
      case CargoStatus.inTransit:
        return 'Тээвэрлэж байна';
      case CargoStatus.arrivedAtUb:
        return 'УБ-д ирсэн';
      case CargoStatus.delivered:
        return 'Олгосон';
    }
  }

  int get indexValue => CargoStatus.values.indexOf(this);

  static CargoStatus fromString(String value) {
    return CargoStatus.values.firstWhere(
      (status) => status.name == value,
      orElse: () => CargoStatus.registered,
    );
  }
}

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.phone,
    required this.pricingId,
    required this.role,
  });

  final String id;
  final String name;
  final String phone;
  final int pricingId;
  final UserRole role;

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'phone': phone,
    'pricing_id': pricingId,
    'role': role.name,
  };

  factory AppUser.fromMap(Map<String, Object?> map) => AppUser(
    id: (map['id'] as Object).toString(),
    name: map['name'] as String,
    phone: map['phone'] as String,
    pricingId: map['pricing_id'] as int,
    role: (map['role'] as String) == 'admin' ? UserRole.admin : UserRole.user,
  );
}

class Cargo {
  const Cargo({
    required this.id,
    required this.ownerId,
    required this.ownerName,
    required this.ownerPhone,
    required this.ownerPricingId,
    required this.trackCode,
    required this.description,
    required this.status,
    required this.weight,
    required this.price,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String ownerId;
  final String ownerName;
  final String ownerPhone;
  final int ownerPricingId;
  final String trackCode;
  final String description;
  final CargoStatus status;
  final double? weight;
  final int? price;
  final String createdAt;
  final String updatedAt;

  Cargo copyWith({
    CargoStatus? status,
    double? weight,
    int? price,
    String? updatedAt,
  }) => Cargo(
    id: id,
    ownerId: ownerId,
    ownerName: ownerName,
    ownerPhone: ownerPhone,
    ownerPricingId: ownerPricingId,
    trackCode: trackCode,
    description: description,
    status: status ?? this.status,
    weight: weight ?? this.weight,
    price: price ?? this.price,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  factory Cargo.fromMap(Map<String, Object?> map) => Cargo(
    id: (map['id'] as Object).toString(),
    ownerId: (map['owner_id'] as Object).toString(),
    ownerName: map['owner_name'] as String,
    ownerPhone: map['owner_phone'] as String,
    ownerPricingId: map['owner_pricing_id'] as int,
    trackCode: map['track_code'] as String,
    description: map['description'] as String,
    status: CargoStatusText.fromString(map['status'] as String),
    weight: map['weight'] == null ? null : (map['weight'] as num).toDouble(),
    price: map['price'] == null ? null : map['price'] as int,
    createdAt: map['created_at'] as String,
    updatedAt: map['updated_at'] as String,
  );
}

class StatusHistory {
  const StatusHistory({
    required this.id,
    required this.cargoId,
    required this.status,
    required this.changedAt,
  });

  final String id;
  final String cargoId;
  final CargoStatus status;
  final String changedAt;

  factory StatusHistory.fromMap(Map<String, Object?> map) => StatusHistory(
    id: (map['id'] as Object).toString(),
    cargoId: (map['cargo_id'] as Object).toString(),
    status: CargoStatusText.fromString(map['status'] as String),
    changedAt: map['changed_at'] as String,
  );
}
