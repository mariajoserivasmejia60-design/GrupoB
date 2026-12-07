import 'package:flutter/material.dart';

import '../models/prestamo.dart';
import '../services/prestamos_service.dart';
import '../utils/firestore_error.dart';
import '../widgets/error_carga.dart';

class PrestamoFormScreen extends StatefulWidget {
  const PrestamoFormScreen({
    super.key,
    this.prestamo,
    this.libro,
    this.lector,
  });

  final Prestamo? prestamo;
  final PrestamoLibro? libro;
  final PrestamoLector? lector;

  @override
  State<PrestamoFormScreen> createState() => _PrestamoFormScreenState();
}

class _PrestamoFormScreenState extends State<PrestamoFormScreen> {
  final _formulario = GlobalKey<FormState>();
  final _observaciones = TextEditingController();
  final _fechaLimiteTexto = TextEditingController();
  final _servicio = PrestamosService();
  late Future<PrestamoCatalogos> _catalogos = _servicio.obtenerCatalogos();
  late final DateTime _fechaPrestamo;
  DateTime? _fechaLimite;
  String? _libroId;
  String? _lectorId;
  bool _guardando = false;

  bool get _esEdicion => widget.prestamo != null;

  @override
  void initState() {
    super.initState();
    _fechaPrestamo = widget.prestamo?.fechaPrestamo ?? DateTime.now();
    _fechaLimite = widget.prestamo?.fechaLimite;
    _fechaLimiteTexto.text = _fechaLimite == null
        ? ''
        : _formatearFecha(_fechaLimite!);
    _observaciones.text = widget.prestamo?.observaciones ?? '';
    _libroId = widget.prestamo?.libroId;
    _lectorId = widget.prestamo?.lectorId;
  }

  @override
  void dispose() {
    _observaciones.dispose();
    _fechaLimiteTexto.dispose();
    super.dispose();
  }

  Future<void> _seleccionarFechaLimite() async {
    final inicio = _fechaPrestamo;
    final siguienteDia = DateTime(inicio.year, inicio.month, inicio.day + 1);
    final hoy = _dia(DateTime.now());
    final primeraFecha = siguienteDia.isBefore(hoy) ? hoy : siguienteDia;
    final actual = _fechaLimite;
    final initialDate = actual == null || _dia(actual).isBefore(primeraFecha)
        ? primeraFecha
        : _dia(actual);
    final seleccionada = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: primeraFecha,
      lastDate: DateTime(2100, 12, 31),
    );
    if (!mounted || seleccionada == null) return;
    setState(() {
      _fechaLimite = _dia(seleccionada);
      _fechaLimiteTexto.text = _formatearFecha(_fechaLimite!);
    });
    _formulario.currentState?.validate();
  }

  Future<void> _guardar(PrestamoCatalogos? catalogos) async {
    if (!_formulario.currentState!.validate()) return;

    final libroId = _libroId;
    final lectorId = _lectorId;
    if (!_esEdicion) {
      if (catalogos == null ||
          libroId == null ||
          lectorId == null ||
          !catalogos.libros.any(
            (libro) => libro.id == libroId && libro.disponibleParaPrestamo,
          ) ||
          !catalogos.lectores.any(
            (lector) => lector.id == lectorId && lector.activo,
          )) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Selecciona un lector activo y un libro con ejemplares disponibles.',
            ),
          ),
        );
        return;
      }
    }

    setState(() => _guardando = true);
    try {
      final fechaLimite = _fechaLimite!;
      if (_esEdicion) {
        await _servicio.actualizarActivo(
          prestamo: widget.prestamo!,
          fechaLimite: fechaLimite,
          observaciones: _observaciones.text,
        );
      } else {
        await _servicio.registrar(
          libroId: libroId!,
          lectorId: lectorId!,
          fechaPrestamo: _fechaPrestamo,
          fechaLimite: fechaLimite,
          observaciones: _observaciones.text,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _guardando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al guardar: ${mensajeFirestore(error)}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_esEdicion) {
      return Scaffold(
        appBar: AppBar(title: const Text('Editar préstamo')),
        body: _formularioPrestamo(null),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Registrar préstamo')),
      body: FutureBuilder<PrestamoCatalogos>(
        future: _catalogos,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return ErrorCarga(
              mensaje: mensajeFirestore(snapshot.error!),
              reintentar: () {
                setState(() {
                  _catalogos = _servicio.obtenerCatalogos();
                });
              },
            );
          }

          final catalogos = snapshot.data!;
          final librosDisponibles = catalogos.libros
              .where((libro) => libro.disponibleParaPrestamo)
              .toList();
          final lectoresActivos = catalogos.lectores
              .where((lector) => lector.activo)
              .toList();
          if (librosDisponibles.isEmpty || lectoresActivos.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  librosDisponibles.isEmpty && lectoresActivos.isEmpty
                      ? 'Se requiere un lector activo y un libro activo con ejemplares disponibles.'
                      : librosDisponibles.isEmpty
                      ? 'No hay libros activos con ejemplares disponibles.'
                      : 'No hay lectores activos para registrar el préstamo.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return _formularioPrestamo(catalogos);
        },
      ),
    );
  }

  Widget _formularioPrestamo(PrestamoCatalogos? catalogos) {
    final librosDisponibles = catalogos?.libros
        .where((libro) => libro.disponibleParaPrestamo)
        .toList();
    final lectoresActivos = catalogos?.lectores
        .where((lector) => lector.activo)
        .toList();

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Form(
          key: _formulario,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (_esEdicion) ...[
                _campoSoloLectura(
                  'Libro',
                  widget.libro?.tituloVisible ?? widget.prestamo!.libroId,
                  Icons.menu_book_outlined,
                ),
                const SizedBox(height: 16),
                _campoSoloLectura(
                  'Lector',
                  widget.lector?.nombreVisible ?? widget.prestamo!.lectorId,
                  Icons.person_outline,
                ),
              ] else ...[
                DropdownButtonFormField<String>(
                  initialValue: _libroId,
                  decoration: const InputDecoration(
                    labelText: 'Libro',
                    prefixIcon: Icon(Icons.menu_book_outlined),
                  ),
                  items: [
                    for (final libro in librosDisponibles!)
                      DropdownMenuItem(
                        value: libro.id,
                        child: Text(
                          '${libro.tituloVisible} '
                          '(${libro.disponibles} disponibles)',
                        ),
                      ),
                  ],
                  onChanged: _guardando
                      ? null
                      : (valor) => setState(() => _libroId = valor),
                  validator: (valor) =>
                      valor == null || valor.isEmpty ? 'Selecciona un libro' : null,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _lectorId,
                  decoration: const InputDecoration(
                    labelText: 'Lector activo',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  items: [
                    for (final lector in lectoresActivos!)
                      DropdownMenuItem(
                        value: lector.id,
                        child: Text(lector.nombreVisible),
                      ),
                  ],
                  onChanged: _guardando
                      ? null
                      : (valor) => setState(() => _lectorId = valor),
                  validator: (valor) => valor == null || valor.isEmpty
                      ? 'Selecciona un lector activo'
                      : null,
                ),
              ],
              const SizedBox(height: 16),
              _campoSoloLectura(
                'Fecha de préstamo',
                _formatearFecha(_fechaPrestamo),
                Icons.event_outlined,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _fechaLimiteTexto,
                readOnly: true,
                enabled: !_guardando,
                onTap: _seleccionarFechaLimite,
                decoration: const InputDecoration(
                  labelText: 'Fecha límite de devolución',
                  prefixIcon: Icon(Icons.event_available_outlined),
                  suffixIcon: Icon(Icons.calendar_month_outlined),
                ),
                validator: (_) {
                  final fecha = _fechaLimite;
                  if (fecha == null) {
                    return 'Selecciona la fecha límite de devolución';
                  }
                  if (!_dia(fecha).isAfter(_dia(_fechaPrestamo))) {
                    return 'La fecha límite debe ser posterior al préstamo';
                  }
                  if (_dia(fecha).isBefore(_dia(DateTime.now()))) {
                    return 'La fecha límite debe ser hoy o una fecha futura';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _observaciones,
                enabled: !_guardando,
                maxLines: 3,
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: 'Observaciones',
                  alignLabelWithHint: true,
                  prefixIcon: Icon(Icons.notes_outlined),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _guardando ? null : () => _guardar(catalogos),
                icon: const Icon(Icons.save_outlined),
                label: Text(
                  _guardando
                      ? 'Guardando…'
                      : _esEdicion
                      ? 'Guardar cambios'
                      : 'Registrar préstamo',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _campoSoloLectura(String etiqueta, String valor, IconData icono) =>
      InputDecorator(
        decoration: InputDecoration(
          labelText: etiqueta,
          prefixIcon: Icon(icono),
        ),
        child: Text(valor),
      );

  static DateTime _dia(DateTime fecha) =>
      DateTime(fecha.year, fecha.month, fecha.day);

  static String _formatearFecha(DateTime fecha) =>
      '${fecha.day.toString().padLeft(2, '0')}/'
      '${fecha.month.toString().padLeft(2, '0')}/${fecha.year}';
}
