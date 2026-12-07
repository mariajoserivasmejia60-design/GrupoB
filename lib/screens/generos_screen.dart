import 'package:flutter/material.dart';

import '../models/genero.dart';
import '../services/generos_service.dart';
import '../services/libros_service.dart';
import '../utils/firestore_error.dart';
import '../widgets/error_carga.dart';
import 'genero_form_screen.dart';

class GenerosScreen extends StatefulWidget {
  const GenerosScreen({super.key});

  @override
  State<GenerosScreen> createState() => _GenerosScreenState();
}

class _GenerosScreenState extends State<GenerosScreen> {
  final _servicio = GenerosService();
  late Future<_DatosGeneros> _consulta = _cargar();
  bool _eliminando = false;

  Future<_DatosGeneros> _cargar() async {
    final generos = await _servicio.obtener();
    final libros = await LibrosService().obtener();
    final titulosPorGenero = <String, List<String>>{};
    for (final libro in libros) {
      (titulosPorGenero[libro.generoId] ??= []).add(libro.tituloVisible);
    }
    return _DatosGeneros(generos, titulosPorGenero);
  }

  Future<void> _abrirFormulario([Genero? genero]) async {
    final guardado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => GeneroFormScreen(genero: genero)),
    );
    if (!mounted || guardado != true) return;
    setState(() {
      _consulta = _cargar();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          genero == null ? 'Género registrado' : 'Género actualizado',
        ),
      ),
    );
  }

  Future<void> _eliminar(Genero genero, int cantidadLibros) async {
    if (_eliminando) return;
    if (cantidadLibros > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Este género tiene libros asociados. Asígnales otro género antes de eliminarlo.',
          ),
        ),
      );
      return;
    }
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar género'),
        content: Text('¿Deseas eliminar "${genero.nombre}"?'),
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
    if (!mounted || confirmar != true || _eliminando) return;
    setState(() => _eliminando = true);

    try {
      await _servicio.eliminar(genero.id);
      if (!mounted) return;
      setState(() {
        _consulta = _cargar();
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Género eliminado')));
    } on GeneroConLibrosException {
      if (!mounted) return;
      setState(() {
        _consulta = _cargar();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No se puede eliminar este género porque tiene libros asociados.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al eliminar: ${mensajeFirestore(error)}'),
        ),
      );
    } finally {
      if (mounted) setState(() => _eliminando = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Géneros')),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () => _abrirFormulario(),
      icon: const Icon(Icons.add),
      label: const Text('Nuevo género'),
    ),
    body: FutureBuilder<_DatosGeneros>(
      future: _consulta,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return ErrorCarga(
            mensaje: mensajeFirestore(snapshot.error!),
            reintentar: () => setState(() {
              _consulta = _cargar();
            }),
          );
        }

        final datos = snapshot.data;
        if (datos == null) {
          return const Center(child: CircularProgressIndicator());
        }
        final generos = datos.generos;
        if (generos.isEmpty) {
          return const Center(child: Text('No hay géneros registrados'));
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
          itemCount: generos.length,
          itemBuilder: (context, index) {
            final genero = generos[index];
            final titulos =
                datos.titulosPorGenero[genero.id] ?? const <String>[];
            final cantidadLibros = titulos.length;
            return Card(
              clipBehavior: Clip.antiAlias,
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const CircleAvatar(
                  child: Icon(Icons.category_outlined),
                ),
                title: Text(
                  genero.nombre.isEmpty ? 'Género sin nombre' : genero.nombre,
                ),
                subtitle: Text(
                  '$cantidadLibros ${cantidadLibros == 1 ? 'libro asociado' : 'libros asociados'}',
                ),
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text(
                      genero.nombre.isEmpty
                          ? 'Género sin nombre'
                          : genero.nombre,
                    ),
                    content: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (genero.descripcion.trim().isNotEmpty) ...[
                            Text(genero.descripcion),
                            const SizedBox(height: 16),
                          ],
                          Text(
                            'Libros asociados',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 8),
                          if (titulos.isEmpty)
                            const Text(
                              'No hay libros registrados en este género.',
                            )
                          else
                            for (final titulo in titulos)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Text('• $titulo'),
                              ),
                        ],
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Cerrar'),
                      ),
                    ],
                  ),
                ),
                trailing: PopupMenuButton<String>(
                  tooltip: 'Acciones del género',
                  enabled: !_eliminando,
                  onSelected: (accion) {
                    if (accion == 'editar') _abrirFormulario(genero);
                    if (accion == 'eliminar') _eliminar(genero, cantidadLibros);
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'editar',
                      child: ListTile(
                        leading: Icon(Icons.edit_outlined),
                        title: Text('Editar'),
                      ),
                    ),
                    PopupMenuItem(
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
        );
      },
    ),
  );
}

class _DatosGeneros {
  const _DatosGeneros(this.generos, this.titulosPorGenero);

  final List<Genero> generos;
  final Map<String, List<String>> titulosPorGenero;
}
