import 'package:flutter/material.dart';

import '../models/devolucion.dart';
import '../services/devoluciones_service.dart';
import '../utils/firestore_error.dart';
import '../widgets/error_carga.dart';
import 'devolucion_form_screen.dart';

class DevolucionesScreen extends StatefulWidget {
  const DevolucionesScreen({super.key});

  @override
  State<DevolucionesScreen> createState() => _DevolucionesScreenState();
}

class _DevolucionesScreenState extends State<DevolucionesScreen> {
  final _servicio = DevolucionesService();
  late var _historial = _servicio.observar();
  final _titulos = <String, Future<String>>{};

  Future<void> _abrirFormulario([Devolucion? devolucion]) async {
    final guardado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => DevolucionFormScreen(devolucion: devolucion),
      ),
    );
    if (!mounted || guardado != true) return;
    setState(_titulos.clear);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          devolucion == null
              ? 'Devolución registrada'
              : 'Devolución actualizada',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Devoluciones'),
      actions: [
        IconButton(
          tooltip: 'Actualizar títulos',
          onPressed: () => setState(_titulos.clear),
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _abrirFormulario,
      icon: const Icon(Icons.assignment_return_outlined),
      label: const Text('Registrar devolución'),
    ),
    body: StreamBuilder<List<Devolucion>>(
      stream: _historial,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ErrorCarga(
            mensaje: mensajeFirestore(snapshot.error!),
            reintentar: () => setState(() => _historial = _servicio.observar()),
          );
        }
        final devoluciones = snapshot.data;
        if (devoluciones == null) {
          return const Center(child: CircularProgressIndicator());
        }
        if (devoluciones.isEmpty) {
          return const Center(child: Text('No hay devoluciones registradas'));
        }
        final formato = MaterialLocalizations.of(context);
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
          itemCount: devoluciones.length,
          itemBuilder: (context, indice) {
            final dato = devoluciones[indice];
            final fecha = dato.fechaDevolucion;
            final prestamoId = dato.prestamoId.trim();
            return Card(
              child: ListTile(
                leading: const Icon(Icons.assignment_return_outlined),
                title: prestamoId.isEmpty
                    ? const Text('Préstamo sin asignar')
                    : FutureBuilder<String>(
                        future: _titulos.putIfAbsent(
                          prestamoId,
                          () => _servicio.obtenerTitulo(prestamoId),
                        ),
                        builder: (context, snapshot) => Text(
                          snapshot.hasError
                              ? mensajeFirestore(snapshot.error!)
                              : snapshot.data ?? 'Cargando título…',
                        ),
                      ),
                subtitle: Text(
                  [
                    if (prestamoId.isEmpty)
                      'Falta prestamoId en devoluciones/${dato.id}',
                    if (fecha != null)
                      'Fecha: ${formato.formatCompactDate(fecha.toLocal())}',
                    'Condición: ${Devolucion.condiciones[dato.condicion] ?? 'Sin registrar'}',
                    'Días de retraso: ${dato.diasRetraso ?? 'Sin registrar'}',
                    if (dato.observaciones.trim().isNotEmpty)
                      'Observaciones: ${dato.observaciones}',
                  ].join('\n'),
                ),
                trailing: IconButton(
                  tooltip: 'Corregir devolución',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => _abrirFormulario(dato),
                ),
              ),
            );
          },
        );
      },
    ),
  );
}
