import 'package:flutter/material.dart';

import '../models/libro.dart';
import '../models/prestamo.dart';
import '../services/lectores_service.dart';
import '../services/libros_service.dart';
import '../utils/firestore_error.dart';

class LibroDetalleScreen extends StatefulWidget {
  const LibroDetalleScreen({
    super.key,
    required this.dato,
    this.autor,
    this.genero,
  });
  final Libro dato;
  final String? autor;
  final String? genero;

  @override
  State<LibroDetalleScreen> createState() => _LibroDetalleScreenState();
}

class _LibroDetalleScreenState extends State<LibroDetalleScreen> {
  late final _historial = LibrosService().observarHistorial(widget.dato.id);
  late final _lectores = LectorsService().obtener().then(
    (lectores) => {for (final lector in lectores) lector.id: lector.nombre},
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.dato.tituloVisible)),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final (icono, etiqueta, valor) in [
          (Icons.menu_book_outlined, 'Título', widget.dato.tituloVisible),
          (Icons.tag, 'ISBN', widget.dato.isbn),
          (Icons.notes, 'Descripción', widget.dato.descripcion),
          (Icons.apartment_outlined, 'Editorial', widget.dato.editorial),
          (
            Icons.calendar_today_outlined,
            'Año de publicación',
            widget.dato.anio?.toString() ?? '',
          ),
          (Icons.person_outline, 'Autor', widget.autor ?? ''),
          (Icons.category_outlined, 'Género', widget.genero ?? ''),
          (
            Icons.inventory_2_outlined,
            'Ejemplares totales',
            widget.dato.cantidadTotal?.toString() ?? '',
          ),
          (
            Icons.library_books_outlined,
            'Ejemplares disponibles',
            widget.dato.cantidadDisponible?.toString() ?? '',
          ),
          (
            Icons.info_outline,
            'Estado',
            widget.dato.activo ? 'Activo' : 'Inactivo',
          ),
        ])
          Card(
            child: ListTile(
              leading: Icon(icono),
              title: Text(etiqueta),
              subtitle: Text(valor.trim().isEmpty ? 'Sin registrar' : valor),
            ),
          ),
        const SizedBox(height: 20),
        Text(
          'Historial de préstamos',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        StreamBuilder<List<Prestamo>>(
          stream: _historial,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Text(mensajeFirestore(snapshot.error!));
            }
            final prestamos = snapshot.data;
            if (prestamos == null) {
              return const Center(child: CircularProgressIndicator());
            }
            if (prestamos.isEmpty) {
              return const Text('Este libro aún no tiene préstamos.');
            }
            final ordenados = [...prestamos]
              ..sort(
                (a, b) => (b.fechaPrestamo?.millisecondsSinceEpoch ?? 0)
                    .compareTo(a.fechaPrestamo?.millisecondsSinceEpoch ?? 0),
              );
            return FutureBuilder<Map<String, String>>(
              future: _lectores,
              builder: (context, lectores) => Column(
                children: [
                  for (final prestamo in ordenados)
                    _filaPrestamo(
                      context,
                      prestamo,
                      lectores.data?[prestamo.lectorId],
                    ),
                ],
              ),
            );
          },
        ),
      ],
    ),
  );

  Widget _filaPrestamo(
    BuildContext context,
    Prestamo prestamo,
    String? lector,
  ) {
    final limite = prestamo.fechaLimite;
    final vencido =
        prestamo.estado == 'activo' &&
        limite != null &&
        DateTime.now().isAfter(limite);
    final fecha = prestamo.fechaPrestamo;
    final formato = MaterialLocalizations.of(context);
    return Card(
      child: ListTile(
        leading: Icon(vencido ? Icons.warning_amber_rounded : Icons.history),
        title: Text(
          lector == null || lector.trim().isEmpty
              ? 'Lector sin nombre disponible'
              : lector,
        ),
        subtitle: Text(
          [
            vencido
                ? 'Vencido'
                : prestamo.estado.isEmpty
                ? 'Estado sin registrar'
                : prestamo.estado,
            if (fecha != null)
              'Préstamo: ${formato.formatCompactDate(fecha.toLocal())}',
            if (limite != null)
              'Límite: ${formato.formatCompactDate(limite.toLocal())}',
          ].join('\n'),
        ),
      ),
    );
  }
}
