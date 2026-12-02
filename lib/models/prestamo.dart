import 'package:cloud_firestore/cloud_firestore.dart';

enum EstadoPrestamo { activo, devuelto, vencido, sinFechas }

class Prestamo {
  const Prestamo({
    required this.id,
    required this.libroId,
    required this.lectorId,
    this.estado = '',
    this.fechaPrestamo,
    this.fechaLimite,
    this.observaciones = '',
    this.fechaDevolucion,
  });

  final String id;
  final String libroId;
  final String lectorId;
  final String estado;
  final DateTime? fechaPrestamo;
  final DateTime? fechaLimite;
  final String observaciones;
  final DateTime? fechaDevolucion;

  EstadoPrestamo get estadoDerivado {
    final estadoAnterior = estado.trim().toLowerCase();
    if (fechaDevolucion != null ||
        estadoAnterior == 'devuelto' ||
        estadoAnterior == 'devuelta') {
      return EstadoPrestamo.devuelto;
    }

    final limite = fechaLimite;
    if (fechaPrestamo == null || limite == null) {
      return switch (estadoAnterior) {
        'activo' => EstadoPrestamo.activo,
        'vencido' => EstadoPrestamo.vencido,
        _ => EstadoPrestamo.sinFechas,
      };
    }

    final ahora = DateTime.now();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    final fechaLimiteDia = DateTime(limite.year, limite.month, limite.day);
    return fechaLimiteDia.isBefore(hoy)
        ? EstadoPrestamo.vencido
        : EstadoPrestamo.activo;
  }

  Map<String, dynamic> toMap() => {
    'libroId': libroId,
    'lectorId': lectorId,
    'estado': estadoDerivado == EstadoPrestamo.devuelto ? 'devuelto' : 'activo',
    'fechaPrestamo': fechaPrestamo == null
        ? null
        : Timestamp.fromDate(fechaPrestamo!),
    'fechaLimite': fechaLimite == null
        ? null
        : Timestamp.fromDate(fechaLimite!),
    'observaciones': observaciones.trim(),
    'fechaDevolucion': fechaDevolucion == null
        ? null
        : Timestamp.fromDate(fechaDevolucion!),
  };

  factory Prestamo.fromMap(String id, Map<String, dynamic> datos) => Prestamo(
    id: id,
    libroId: datos['libroId']?.toString() ?? '',
    lectorId: datos['lectorId']?.toString() ?? '',
    estado: datos['estado']?.toString() ?? '',
    fechaPrestamo: _leerFecha(datos['fechaPrestamo']),
    fechaLimite: _leerFecha(datos['fechaLimite']),
    observaciones:
        (datos['observaciones'] ?? datos['observaciones '])?.toString() ?? '',
    fechaDevolucion: _leerFecha(datos['fechaDevolucion']),
  );

  static DateTime? _leerFecha(Object? valor) {
    if (valor is Timestamp) return valor.toDate();
    if (valor is DateTime) return valor;
    if (valor is String) return DateTime.tryParse(valor);
    return null;
  }
}
