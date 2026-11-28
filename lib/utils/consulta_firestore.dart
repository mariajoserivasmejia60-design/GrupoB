import 'package:cloud_firestore/cloud_firestore.dart';

Future<List<T>> consultarColeccion<T>(
  String coleccion,
  T Function(String, Map<String, dynamic>) convertir,
) async {
  final resultado = await FirebaseFirestore.instance
      .collection(coleccion)
      .get();
  return resultado.docs.map((doc) => convertir(doc.id, doc.data())).toList();
}
