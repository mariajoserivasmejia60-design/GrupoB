import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/libro.dart';
import '../utils/consulta_firestore.dart';

class LibrosService {
  Future<List<Libro>> obtener() => consultarColeccion('libros', Libro.fromMap);

  CollectionReference<Map<String, dynamic>> get _libros =>
      FirebaseFirestore.instance.collection('libros');

  Stream<List<Libro>> observar() => _libros.snapshots().map(
    (snapshot) =>
        snapshot.docs.map((doc) => Libro.fromMap(doc.id, doc.data())).toList(),
  );

  Future<void> guardar(Libro libro) async {
    if (libro.id.isEmpty) {
      await _libros.add(libro.toMap());
    } else {
      await _libros.doc(libro.id).update(libro.toMap());
    }
  }
}
