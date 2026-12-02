import 'package:cloud_firestore/cloud_firestore.dart';

class Prestamo {
  const Prestamo({
    required this.id,
    required this.libroId,
    required this.lectorId,
    this.estado = '',
    this.fechaPrestamo,
    this.fechaLimite,
    this.observaciones = '',
  });

  final String id;
  final String libroId;
  final String lectorId;
  final String estado;
  final DateTime? fechaPrestamo;
  final DateTime? fechaLimite;
  final String observaciones;

  factory Prestamo.fromMap(String id, Map<String, dynamic> datos) => Prestamo(
    id: id,
    libroId: datos['libroId']?.toString() ?? '',
    lectorId: datos['lectorId']?.toString() ?? '',
    estado: datos['estado']?.toString() ?? '',
    fechaPrestamo: _leerFecha(datos['fechaPrestamo']),
    fechaLimite: _leerFecha(datos['fechaLimite']),
    observaciones:
        (datos['observaciones'] ?? datos['observaciones '])?.toString() ?? '',
  );

  static DateTime? _leerFecha(Object? valor) =>
      valor is Timestamp ? valor.toDate() : null;
}
