import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sistema_integral_de_gestion_de_biblioteca/screens/dashboard_screen.dart';

void main() {
  testWidgets('Dashboard exposes Géneros and Préstamos navigation', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: DashboardScreen()));

    for (final nombre in const ['Géneros', 'Préstamos']) {
      expect(find.text(nombre), findsOneWidget);
      final tile = tester.widget<ListTile>(
        find.ancestor(of: find.text(nombre), matching: find.byType(ListTile)),
      );
      expect(tile.onTap, isNotNull);
    }
  });
}
