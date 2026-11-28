import '../models/devolucion.dart';
import '../utils/consulta_firestore.dart';

class DevolucionsService {
  Future<List<Devolucion>> obtener() =>
      consultarColeccion('devoluciones', Devolucion.fromMap);
}
