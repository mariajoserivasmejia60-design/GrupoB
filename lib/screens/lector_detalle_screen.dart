import 'package:flutter/material.dart';

import '../models/lector.dart';

class LectorDetalleScreen extends StatelessWidget {
  const LectorDetalleScreen({super.key, required this.dato});
  final Lector dato;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(dato.nombre)),
    body: ListView(
      children: [
        ListTile(title: const Text('nombre'), subtitle: Text(dato.nombre)),
        ListTile(title: const Text('correo'), subtitle: Text(dato.correo)),
      ],
    ),
  );
}
