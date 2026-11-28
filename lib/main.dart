import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'screens/libros_screen.dart';

import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(const BibliotecaApp());
}

class BibliotecaApp extends StatelessWidget {
  const BibliotecaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Sistema Integral de Biblioteca',
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.green),
      home: const LibrosScreen(),
    );
  }
}
