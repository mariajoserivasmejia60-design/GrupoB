import '../models/lector.dart';
import '../utils/consulta_firestore.dart';

class LectorsService {
  // La colección existente en Firestore tiene un espacio al final.
  static const coleccion = 'lectores ';

  Future<List<Lector>> obtener() =>
      consultarColeccion(coleccion, Lector.fromMap);
}
