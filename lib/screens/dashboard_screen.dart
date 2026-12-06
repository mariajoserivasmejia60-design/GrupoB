import 'package:flutter/material.dart';

import '../services/reportes_service.dart';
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
  late final _indicadores = ReportesService().observarIndicadores();
  int _seleccion = 0;

  static const _destinos = [
    (titulo: 'Resumen', icono: Icons.insights_outlined, pagina: null),
    (titulo: 'Libros', icono: Icons.menu_book_outlined, pagina: LibrosScreen()),
    (titulo: 'Autores', icono: Icons.person_outline, pagina: AutoresScreen()),
    (
      titulo: 'Géneros',
      icono: Icons.category_outlined,
      pagina: GenerosScreen(),
    ),
    (titulo: 'Lectores', icono: Icons.people_outline, pagina: LectoresScreen()),
    (titulo: 'Préstamos', icono: Icons.swap_horiz, pagina: PrestamosScreen()),
    (
      titulo: 'Devoluciones',
      icono: Icons.assignment_return_outlined,
      pagina: DevolucionesScreen(),
    ),
    (
      titulo: 'Reportes',
      icono: Icons.bar_chart_outlined,
      pagina: ReportesScreen(),
    ),
  ];

  static const _iconosIndicadores = <String, IconData>{
    'Títulos registrados': Icons.menu_book_outlined,
    'Total de ejemplares': Icons.library_books_outlined,
    'Ejemplares disponibles': Icons.inventory_2_outlined,
    'Libros sin disponibilidad': Icons.remove_circle_outline,
    'Autores': Icons.person_outline,
    'Géneros': Icons.category_outlined,
    'Lectores activos': Icons.people_outline,
    'Préstamos activos': Icons.swap_horiz,
    'Préstamos vencidos': Icons.schedule_outlined,
    'Devoluciones': Icons.assignment_return_outlined,
  };

  Widget _grupo(String titulo, List<Stream<Map<String, int>>> consultas) =>
      Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titulo, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (context, espacio) {
                const separacion = 12.0;
                final columnas = espacio.maxWidth >= 820
                    ? 4
                    : espacio.maxWidth >= 570
                    ? 3
                    : espacio.maxWidth >= 300
                    ? 2
                    : 1;
                final ancho =
                    (espacio.maxWidth - separacion * (columnas - 1)) / columnas;
                if (consultas.length == 1) {
                  return StreamBuilder<Map<String, int>>(
                    stream: consultas.single,
                    builder: (context, snapshot) => Wrap(
                      spacing: separacion,
                      runSpacing: separacion,
                      children: _tarjetas(snapshot, ancho),
                    ),
                  );
                }
                return Wrap(
                  spacing: separacion,
                  runSpacing: separacion,
                  children: [
                    for (final consulta in consultas)
                      StreamBuilder<Map<String, int>>(
                        stream: consulta,
                        builder: (context, snapshot) => Wrap(
                          spacing: separacion,
                          runSpacing: separacion,
                          children: _tarjetas(snapshot, ancho),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      );

  List<Widget> _tarjetas(
    AsyncSnapshot<Map<String, int>> snapshot,
    double ancho,
  ) {
    final datos = snapshot.data;
    if (datos == null || snapshot.hasError) {
      return [
        SizedBox(
          width: ancho,
          child: snapshot.hasError
              ? const Text('Indicador no disponible')
              : const LinearProgressIndicator(),
        ),
      ];
    }
    return [
      for (final dato in datos.entries)
        SizedBox(
          width: ancho,
          child: _TarjetaIndicador(
            titulo: dato.key,
            valor: dato.value,
            icono: _iconosIndicadores[dato.key] ?? Icons.bar_chart,
            requiereAtencion:
                dato.value > 0 &&
                (dato.key == 'Préstamos vencidos' ||
                    dato.key == 'Libros sin disponibilidad'),
          ),
        ),
    ];
  }

  Widget _menu({required bool compacto}) => ColoredBox(
    color: const Color(0xFF102B36),
    child: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 22, 14, 18),
        children: [
          const ListTile(
            leading: CircleAvatar(
              backgroundColor: Color(0xFFB8F0E5),
              foregroundColor: Color(0xFF102B36),
              child: Icon(Icons.local_library_outlined),
            ),
            title: Text(
              'Biblioteca',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 20),
          for (var i = 0; i < _destinos.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Material(
                color: _seleccion == i
                    ? const Color(0xFF234956)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  selected: _seleccion == i,
                  selectedColor: const Color(0xFFB8F0E5),
                  textColor: Colors.white,
                  iconColor: const Color(0xFFA7C2CA),
                  leading: Icon(_destinos[i].icono),
                  title: Text(_destinos[i].titulo),
                  onTap: () {
                    setState(() => _seleccion = i);
                    if (compacto) Navigator.of(context).pop();
                  },
                ),
              ),
            ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final pagina = IndexedStack(
      index: _seleccion == 0 ? 1 : 0,
      children: [
        _destinos[_seleccion].pagina ?? const SizedBox.shrink(),
        ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Resumen de la biblioteca',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            _grupo('Catálogo e inventario', [_indicadores[0]]),
            _grupo('Autores, géneros y lectores', _indicadores.sublist(1, 4)),
            _grupo('Circulación', _indicadores.sublist(4)),
          ],
        ),
      ],
    );
    return LayoutBuilder(
      builder: (context, espacio) {
        final compacto = espacio.maxWidth < 760;
        return Scaffold(
          appBar: compacto ? AppBar(title: const Text('Biblioteca')) : null,
          drawer: compacto ? Drawer(child: _menu(compacto: true)) : null,
          body: Row(
            children: [
              if (!compacto)
                SizedBox(width: 230, child: _menu(compacto: false)),
              Expanded(child: pagina),
            ],
          ),
        );
      },
    );
  }
}

class _TarjetaIndicador extends StatelessWidget {
  const _TarjetaIndicador({
    required this.titulo,
    required this.valor,
    required this.icono,
    required this.requiereAtencion,
  });

  final String titulo;
  final int valor;
  final IconData icono;
  final bool requiereAtencion;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final acento = requiereAtencion ? colores.error : colores.primary;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colores.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colores.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: requiereAtencion
                        ? colores.errorContainer
                        : colores.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Icon(icono, size: 20, color: acento),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '$valor',
                    style: tema.textTheme.headlineSmall?.copyWith(
                      color: acento,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(titulo, style: tema.textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}
