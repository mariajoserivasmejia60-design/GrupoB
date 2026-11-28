import '../models/prestamo.dart';
import '../utils/consulta_firestore.dart';

class PrestamosService {
  Future<List<Prestamo>> obtener() =>
      consultarColeccion('prestamos', Prestamo.fromMap);
}
