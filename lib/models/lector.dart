class Lector {
  const Lector({required this.id, required this.nombre, required this.correo});

  final String id;
  final String nombre;
  final String correo;

  factory Lector.fromMap(String id, Map<String, dynamic> datos) => Lector(
    id: id,
    nombre: datos['nombre']?.toString() ?? '',
    correo: datos['correo']?.toString() ?? '',
  );
}
