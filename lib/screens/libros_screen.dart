import 'package:flutter/material.dart';

import '../models/libro.dart';
import '../services/autores_service.dart';
import '../services/generos_service.dart';
import '../services/libros_service.dart';
import '../utils/firestore_error.dart';
import '../widgets/error_carga.dart';
import 'dashboard_screen.dart';
import 'libro_detalle_screen.dart';
import 'libro_form_screen.dart';

class LibrosScreen extends StatefulWidget {
  const LibrosScreen({super.key});

  @override
  State<LibrosScreen> createState() => _LibrosScreenState();
}

class _LibrosScreenState extends State<LibrosScreen> {
  final _servicio = LibrosService();
  late Stream<List<Libro>> _libros = _servicio.observar();
  late final Future<Map<String, String>> _autores = AutoresService()
      .obtenerAutores()
      .then((datos) => {for (final autor in datos) autor.id: autor.nombre});
  late final Future<Map<String, String>> _generos = GenerosService()
      .obtener()
      .then((datos) => {for (final genero in datos) genero.id: genero.nombre});

  Future<void> _abrirFormulario([Libro? libro]) async {
    final guardado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => LibroFormScreen(libro: libro)),
    );
    if (!mounted || guardado != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(libro == null ? 'Libro registrado' : 'Libro actualizado'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Inventario de libros'),
      actions: [
        IconButton(
          tooltip: 'Módulos de biblioteca',
          icon: const Icon(Icons.apps),
          onPressed: () => Navigator.of(context).push<void>(
            MaterialPageRoute(builder: (_) => const DashboardScreen()),
          ),
        ),
      ],
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () => _abrirFormulario(),
      icon: const Icon(Icons.add),
      label: const Text('Nuevo libro'),
    ),
    body: StreamBuilder<List<Libro>>(
      stream: _libros,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ErrorCarga(
            mensaje: mensajeFirestore(snapshot.error!),
            reintentar: () => setState(() => _libros = _servicio.observar()),
          );
        }
        final libros = snapshot.data;
        if (libros == null) {
          return const Center(child: CircularProgressIndicator());
        }
        if (libros.isEmpty) {
          return const Center(child: Text('No hay libros registrados'));
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
          itemCount: libros.length,
          itemBuilder: (context, index) {
            final libro = libros[index];
            return Card(
              clipBehavior: Clip.antiAlias,
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                leading: const CircleAvatar(
                  child: Icon(Icons.menu_book_outlined),
                ),
                title: Text(
                  libro.tituloVisible,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (libro.autorId.isNotEmpty)
                      _nombreRelacionado('Autor', libro.autorId, _autores),
                    if (libro.generoId.isNotEmpty)
                      _nombreRelacionado('Género', libro.generoId, _generos),
                  ],
                ),
                trailing: IconButton(
                  tooltip: 'Editar libro',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => _abrirFormulario(libro),
                ),
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => LibroDetalleScreen(dato: libro),
                  ),
                ),
              ),
            );
          },
        );
      },
    ),
  );

  Widget _nombreRelacionado(
    String etiqueta,
    String id,
    Future<Map<String, String>> nombres,
  ) => FutureBuilder<Map<String, String>>(
    future: nombres,
    builder: (context, snapshot) {
      if (snapshot.hasError) return Text('$etiqueta: no disponible');
      if (!snapshot.hasData) return Text('$etiqueta: cargando…');
      final nombre = snapshot.data![id]?.trim() ?? '';
      return Text('$etiqueta: ${nombre.isEmpty ? 'sin nombre' : nombre}');
    },
  );
}
