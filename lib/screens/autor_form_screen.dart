import 'package:flutter/material.dart';

import '../models/autor.dart';
import '../services/autores_service.dart';
import '../utils/firestore_error.dart';

class AutorFormScreen extends StatefulWidget {
  final Autor? autor;

  const AutorFormScreen({super.key, this.autor});

  @override
  State<AutorFormScreen> createState() => _AutorFormScreenState();
}

class _AutorFormScreenState extends State<AutorFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _servicio = AutoresService();

  late final TextEditingController _nombre;
  late final TextEditingController _nacionalidad;
  late final TextEditingController _biografia;

  bool _guardando = false;

  @override
  void initState() {
    super.initState();

    _nombre = TextEditingController(text: widget.autor?.nombre ?? '');

    _nacionalidad = TextEditingController(
      text: widget.autor?.nacionalidad ?? '',
    );

    _biografia = TextEditingController(text: widget.autor?.biografia ?? '');
  }

  @override
  void dispose() {
    _nombre.dispose();
    _nacionalidad.dispose();
    _biografia.dispose();
    super.dispose();
  }

  String? _validar(String? valor) {
    if (valor == null || valor.trim().isEmpty) {
      return 'Este campo es obligatorio';
    }
    return null;
  }

  Future<void> _guardar() async {
    if (_guardando) return;

    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _guardando = true;
    });

    final autor = Autor(
      id: widget.autor?.id ?? '',
      nombre: _nombre.text.trim(),
      nacionalidad: _nacionalidad.text.trim(),
      biografia: _biografia.text.trim(),
    );

    try {
      if (widget.autor == null) {
        await _servicio.registrar(autor);
      } else {
        await _servicio.actualizar(autor);
      }

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al guardar: ${mensajeFirestore(error)}')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _guardando = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final editando = widget.autor != null;

    return Scaffold(
      appBar: AppBar(title: Text(editando ? 'Editar autor' : 'Nuevo autor')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const CircleAvatar(
                radius: 40,
                child: Icon(Icons.person_outline, size: 42),
              ),

              const SizedBox(height: 24),

              TextFormField(
                controller: _nombre,
                enabled: !_guardando,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nombre completo',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: _validar,
              ),

              const SizedBox(height: 16),

              TextFormField(
                controller: _nacionalidad,
                enabled: !_guardando,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nacionalidad',
                  prefixIcon: Icon(Icons.public),
                ),
                validator: _validar,
              ),

              const SizedBox(height: 16),

              TextFormField(
                controller: _biografia,
                enabled: !_guardando,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Biografía',
                  prefixIcon: Icon(Icons.description_outlined),
                  alignLabelWithHint: true,
                ),
                validator: _validar,
              ),

              const SizedBox(height: 24),

              FilledButton.icon(
                onPressed: _guardando ? null : _guardar,
                icon: _guardando
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(
                  _guardando
                      ? 'Guardando...'
                      : editando
                      ? 'Guardar cambios'
                      : 'Registrar autor',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
