class Autor {
  final String id;
  final String nombre;
  final String nacionalidad;
  final String biografia;

  const Autor({
    required this.id,
    required this.nombre,
    required this.nacionalidad,
    required this.biografia,
  });

  factory Autor.fromMap(String id, Map<String, dynamic> datos) {
    return Autor(
      id: id,
      nombre: datos['nombre']?.toString() ?? '',
      nacionalidad: datos['nacionalidad']?.toString() ?? '',
      biografia: datos['biografia']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'nombre': nombre,
      'nacionalidad': nacionalidad,
      'biografia': biografia,
    };
  }
}
