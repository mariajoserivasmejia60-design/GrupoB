class Devolucion {
  const Devolucion({required this.id, required this.prestamoId});

  final String id;
  final String prestamoId;

  factory Devolucion.fromMap(String id, Map<String, dynamic> datos) =>
      Devolucion(id: id, prestamoId: datos['prestamoId']?.toString() ?? '');
}
