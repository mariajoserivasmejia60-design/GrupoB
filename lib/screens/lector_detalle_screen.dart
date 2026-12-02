import 'package:flutter/material.dart';

import '../models/lector.dart';

class LectorDetalleScreen extends StatelessWidget {
  const LectorDetalleScreen({super.key, required this.dato});
  final Lector dato;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(dato.nombre)),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text('Nombre'),
            subtitle: Text(dato.nombre),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.email_outlined),
            title: const Text('Correo'),
            subtitle: Text(dato.correo),
          ),
        ),
      ],
    ),
  );
}
