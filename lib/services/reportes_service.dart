import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/devolucion.dart';
import '../models/prestamo.dart';
import '../utils/consulta_firestore.dart';
import 'autores_service.dart';
import 'generos_service.dart';
import 'lectores_service.dart';
import 'libros_service.dart';
import 'prestamos_service.dart';

class ReportesService {
  Stream<QuerySnapshot<Map<String, dynamic>>> _observar(String coleccion) =>
      FirebaseFirestore.instance.collection(coleccion).snapshots();

  List<Stream<Map<String, int>>> observarIndicadores() => [
    LibrosService().observar().map(
      (libros) => {
        'Títulos registrados': libros.length,
        'Total de ejemplares': libros.fold<int>(
          0,
          (total, libro) => total + (libro.cantidadTotal ?? 0),
        ),
        'Ejemplares disponibles': libros.fold<int>(
          0,
          (total, libro) => total + (libro.cantidadDisponible ?? 0),
        ),
        'Libros sin disponibilidad': libros
            .where((libro) => libro.cantidadDisponible == 0)
            .length,
      },
    ),
    AutoresService().escucharAutores().map(
      (autores) => {'Autores': autores.length},
    ),
    _observar('generos').map((datos) => {'Géneros': datos.size}),
    LectorsService().escucharLectores().map(
      (lectores) => {
        'Lectores activos': lectores
            .where((lector) => lector.activo == true)
            .length,
      },
    ),
    _observar('prestamos').map((datos) {
      final estados = [
        for (final doc in datos.docs)
          Prestamo.fromMap(doc.id, doc.data()).estadoDerivado,
      ];
      return {
        'Préstamos activos': estados
            .where((e) => e == EstadoPrestamo.activo)
            .length,
        'Préstamos vencidos': estados
            .where((e) => e == EstadoPrestamo.vencido)
            .length,
      };
    }),
    _observar('devoluciones').map((datos) => {'Devoluciones': datos.size}),
  ];

  Future<List<FilaReporte>> generar(
    TipoReporte tipo, {
    DateTime? inicio,
    DateTime? fin,
  }) async {
    if (tipo == TipoReporte.titulosPorGenero) {
      final (libros, generos) = await (
        LibrosService().obtener(),
        GenerosService().obtener(),
      ).wait;
      final cantidades = <String, int>{};
      for (final libro in libros) {
        cantidades.update(libro.generoId, (n) => n + 1, ifAbsent: () => 1);
      }
      return [
        for (final genero in generos)
          (
            titulo: genero.nombre,
            detalle: '${cantidades[genero.id] ?? 0} títulos',
          ),
      ];
    }

    final (libros, prestamos) = await (
      LibrosService().obtener(),
      PrestamosService().obtener(),
    ).wait;
    final titulos = {for (final libro in libros) libro.id: libro.tituloVisible};
    String titulo(String? id) => titulos[id] ?? 'Libro sin identificar';

    if (tipo == TipoReporte.masPrestados) {
      final cantidades = <String, int>{};
      for (final prestamo in prestamos) {
        if (prestamo.libroId.isEmpty) continue;
        cantidades.update(prestamo.libroId, (n) => n + 1, ifAbsent: () => 1);
      }
      final ranking = cantidades.entries.toList()
        ..sort((a, b) {
          final porCantidad = b.value.compareTo(a.value);
          return porCantidad != 0 ? porCantidad : a.key.compareTo(b.key);
        });
      return [
        for (final libro in ranking.take(5))
          (titulo: titulo(libro.key), detalle: '${libro.value} préstamos'),
      ];
    }

    if (tipo == TipoReporte.devolucionesPorFecha) {
      final devoluciones = await consultarColeccion(
        'devoluciones',
        Devolucion.fromMap,
      );
      final libroPorPrestamo = {
        for (final prestamo in prestamos) prestamo.id: prestamo.libroId,
      };
      return [
        for (final dato in devoluciones)
          if (_enRango(dato.fechaDevolucion, inicio!, fin!))
            (
              titulo: titulo(libroPorPrestamo[dato.prestamoId]),
              detalle:
                  '${_fecha(dato.fechaDevolucion!)} · '
                  '${Devolucion.condiciones[dato.condicion] ?? "Sin condición"} · '
                  '${dato.diasRetraso ?? 0} días de retraso',
            ),
      ];
    }

    final lectores = await LectorsService().obtener();
    final nombres = {for (final lector in lectores) lector.id: lector.nombre};
    return [
      for (final prestamo in prestamos)
        if (tipo == TipoReporte.vencidos
            ? prestamo.estadoDerivado == EstadoPrestamo.vencido
            : _enRango(prestamo.fechaPrestamo, inicio!, fin!))
          (
            titulo: titulo(prestamo.libroId),
            detalle: [
              nombres[prestamo.lectorId] ?? 'Lector sin identificar',
              if (prestamo.fechaPrestamo case final fecha?)
                'Préstamo ${_fecha(fecha)}',
              if (prestamo.fechaLimite case final fecha?)
                'Límite ${_fecha(fecha)}',
            ].join(' · '),
          ),
    ];
  }

  bool _enRango(DateTime? fecha, DateTime inicio, DateTime fin) {
    final limite = DateTime(fin.year, fin.month, fin.day + 1);
    return fecha != null && !fecha.isBefore(inicio) && fecha.isBefore(limite);
  }

  String _fecha(DateTime fecha) {
    final local = fecha.toLocal();
    return '${local.day}/${local.month}/${local.year}';
  }
}

typedef FilaReporte = ({String titulo, String detalle});

enum TipoReporte {
  prestamosPorFecha('Préstamos por rango de fechas'),
  devolucionesPorFecha('Devoluciones por rango de fechas'),
  vencidos('Préstamos vencidos'),
  masPrestados('Cinco libros más prestados'),
  titulosPorGenero('Títulos por género');

  const TipoReporte(this.titulo);
  final String titulo;

  bool get requiereFechas =>
      this == prestamosPorFecha || this == devolucionesPorFecha;
}
