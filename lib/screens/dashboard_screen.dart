import 'package:flutter/material.dart';

import 'autores_screen.dart';
import 'libros_screen.dart';
import 'generos_screen.dart';
import 'lectores_screen.dart';
import 'prestamos_screen.dart';
import 'reportes_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const destinos = <String, Widget>{
      'Autores': AutoresScreen(),
      'Libros': LibrosScreen(),
      'Géneros': GenerosScreen(),
      'Lectores': LectoresScreen(),
      'Préstamos': PrestamosScreen(),
      'Reportes': ReportesScreen(),
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Biblioteca')),
      body: ListView(
        children: [
          for (final destino in destinos.entries)
            ListTile(
              title: Text(destino.key),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context)
                  .push<void>(MaterialPageRoute(builder: (_) => destino.value)),
            ),
        ],
      ),
    );
  }
}
