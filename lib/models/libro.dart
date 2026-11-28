class Libro {
  const Libro({
    required this.id,
    required this.titulo,
    required this.autorId,
    required this.generoId,
  });

  final String id;
  final String titulo;
  final String autorId;
  final String generoId;

  String get tituloVisible =>
      titulo.trim().isEmpty ? 'Libro sin título' : titulo;

  Map<String, dynamic> toMap() => {
    'titulo': titulo,
    'autorId': autorId,
    'generoId': generoId,
  };

  factory Libro.fromMap(String id, Map<String, dynamic> datos) => Libro(
    id: id,
    titulo:
        (datos['titulo'] ??
                datos['Título'] ??
                datos['título'] ??
                datos['Titulo'] ??
                datos['nombre'])
            ?.toString() ??
        '',
    autorId: datos['autorId']?.toString() ?? '',
    generoId: datos['generoId']?.toString() ?? '',
  );
}
