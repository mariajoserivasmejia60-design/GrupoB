import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/prestamo.dart';

class PrestamosService {
  static const _coleccionLectores = 'lectores';

  final _firestore = FirebaseFirestore.instance;

  Future<List<Prestamo>> obtener() async {
    final snapshot = await _leerColeccion('prestamos');
    return snapshot.docs
        .map((doc) => Prestamo.fromMap(doc.id, doc.data()))
        .toList();
  }

  CollectionReference<Map<String, dynamic>> get _prestamos =>
      _firestore.collection('prestamos');

  Future<PrestamoCatalogos> obtenerCatalogos() async {
    final snapshots = await Future.wait([
      _leerColeccion('libros'),
      _leerColeccion(_coleccionLectores),
    ]);
    final librosSnapshot = snapshots[0];
    final lectoresSnapshot = snapshots[1];

    return PrestamoCatalogos(
      libros: librosSnapshot.docs
          .map((doc) => PrestamoLibro.fromMap(doc.id, doc.data()))
          .toList(),
      lectores: lectoresSnapshot.docs
          .map((doc) => PrestamoLector.fromMap(doc.id, doc.data()))
          .toList(),
    );
  }

  Future<QuerySnapshot<Map<String, dynamic>>> _leerColeccion(
    String coleccion,
  ) async {
    try {
      return await _firestore.collection(coleccion).get();
    } on FirebaseException catch (error) {
      if (error.code != 'permission-denied') rethrow;
      final nombre = coleccion.endsWith(' ')
          ? '"$coleccion" (incluye un espacio final)'
          : '"$coleccion"';
      throw PrestamoOperacionException(
        'Firestore denegó la lectura de la colección $nombre. '
        'Revisa sus reglas de lectura.',
      );
    }
  }

  Future<void> registrar({
    required String libroId,
    required String lectorId,
    required DateTime fechaPrestamo,
    required DateTime fechaLimite,
    required String observaciones,
  }) async {
    _validarFechas(fechaPrestamo, fechaLimite);
    _validarObservaciones(observaciones);
    if (libroId.isEmpty || lectorId.isEmpty) {
      throw const PrestamoOperacionException(
        'Selecciona un libro y un lector.',
      );
    }

    final libroRef = _firestore.collection('libros').doc(libroId);
    final lectorRef = _firestore.collection(_coleccionLectores).doc(lectorId);
    final prestamoRef = _prestamos.doc();
    final prestamo = Prestamo(
      id: prestamoRef.id,
      libroId: libroId,
      lectorId: lectorId,
      fechaPrestamo: fechaPrestamo,
      fechaLimite: fechaLimite,
      observaciones: observaciones,
    );

    await _firestore.runTransaction((transaccion) async {
      final libroSnapshot = await transaccion.get(libroRef);
      final lectorSnapshot = await transaccion.get(lectorRef);
      if (!libroSnapshot.exists || !lectorSnapshot.exists) {
        throw const PrestamoOperacionException(
          'El libro o el lector ya no existe.',
        );
      }

      final datosLibro = libroSnapshot.data()!;
      final datosLector = lectorSnapshot.data()!;
      if (datosLector['activo'] != true) {
        throw const PrestamoOperacionException(
          'El lector no está activo en Firebase.',
        );
      }
      if (datosLibro['activo'] == false) {
        throw const PrestamoOperacionException(
          'El libro no está activo en Firebase.',
        );
      }

      final campoEjemplares = _campoInventario(
        datosLibro,
        'cantidadTotal',
        'ejemplares',
      );
      final campoDisponibles = _campoInventario(
        datosLibro,
        'cantidadDisponible',
        'disponibles',
      );
      final ejemplares = _leerCantidad(datosLibro[campoEjemplares]);
      final disponibles = _leerCantidad(datosLibro[campoDisponibles]);
      if (ejemplares == null || disponibles == null) {
        throw const PrestamoOperacionException(
          'El inventario del libro debe tener los campos enteros '
          '"ejemplares" y "disponibles".',
        );
      }
      if (disponibles <= 0) {
        throw const PrestamoOperacionException(
          'No hay ejemplares disponibles para prestar.',
        );
      }
      if (ejemplares <= 0 || disponibles > ejemplares) {
        throw const PrestamoOperacionException(
          'El inventario del libro está inconsistente.',
        );
      }

      transaccion.update(libroRef, {campoDisponibles: disponibles - 1});
      transaccion.set(prestamoRef, prestamo.toMap());
    });
  }

  Future<void> actualizarActivo({
    required Prestamo prestamo,
    required DateTime fechaLimite,
    required String observaciones,
  }) async {
    final fechaPrestamo = prestamo.fechaPrestamo;
    if (fechaPrestamo == null) {
      throw const PrestamoOperacionException(
        'Este préstamo histórico no tiene fecha y no se puede modificar.',
      );
    }
    _validarFechas(fechaPrestamo, fechaLimite);
    _validarObservaciones(observaciones);

    final prestamoRef = _prestamos.doc(prestamo.id);
    await _firestore.runTransaction((transaccion) async {
      final snapshot = await transaccion.get(prestamoRef);
      if (!snapshot.exists) {
        throw const PrestamoOperacionException('El préstamo ya no existe.');
      }
      final actual = Prestamo.fromMap(snapshot.id, snapshot.data()!);
      if (actual.estadoDerivado != EstadoPrestamo.activo) {
        throw const PrestamoOperacionException(
          'Solo se pueden modificar préstamos activos.',
        );
      }

      transaccion.update(prestamoRef, {
        'fechaLimite': Timestamp.fromDate(fechaLimite),
        'observaciones': observaciones.trim(),
      });
    });
  }

  Future<void> registrarDevolucion(String prestamoId) async {
    final prestamoRef = _prestamos.doc(prestamoId);
    await _firestore.runTransaction((transaccion) async {
      final prestamoSnapshot = await transaccion.get(prestamoRef);
      if (!prestamoSnapshot.exists) {
        throw const PrestamoOperacionException('El préstamo ya no existe.');
      }

      final prestamo = Prestamo.fromMap(
        prestamoSnapshot.id,
        prestamoSnapshot.data()!,
      );
      if (prestamo.estadoDerivado == EstadoPrestamo.devuelto) {
        throw const PrestamoOperacionException(
          'Este préstamo ya fue devuelto.',
        );
      }
      if (prestamo.fechaLimite == null || prestamo.fechaPrestamo == null) {
        throw const PrestamoOperacionException(
          'Completa las fechas del préstamo antes de registrar la devolución.',
        );
      }

      final libroRef = _firestore.collection('libros').doc(prestamo.libroId);
      final libroSnapshot = await transaccion.get(libroRef);
      if (!libroSnapshot.exists) {
        throw const PrestamoOperacionException(
          'No se encontró el libro para reponer el ejemplar.',
        );
      }

      final datosLibro = libroSnapshot.data()!;
      final campoEjemplares = _campoInventario(
        datosLibro,
        'cantidadTotal',
        'ejemplares',
      );
      final campoDisponibles = _campoInventario(
        datosLibro,
        'cantidadDisponible',
        'disponibles',
      );
      final ejemplares = _leerCantidad(datosLibro[campoEjemplares]);
      final disponibles = _leerCantidad(datosLibro[campoDisponibles]);
      if (ejemplares == null || disponibles == null) {
        throw const PrestamoOperacionException(
          'El inventario del libro debe tener los campos enteros '
          '"ejemplares" y "disponibles".',
        );
      }
      if (disponibles >= ejemplares) {
        throw const PrestamoOperacionException(
          'No se puede reponer el ejemplar: revisa la disponibilidad del libro.',
        );
      }

      transaccion.update(libroRef, {campoDisponibles: disponibles + 1});
      transaccion.update(prestamoRef, {
        'fechaDevolucion': Timestamp.fromDate(DateTime.now()),
        'estado': 'devuelto',
      });
    });
  }

  static String _campoInventario(
    Map<String, dynamic> datos,
    String preferido,
    String anterior,
  ) {
    if (_leerCantidad(datos[preferido]) != null ||
        !datos.containsKey(anterior)) {
      return preferido;
    }
    return anterior;
  }

  static int? _leerCantidad(Object? valor) {
    if (valor is int) return valor;
    if (valor is num && valor == valor.toInt()) return valor.toInt();
    if (valor is String) return int.tryParse(valor.trim());
    return null;
  }

  static void _validarFechas(DateTime fechaPrestamo, DateTime fechaLimite) {
    final inicio = DateTime(
      fechaPrestamo.year,
      fechaPrestamo.month,
      fechaPrestamo.day,
    );
    final limite = DateTime(
      fechaLimite.year,
      fechaLimite.month,
      fechaLimite.day,
    );
    if (limite.isBefore(inicio)) {
      throw const PrestamoOperacionException(
        'La fecha límite no puede ser anterior a la fecha del préstamo.',
      );
    }
    final ahora = DateTime.now();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    if (limite.isBefore(hoy)) {
      throw const PrestamoOperacionException(
        'La fecha límite debe ser hoy o una fecha futura.',
      );
    }
  }

  static void _validarObservaciones(String observaciones) {
    if (observaciones.length > 500) {
      throw const PrestamoOperacionException(
        'Las observaciones no pueden superar 500 caracteres.',
      );
    }
  }
}

class PrestamoCatalogos {
  const PrestamoCatalogos({required this.libros, required this.lectores});

  final List<PrestamoLibro> libros;
  final List<PrestamoLector> lectores;
}

class PrestamoLibro {
  const PrestamoLibro({
    required this.id,
    required this.titulo,
    required this.activo,
    required this.ejemplares,
    required this.disponibles,
  });

  final String id;
  final String titulo;
  final bool activo;
  final int? ejemplares;
  final int? disponibles;

  String get tituloVisible =>
      titulo.trim().isEmpty ? 'Libro sin título' : titulo;

  bool get disponibleParaPrestamo =>
      activo &&
      ejemplares != null &&
      ejemplares! > 0 &&
      disponibles != null &&
      disponibles! > 0 &&
      disponibles! <= ejemplares!;

  factory PrestamoLibro.fromMap(String id, Map<String, dynamic> datos) =>
      PrestamoLibro(
        id: id,
        titulo:
            (datos['titulo'] ??
                    datos['Título'] ??
                    datos['título'] ??
                    datos['Titulo'] ??
                    datos['nombre'])
                ?.toString() ??
            '',
        activo: datos['activo'] != false,
        ejemplares:
            PrestamosService._leerCantidad(datos['cantidadTotal']) ??
            PrestamosService._leerCantidad(datos['ejemplares']),
        disponibles:
            PrestamosService._leerCantidad(datos['cantidadDisponible']) ??
            PrestamosService._leerCantidad(datos['disponibles']),
      );
}

class PrestamoLector {
  const PrestamoLector({
    required this.id,
    required this.nombre,
    required this.correo,
    required this.activo,
  });

  final String id;
  final String nombre;
  final String correo;
  final bool activo;

  String get nombreVisible =>
      nombre.trim().isEmpty ? (correo.trim().isEmpty ? id : correo) : nombre;

  factory PrestamoLector.fromMap(String id, Map<String, dynamic> datos) =>
      PrestamoLector(
        id: id,
        nombre: datos['nombre']?.toString() ?? '',
        correo: datos['correo']?.toString() ?? '',
        activo: datos['activo'] == true,
      );
}

class PrestamoOperacionException implements Exception {
  const PrestamoOperacionException(this.message);

  final String message;

  @override
  String toString() => message;
}
