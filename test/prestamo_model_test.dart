import 'package:flutter_test/flutter_test.dart';
import 'package:sistema_integral_de_gestion_de_biblioteca/models/prestamo.dart';
import 'package:sistema_integral_de_gestion_de_biblioteca/services/prestamos_service.dart';

void main() {
  test('legacy loans without dates remain visible as undated history', () {
    final prestamo = Prestamo.fromMap('prestamo-1', {
      'libroId': 'libro-1',
      'lectorId': 'lector-1',
    });

    expect(prestamo.estadoDerivado, EstadoPrestamo.sinFechas);
    expect(prestamo.fechaPrestamo, isNull);
    expect(prestamo.fechaLimite, isNull);
    expect(
      Prestamo.fromMap('prestamo-2', {
        'libroId': 'libro-1',
        'lectorId': 'lector-1',
        'fechaLimite': DateTime(2026, 12, 15),
      }).estadoDerivado,
      EstadoPrestamo.sinFechas,
    );
  });

  test('loan status is derived from its due and return dates', () {
    final hoy = DateTime.now();
    final inicioDeHoy = DateTime(hoy.year, hoy.month, hoy.day);
    final base = Prestamo(
      id: 'prestamo-1',
      libroId: 'libro-1',
      lectorId: 'lector-1',
      fechaPrestamo: inicioDeHoy,
    );

    expect(
      Prestamo(
        id: base.id,
        libroId: base.libroId,
        lectorId: base.lectorId,
        fechaPrestamo: base.fechaPrestamo,
        fechaLimite: inicioDeHoy,
      ).estadoDerivado,
      EstadoPrestamo.activo,
    );
    expect(
      Prestamo(
        id: base.id,
        libroId: base.libroId,
        lectorId: base.lectorId,
        fechaPrestamo: base.fechaPrestamo,
        fechaLimite: inicioDeHoy.subtract(const Duration(days: 1)),
      ).estadoDerivado,
      EstadoPrestamo.vencido,
    );
    expect(
      Prestamo(
        id: base.id,
        libroId: base.libroId,
        lectorId: base.lectorId,
        fechaPrestamo: base.fechaPrestamo,
        fechaLimite: inicioDeHoy.subtract(const Duration(days: 1)),
        fechaDevolucion: inicioDeHoy,
      ).estadoDerivado,
      EstadoPrestamo.devuelto,
    );
  });

  test('legacy stored loan status is retained when dates are missing', () {
    final prestamo = Prestamo.fromMap('prestamo-1', {
      'libroId': 'libro-1',
      'lectorId': 'lector-1',
      'estado': 'Devuelto',
    });

    expect(prestamo.estadoDerivado, EstadoPrestamo.devuelto);
  });

  test('catalog accepts the inventory fields used by the book module', () {
    final libro = PrestamoLibro.fromMap('libro-1', {
      'titulo': 'Libro de prueba',
      'activo': true,
      'cantidadTotal': 3,
      'cantidadDisponible': 2,
    });

    expect(libro.disponibleParaPrestamo, isTrue);
    expect(libro.ejemplares, 3);
    expect(libro.disponibles, 2);
  });

  test('loan metadata round-trips through Firestore map format', () {
    final fechaPrestamo = DateTime(2026, 12, 1, 10);
    final fechaLimite = DateTime(2026, 12, 15);
    final original = Prestamo(
      id: 'prestamo-1',
      libroId: 'libro-1',
      lectorId: 'lector-1',
      fechaPrestamo: fechaPrestamo,
      fechaLimite: fechaLimite,
      observaciones: '  Cuidar la cubierta  ',
    );

    final recuperado = Prestamo.fromMap('prestamo-1', original.toMap());

    expect(recuperado.fechaPrestamo, fechaPrestamo);
    expect(recuperado.fechaLimite, fechaLimite);
    expect(recuperado.observaciones, 'Cuidar la cubierta');
  });
}
