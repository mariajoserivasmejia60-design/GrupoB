import 'package:flutter/material.dart';

import '../models/prestamo.dart';
import '../services/prestamos_service.dart';
import '../widgets/listado_firestore.dart';

class PrestamosScreen extends StatelessWidget {
  const PrestamosScreen({super.key});

  @override
  Widget build(BuildContext context) => ListadoFirestore<Prestamo>(
    titulo: 'Préstamos',
    cargar: PrestamosService().obtener,
    fila: (dato) => ListTile(
      title: Text(dato.libroId.isEmpty ? dato.id : dato.libroId),
      subtitle: Text(dato.lectorId),
    ),
  );
}
