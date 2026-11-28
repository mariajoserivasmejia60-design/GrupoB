import 'package:flutter/material.dart';

import '../models/genero.dart';
import '../services/generos_service.dart';
import '../widgets/listado_firestore.dart';

class GenerosScreen extends StatelessWidget {
  const GenerosScreen({super.key});

  @override
  Widget build(BuildContext context) => ListadoFirestore<Genero>(
    titulo: 'Géneros',
    cargar: GenerosService().obtener,
    fila: (dato) =>
        ListTile(title: Text(dato.nombre.isEmpty ? dato.id : dato.nombre)),
  );
}
