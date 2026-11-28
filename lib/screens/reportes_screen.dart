import 'package:flutter/material.dart';

import '../services/reportes_service.dart';
import '../widgets/listado_firestore.dart';

class ReportesScreen extends StatelessWidget {
  const ReportesScreen({super.key});

  @override
  Widget build(BuildContext context) => ListadoFirestore<MapEntry<String, int>>(
    titulo: 'Reportes',
    cargar: ReportesService().obtenerTotales,
    fila: (dato) =>
        ListTile(title: Text(dato.key), trailing: Text('${dato.value}')),
  );
}
