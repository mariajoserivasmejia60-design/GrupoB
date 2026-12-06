import 'package:flutter/material.dart';

import '../models/lector.dart';
import '../services/lectores_service.dart';
import '../services/reportes_service.dart';
import '../utils/firestore_error.dart';
import '../widgets/listado_firestore.dart';
import 'lector_detalle_screen.dart';

class ReportesScreen extends StatefulWidget {
  const ReportesScreen({super.key});

  @override
  State<ReportesScreen> createState() => _ReportesScreenState();
}

class _ReportesScreenState extends State<ReportesScreen> {
  TipoReporte _movimiento = TipoReporte.prestamosPorFecha;
  DateTimeRange? _rango;
  Future<List<FilaReporte>>? _resultados;

  void _actualizarMovimientos() {
    final rango = _rango;
    if (rango == null) return;
    _resultados = ReportesService().generar(
      _movimiento,
      inicio: rango.start,
      fin: rango.end,
    );
  }

  Future<void> _elegirRango() async {
    final rango = await showDateRangePicker(
      context: context,
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      initialDateRange: _rango,
    );
    if (rango == null || !mounted) return;
    setState(() {
      _rango = rango;
      _actualizarMovimientos();
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Reportes e historial')),
    body: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text('Circulación', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Movimientos por fecha',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<TipoReporte>(
                      initialValue: _movimiento,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Movimiento',
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: TipoReporte.prestamosPorFecha,
                          child: Text('Préstamos'),
                        ),
                        DropdownMenuItem(
                          value: TipoReporte.devolucionesPorFecha,
                          child: Text('Devoluciones'),
                        ),
                      ],
                      onChanged: (tipo) {
                        if (tipo == null || tipo == _movimiento) return;
                        setState(() {
                          _movimiento = tipo;
                          _actualizarMovimientos();
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _elegirRango,
                      icon: const Icon(Icons.date_range_outlined),
                      label: Text(
                        _rango == null
                            ? 'Elegir rango de fechas'
                            : 'Cambiar rango de fechas',
                      ),
                    ),
                    if (_rango case final rango?) ...[
                      const SizedBox(height: 16),
                      Text(
                        _movimiento.titulo,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        '${MaterialLocalizations.of(context).formatCompactDate(rango.start)} – '
                        '${MaterialLocalizations.of(context).formatCompactDate(rango.end)}',
                      ),
                      FutureBuilder<List<FilaReporte>>(
                        future: _resultados,
                        builder: (context, snapshot) {
                          if (snapshot.connectionState !=
                              ConnectionState.done) {
                            return const LinearProgressIndicator();
                          }
                          if (snapshot.hasError) {
                            return TextButton(
                              onPressed: () => setState(_actualizarMovimientos),
                              child: Text(
                                '${mensajeFirestore(snapshot.error!)} · Reintentar',
                              ),
                            );
                          }
                          final filas = snapshot.data ?? [];
                          if (filas.isEmpty) {
                            return Text(
                              _movimiento == TipoReporte.devolucionesPorFecha
                                  ? 'No hay devoluciones en estas fechas.'
                                  : 'No hay préstamos en estas fechas.',
                            );
                          }
                          return Column(
                            children: [
                              for (final fila in filas)
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(fila.titulo),
                                  subtitle: Text(fila.detalle),
                                ),
                            ],
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            _enlace(context, TipoReporte.vencidos, Icons.schedule_outlined),
            const SizedBox(height: 20),
            Text('Catálogo', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Card(
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  _enlace(
                    context,
                    TipoReporte.masPrestados,
                    Icons.leaderboard_outlined,
                  ),
                  const Divider(height: 1),
                  _enlace(
                    context,
                    TipoReporte.titulosPorGenero,
                    Icons.category_outlined,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text('Lectores', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.history_outlined),
              title: const Text('Historial de préstamos por lector'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute(builder: (_) => const _SeleccionLector()),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _enlace(BuildContext context, TipoReporte tipo, IconData icono) =>
      ListTile(
        leading: Icon(icono),
        title: Text(tipo.titulo),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _abrirReporte(context, tipo),
      );

  Future<void> _abrirReporte(BuildContext context, TipoReporte tipo) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ListadoFirestore<FilaReporte>(
          titulo: tipo.titulo,
          cargar: () => ReportesService().generar(tipo),
          fila: (dato) =>
              ListTile(title: Text(dato.titulo), subtitle: Text(dato.detalle)),
        ),
      ),
    );
  }
}

class _SeleccionLector extends StatelessWidget {
  const _SeleccionLector();

  @override
  Widget build(BuildContext context) => ListadoFirestore<Lector>(
    titulo: 'Selecciona un lector',
    cargar: LectorsService().obtener,
    fila: (lector) => ListTile(
      title: Text(lector.nombre),
      subtitle: Text(lector.codigo),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => LectorDetalleScreen(dato: lector)),
      ),
    ),
  );
}
