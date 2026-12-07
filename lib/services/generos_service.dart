import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/genero.dart';
import '../utils/consulta_firestore.dart';

class GenerosService {
  Future<List<Genero>> obtener() =>
      consultarColeccion('generos', Genero.fromMap);

  CollectionReference<Map<String, dynamic>> get _generos =>
      FirebaseFirestore.instance.collection('generos');

  Future<bool> nombreDisponible(String nombre, {String? excluirId}) async {
    final normalizado = nombre.trim().toLowerCase();
    final generos = await obtener();
    return generos.every(
      (genero) =>
          genero.id == excluirId ||
          genero.nombre.trim().toLowerCase() != normalizado,
    );
  }

  Future<void> guardar(Genero genero) async {
    final nombre = genero.nombre.trim();
    if (nombre.isEmpty) throw ArgumentError('El nombre es obligatorio.');
    if (!await nombreDisponible(nombre, excluirId: genero.id)) {
      throw const GeneroDuplicadoException();
    }

    if (genero.id.isEmpty) {
      await _generos.add({'nombre': nombre});
    } else {
      await _generos.doc(genero.id).update({'nombre': nombre});
    }
  }

  Future<void> eliminar(String id) async {
    final librosAsociados = await FirebaseFirestore.instance
        .collection('libros')
        .where('generoId', isEqualTo: id)
        .limit(1)
        .get();
    if (librosAsociados.docs.isNotEmpty) {
      throw const GeneroConLibrosException();
    }

    await _generos.doc(id).delete();
  }
}

class GeneroConLibrosException implements Exception {
  const GeneroConLibrosException();
}

class GeneroDuplicadoException implements Exception {
  const GeneroDuplicadoException();
}
