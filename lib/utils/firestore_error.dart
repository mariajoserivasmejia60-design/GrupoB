import 'package:firebase_core/firebase_core.dart';

String mensajeFirestore(Object error) {
  if (error is! FirebaseException) return error.toString();

  final detalle = switch (error.code) {
    'permission-denied' =>
      'Firestore rechazó la lectura. Revisa las reglas y la sesión.',
    'unavailable' => 'Firestore no está disponible. Revisa tu conexión.',
    'not-found' => 'Revisa que exista la base de datos configurada.',
    _ => error.message ?? 'Ocurrió un error de Firebase.',
  };
  return '${error.code}: $detalle';
}
