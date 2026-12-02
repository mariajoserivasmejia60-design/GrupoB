import 'package:flutter/material.dart';

import '../models/libro.dart';

class LibroDetalleScreen extends StatelessWidget {
  const LibroDetalleScreen({super.key, required this.dato});
  final Libro dato;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(dato.titulo)),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.menu_book_outlined),
            title: const Text('Título'),
            subtitle: Text(dato.titulo),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text('ID del autor'),
            subtitle: Text(dato.autorId),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.category_outlined),
            title: const Text('ID del género'),
            subtitle: Text(dato.generoId),
          ),
        ),
      ],
    ),
  );
}
