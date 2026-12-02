import 'dart:async';

import 'package:flutter/material.dart';

import '../models/prestamo.dart';
import '../services/lectores_service.dart';
import '../services/libros_service.dart';
import '../services/prestamos_service.dart';
import '../widgets/listado_firestore.dart';

typedef _FilaPrestamo = ({Prestamo prestamo, String libro, String lector});

class PrestamosScreen extends StatelessWidget {
  const PrestamosScreen({super.key});

  Future<List<_FilaPrestamo>> _cargar() async {
    final prestamos = await PrestamosService().obtener();
    if (prestamos.isEmpty) return [];

    final (libros, lectores) = await (
      LibrosService().obtener(),
      LectorsService().obtener(),
    ).wait;
    final titulos = {for (final libro in libros) libro.id: libro.tituloVisible};
    final nombres = {
      for (final lector in lectores)
        if (lector.nombre.trim().isNotEmpty) lector.id: lector.nombre,
    };

    return [
      for (final prestamo in prestamos)
        (
          prestamo: prestamo,
          libro:
              titulos[prestamo.libroId] ??
              (prestamo.libroId.isEmpty
                  ? 'Libro sin asignar'
                  : 'Libro no encontrado (${prestamo.libroId})'),
          lector:
              nombres[prestamo.lectorId] ??
              (prestamo.lectorId.isEmpty
                  ? 'Lector sin asignar'
                  : 'Lector sin nombre disponible (${prestamo.lectorId})'),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) => ListadoFirestore<_FilaPrestamo>(
    titulo: 'Préstamos',
    cargar: _cargar,
    fila: (dato) => ListTile(
      leading: const Icon(Icons.menu_book_outlined),
      title: Text(dato.libro),
      subtitle: Text(dato.lector),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(
        context,
      ).push<void>(MaterialPageRoute(builder: (_) => _detalle(context, dato))),
    ),
  );

  Widget _detalle(BuildContext context, _FilaPrestamo dato) {
    final prestamo = dato.prestamo;
    final formato = MaterialLocalizations.of(context);
    String fecha(DateTime? valor) =>
        valor == null ? '' : formato.formatCompactDate(valor.toLocal());

    return Scaffold(
      appBar: AppBar(title: const Text('Detalle del préstamo')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final (icono, etiqueta, valor) in [
            (Icons.menu_book_outlined, 'Libro', dato.libro),
            (Icons.person_outline, 'Lector', dato.lector),
            (Icons.info_outline, 'Estado', prestamo.estado),
            (
              Icons.calendar_today_outlined,
              'Fecha de préstamo',
              fecha(prestamo.fechaPrestamo),
            ),
            (Icons.event_outlined, 'Fecha límite', fecha(prestamo.fechaLimite)),
            (Icons.notes, 'Observaciones', prestamo.observaciones),
          ])
            Card(
              child: ListTile(
                leading: Icon(icono),
                title: Text(etiqueta),
                subtitle: Text(valor.trim().isEmpty ? 'Sin registrar' : valor),
              ),
            ),
        ],
      ),
    );
  }
}
