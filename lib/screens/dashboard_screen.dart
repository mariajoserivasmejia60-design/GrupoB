import 'package:flutter/material.dart';

import '../services/devoluciones_service.dart';
import 'autores_screen.dart';
import 'devoluciones_screen.dart';
import 'libros_screen.dart';
import 'generos_screen.dart';
import 'lectores_screen.dart';
import 'prestamos_screen.dart';
import 'reportes_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late final _totalDevoluciones = DevolucionesService().observarTotal();

  @override
  Widget build(BuildContext context) {
    const destinos = <String, Widget>{
      'Autores': AutoresScreen(),
      'Libros': LibrosScreen(),
      'Géneros': GenerosScreen(),
      'Lectores': LectoresScreen(),
      'Préstamos': PrestamosScreen(),
      'Devoluciones': DevolucionesScreen(),
      'Reportes': ReportesScreen(),
    };
    const iconos = <String, IconData>{
      'Autores': Icons.person_outline,
      'Libros': Icons.menu_book_outlined,
      'Géneros': Icons.category_outlined,
      'Lectores': Icons.people_outline,
      'Préstamos': Icons.swap_horiz,
      'Devoluciones': Icons.assignment_return_outlined,
      'Reportes': Icons.bar_chart_outlined,
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Biblioteca')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final destino in destinos.entries)
            Card(
              clipBehavior: Clip.antiAlias,
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(child: Icon(iconos[destino.key]!)),
                title: Text(destino.key),
                subtitle: destino.key == 'Devoluciones'
                    ? StreamBuilder<int>(
                        stream: _totalDevoluciones,
                        builder: (context, snapshot) => Text(
                          snapshot.hasError
                              ? 'Total no disponible'
                              : snapshot.hasData
                              ? 'Total registradas: ${snapshot.data}'
                              : 'Cargando total…',
                        ),
                      )
                    : null,
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(
                  context,
                ).push<void>(MaterialPageRoute(builder: (_) => destino.value)),
              ),
            ),
        ],
      ),
    );
  }
}
