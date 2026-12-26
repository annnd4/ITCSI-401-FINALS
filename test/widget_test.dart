import 'package:cargo/core/models.dart';
import 'package:cargo/ui/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('StatusBadge renders delivered status', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: StatusBadge(status: CargoStatus.delivered)),
      ),
    );

    expect(find.text('Олгосон'), findsOneWidget);
  });

  testWidgets('admin cargo card shows owner identity', (tester) async {
    final cargo = Cargo(
      id: 'track-1',
      ownerId: 'user-1',
      ownerName: 'Бат',
      ownerPhone: '99112233',
      ownerPricingId: 12345678,
      trackCode: 'ABC12345',
      description: 'Ачааны тайлбар',
      status: CargoStatus.registered,
      weight: null,
      price: null,
      createdAt: '',
      updatedAt: '',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CargoCard(cargo: cargo, onTap: () {}, showOwner: true),
        ),
      ),
    );

    expect(find.text('Бат · 99112233'), findsOneWidget);
  });
}
