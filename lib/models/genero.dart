class Genero {
  const Genero({required this.id, required this.nombre});

  final String id;
  final String nombre;

  factory Genero.fromMap(String id, Map<String, dynamic> datos) =>
      Genero(id: id, nombre: datos['nombre']?.toString() ?? '');
}
