import 'package:flutter/material.dart';

import '../models/lector.dart';
import '../services/lectores_service.dart';
import '../utils/firestore_error.dart';
import '../widgets/error_carga.dart';
import 'lector_detalle_screen.dart';
import 'lector_form_screen.dart';

class LectoresScreen extends StatefulWidget {
  const LectoresScreen({super.key});

  @override
  State<LectoresScreen> createState() => _LectoresScreenState();
}

class _LectoresScreenState extends State<LectoresScreen> {
  final _servicio = LectorsService();

  late Stream<List<Lector>> _consulta = _servicio.escucharLectores();

  String _busqueda = '';
  String _filtro = 'todos';

  bool _procesando = false;

  void _mensaje(String mensaje) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensaje)));
  }

  // Abrir formulario.
  Future<void> _abrirFormulario([Lector? lector]) async {
    final guardado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => LectorFormScreen(lector: lector)),
    );

    if (!mounted || guardado != true) return;

    _mensaje(
      lector == null
          ? 'Lector registrado correctamente'
          : 'Lector actualizado correctamente',
    );
  }

  // Cambiar estado del lector.
  Future<void> _cambiarEstado(Lector lector) async {
    if (_procesando) return;

    final nuevoEstado = lector.activo != true;

    setState(() {
      _procesando = true;
    });

    try {
      final confirmar = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(nuevoEstado ? 'Activar lector' : 'Desactivar lector'),
          content: Text(
            nuevoEstado
                ? '¿Deseas activar a "${lector.nombre}"?'
                : '¿Deseas desactivar a "${lector.nombre}"? '
                      'No podrá solicitar nuevos préstamos.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Confirmar'),
            ),
          ],
        ),
      );

      if (!mounted || confirmar != true) return;

      await _servicio.cambiarEstado(lector.id, nuevoEstado);

      if (!mounted) return;

      _mensaje(
        nuevoEstado
            ? 'Lector activado correctamente'
            : 'Lector desactivado correctamente',
      );
    } catch (error) {
      if (!mounted) return;

      _mensaje(mensajeFirestore(error));
    } finally {
      if (mounted) {
        setState(() {
          _procesando = false;
        });
      }
    }
  }

  // Eliminar lector.
  Future<void> _eliminar(Lector lector) async {
    if (_procesando) return;

    setState(() {
      _procesando = true;
    });

    try {
      final confirmar = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Eliminar lector'),
          content: Text('¿Deseas eliminar a "${lector.nombre}"?'),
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

      await _servicio.eliminar(lector.id);

      if (!mounted) return;

      _mensaje('Lector eliminado correctamente');
    } on LectorConPrestamosException {
      if (!mounted) return;

      _mensaje(
        'No se puede eliminar este lector porque '
        'tiene historial de préstamos.',
      );
    } catch (error) {
      if (!mounted) return;

      _mensaje('Error al eliminar: ${mensajeFirestore(error)}');
    } finally {
      if (mounted) {
        setState(() {
          _procesando = false;
        });
      }
    }
  }

  // Abrir detalle del lector.
  void _verDetalle(Lector lector) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => LectorDetalleScreen(dato: lector)),
    );
  }

  Widget _crearFiltro(String texto, String valor) {
    return ChoiceChip(
      label: Text(texto),
      selected: _filtro == valor,
      onSelected: (_) {
        setState(() {
          _filtro = valor;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lectores')),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: _procesando ? null : () => _abrirFormulario(),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo lector'),
      ),

      body: Column(
        children: [
          if (_procesando) const LinearProgressIndicator(),

          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Buscar por nombre o código...',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (valor) {
                setState(() {
                  _busqueda = valor.trim().toLowerCase();
                });
              },
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _crearFiltro('Todos', 'todos'),
                _crearFiltro('Activos', 'activos'),
                _crearFiltro('Inactivos', 'inactivos'),
              ],
            ),
          ),

          const SizedBox(height: 12),

          Expanded(
            child: StreamBuilder<List<Lector>>(
              stream: _consulta,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return ErrorCarga(
                    mensaje: mensajeFirestore(snapshot.error!),
                    reintentar: () => setState(() {
                      _consulta = _servicio.escucharLectores();
                    }),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final lectores = snapshot.data!;

                final filtrados = lectores.where((lector) {
                  final coincideBusqueda =
                      lector.nombre.toLowerCase().contains(_busqueda) ||
                      lector.codigo.toLowerCase().contains(_busqueda);

                  final coincideEstado =
                      _filtro == 'todos' ||
                      (_filtro == 'activos' && lector.activo == true) ||
                      (_filtro == 'inactivos' && lector.activo != true);

                  return coincideBusqueda && coincideEstado;
                }).toList();

                if (lectores.isEmpty) {
                  return const Center(
                    child: Text('No hay lectores registrados'),
                  );
                }

                if (filtrados.isEmpty) {
                  return const Center(
                    child: Text('No se encontraron lectores'),
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        '${filtrados.length} lectores encontrados',
                        style: TextStyle(color: Colors.grey.shade700),
                      ),
                    ),

                    const SizedBox(height: 8),

                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                        itemCount: filtrados.length,
                        itemBuilder: (context, index) {
                          final lector = filtrados[index];
                          final activo = lector.activo == true;

                          final colorEstado = activo
                              ? Colors.green.shade800
                              : Colors.red.shade800;

                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            clipBehavior: Clip.antiAlias,
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(12),

                              leading: CircleAvatar(
                                backgroundColor: activo
                                    ? Colors.green.shade100
                                    : Colors.red.shade100,
                                child: Icon(
                                  Icons.person_outline,
                                  color: colorEstado,
                                ),
                              ),

                              title: Text(
                                lector.nombre.isEmpty
                                    ? 'Lector sin nombre'
                                    : lector.nombre,
                              ),

                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    lector.codigo.isEmpty
                                        ? 'Sin código'
                                        : lector.codigo,
                                  ),

                                  Text(lector.correo),

                                  const SizedBox(height: 6),

                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: activo
                                          ? Colors.green.shade50
                                          : Colors.red.shade50,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      activo ? 'Activo' : 'Inactivo',
                                      style: TextStyle(
                                        color: colorEstado,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              onTap: () => _verDetalle(lector),

                              trailing: PopupMenuButton<String>(
                                enabled: !_procesando,

                                onSelected: (accion) {
                                  if (accion == 'detalle') {
                                    _verDetalle(lector);
                                  }

                                  if (accion == 'editar') {
                                    _abrirFormulario(lector);
                                  }

                                  if (accion == 'estado') {
                                    _cambiarEstado(lector);
                                  }

                                  if (accion == 'eliminar') {
                                    _eliminar(lector);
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

                                  PopupMenuItem(
                                    value: 'estado',
                                    child: ListTile(
                                      leading: Icon(
                                        activo
                                            ? Icons.block
                                            : Icons.check_circle_outline,
                                      ),
                                      title: Text(
                                        activo ? 'Desactivar' : 'Activar',
                                      ),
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
