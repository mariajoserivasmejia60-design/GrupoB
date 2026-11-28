import 'package:flutter/material.dart';

import '../models/lector.dart';
import '../services/lectores_service.dart';
import '../widgets/listado_firestore.dart';
import 'lector_detalle_screen.dart';

class LectoresScreen extends StatelessWidget {
  const LectoresScreen({super.key});

  @override
  Widget build(BuildContext context) => ListadoFirestore<Lector>(
    titulo: 'Lectores',
    cargar: LectorsService().obtener,
    fila: (dato) => ListTile(
      title: Text(dato.nombre.isEmpty ? dato.id : dato.nombre),
      onTap: () => Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => LectorDetalleScreen(dato: dato)),
      ),
    ),
  );
}
