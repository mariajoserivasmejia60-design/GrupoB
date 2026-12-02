import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/lector.dart';
import '../models/prestamo.dart';
import '../utils/consulta_firestore.dart';

class LectorConPrestamosException implements Exception {}

class CodigoDuplicadoException implements Exception {}

class LectorsService {
  static const coleccion = 'lectores';

  final _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _referencia =>
      _firestore.collection(coleccion);

  // Consultar lectores.
  Future<List<Lector>> obtener() =>
      consultarColeccion(coleccion, Lector.fromMap);

  // Consultar lectores en tiempo real.
  Stream<List<Lector>> escucharLectores() {
    return _referencia.snapshots().map((consulta) {
      final lectores = consulta.docs
          .map((doc) => Lector.fromMap(doc.id, doc.data()))
          .toList();

      lectores.sort(
        (a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()),
      );

      return lectores;
    });
  }

  // Verificar si existe un código duplicado.
  Future<bool> codigoExiste(String codigo, {String? excluirId}) async {
    final consulta = await _referencia.get(
      const GetOptions(source: Source.server),
    );

    final codigoNormalizado = codigo.trim().toUpperCase();

    return consulta.docs.any((doc) {
      final codigoGuardado =
          doc.data()['codigo']?.toString().trim().toUpperCase() ?? '';

      return doc.id != excluirId && codigoGuardado == codigoNormalizado;
    });
  }

  // Registrar un nuevo lector.
  Future<void> registrar(Lector lector) async {
    if (await codigoExiste(lector.codigo)) {
      throw CodigoDuplicadoException();
    }

    final datos = lector.toMap();

    datos['fechaRegistro'] = FieldValue.serverTimestamp();

    await _referencia.add(datos);
  }

  // Actualizar información del lector.
  Future<void> actualizar(Lector lector) async {
    if (await codigoExiste(lector.codigo, excluirId: lector.id)) {
      throw CodigoDuplicadoException();
    }

    final datos = lector.toMap();

    // Conservar la fecha original de registro.
    datos.remove('fechaRegistro');

    await _referencia.doc(lector.id).update(datos);
  }

  // Activar o desactivar un lector.
  Future<void> cambiarEstado(String lectorId, bool activo) async {
    await _referencia.doc(lectorId).update({'activo': activo});
  }

  // Consultar si el lector tiene préstamos registrados.
  Future<bool> tienePrestamos(String lectorId) async {
    final consulta = await _firestore
        .collection('prestamos')
        .where('lectorId', isEqualTo: lectorId)
        .limit(1)
        .get(const GetOptions(source: Source.server));

    return consulta.docs.isNotEmpty;
  }

  // Eliminar únicamente lectores sin historial.
  Future<void> eliminar(String lectorId) async {
    if (await tienePrestamos(lectorId)) {
      throw LectorConPrestamosException();
    }

    await _referencia.doc(lectorId).delete();
  }

  // Consultar el historial individual del lector.
  Future<List<HistorialLector>> obtenerHistorial(String lectorId) async {
    final consulta = await _firestore
        .collection('prestamos')
        .where('lectorId', isEqualTo: lectorId)
        .get(const GetOptions(source: Source.server));

    final prestamos = consulta.docs
        .map((doc) => Prestamo.fromMap(doc.id, doc.data()))
        .toList();

    final historial = await Future.wait(
      prestamos.map((prestamo) async {
        String titulo = 'Libro no encontrado';

        if (prestamo.libroId.isNotEmpty) {
          final libro = await _firestore
              .collection('libros')
              .doc(prestamo.libroId)
              .get();

          final datos = libro.data();

          if (datos != null) {
            titulo =
                (datos['titulo'] ??
                        datos['Título'] ??
                        datos['título'] ??
                        datos['Titulo'] ??
                        datos['nombre'] ??
                        'Libro sin título')
                    .toString();
          }
        }

        final devoluciones = await _firestore
            .collection('devoluciones')
            .where('prestamoId', isEqualTo: prestamo.id)
            .limit(1)
            .get();

        DateTime? fechaDevolucion = prestamo.fechaDevolucion;
        int? diasRetraso;

        if (devoluciones.docs.isNotEmpty) {
          final datos = devoluciones.docs.first.data();

          final fecha = datos['fechaDevolucion'];

          if (fecha is Timestamp) {
            fechaDevolucion = fecha.toDate();
          }

          final retraso = datos['diasRetraso'];

          if (retraso is int && retraso >= 0) {
            diasRetraso = retraso;
          }
        }

        return HistorialLector(
          prestamo: prestamo,
          tituloLibro: titulo,
          fechaDevolucion: fechaDevolucion,
          diasRetrasoRegistrados: diasRetraso,
        );
      }),
    );

    historial.sort(
      (a, b) => (b.prestamo.fechaPrestamo ?? DateTime(1900)).compareTo(
        a.prestamo.fechaPrestamo ?? DateTime(1900),
      ),
    );

    return historial;
  }
}

class HistorialLector {
  const HistorialLector({
    required this.prestamo,
    required this.tituloLibro,
    this.fechaDevolucion,
    this.diasRetrasoRegistrados,
  });

  final Prestamo prestamo;
  final String tituloLibro;
  final DateTime? fechaDevolucion;
  final int? diasRetrasoRegistrados;

  int? get diasRetraso {
    if (diasRetrasoRegistrados != null) {
      return diasRetrasoRegistrados;
    }

    final limite = prestamo.fechaLimite?.toLocal();

    if (limite == null) return null;

    if (prestamo.estadoDerivado == EstadoPrestamo.devuelto &&
        fechaDevolucion == null) {
      return null;
    }

    final fecha = (fechaDevolucion ?? DateTime.now()).toLocal();

    final diaLimite = DateTime.utc(limite.year, limite.month, limite.day);

    final diaFinal = DateTime.utc(fecha.year, fecha.month, fecha.day);

    final diferencia = diaFinal.difference(diaLimite).inDays;

    return diferencia > 0 ? diferencia : 0;
  }
}
