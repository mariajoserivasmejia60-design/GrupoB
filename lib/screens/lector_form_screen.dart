import 'package:flutter/material.dart';

import '../models/lector.dart';
import '../services/lectores_service.dart';
import '../utils/firestore_error.dart';

class LectorFormScreen extends StatefulWidget {
  const LectorFormScreen({super.key, this.lector});

  final Lector? lector;

  @override
  State<LectorFormScreen> createState() => _LectorFormScreenState();
}

class _LectorFormScreenState extends State<LectorFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _servicio = LectorsService();

  late final TextEditingController _nombre;
  late final TextEditingController _codigo;
  late final TextEditingController _correo;
  late final TextEditingController _telefono;

  late bool _activo;

  bool _guardando = false;

  @override
  void initState() {
    super.initState();

    _nombre = TextEditingController(text: widget.lector?.nombre ?? '');

    _codigo = TextEditingController(text: widget.lector?.codigo ?? '');

    _correo = TextEditingController(text: widget.lector?.correo ?? '');

    _telefono = TextEditingController(text: widget.lector?.telefono ?? '');

    _activo = widget.lector == null ? true : widget.lector!.activo == true;
  }

  @override
  void dispose() {
    _nombre.dispose();
    _codigo.dispose();
    _correo.dispose();
    _telefono.dispose();
    super.dispose();
  }

  String? _validarCampo(String? valor) {
    if (valor == null || valor.trim().isEmpty) {
      return 'Este campo es obligatorio';
    }

    return null;
  }

  String? _validarCorreo(String? valor) {
    if (valor == null || valor.trim().isEmpty) {
      return 'Ingresa el correo electrónico';
    }

    final expresion = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

    if (!expresion.hasMatch(valor.trim())) {
      return 'Ingresa un correo válido';
    }

    return null;
  }

  Future<void> _guardar() async {
    if (_guardando) return;

    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _guardando = true;
    });

    final lector = Lector(
      id: widget.lector?.id ?? '',
      nombre: _nombre.text.trim(),
      codigo: _codigo.text.trim().toUpperCase(),
      correo: _correo.text.trim(),
      telefono: _telefono.text.trim(),
      activo: _activo,
      fechaRegistro: widget.lector == null
          ? DateTime.now()
          : widget.lector!.fechaRegistro,
    );

    try {
      if (widget.lector == null) {
        await _servicio.registrar(lector);
      } else {
        await _servicio.actualizar(lector);
      }

      if (!mounted) return;

      Navigator.pop(context, true);
    } on CodigoDuplicadoException {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ya existe un lector con ese código.')),
      );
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
    final editando = widget.lector != null;

    return Scaffold(
      appBar: AppBar(title: Text(editando ? 'Editar lector' : 'Nuevo lector')),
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
                validator: _validarCampo,
              ),

              const SizedBox(height: 16),

              TextFormField(
                controller: _codigo,
                enabled: !_guardando,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Código del lector',
                  hintText: 'LEC-001',
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
                validator: _validarCampo,
              ),

              const SizedBox(height: 16),

              TextFormField(
                controller: _correo,
                enabled: !_guardando,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Correo electrónico',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
                validator: _validarCorreo,
              ),

              const SizedBox(height: 16),

              TextFormField(
                controller: _telefono,
                enabled: !_guardando,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Teléfono',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                validator: _validarCampo,
              ),

              const SizedBox(height: 16),

              Card(
                child: SwitchListTile(
                  title: const Text('Lector activo'),
                  subtitle: Text(
                    _activo
                        ? 'Puede solicitar préstamos'
                        : 'No puede solicitar préstamos',
                  ),
                  secondary: const Icon(Icons.verified_user_outlined),
                  value: _activo,
                  onChanged: _guardando
                      ? null
                      : (valor) {
                          setState(() {
                            _activo = valor;
                          });
                        },
                ),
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
                      : 'Registrar lector',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
