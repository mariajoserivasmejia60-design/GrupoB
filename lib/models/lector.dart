import 'package:cloud_firestore/cloud_firestore.dart';

class Lector {
  const Lector({
    required this.id,
    required this.nombre,
    required this.correo,
    this.codigo = '',
    this.telefono = '',
    this.activo,
    this.fechaRegistro,
  });

  final String id;
  final String nombre;
  final String correo;
  final String codigo;
  final String telefono;
  final bool? activo;
  final DateTime? fechaRegistro;

  factory Lector.fromMap(String id, Map<String, dynamic> datos) => Lector(
    id: id,
    nombre: datos['nombre']?.toString() ?? '',
    correo: datos['correo']?.toString() ?? '',
    codigo: datos['codigo']?.toString() ?? '',
    telefono: datos['telefono']?.toString() ?? '',
    activo: switch (datos['activo']) {
      final bool valor => valor,
      _ => null,
    },
    fechaRegistro: switch (datos['fechaRegistro']) {
      final Timestamp fecha => fecha.toDate(),
      _ => null,
    },
  );

  Map<String, dynamic> toMap() {
    return {
      'nombre': nombre.trim(),
      'correo': correo.trim(),
      'codigo': codigo.trim().toUpperCase(),
      'telefono': telefono.trim(),
      'activo': activo ?? false,
      'fechaRegistro': fechaRegistro == null
          ? null
          : Timestamp.fromDate(fechaRegistro!),
    };
  }
}
