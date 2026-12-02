import 'package:flutter/material.dart';

import '../utils/firestore_error.dart';
import 'error_carga.dart';

class ListadoFirestore<T> extends StatefulWidget {
  const ListadoFirestore({
    super.key,
    required this.titulo,
    required this.cargar,
    required this.fila,
  });
  final String titulo;
  final Future<List<T>> Function() cargar;
  final Widget Function(T) fila;

  @override
  State<ListadoFirestore<T>> createState() => _ListadoFirestoreState<T>();
}

class _ListadoFirestoreState<T> extends State<ListadoFirestore<T>> {
  late Future<List<T>> _consulta = widget.cargar();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.titulo)),
    body: FutureBuilder<List<T>>(
      future: _consulta,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return ErrorCarga(
            mensaje: mensajeFirestore(snapshot.error!),
            reintentar: () => setState(() {
              _consulta = widget.cargar();
            }),
          );
        }
        final datos = snapshot.data ?? [];
        if (datos.isEmpty) return const Center(child: Text('No hay registros'));
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: datos.length,
          itemBuilder: (context, index) => Card(
            clipBehavior: Clip.antiAlias,
            margin: const EdgeInsets.only(bottom: 8),
            child: widget.fila(datos[index]),
          ),
        );
      },
    ),
  );
}
