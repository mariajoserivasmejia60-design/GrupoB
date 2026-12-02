import 'package:flutter/material.dart';

import '../models/libro.dart';
import '../services/libros_service.dart';
import '../utils/firestore_error.dart';

class LibroFormScreen extends StatefulWidget {
  const LibroFormScreen({super.key, this.libro});
  final Libro? libro;

  @override
  State<LibroFormScreen> createState() => _LibroFormScreenState();
}

class _LibroFormScreenState extends State<LibroFormScreen> {
  final _formulario = GlobalKey<FormState>();
  late final _titulo = TextEditingController(text: widget.libro?.titulo);
  late final _autor = TextEditingController(text: widget.libro?.autorId);
  late final _genero = TextEditingController(text: widget.libro?.generoId);
  bool _guardando = false;

  @override
  void dispose() {
    _titulo.dispose();
    _autor.dispose();
    _genero.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_formulario.currentState!.validate()) return;
    setState(() => _guardando = true);
    try {
      await LibrosService().guardar(
        Libro(
          id: widget.libro?.id ?? '',
          titulo: _titulo.text.trim(),
          autorId: _autor.text.trim(),
          generoId: _genero.text.trim(),
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _guardando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al guardar: ${mensajeFirestore(error)}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.libro == null ? 'Nuevo libro' : 'Editar libro'),
    ),
    body: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Form(
          key: _formulario,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              TextFormField(
                controller: _titulo,
                enabled: !_guardando,
                decoration: const InputDecoration(
                  labelText: 'Título',
                  prefixIcon: Icon(Icons.menu_book_outlined),
                ),
                validator: (valor) =>
                    (valor ?? '').trim().isEmpty ? 'Ingresa el título' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _autor,
                enabled: !_guardando,
                decoration: const InputDecoration(
                  labelText: 'ID del autor',
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _genero,
                enabled: !_guardando,
                decoration: const InputDecoration(
                  labelText: 'ID del género',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _guardando ? null : _guardar,
                icon: const Icon(Icons.save_outlined),
                label: Text(_guardando ? 'Guardando…' : 'Guardar'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
