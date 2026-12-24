import 'package:cargo/core/models.dart';
import 'package:cargo/ui/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('StatusBadge renders delivered status', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: StatusBadge(status: CargoStatus.delivered),
        ),
      ),
    );

    expect(find.text('Олгосон'), findsOneWidget);
  });
}
