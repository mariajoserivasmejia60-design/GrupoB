import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/autor.dart';
import '../models/libro.dart';
import 'libros_service.dart';

class AutorConLibrosException implements Exception {}

class AutoresService {
  static const coleccion = 'autores';
  static const _coleccionAnterior = 'autores ';

  final _referencia = FirebaseFirestore.instance.collection(coleccion);

  // Consultar autores.
  Future<List<Autor>> obtenerAutores() async {
    final firestore = FirebaseFirestore.instance;
    var consulta = await firestore
        .collection(coleccion)
        .get(const GetOptions(source: Source.server));

    if (consulta.docs.isEmpty) {
      consulta = await firestore
          .collection(_coleccionAnterior)
          .get(const GetOptions(source: Source.server));
    }

    return consulta.docs
        .map((doc) => Autor.fromMap(doc.id, doc.data()))
        .toList();
  }

  // Consultar autores en tiempo real.
  Stream<List<Autor>> escucharAutores() =>
      _referencia.snapshots().asyncMap((consulta) async {
        var documentos = consulta.docs;
        if (documentos.isEmpty) {
          final anterior = await FirebaseFirestore.instance
              .collection(_coleccionAnterior)
              .get(const GetOptions(source: Source.server));
          documentos = anterior.docs;
        }
        final autores = documentos
            .map((doc) => Autor.fromMap(doc.id, doc.data()))
            .toList();
        autores.sort(
          (a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()),
        );
        return autores;
      });

  // Registrar un autor.
  Future<void> registrar(Autor autor) async {
    await _referencia.add(autor.toMap());
  }

  // Actualizar un autor.
  Future<void> actualizar(Autor autor) async {
    await _referencia.doc(autor.id).update(autor.toMap());
  }

  // Consultar los libros asociados a un autor.
  Future<List<Libro>> obtenerLibrosAsociados(String autorId) async {
    final libros = await LibrosService().obtener();

    return libros.where((libro) => libro.autorId == autorId).toList();
  }

  // Eliminar un autor sin libros asociados.
  Future<void> eliminar(String autorId) async {
    final libros = await obtenerLibrosAsociados(autorId);

    if (libros.isNotEmpty) {
      throw AutorConLibrosException();
    }

    await _referencia.doc(autorId).delete();
  }
}
