import 'package:cargo/core/models.dart';
import 'package:cargo/core/rules.dart';
import 'package:flutter_test/flutter_test.dart';

Cargo cargo(CargoStatus status, {double? weight}) => Cargo(
      id: 1,
      ownerId: 1,
      ownerName: 'Test',
      ownerPhone: '99112227',
      ownerStudentCode: 'B221090007',
      trackCode: 'ABC12345',
      description: 'Test',
      status: status,
      weight: weight,
      price: null,
      createdAt: '',
      updatedAt: '',
    );

void main() {
  group('CargoRules', () {
    test('tariff uses last digit of student code', () {
      expect(CargoRules.tariffForStudentCode('B21FA1237'), 3200);
      expect(CargoRules.tariffForStudentCode('CODE0'), 2500);
    });

    test('price rounds weight times tariff', () {
      expect(CargoRules.calculatePrice(2.5, 2500), 6250);
      expect(CargoRules.calculatePrice(1.234, 2500), 3085);
    });

    test('price applies minimum 3000', () {
      expect(CargoRules.calculatePrice(0.5, 2500), 3000);
    });

    test('weight range is enforced', () {
      expect(() => CargoRules.calculatePrice(0, 2500), throwsArgumentError);
      expect(() => CargoRules.calculatePrice(1001, 2500), throwsArgumentError);
    });

    test('only registered cargo can be edited', () {
      expect(CargoRules.canEdit(cargo(CargoStatus.registered)), true);
      expect(CargoRules.canEdit(cargo(CargoStatus.atWarehouse)), false);
    });

    test('status advances exactly one step', () {
      expect(CargoRules.nextStatus(cargo(CargoStatus.registered)),
          CargoStatus.atWarehouse);
      expect(CargoRules.nextStatus(cargo(CargoStatus.delivered)), null);
    });

    test('weight is only allowed at warehouse', () {
      expect(CargoRules.canSetWeight(cargo(CargoStatus.atWarehouse)), true);
      expect(CargoRules.canSetWeight(cargo(CargoStatus.registered)), false);
    });

    test('transit requires weight', () {
      expect(cargo(CargoStatus.atWarehouse).weight, isNull);
    });
  });

  group('Validators', () {
    test('student code validator requires a value', () {
      expect(Validators.studentCode(''), isNotNull);
      expect(Validators.studentCode('B221090007'), isNull);
    });

    test('phone validator accepts 8 digit 6-9 prefix', () {
      expect(Validators.phone('99112233'), isNull);
      expect(Validators.phone('51234567'), isNotNull);
    });

    test('track code validator enforces format and length', () {
      expect(Validators.trackCode('ABC12345'), isNull);
      expect(Validators.trackCode('ABC12'), isNotNull);
      expect(Validators.trackCode('ABC-12345'), isNotNull);
    });

    test('password validator requires 6 characters', () {
      expect(Validators.password('12345'), isNotNull);
      expect(Validators.password('123456'), isNull);
    });
  });
}
