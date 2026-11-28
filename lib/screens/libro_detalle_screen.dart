import 'package:flutter/material.dart';

import '../models/libro.dart';

class LibroDetalleScreen extends StatelessWidget {
  const LibroDetalleScreen({super.key, required this.dato});
  final Libro dato;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(dato.titulo)),
    body: ListView(
      children: [
        ListTile(title: const Text('titulo'), subtitle: Text(dato.titulo)),
        ListTile(title: const Text('autorId'), subtitle: Text(dato.autorId)),
        ListTile(title: const Text('generoId'), subtitle: Text(dato.generoId)),
      ],
    ),
  );
}
