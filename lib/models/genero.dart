class Genero {
  const Genero({required this.id, required this.nombre, this.descripcion = ''});

  final String id;
  final String nombre;
  final String descripcion;

  factory Genero.fromMap(String id, Map<String, dynamic> datos) => Genero(
    id: id,
    nombre: datos['nombre']?.toString() ?? '',
    descripcion: datos['descripcion']?.toString() ?? '',
  );
}
