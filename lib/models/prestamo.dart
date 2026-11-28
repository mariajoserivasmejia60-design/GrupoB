class Prestamo {
  const Prestamo({
    required this.id,
    required this.libroId,
    required this.lectorId,
  });

  final String id;
  final String libroId;
  final String lectorId;

  factory Prestamo.fromMap(String id, Map<String, dynamic> datos) => Prestamo(
    id: id,
    libroId: datos['libroId']?.toString() ?? '',
    lectorId: datos['lectorId']?.toString() ?? '',
  );
}
