import '../models/genero.dart';
import '../utils/consulta_firestore.dart';

class GenerosService {
  Future<List<Genero>> obtener() =>
      consultarColeccion('generos', Genero.fromMap);
}
