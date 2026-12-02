import 'package:cloud_firestore/cloud_firestore.dart';

class Devolucion {
  const Devolucion({
    required this.id,
    required this.prestamoId,
    this.fechaDevolucion,
    this.condicion = '',
    this.diasRetraso,
    this.observaciones = '',
  });

  static const condiciones = {
    'bueno': 'Bueno',
    'deteriorado': 'Deteriorado',
    'danado': 'Dañado',
  };

  final String id;
  final String prestamoId;
  final DateTime? fechaDevolucion;
  final String condicion;
  final int? diasRetraso;
  final String observaciones;

  factory Devolucion.fromMap(String id, Map<String, dynamic> datos) =>
      Devolucion(
        id: id,
        prestamoId: _leerPrestamoId(datos),
        fechaDevolucion: switch (datos['fechaDevolucion']) {
          final Timestamp fecha => fecha.toDate(),
          _ => null,
        },
        condicion: datos['condicion']?.toString() ?? '',
        diasRetraso: int.tryParse(datos['diasRetraso']?.toString() ?? ''),
        observaciones:
            (datos['observaciones'] ?? datos['observaciones '])?.toString() ??
            '',
      );

  static String _leerPrestamoId(Map<String, dynamic> datos) {
    final id = datos['prestamoId'];
    if (id is String && id.trim().isNotEmpty) return id.trim();
    for (final campo in datos.entries) {
      final valor = campo.value;
      if (campo.key.trim() == 'prestamoId' &&
          valor is String &&
          valor.trim().isNotEmpty) {
        return valor.trim();
      }
    }
    return '';
  }
}
