import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/libro.dart';
import '../services/autores_service.dart';
import '../services/generos_service.dart';
import '../services/libros_service.dart';
import '../utils/firestore_error.dart';
import '../utils/isbn_input_formatter.dart';
import '../widgets/error_carga.dart';

typedef _Opciones = ({
  Map<String, String> autores,
  Map<String, String> generos,
});

class LibroFormScreen extends StatefulWidget {
  const LibroFormScreen({super.key, this.libro});
  final Libro? libro;

  @override
  State<LibroFormScreen> createState() => _LibroFormScreenState();
}

class _LibroFormScreenState extends State<LibroFormScreen> {
  final _formulario = GlobalKey<FormState>();
  late final _titulo = TextEditingController(text: widget.libro?.titulo);
  late final _isbn = TextEditingController(text: widget.libro?.isbn);
  late final _descripcion = TextEditingController(
    text: widget.libro?.descripcion,
  );
  late final _editorial = TextEditingController(text: widget.libro?.editorial);
  late final _anio = TextEditingController(
    text: widget.libro?.anio?.toString(),
  );
  late final _total = TextEditingController(
    text: widget.libro?.cantidadTotal?.toString(),
  );
  late String? _autor = widget.libro?.autorId;
  late String? _genero = widget.libro?.generoId;
  late bool _activo = widget.libro?.activo ?? true;
  late Future<_Opciones> _opciones = _cargarOpciones();
  bool _guardando = false;

  Future<_Opciones> _cargarOpciones() async {
    final (autores, generos) = await (
      AutoresService().obtenerAutores(),
      GenerosService().obtener(),
    ).wait;
    return (
      autores: {for (final autor in autores) autor.id: autor.nombre},
      generos: {for (final genero in generos) genero.id: genero.nombre},
    );
  }

  @override
  void dispose() {
    for (final campo in [
      _titulo,
      _isbn,
      _descripcion,
      _editorial,
      _anio,
      _total,
    ]) {
      campo.dispose();
    }
    super.dispose();
  }

  Future<void> _guardar() async {
    if (_guardando || !_formulario.currentState!.validate()) return;
    setState(() => _guardando = true);
    try {
      await LibrosService()
          .guardar(
            Libro(
              id: widget.libro?.id ?? '',
              titulo: _titulo.text.trim(),
              isbn: _isbn.text.trim(),
              descripcion: _descripcion.text.trim(),
              editorial: _editorial.text.trim(),
              anio: int.parse(_anio.text.trim()),
              cantidadTotal: int.parse(_total.text.trim()),
              autorId: _autor!,
              generoId: _genero!,
              activo: _activo,
            ),
          )
          .timeout(const Duration(seconds: 20));
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context, true);
      }
    } catch (error) {
      if (!mounted) return;
      if (ModalRoute.of(context)?.isCurrent != true) return;
      final mensaje = error is FormatException
          ? error.message
          : error is TimeoutException
          ? 'Firebase tardó en responder. Revisa el catálogo antes de volver a guardar.'
          : mensajeFirestore(error);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(mensaje)));
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  Widget _campo(
    String etiqueta,
    TextEditingController controlador, {
    bool numerico = false,
    int lineas = 1,
    String? hintText,
    String? helperText,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String)? validar,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      controller: controlador,
      enabled: !_guardando,
      maxLines: lineas,
      keyboardType: numerico ? TextInputType.number : null,
      inputFormatters: inputFormatters,
      decoration: InputDecoration(
        labelText: etiqueta,
        hintText: hintText,
        helperText: helperText,
      ),
      validator: (valor) {
        final texto = (valor ?? '').trim();
        return texto.isEmpty ? 'Campo obligatorio' : validar?.call(texto);
      },
    ),
  );

  Widget _selector(
    String etiqueta,
    Map<String, String> opciones,
    String? valor,
    ValueChanged<String?> cambiar,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: DropdownButtonFormField<String>(
      initialValue: opciones.containsKey(valor) ? valor : null,
      isExpanded: true,
      decoration: InputDecoration(labelText: etiqueta),
      items: [
        for (final opcion in opciones.entries)
          DropdownMenuItem(
            value: opcion.key,
            child: Text(
              opcion.value.trim().isEmpty ? 'Sin nombre' : opcion.value,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: _guardando ? null : cambiar,
      validator: (valor) => valor == null ? 'Selecciona $etiqueta' : null,
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.libro == null ? 'Nuevo libro' : 'Editar libro'),
    ),
    body: FutureBuilder<_Opciones>(
      future: _opciones,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return ErrorCarga(
            mensaje: mensajeFirestore(snapshot.error!),
            reintentar: () => setState(() => _opciones = _cargarOpciones()),
          );
        }
        final opciones = snapshot.data!;
        final faltanOpciones =
            opciones.autores.isEmpty || opciones.generos.isEmpty;
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Form(
              key: _formulario,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (faltanOpciones)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 16),
                      child: Text(
                        'Se necesita al menos un autor y un género en Firestore.',
                      ),
                    ),
                  _campo('Título', _titulo),
                  _campo(
                    'ISBN',
                    _isbn,
                    hintText: '978-0-306-40615-7',
                    helperText:
                        'Escribe solo números; los guiones se agregan solos.',
                    inputFormatters: [IsbnInputFormatter()],
                    validar: (valor) => !Libro.isbnValido(valor)
                        ? 'Ingresa un ISBN válido'
                        : null,
                  ),
                  _campo('Descripción', _descripcion, lineas: 3),
                  _campo('Editorial', _editorial),
                  _campo(
                    'Año de publicación',
                    _anio,
                    numerico: true,
                    validar: (valor) {
                      final anio = int.tryParse(valor);
                      return anio == null ||
                              anio < 1 ||
                              anio > DateTime.now().year
                          ? 'Ingresa un año válido'
                          : null;
                    },
                  ),
                  _selector(
                    'Autor',
                    opciones.autores,
                    _autor,
                    (valor) => _autor = valor,
                  ),
                  _selector(
                    'Género',
                    opciones.generos,
                    _genero,
                    (valor) => _genero = valor,
                  ),
                  _campo(
                    'Ejemplares totales',
                    _total,
                    numerico: true,
                    validar: (valor) {
                      final total = int.tryParse(valor);
                      return total == null || total < 0
                          ? 'Ingresa un entero no negativo'
                          : null;
                    },
                  ),

                  SwitchListTile(
                    title: const Text('Activo en el catálogo'),
                    value: _activo,
                    onChanged: _guardando
                        ? null
                        : (valor) => setState(() => _activo = valor),
                  ),
                  FilledButton.icon(
                    onPressed: _guardando || faltanOpciones ? null : _guardar,
                    icon: const Icon(Icons.save_outlined),
                    label: Text(_guardando ? 'Guardando…' : 'Guardar'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}
