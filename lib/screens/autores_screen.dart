import 'package:flutter/material.dart';

import '../models/autor.dart';
import '../models/libro.dart';
import '../services/autores_service.dart';
import '../utils/firestore_error.dart';
import '../widgets/error_carga.dart';
import 'autor_form_screen.dart';

class AutoresScreen extends StatefulWidget {
  const AutoresScreen({super.key});

  @override
  State<AutoresScreen> createState() => _AutoresScreenState();
}

class _AutoresScreenState extends State<AutoresScreen> {
  final _servicio = AutoresService();

  late Stream<List<Autor>> _consulta = _servicio.escucharAutores();

  String _busqueda = '';
  bool _eliminando = false;

  // Mostrar mensajes.
  void _mensaje(String mensaje) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensaje)));
  }

  // Abrir formulario de registro o edición.
  Future<void> _abrirFormulario([Autor? autor]) async {
    final guardado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => AutorFormScreen(autor: autor)),
    );

    if (!mounted || guardado != true) return;

    _mensaje(
      autor == null
          ? 'Autor registrado correctamente'
          : 'Autor actualizado correctamente',
    );
  }

  // Eliminar un autor.
  Future<void> _eliminar(Autor autor) async {
    if (_eliminando) return;

    setState(() {
      _eliminando = true;
    });

    try {
      final confirmar = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Eliminar autor'),
          content: Text('¿Deseas eliminar a "${autor.nombre}"?'),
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

      if (!mounted || confirmar != true) return;

      await _servicio.eliminar(autor.id);

      if (!mounted) return;

      _mensaje('Autor eliminado correctamente');
    } on AutorConLibrosException {
      if (!mounted) return;

      _mensaje(
        'No se puede eliminar este autor porque tiene '
        'libros asociados.',
      );
    } catch (error) {
      if (!mounted) return;

      _mensaje('Error al eliminar: ${mensajeFirestore(error)}');
    } finally {
      if (mounted) {
        setState(() {
          _eliminando = false;
        });
      }
    }
  }

  // Consultar información y libros del autor.
  void _verDetalle(Autor autor) {
    final consulta = _servicio.obtenerLibrosAsociados(autor.id);

    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(autor.nombre),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Nacionalidad',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(autor.nacionalidad),

                const SizedBox(height: 16),

                const Text(
                  'Biografía',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  autor.biografia.isEmpty
                      ? 'Sin biografía registrada'
                      : autor.biografia,
                ),

                const Divider(height: 32),

                const Text(
                  'Libros asociados',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                ),

                const SizedBox(height: 12),

                FutureBuilder<List<Libro>>(
                  future: consulta,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (snapshot.hasError) {
                      return Text(mensajeFirestore(snapshot.error!));
                    }

                    final libros = snapshot.data ?? [];

                    if (libros.isEmpty) {
                      return const Text(
                        'Este autor no tiene libros asociados.',
                      );
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Total de libros: ${libros.length}'),

                        const SizedBox(height: 8),

                        ...libros.map(
                          (libro) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.menu_book_outlined),
                            title: Text(libro.titulo),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Autores')),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: _eliminando ? null : () => _abrirFormulario(),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo autor'),
      ),

      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Buscar autor por nombre...',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (valor) {
                setState(() {
                  _busqueda = valor.trim().toLowerCase();
                });
              },
            ),
          ),

          Expanded(
            child: StreamBuilder<List<Autor>>(
              stream: _consulta,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return ErrorCarga(
                    mensaje: mensajeFirestore(snapshot.error!),
                    reintentar: () => setState(() {
                      _consulta = _servicio.escucharAutores();
                    }),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final autores = snapshot.data!;

                final filtrados = autores.where((autor) {
                  return autor.nombre.toLowerCase().contains(_busqueda);
                }).toList();

                if (autores.isEmpty) {
                  return const Center(
                    child: Text('No hay autores registrados'),
                  );
                }

                if (filtrados.isEmpty) {
                  return const Center(child: Text('No se encontraron autores'));
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        '${filtrados.length} autores encontrados',
                        style: TextStyle(color: Colors.grey.shade700),
                      ),
                    ),

                    const SizedBox(height: 8),

                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                        itemCount: filtrados.length,
                        itemBuilder: (context, index) {
                          final autor = filtrados[index];

                          return Card(
                            clipBehavior: Clip.antiAlias,
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: const CircleAvatar(
                                child: Icon(Icons.person_outline),
                              ),

                              title: Text(
                                autor.nombre.isEmpty
                                    ? 'Autor sin nombre'
                                    : autor.nombre,
                              ),

                              subtitle: Text(autor.nacionalidad),

                              onTap: () => _verDetalle(autor),

                              trailing: PopupMenuButton<String>(
                                enabled: !_eliminando,
                                onSelected: (accion) {
                                  if (accion == 'detalle') {
                                    _verDetalle(autor);
                                  }

                                  if (accion == 'editar') {
                                    _abrirFormulario(autor);
                                  }

                                  if (accion == 'eliminar') {
                                    _eliminar(autor);
                                  }
                                },
                                itemBuilder: (context) => [
                                  const PopupMenuItem(
                                    value: 'detalle',
                                    child: ListTile(
                                      leading: Icon(Icons.info_outline),
                                      title: Text('Ver detalle'),
                                    ),
                                  ),

                                  const PopupMenuItem(
                                    value: 'editar',
                                    child: ListTile(
                                      leading: Icon(Icons.edit_outlined),
                                      title: Text('Editar'),
                                    ),
                                  ),

                                  const PopupMenuItem(
                                    value: 'eliminar',
                                    child: ListTile(
                                      leading: Icon(Icons.delete_outline),
                                      title: Text('Eliminar'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
