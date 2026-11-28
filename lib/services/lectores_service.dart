import '../models/lector.dart';
import '../utils/consulta_firestore.dart';

class LectorsService {
  Future<List<Lector>> obtener() =>
      consultarColeccion('lectores', Lector.fromMap);
}
