import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/autor.dart';

class AutoresService {
  // La colección existente en Firestore termina con un espacio (%20).
  static const coleccion = 'autores ';

  Future<List<Autor>> obtenerAutores() async {
    final consulta = await FirebaseFirestore.instance
        .collection(coleccion)
        .get(const GetOptions(source: Source.server));

    return consulta.docs
        .map((doc) => Autor.fromMap(doc.id, doc.data()))
        .toList();
  }
}
