import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/devolucion.dart';
import '../models/libro.dart';
import '../models/prestamo.dart';

class DevolucionesService {
  FirebaseFirestore get _db => FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _devoluciones =>
      _db.collection('devoluciones');

  Stream<int> observarTotal() =>
      _devoluciones.snapshots().map((consulta) => consulta.size);

  Future<String> obtenerTitulo(String prestamoId) async {
    const servidor = GetOptions(source: Source.server);
    final prestamo = await _db
        .collection('prestamos')
        .doc(prestamoId)
        .get(servidor);
    final datos = prestamo.data();
    if (datos == null) return 'Préstamo no encontrado en Firestore';

    final libroId = Prestamo.fromMap(prestamo.id, datos).libroId.trim();
    if (libroId.isEmpty) return 'Libro sin asignar';
    final libro = await _db.collection('libros').doc(libroId).get(servidor);
    final datosLibro = libro.data();
    return datosLibro == null
        ? 'Libro no encontrado en Firestore'
        : Libro.fromMap(libro.id, datosLibro).tituloVisible;
  }

  Stream<List<Devolucion>> observar() =>
      _devoluciones.snapshots().map((consulta) {
        return consulta.docs
            .map((doc) => Devolucion.fromMap(doc.id, doc.data()))
            .toList()
          ..sort(
            (a, b) => (b.fechaDevolucion?.millisecondsSinceEpoch ?? 0)
                .compareTo(a.fechaDevolucion?.millisecondsSinceEpoch ?? 0),
          );
      });

  Future<List<Prestamo>> obtenerPendientes() async {
    final consulta = await _db
        .collection('prestamos')
        .where('estado', isEqualTo: 'activo')
        .get();
    return [
      for (final doc in consulta.docs) Prestamo.fromMap(doc.id, doc.data()),
    ];
  }

  Future<void> registrar({
    required String prestamoId,
    required DateTime fecha,
    required String condicion,
    required String observaciones,
  }) async {
    _validarCondicion(condicion);
    _validarObservaciones(observaciones);
    final prestamoRef = _db.collection('prestamos').doc(prestamoId);
    // Un ID por préstamo impide dos devoluciones simultáneas.
    final devolucionRef = _devoluciones.doc(prestamoId);

    // Los registros históricos podían tener un ID distinto al del préstamo.
    final antiguas = await _devoluciones
        .where('prestamoId', isEqualTo: prestamoId)
        .limit(1)
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 8));
    if (antiguas.docs.isNotEmpty) {
      throw const FormatException(
        'Ya existe una devolución para este préstamo.',
      );
    }

    await _db.runTransaction((transaccion) async {
      final documento = await transaccion.get(prestamoRef);
      final datos = documento.data();
      if (datos == null) {
        throw const FormatException('El préstamo ya no existe.');
      }
      final prestamo = Prestamo.fromMap(documento.id, datos);
      final previa = await transaccion.get(devolucionRef);
      if (previa.exists || prestamo.estado == 'devuelto') {
        throw const FormatException('Este préstamo ya fue devuelto.');
      }
      if (prestamo.estado != 'activo' || prestamo.libroId.isEmpty) {
        throw const FormatException(
          'El préstamo debe estar activo y tener un libro asignado.',
        );
      }
      final inicio = prestamo.fechaPrestamo;
      final limite = prestamo.fechaLimite;
      if (inicio == null || limite == null) {
        throw const FormatException(
          'El préstamo debe tener fecha de inicio y fecha límite.',
        );
      }
      if (fecha.isBefore(inicio) || fecha.isAfter(DateTime.now())) {
        throw const FormatException(
          'La fecha debe estar entre el inicio del préstamo y el momento actual.',
        );
      }
      final libroRef = _db.collection('libros').doc(prestamo.libroId);
      final datosLibro = (await transaccion.get(libroRef)).data();
      if (datosLibro == null) {
        throw const FormatException('El libro asociado ya no existe.');
      }
      final libro = Libro.fromMap(libroRef.id, datosLibro);
      final total = libro.cantidadTotal;
      final disponibles = libro.cantidadDisponible;
      if (total == null ||
          disponibles == null ||
          disponibles < 0 ||
          disponibles >= total) {
        throw const FormatException(
          'Revisa el inventario del libro. Debe haber un ejemplar prestado para reincorporarlo.',
        );
      }
      final dias = _diaCivil(fecha).difference(_diaCivil(limite)).inDays;
      transaccion.set(devolucionRef, {
        'prestamoId': prestamoId,
        'fechaDevolucion': Timestamp.fromDate(fecha),
        'condicion': condicion,
        'diasRetraso': dias > 0 ? dias : 0,
        'observaciones': observaciones.trim(),
      });
      transaccion.update(prestamoRef, {'estado': 'devuelto'});
      transaccion.update(libroRef, {'cantidadDisponible': disponibles + 1});
    });
  }

  Future<void> corregir(String id, String condicion, String observaciones) {
    _validarCondicion(condicion);
    _validarObservaciones(observaciones);
    return _devoluciones.doc(id).update({
      'condicion': condicion,
      'observaciones': observaciones.trim(),
    });
  }

  void _validarCondicion(String condicion) {
    if (!Devolucion.condiciones.containsKey(condicion)) {
      throw const FormatException('Selecciona una condición válida.');
    }
  }

  void _validarObservaciones(String observaciones) {
    if (observaciones.length > 500) {
      throw const FormatException(
        'Las observaciones no pueden superar 500 caracteres.',
      );
    }
  }

  DateTime _diaCivil(DateTime fecha) {
    final local = fecha.toLocal();
    return DateTime.utc(local.year, local.month, local.day);
  }
}
