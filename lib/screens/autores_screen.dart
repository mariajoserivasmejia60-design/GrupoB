import 'package:flutter/material.dart';

import '../models/autor.dart';
import '../services/autores_service.dart';
import '../utils/firestore_error.dart';
import '../widgets/error_carga.dart';

class AutoresScreen extends StatefulWidget {
  const AutoresScreen({super.key});

  @override
  State<AutoresScreen> createState() => _AutoresScreenState();
}

class _AutoresScreenState extends State<AutoresScreen> {
  final _servicio = AutoresService();
  late Future<List<Autor>> _consulta = _servicio.obtenerAutores();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Autores')),
      body: FutureBuilder<List<Autor>>(
        future: _consulta,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return ErrorCarga(
              mensaje: mensajeFirestore(snapshot.error!),
              reintentar: () => setState(() {
                _consulta = _servicio.obtenerAutores();
              }),
            );
          }

          final autores = snapshot.data;
          if (autores == null) {
            return const Center(child: CircularProgressIndicator());
          }

          if (autores.isEmpty) {
            return const Center(child: Text('No hay autores registrados'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: autores.length,
            itemBuilder: (context, index) {
              final autor = autores[index];

              return Card(
                clipBehavior: Clip.antiAlias,
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const CircleAvatar(
                    child: Icon(Icons.person_outline),
                  ),
                  title: Text(autor.nombre),
                  subtitle: Text(autor.nacionalidad),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
