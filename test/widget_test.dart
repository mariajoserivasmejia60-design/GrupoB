import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sistema_integral_de_gestion_de_biblioteca/screens/genero_form_screen.dart';

void main() {
  testWidgets('Genre form validates a required name', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: GeneroFormScreen()));

    expect(find.text('Nuevo género'), findsOneWidget);
    await tester.tap(find.text('Guardar'));
    await tester.pump();

    expect(find.text('Ingresa el nombre del género'), findsOneWidget);
    expect(find.text('Ingresa la descripción del género'), findsOneWidget);
  });
}
