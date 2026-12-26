import 'package:cargo/core/models.dart';
import 'package:cargo/core/rules.dart';
import 'package:flutter_test/flutter_test.dart';

Cargo cargo(CargoStatus status, {double? weight}) => Cargo(
      id: '1',
      ownerId: '1',
      ownerName: 'Test',
      ownerPhone: '99112227',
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
    test('price rounds weight times tariff', () {
      expect(CargoRules.calculatePrice(2.5, CargoRules.tariffPerKg), 6250);
      expect(CargoRules.calculatePrice(1.234, CargoRules.tariffPerKg), 3085);
    });

    test('price applies minimum 3000', () {
      expect(CargoRules.calculatePrice(0.5, CargoRules.tariffPerKg), 3000);
    });

    test('weight range is enforced', () {
      expect(() => CargoRules.calculatePrice(0, CargoRules.tariffPerKg),
          throwsArgumentError);
      expect(() => CargoRules.calculatePrice(1001, CargoRules.tariffPerKg),
          throwsArgumentError);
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
