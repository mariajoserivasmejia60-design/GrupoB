import 'package:flutter/material.dart';

import '../models/prestamo.dart';
import '../services/prestamos_service.dart';
import '../utils/firestore_error.dart';
import '../widgets/error_carga.dart';
import 'prestamo_form_screen.dart';

enum _FiltroPrestamo { todos, activos, devueltos, vencidos }

class PrestamosScreen extends StatefulWidget {
  const PrestamosScreen({super.key});

  @override
  State<PrestamosScreen> createState() => _PrestamosScreenState();
}

class _PrestamosScreenState extends State<PrestamosScreen> {
  final _servicio = PrestamosService();
  final _busqueda = TextEditingController();
  late Future<_DatosPrestamos> _consulta = _cargar();
  _FiltroPrestamo _filtro = _FiltroPrestamo.todos;

  Future<_DatosPrestamos> _cargar() async {
    final prestamos = await _servicio.obtener();
    final catalogos = await _servicio.obtenerCatalogos();
    return _DatosPrestamos(prestamos: prestamos, catalogos: catalogos);
  }

  @override
  void dispose() {
    _busqueda.dispose();
    super.dispose();
  }

  Future<void> _abrirFormulario([
    Prestamo? prestamo,
    _DatosPrestamos? datos,
  ]) async {
    final guardado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PrestamoFormScreen(
          prestamo: prestamo,
          libro: prestamo == null ? null : datos?.libros[prestamo.libroId],
          lector: prestamo == null ? null : datos?.lectores[prestamo.lectorId],
        ),
      ),
    );
    if (!mounted || guardado != true) return;
    setState(() {
      _consulta = _cargar();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          prestamo == null ? 'Préstamo registrado' : 'Préstamo actualizado',
        ),
      ),
    );
  }

  Future<void> _devolver(Prestamo prestamo) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Registrar devolución'),
        content: const Text(
          'Se registrará la devolución y se repondrá un ejemplar disponible.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmar devolución'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;

    try {
      await _servicio.registrarDevolucion(prestamo.id);
      if (!mounted) return;
      setState(() {
        _consulta = _cargar();
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Devolución registrada')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Error al registrar devolución: ${mensajeFirestore(error)}',
          ),
        ),
      );
    }
  }

  Future<void> _verDetalle(_DatosPrestamos datos, Prestamo prestamo) async {
    final libro = datos.libros[prestamo.libroId];
    final lector = datos.lectores[prestamo.lectorId];
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Detalle del préstamo'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _detalle('Libro', _nombreLibro(prestamo, libro)),
              _detalle('Lector', _nombreLector(prestamo, lector)),
              _detalle('Estado', _nombreEstado(prestamo.estadoDerivado)),
              _detalle('Fecha de préstamo', _fecha(prestamo.fechaPrestamo)),
              _detalle('Fecha límite', _fecha(prestamo.fechaLimite)),
              _detalle('Fecha de devolución', _fecha(prestamo.fechaDevolucion)),
              _detalle(
                'Observaciones',
                prestamo.observaciones.trim().isEmpty
                    ? 'Sin observaciones'
                    : prestamo.observaciones,
              ),
            ],
          ),
        ),
        actions: [
          if (prestamo.estadoDerivado == EstadoPrestamo.activo)
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _abrirFormulario(prestamo, datos);
              },
              child: const Text('Editar'),
            ),
          if (_puedeDevolverse(prestamo))
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _devolver(prestamo);
              },
              child: const Text('Registrar devolución'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  List<Prestamo> _filtrar(_DatosPrestamos datos) {
    final termino = _busqueda.text.trim().toLowerCase();
    final prestamos = datos.prestamos.where((prestamo) {
      final coincideEstado = switch (_filtro) {
        _FiltroPrestamo.todos => true,
        _FiltroPrestamo.activos =>
          prestamo.estadoDerivado == EstadoPrestamo.activo,
        _FiltroPrestamo.devueltos =>
          prestamo.estadoDerivado == EstadoPrestamo.devuelto,
        _FiltroPrestamo.vencidos =>
          prestamo.estadoDerivado == EstadoPrestamo.vencido,
      };
      if (!coincideEstado) return false;
      if (termino.isEmpty) return true;

      final libro = datos.libros[prestamo.libroId];
      final lector = datos.lectores[prestamo.lectorId];
      final contenido = [
        prestamo.id,
        prestamo.libroId,
        libro?.titulo ?? '',
        prestamo.lectorId,
        lector?.nombre ?? '',
        lector?.correo ?? '',
      ].join(' ').toLowerCase();
      return contenido.contains(termino);
    }).toList();

    prestamos.sort((a, b) {
      final fechaA = a.fechaPrestamo ?? DateTime.fromMillisecondsSinceEpoch(0);
      final fechaB = b.fechaPrestamo ?? DateTime.fromMillisecondsSinceEpoch(0);
      return fechaB.compareTo(fechaA);
    });
    return prestamos;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Préstamos'),
      actions: [
        IconButton(
          tooltip: 'Actualizar préstamos',
          onPressed: () => setState(() {
            _consulta = _cargar();
          }),
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () => _abrirFormulario(),
      icon: const Icon(Icons.add),
      label: const Text('Nuevo préstamo'),
    ),
    body: FutureBuilder<_DatosPrestamos>(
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

        final datos = snapshot.data!;
        final prestamos = _filtrar(datos);
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                children: [
                  TextField(
                    controller: _busqueda,
                    decoration: InputDecoration(
                      labelText: 'Buscar por lector o libro',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _busqueda.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Limpiar búsqueda',
                              onPressed: () {
                                _busqueda.clear();
                                setState(() {});
                              },
                              icon: const Icon(Icons.clear),
                            ),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 8),
                  InputDecorator(
                    decoration: const InputDecoration(labelText: 'Estado'),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<_FiltroPrestamo>(
                        value: _filtro,
                        isExpanded: true,
                        items: const [
                          DropdownMenuItem(
                            value: _FiltroPrestamo.todos,
                            child: Text('Todos'),
                          ),
                          DropdownMenuItem(
                            value: _FiltroPrestamo.activos,
                            child: Text('Activos'),
                          ),
                          DropdownMenuItem(
                            value: _FiltroPrestamo.devueltos,
                            child: Text('Devueltos'),
                          ),
                          DropdownMenuItem(
                            value: _FiltroPrestamo.vencidos,
                            child: Text('Vencidos'),
                          ),
                        ],
                        onChanged: (filtro) {
                          if (filtro != null) setState(() => _filtro = filtro);
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: prestamos.isEmpty
                  ? Center(
                      child: Text(
                        datos.prestamos.isEmpty
                            ? 'No hay préstamos registrados'
                            : 'No se encontraron préstamos con esos filtros',
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                      itemCount: prestamos.length,
                      itemBuilder: (context, index) {
                        final prestamo = prestamos[index];
                        final libro = datos.libros[prestamo.libroId];
                        final lector = datos.lectores[prestamo.lectorId];
                        final acciones = _acciones(prestamo);
                        return Card(
                          clipBehavior: Clip.antiAlias,
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            isThreeLine: true,
                            leading: const CircleAvatar(
                              child: Icon(Icons.swap_horiz_outlined),
                            ),
                            title: Text(_nombreLibro(prestamo, libro)),
                            subtitle: Text(
                              'Lector: ${_nombreLector(prestamo, lector)}\n'
                              'Estado: ${_nombreEstado(prestamo.estadoDerivado)} · '
                              'Límite: ${_fecha(prestamo.fechaLimite)}',
                            ),
                            onTap: () => _verDetalle(datos, prestamo),
                            trailing: acciones.isEmpty
                                ? null
                                : PopupMenuButton<String>(
                                    tooltip: 'Acciones del préstamo',
                                    onSelected: (accion) {
                                      if (accion == 'editar') {
                                        _abrirFormulario(prestamo, datos);
                                      } else if (accion == 'devolver') {
                                        _devolver(prestamo);
                                      }
                                    },
                                    itemBuilder: (context) => acciones,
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
  );

  List<PopupMenuEntry<String>> _acciones(Prestamo prestamo) => [
    if (prestamo.estadoDerivado == EstadoPrestamo.activo)
      const PopupMenuItem(
        value: 'editar',
        child: ListTile(
          leading: Icon(Icons.edit_outlined),
          title: Text('Editar fecha límite y observaciones'),
        ),
      ),
    if (_puedeDevolverse(prestamo))
      const PopupMenuItem(
        value: 'devolver',
        child: ListTile(
          leading: Icon(Icons.assignment_return_outlined),
          title: Text('Registrar devolución'),
        ),
      ),
  ];

  static bool _puedeDevolverse(Prestamo prestamo) =>
      (prestamo.estadoDerivado == EstadoPrestamo.activo ||
          prestamo.estadoDerivado == EstadoPrestamo.vencido) &&
      prestamo.fechaPrestamo != null &&
      prestamo.fechaLimite != null;

  static String _nombreLibro(Prestamo prestamo, PrestamoLibro? libro) =>
      libro?.tituloVisible ??
      (prestamo.libroId.isEmpty
          ? 'Libro no especificado'
          : 'Libro no disponible (${prestamo.libroId})');

  static String _nombreLector(Prestamo prestamo, PrestamoLector? lector) =>
      lector?.nombreVisible ??
      (prestamo.lectorId.isEmpty
          ? 'Lector no especificado'
          : 'Lector no disponible (${prestamo.lectorId})');

  static String _nombreEstado(EstadoPrestamo estado) => switch (estado) {
    EstadoPrestamo.activo => 'Activo',
    EstadoPrestamo.devuelto => 'Devuelto',
    EstadoPrestamo.vencido => 'Vencido',
    EstadoPrestamo.sinFechas => 'Sin fechas registradas',
  };

  static String _fecha(DateTime? fecha) {
    if (fecha == null) return 'Sin registrar';
    return '${fecha.day.toString().padLeft(2, '0')}/'
        '${fecha.month.toString().padLeft(2, '0')}/${fecha.year}';
  }

  static Widget _detalle(String etiqueta, String valor) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text('$etiqueta: $valor'),
  );
}

class _DatosPrestamos {
  _DatosPrestamos({
    required this.prestamos,
    required PrestamoCatalogos catalogos,
  }) : libros = {for (final libro in catalogos.libros) libro.id: libro},
       lectores = {for (final lector in catalogos.lectores) lector.id: lector};

  final List<Prestamo> prestamos;
  final Map<String, PrestamoLibro> libros;
  final Map<String, PrestamoLector> lectores;
}
