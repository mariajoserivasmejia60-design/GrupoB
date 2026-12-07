import 'package:flutter/material.dart';

import '../models/lector.dart';
import '../models/prestamo.dart';
import '../services/lectores_service.dart';
import '../utils/firestore_error.dart';
import '../widgets/error_carga.dart';

class LectorDetalleScreen extends StatefulWidget {
  const LectorDetalleScreen({super.key, required this.dato});

  final Lector dato;

  @override
  State<LectorDetalleScreen> createState() => _LectorDetalleScreenState();
}

class _LectorDetalleScreenState extends State<LectorDetalleScreen> {
  final _servicio = LectorsService();

  late Future<List<HistorialLector>> _consulta = _servicio.obtenerHistorial(
    widget.dato.id,
  );

  Future<void> _recargar() async {
    final consulta = _servicio.obtenerHistorial(widget.dato.id);

    setState(() {
      _consulta = consulta;
    });

    try {
      await consulta;
    } catch (_) {
      // FutureBuilder mostrará el error.
    }
  }

  String _formatearFecha(DateTime? fecha) {
    if (fecha == null) return 'Sin registrar';

    return MaterialLocalizations.of(context).formatCompactDate(fecha.toLocal());
  }

  String _estado(EstadoPrestamo estado) {
    return switch (estado) {
      EstadoPrestamo.activo => 'Activo',
      EstadoPrestamo.devuelto => 'Devuelto',
      EstadoPrestamo.vencido => 'Vencido',
      EstadoPrestamo.sinFechas => 'Sin fechas',
    };
  }

  Color _colorEstado(EstadoPrestamo estado) {
    return switch (estado) {
      EstadoPrestamo.activo => Colors.green.shade800,
      EstadoPrestamo.devuelto => Colors.blue.shade800,
      EstadoPrestamo.vencido => Colors.red.shade800,
      EstadoPrestamo.sinFechas => Colors.grey.shade700,
    };
  }

  Widget _informacion(IconData icono, String titulo, String valor) {
    return Card(
      child: ListTile(
        leading: Icon(icono),
        title: Text(titulo),
        subtitle: Text(valor.trim().isEmpty ? 'Sin registrar' : valor),
      ),
    );
  }

  Widget _indicador(String titulo, int cantidad, Color color, IconData icono) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
        child: Column(
          children: [
            Icon(icono, color: color),

            const SizedBox(height: 8),

            Text(
              '$cantidad',
              style: TextStyle(
                color: color,
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),

            Text(
              titulo,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tarjetaPrestamo(HistorialLector historial) {
    final prestamo = historial.prestamo;
    final estado = prestamo.estadoDerivado;
    final color = _colorEstado(estado);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.menu_book_outlined,
                  color: Theme.of(context).colorScheme.primary,
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: Text(
                    historial.tituloLibro,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: color.withAlpha(25),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _estado(estado),
                style: TextStyle(color: color, fontWeight: FontWeight.bold),
              ),
            ),

            const Divider(height: 24),

            Text(
              'Fecha de préstamo: '
              '${_formatearFecha(prestamo.fechaPrestamo)}',
            ),

            const SizedBox(height: 5),

            Text(
              'Fecha límite: '
              '${_formatearFecha(prestamo.fechaLimite)}',
            ),

            if (estado == EstadoPrestamo.devuelto) ...[
              const SizedBox(height: 5),

              Text(
                'Fecha de devolución: '
                '${_formatearFecha(historial.fechaDevolucion)}',
              ),
            ],

            if (estado == EstadoPrestamo.vencido ||
                estado == EstadoPrestamo.devuelto) ...[
              const SizedBox(height: 8),

              Text(
                historial.diasRetraso == null
                    ? 'Días de retraso: Sin registrar'
                    : 'Días de retraso: '
                          '${historial.diasRetraso}',
                style: TextStyle(
                  color: (historial.diasRetraso ?? 0) > 0
                      ? Colors.red.shade800
                      : Colors.green.shade800,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],

            if (prestamo.observaciones.trim().isNotEmpty) ...[
              const SizedBox(height: 8),

              Text('Observaciones: ${prestamo.observaciones}'),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lector = widget.dato;
    final activo = lector.activo == true;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle del lector'),
        actions: [
          IconButton(
            tooltip: 'Actualizar historial',
            onPressed: _recargar,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      body: RefreshIndicator(
        onRefresh: _recargar,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            const CircleAvatar(
              radius: 40,
              child: Icon(Icons.person_outline, size: 45),
            ),

            const SizedBox(height: 12),

            Text(
              lector.nombre.isEmpty ? 'Lector sin nombre' : lector.nombre,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),

            Text(
              lector.codigo.isEmpty ? 'Sin código' : lector.codigo,
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 8),

            Center(
              child: Chip(
                avatar: Icon(
                  activo ? Icons.check_circle_outline : Icons.block,
                  color: activo ? Colors.green.shade800 : Colors.red.shade800,
                ),

                label: Text(activo ? 'Activo' : 'Inactivo'),

                backgroundColor: activo
                    ? Colors.green.shade50
                    : Colors.red.shade50,
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'Información personal',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            _informacion(
              Icons.email_outlined,
              'Correo electrónico',
              lector.correo,
            ),

            _informacion(Icons.phone_outlined, 'Teléfono', lector.telefono),

            _informacion(Icons.badge_outlined, 'Código', lector.codigo),

            _informacion(
              Icons.calendar_today_outlined,
              'Fecha de registro',
              _formatearFecha(lector.fechaRegistro),
            ),

            const SizedBox(height: 24),

            FutureBuilder<List<HistorialLector>>(
              future: _consulta,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }

                if (snapshot.hasError) {
                  return SizedBox(
                    height: 200,
                    child: ErrorCarga(
                      mensaje: mensajeFirestore(snapshot.error!),
                      reintentar: () {
                        _recargar();
                      },
                    ),
                  );
                }

                final historial = snapshot.data ?? [];

                final activos = historial.where((dato) {
                  return dato.prestamo.estadoDerivado == EstadoPrestamo.activo;
                }).length;

                final vencidos = historial.where((dato) {
                  return dato.prestamo.estadoDerivado == EstadoPrestamo.vencido;
                }).length;

                final devueltos = historial.where((dato) {
                  return dato.prestamo.estadoDerivado ==
                      EstadoPrestamo.devuelto;
                }).length;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Resumen de préstamos',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 10),

                    Row(
                      children: [
                        Expanded(
                          child: _indicador(
                            'Activos',
                            activos,
                            Colors.green.shade800,
                            Icons.menu_book_outlined,
                          ),
                        ),

                        Expanded(
                          child: _indicador(
                            'Vencidos',
                            vencidos,
                            Colors.red.shade800,
                            Icons.warning_amber_outlined,
                          ),
                        ),

                        Expanded(
                          child: _indicador(
                            'Devueltos',
                            devueltos,
                            Colors.blue.shade800,
                            Icons.check_circle_outline,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    const Text(
                      'Historial de préstamos',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text('Total de préstamos: ${historial.length}'),

                    const SizedBox(height: 12),

                    if (historial.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: Center(
                            child: Text(
                              'Este lector no tiene '
                              'préstamos registrados.',
                            ),
                          ),
                        ),
                      )
                    else
                      ...historial.map(_tarjetaPrestamo),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
