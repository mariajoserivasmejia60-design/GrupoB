class Libro {
  const Libro({
    required this.id,
    required this.titulo,
    required this.autorId,
    required this.generoId,
    this.isbn = '',
    this.descripcion = '',
    this.editorial = '',
    this.anio,
    this.cantidadTotal,
    this.cantidadDisponible,
    this.activo = true,
  });

  final String id;
  final String titulo;
  final String autorId;
  final String generoId;
  final String isbn;
  final String descripcion;
  final String editorial;
  final int? anio;
  final int? cantidadTotal;
  final int? cantidadDisponible;
  final bool activo;

  bool get disponible => activo && (cantidadDisponible ?? 0) > 0;

  static String normalizarIsbn(String valor) =>
      valor.replaceAll(RegExp(r'[\s-]+'), '').toUpperCase();

  String get tituloVisible =>
      titulo.trim().isEmpty ? 'Libro sin título' : titulo;

  Map<String, dynamic> toMap() => {
    'titulo': titulo,
    'autorId': autorId,
    'generoId': generoId,
    'isbn': normalizarIsbn(isbn),
    'descripcion': descripcion,
    'editorial': editorial,
    'anio': anio,
    'cantidadTotal': cantidadTotal,
    'cantidadDisponible': cantidadDisponible,
    'activo': activo,
  };

  factory Libro.fromMap(String id, Map<String, dynamic> datos) => Libro(
    id: id,
    titulo: [
      for (final campo in ['titulo', 'Título', 'título', 'Titulo', 'nombre'])
        for (final entrada in datos.entries)
          if (entrada.key.trim() == campo && entrada.value != null)
            entrada.value.toString().trim(),
    ].firstWhere((valor) => valor.isNotEmpty, orElse: () => ''),
    autorId: datos['autorId']?.toString() ?? '',
    generoId: datos['generoId']?.toString() ?? '',
    isbn: datos['isbn']?.toString() ?? '',
    descripcion: datos['descripcion']?.toString() ?? '',
    editorial: datos['editorial']?.toString() ?? '',
    anio: _entero(datos['anio']),
    cantidadTotal: _entero(datos['cantidadTotal']),
    cantidadDisponible: _entero(datos['cantidadDisponible']),
    activo: datos['activo'] != false,
  );

  static int? _entero(Object? valor) =>
      valor is int ? valor : int.tryParse(valor?.toString() ?? '');
}
