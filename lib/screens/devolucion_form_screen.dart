import 'dart:async';

import 'package:flutter/material.dart';

import '../models/devolucion.dart';
import '../services/devoluciones_service.dart';
import '../services/lectores_service.dart';
import '../services/libros_service.dart';
import '../utils/firestore_error.dart';
import '../widgets/error_carga.dart';

class DevolucionFormScreen extends StatefulWidget {
  const DevolucionFormScreen({super.key, this.devolucion, this.prestamoId});

  final Devolucion? devolucion;
  final String? prestamoId;

  @override
  State<DevolucionFormScreen> createState() => _DevolucionFormScreenState();
}

class _DevolucionFormScreenState extends State<DevolucionFormScreen> {
  final _servicio = DevolucionesService();
  final _formulario = GlobalKey<FormState>();
  late final _observaciones = TextEditingController(
    text: widget.devolucion?.observaciones,
  );
  late String? _condicion = widget.devolucion?.condicion;
  late Future<Map<String, String>> _pendientes = _cargarPendientes();
  late String? _prestamoId = widget.prestamoId;
  DateTime _fecha = DateTime.now();
  bool _guardando = false;

  bool get _editando => widget.devolucion != null;

  Future<Map<String, String>> _cargarPendientes() async {
    final pendientes = await _servicio.obtenerPendientes();
    final prestamos = pendientes.where(
      (prestamo) =>
          widget.prestamoId == null || prestamo.id == widget.prestamoId,
    );
    if (prestamos.isEmpty) return {};
    final (libros, lectores) = await (
      LibrosService().obtener(),
      LectorsService().obtener(),
    ).wait;
    final titulos = {for (final libro in libros) libro.id: libro.tituloVisible};
    final nombres = {for (final lector in lectores) lector.id: lector.nombre};
    return {
      for (final prestamo in prestamos)
        prestamo.id:
            '${titulos[prestamo.libroId] ?? 'Libro sin asignar'} · '
            '${nombres[prestamo.lectorId] ?? 'Lector sin asignar'} · ${prestamo.id}',
    };
  }

  @override
  void dispose() {
    _observaciones.dispose();
    super.dispose();
  }

  Future<void> _elegirFecha() async {
    final hoy = DateTime.now();
    final dia = await showDatePicker(
      context: context,
      initialDate: _fecha,
      firstDate: DateTime(1900),
      lastDate: hoy,
    );
    if (dia == null || !mounted) return;
    final hora = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_fecha),
    );
    if (hora == null || !mounted) return;
    setState(
      () => _fecha = DateTime(
        dia.year,
        dia.month,
        dia.day,
        hora.hour,
        hora.minute,
      ),
    );
  }

  Future<void> _guardar() async {
    if (_guardando || !_formulario.currentState!.validate()) return;
    setState(() => _guardando = true);
    try {
      final devolucion = widget.devolucion;
      if (devolucion == null) {
        await _servicio
            .registrar(
              prestamoId: _prestamoId!,
              fecha: _fecha,
              condicion: _condicion!,
              observaciones: _observaciones.text,
            )
            .timeout(const Duration(seconds: 20));
      } else {
        await _servicio
            .corregir(devolucion.id, _condicion!, _observaciones.text)
            .timeout(const Duration(seconds: 20));
      }
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context, true);
      }
    } catch (error) {
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      final mensaje = switch (error) {
        TimeoutException() => 'Firebase tardó en responder. Revisa el historial de devoluciones antes de reintentar.',
        FormatException() => error.message,
        _ => mensajeFirestore(error),
      };
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(mensaje)));
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(_editando ? 'Corregir devolución' : 'Registrar devolución'),
    ),
    body: _editando
        ? _campos(const {})
        : FutureBuilder<Map<String, String>>(
            future: _pendientes,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return ErrorCarga(
                  mensaje: mensajeFirestore(snapshot.error!),
                  reintentar: () =>
                      setState(() => _pendientes = _cargarPendientes()),
                );
              }
              final prestamos = snapshot.data;
              if (prestamos == null) {
                return const Center(child: CircularProgressIndicator());
              }
              if (prestamos.isEmpty) {
                return Center(
                  child: Text(
                    widget.prestamoId == null
                        ? 'No hay préstamos pendientes de devolución'
                        : 'Este préstamo ya no está pendiente de devolución',
                  ),
                );
              }
              return _campos(prestamos);
            },
          ),
  );

  Widget _campos(Map<String, String> prestamos) {
    final formato = MaterialLocalizations.of(context);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Form(
          key: _formulario,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (!_editando) ...[
                DropdownButtonFormField<String>(
                  initialValue: _prestamoId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Préstamo pendiente',
                  ),
                  items: [
                    for (final prestamo in prestamos.entries)
                      DropdownMenuItem(
                        value: prestamo.key,
                        child: Text(
                          prestamo.value,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: _guardando || widget.prestamoId != null
                      ? null
                      : (valor) => _prestamoId = valor,
                  validator: (valor) =>
                      valor == null ? 'Selecciona un préstamo' : null,
                ),
                ListTile(
                  leading: const Icon(Icons.calendar_today_outlined),
                  title: const Text('Fecha y hora de devolución'),
                  subtitle: Text(
                    '${formato.formatCompactDate(_fecha)} · ${TimeOfDay.fromDateTime(_fecha).format(context)}',
                  ),
                  onTap: _guardando ? null : _elegirFecha,
                ),
              ],
              DropdownButtonFormField<String>(
                initialValue: Devolucion.condiciones.containsKey(_condicion)
                    ? _condicion
                    : null,
                decoration: const InputDecoration(
                  labelText: 'Condición del ejemplar',
                ),
                items: [
                  for (final condicion in Devolucion.condiciones.entries)
                    DropdownMenuItem(
                      value: condicion.key,
                      child: Text(condicion.value),
                    ),
                ],
                onChanged: _guardando ? null : (valor) => _condicion = valor,
                validator: (valor) =>
                    valor == null ? 'Selecciona la condición' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                enabled: !_guardando,
                controller: _observaciones,
                maxLines: 3,
                maxLength: 500,
                decoration: const InputDecoration(labelText: 'Observaciones'),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _guardando ? null : _guardar,
                icon: const Icon(Icons.save_outlined),
                label: Text(_guardando ? 'Guardando…' : 'Guardar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
