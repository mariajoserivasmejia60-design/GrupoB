import 'package:flutter/material.dart';

import '../models/genero.dart';
import '../services/generos_service.dart';
import '../utils/firestore_error.dart';

class GeneroFormScreen extends StatefulWidget {
  const GeneroFormScreen({super.key, this.genero});

  final Genero? genero;

  @override
  State<GeneroFormScreen> createState() => _GeneroFormScreenState();
}

class _GeneroFormScreenState extends State<GeneroFormScreen> {
  final _formulario = GlobalKey<FormState>();
  late final _nombre = TextEditingController(text: widget.genero?.nombre);
  final _servicio = GenerosService();
  String? _errorNombre;
  bool _guardando = false;

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    _errorNombre = null;
    if (!_formulario.currentState!.validate()) return;
    setState(() => _guardando = true);
    try {
      final nombre = _nombre.text.trim();
      final disponible = await _servicio.nombreDisponible(
        nombre,
        excluirId: widget.genero?.id,
      );
      if (!mounted) return;
      if (!disponible) {
        setState(() {
          _guardando = false;
          _errorNombre = 'Ya existe un género con ese nombre';
        });
        _formulario.currentState!.validate();
        return;
      }

      await _servicio.guardar(
        Genero(
          id: widget.genero?.id ?? '',
          nombre: nombre,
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
      title: Text(widget.genero == null ? 'Nuevo género' : 'Editar género'),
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
                controller: _nombre,
                enabled: !_guardando,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nombre del género',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                onChanged: (_) {
                  if (_errorNombre != null) {
                    setState(() => _errorNombre = null);
                  }
                },
                validator: (valor) {
                  if ((valor ?? '').trim().isEmpty) {
                    return 'Ingresa el nombre del género';
                  }
                  return _errorNombre;
                },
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
