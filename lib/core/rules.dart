import 'models.dart';

class CargoRules {
  static int tariffForStudentCode(String studentCode) {
    final digit = int.tryParse(
          studentCode.isEmpty ? '' : studentCode[studentCode.length - 1],
        ) ??
        0;
    return 2500 + (100 * digit);
  }

  static int calculatePrice(double weight, int tariff) {
    if (weight <= 0) {
      throw ArgumentError('Жин 0-ээс их байх ёстой');
    }
    if (weight > 1000) {
      throw ArgumentError('Жин 1000 кг-аас их байж болохгүй');
    }
    final rounded = (weight * tariff).round();
    return rounded < 3000 ? 3000 : rounded;
  }

  static bool canEdit(Cargo cargo) =>
      cargo.status == CargoStatus.registered;

  static bool canAdvance(Cargo cargo) =>
      cargo.status.indexValue < CargoStatus.delivered.indexValue;

  static CargoStatus? nextStatus(Cargo cargo) {
    if (!canAdvance(cargo)) return null;
    return CargoStatus.values[cargo.status.indexValue + 1];
  }

  static bool canSetWeight(Cargo cargo) =>
      cargo.status == CargoStatus.atWarehouse;
}

class Validators {
  static String? studentCode(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Оюутны кодоо оруулна уу';
    }
    return null;
  }

  static String? phone(String? value) {
    if (value == null || value.isEmpty) return 'Утсаа оруулна уу';
    final phone = value.trim();
    if (!RegExp(r'^[6-9]\d{7}$').hasMatch(phone)) {
      return 'Утас 8 оронтой, 6–9-аар эхлэх ёстой';
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Нууц үгээ оруулна уу';
    if (value.length < 6) return 'Нууц үг хамгийн багадаа 6 тэмдэгт';
    return null;
  }

  static String? name(String? value) {
    if (value == null || value.trim().isEmpty) return 'Нэрээ оруулна уу';
    return null;
  }

  static String? trackCode(String? value) {
    if (value == null || value.isEmpty) return 'Трак кодоо оруулна уу';
    final code = value.trim();
    if (code.length < 8 || code.length > 20) {
      return 'Трак код 8–20 тэмдэгт байх ёстой';
    }
    if (!RegExp(r'^[A-Za-z0-9]+$').hasMatch(code)) {
      return 'Зөвхөн латин үсэг, тоо оруулна';
    }
    return null;
  }

  static String? weight(String? value) {
    if (value == null || value.trim().isEmpty) return 'Жинг оруулна уу';
    final parsed = double.tryParse(value.trim().replaceAll(',', '.'));
    if (parsed == null || parsed <= 0 || parsed > 1000) {
      return 'Жин 0-ээс 1000 кг-ийн хооронд байх ёстой';
    }
    return null;
  }
}
