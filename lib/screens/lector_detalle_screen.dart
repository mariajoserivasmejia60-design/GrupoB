import 'package:flutter/material.dart';

import '../models/lector.dart';

class LectorDetalleScreen extends StatelessWidget {
  const LectorDetalleScreen({super.key, required this.dato});
  final Lector dato;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(dato.nombre)),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text('Nombre'),
            subtitle: Text(dato.nombre),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.email_outlined),
            title: const Text('Correo'),
            subtitle: Text(dato.correo),
          ),
        ),
        for (final (icono, etiqueta, valor) in [
          (Icons.badge_outlined, 'Código', dato.codigo),
          (Icons.phone_outlined, 'Teléfono', dato.telefono),
          (Icons.info_outline, 'Estado', switch (dato.activo) {
            true => 'Activo',
            false => 'Inactivo',
            null => '',
          }),
          (Icons.calendar_today_outlined, 'Fecha de registro', switch (dato.fechaRegistro) {
            final DateTime fecha =>
              MaterialLocalizations.of(context).formatCompactDate(fecha.toLocal()),
            null => '',
          }),
        ])
          Card(
            child: ListTile(
              leading: Icon(icono),
              title: Text(etiqueta),
              subtitle: Text(valor.trim().isEmpty ? 'Sin registrar' : valor),
            ),
          ),
      ],
    ),
  );
}
