import '../models/lector.dart';
import '../utils/consulta_firestore.dart';

class LectorsService {
  static const coleccion = 'lectores';

  Future<List<Lector>> obtener() =>
      consultarColeccion(coleccion, Lector.fromMap);
}
