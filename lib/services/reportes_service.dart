import 'package:cloud_firestore/cloud_firestore.dart';

import 'autores_service.dart';
import 'lectores_service.dart';

class ReportesService {
  Future<List<MapEntry<String, int>>> obtenerTotales() async {
    const colecciones = [
      'libros',
      AutoresService.coleccion,
      'generos',
      LectorsService.coleccion,
      'prestamos',
      'devoluciones',
    ];
    return Future.wait(
      colecciones.map((nombre) async {
        if (nombre == AutoresService.coleccion) {
          final autores = await AutoresService().obtenerAutores();
          return MapEntry(nombre, autores.length);
        }

        final resultado = await FirebaseFirestore.instance
            .collection(nombre)
            .count()
            .get();
        return MapEntry(nombre.trimRight(), resultado.count ?? 0);
      }),
    );
  }
}
