import 'package:flutter/material.dart';

class ErrorCarga extends StatelessWidget {
  const ErrorCarga({
    super.key,
    required this.mensaje,
    required this.reintentar,
  });

  final String mensaje;
  final VoidCallback reintentar;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(mensaje, textAlign: TextAlign.center),
          TextButton(onPressed: reintentar, child: const Text('Reintentar')),
        ],
      ),
    ),
  );
}
