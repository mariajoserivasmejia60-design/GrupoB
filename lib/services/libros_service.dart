import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/libro.dart';
import '../models/prestamo.dart';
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
    final total = libro.cantidadTotal;
    final anio = libro.anio;
    final isbn = Libro.normalizarIsbn(libro.isbn);
    if ([
      libro.titulo,
      libro.descripcion,
      libro.editorial,
      libro.autorId,
      libro.generoId,
    ].any((valor) => valor.trim().isEmpty)) {
      throw const FormatException('Completa todos los campos del libro.');
    }
    if (!Libro.isbnValido(isbn)) {
      throw const FormatException('Ingresa un ISBN-10 o ISBN-13 válido.');
    }
    if (anio == null || anio < 1 || anio > DateTime.now().year) {
      throw const FormatException('Ingresa un año de publicación válido.');
    }
    if (total == null || total < 0) {
      throw const FormatException(
        'Los ejemplares totales deben ser un entero no negativo.',
      );
    }
    final nuevo = libro.id.isEmpty;
    final referencia = nuevo ? _libros.doc() : _libros.doc(libro.id);
    const servidor = GetOptions(source: Source.server);
    final catalogo = await _libros.get(servidor).timeout(
      const Duration(seconds: 10),
    );
    if (catalogo.docs.any(
      (doc) =>
          doc.id != referencia.id &&
          Libro.normalizarIsbn(doc.data()['isbn']?.toString() ?? '') == isbn,
    )) {
      throw const FormatException('Ya existe un libro con ese ISBN.');
    }
    if (nuevo) {
      await referencia.set(libro.toMap()..['cantidadDisponible'] = total);
      return;
    }

    final anteriorALaEdicion = catalogo.docs
        .where((doc) => doc.id == referencia.id)
        .firstOrNull;
    final datosPrevios = anteriorALaEdicion?.data();
    final inventarioPrevio = datosPrevios == null
        ? null
        : Libro.fromMap(referencia.id, datosPrevios);
    int? prestadosHistoricos;
    if (inventarioPrevio != null && _prestados(inventarioPrevio) == null) {
      final historial = await _prestamosDelLibro(referencia.id).get(servidor);
      prestadosHistoricos = historial.docs
          .where((doc) => doc.data()['estado'] == 'activo')
          .length;
    }

    await FirebaseFirestore.instance.runTransaction((transaccion) async {
      final actual = await transaccion.get(referencia);
      final anterior = actual.data();
      if (anterior == null) {
        throw const FormatException('El libro ya no existe.');
      }
      final prestados =
          _prestados(Libro.fromMap(actual.id, anterior)) ?? prestadosHistoricos;
      if (prestados == null) {
        throw const FormatException(
          'El inventario cambió. Vuelve a intentar guardar.',
        );
      }
      if (total < prestados) {
        throw FormatException(
          'Hay $prestados ejemplares prestados. El total no puede ser menor.',
        );
      }
      final datos = libro.toMap()..['cantidadDisponible'] = total - prestados;
      transaccion.update(referencia, datos);
    });
  }

  int? _prestados(Libro libro) {
    final total = libro.cantidadTotal;
    final disponibles = libro.cantidadDisponible;
    if (total == null ||
        disponibles == null ||
        disponibles < 0 ||
        disponibles > total) {
      return null;
    }
    return total - disponibles;
  }

  Query<Map<String, dynamic>> _prestamosDelLibro(String id) => FirebaseFirestore
      .instance
      .collection('prestamos')
      .where('libroId', isEqualTo: id);

  Stream<List<Prestamo>> observarHistorial(String id) => _prestamosDelLibro(id)
      .snapshots()
      .map(
        (resultado) => [
          for (final doc in resultado.docs)
            Prestamo.fromMap(doc.id, doc.data()),
        ],
      );

  Future<void> eliminar(String id) async {
    final referencia = _libros.doc(id);
    await FirebaseFirestore.instance.runTransaction((transaccion) async {
      final libro = await transaccion.get(referencia);
      if (!libro.exists) return;
      final historial = await _prestamosDelLibro(id)
          .limit(1)
          .get(const GetOptions(source: Source.server));
      if (historial.docs.isNotEmpty) {
        throw const FormatException(
          'No se puede eliminar un libro con historial de préstamos.',
        );
      }
      transaccion.delete(referencia);
    });
  }
}
