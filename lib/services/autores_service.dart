import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/autor.dart';

class AutoresService {
  static const coleccion = 'autores';
  static const _coleccionAnterior = 'autores ';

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
}
