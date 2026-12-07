import 'dart:async';

import 'package:flutter/material.dart';

import '../models/libro.dart';
import '../services/autores_service.dart';
import '../services/generos_service.dart';
import '../services/libros_service.dart';
import '../utils/firestore_error.dart';
import '../widgets/error_carga.dart';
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
  late var _relaciones = _cargarRelaciones();
  String _busqueda = '';
  String? _genero;
  bool? _disponible;
  bool _eliminando = false;

  Future<(Map<String, String>, Map<String, String>)> _cargarRelaciones() async {
    final (autores, generos) = await (
      AutoresService().obtenerAutores(),
      GenerosService().obtener(),
    ).wait;
    return (
      {for (final autor in autores) autor.id: autor.nombre},
      {for (final genero in generos) genero.id: genero.nombre},
    );
  }

  Future<void> _eliminar(Libro libro) async {
    if (_eliminando) return;
    setState(() => _eliminando = true);
    try {
      final confirmado = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Eliminar libro'),
          content: Text('¿Eliminar «${libro.tituloVisible}» del catálogo?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Eliminar'),
            ),
          ],
        ),
      );
      if (!mounted || confirmado != true) return;
      await _servicio.eliminar(libro.id);
      if (mounted) _mensaje('Libro eliminado');
    } catch (error) {
      if (mounted) {
        _mensaje(
          error is FormatException ? error.message : mensajeFirestore(error),
        );
      }
    } finally {
      if (mounted) setState(() => _eliminando = false);
    }
  }

  void _mensaje(String texto) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(texto)));

  void _recargarRelaciones() {
    final relaciones = _cargarRelaciones();
    setState(() {
      _relaciones = relaciones;
    });
  }

  Future<void> _abrirFormulario([Libro? libro]) async {
    final guardado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => LibroFormScreen(libro: libro)),
    );
    if (!mounted || guardado != true) return;
    _recargarRelaciones();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(libro == null ? 'Libro registrado' : 'Libro actualizado'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Inventario de libros')),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () => _abrirFormulario(),
      icon: const Icon(Icons.add),
      label: const Text('Nuevo libro'),
    ),
    body: FutureBuilder<(Map<String, String>, Map<String, String>)>(
      future: _relaciones,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ErrorCarga(
            mensaje: mensajeFirestore(snapshot.error!),
            reintentar: _recargarRelaciones,
          );
        }
        final relaciones = snapshot.data;
        if (relaciones == null) {
          return const Center(child: CircularProgressIndicator());
        }
        return _catalogo(relaciones.$1, relaciones.$2);
      },
    ),
  );

  Widget _catalogo(
    Map<String, String> autores,
    Map<String, String> generos,
  ) => StreamBuilder<List<Libro>>(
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
      final consulta = _busqueda.trim().toLowerCase();
      final genero = generos.containsKey(_genero) ? _genero : null;
      final filtrados =
          libros.where((libro) {
            final coincide =
                consulta.isEmpty ||
                libro.titulo.toLowerCase().contains(consulta) ||
                (autores[libro.autorId] ?? '').toLowerCase().contains(
                  consulta,
                ) ||
                libro.isbn.toLowerCase().contains(consulta) ||
                (Libro.normalizarIsbn(consulta).isNotEmpty &&
                    Libro.normalizarIsbn(libro.isbn)
                        .contains(Libro.normalizarIsbn(consulta)));
            return coincide &&
                (genero == null || libro.generoId == genero) &&
                (_disponible == null || libro.disponible == _disponible);
          }).toList()..sort(
            (a, b) => a.tituloVisible.toLowerCase().compareTo(
              b.tituloVisible.toLowerCase(),
            ),
          );
      return ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
        itemCount: filtrados.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  initialValue: _busqueda,
                  decoration: const InputDecoration(
                    labelText: 'Buscar por título, ISBN o autor',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (valor) => setState(() => _busqueda = valor),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  key: ValueKey(genero),
                  initialValue: genero ?? '',
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Género'),
                  items: [
                    const DropdownMenuItem(
                      value: '',
                      child: Text('Todos los géneros'),
                    ),
                    for (final opcion in generos.entries)
                      DropdownMenuItem(
                        value: opcion.key,
                        child: Text(
                          opcion.value,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (valor) => setState(() => _genero = valor),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  initialValue: _disponible == null
                      ? 0
                      : (_disponible! ? 1 : 2),
                  decoration: const InputDecoration(
                    labelText: 'Disponibilidad',
                  ),
                  items: const [
                    DropdownMenuItem(value: 0, child: Text('Todos los libros')),
                    DropdownMenuItem(value: 1, child: Text('Disponibles')),
                    DropdownMenuItem(value: 2, child: Text('No disponibles')),
                  ],
                  onChanged: (valor) => setState(
                    () => _disponible = valor == 0 ? null : valor == 1,
                  ),
                ),
                const SizedBox(height: 16),
                if (filtrados.isEmpty)
                  Center(
                    child: Text(
                      libros.isEmpty
                          ? 'No hay libros registrados'
                          : 'No hay libros que coincidan',
                    ),
                  ),
              ],
            );
          }
          final libro = filtrados[index - 1];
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
                  Text(autores[libro.autorId] ?? 'Autor sin asignar'),
                  Text(generos[libro.generoId] ?? 'Género sin asignar'),
                  if (libro.isbn.isNotEmpty) Text('ISBN: ${libro.isbn}'),
                  Text(
                    'Disponibles: ${libro.cantidadDisponible ?? '—'} de ${libro.cantidadTotal ?? '—'}',
                  ),
                  if (!libro.disponible)
                    Chip(
                      avatar: const Icon(Icons.warning_amber_rounded),
                      label: Text(
                        !libro.activo
                            ? 'Inactivo'
                            : libro.cantidadDisponible == null
                            ? 'Inventario pendiente'
                            : 'Sin disponibilidad',
                      ),
                    ),
                ],
              ),
              trailing: PopupMenuButton<String>(
                tooltip: 'Opciones del libro',
                onSelected: (opcion) {
                  if (opcion == 'editar') {
                    _abrirFormulario(libro);
                  } else {
                    _eliminar(libro);
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'editar', child: Text('Editar')),
                  PopupMenuItem(
                    value: 'eliminar',
                    enabled: !_eliminando,
                    child: const Text('Eliminar'),
                  ),
                ],
              ),
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => LibroDetalleScreen(
                    dato: libro,
                    autor: autores[libro.autorId],
                    genero: generos[libro.generoId],
                  ),
                ),
              ),
            ),
          );
        },
      );
    },
  );
}
