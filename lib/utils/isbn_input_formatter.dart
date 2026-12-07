import 'package:flutter/services.dart';

class IsbnInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final entrada = newValue.text
        .replaceAll(RegExp(r'[^0-9Xx]'), '')
        .toUpperCase();
    final esIsbn13 = entrada.startsWith('978') || entrada.startsWith('979');
    final maximo = esIsbn13 ? 13 : 10;
    final digitos = entrada.length > maximo
        ? entrada.substring(0, maximo)
        : entrada;
    final separadores = esIsbn13 ? {3, 4, 7, 12} : {1, 4, 9};
    final texto = StringBuffer();

    for (var indice = 0; indice < digitos.length; indice++) {
      texto.write(digitos[indice]);
      if (separadores.contains(indice + 1)) texto.write('-');
    }

    final formateado = texto.toString();
    if (!newValue.selection.isValid) {
      return TextEditingValue(
        text: formateado,
        selection: TextSelection.collapsed(offset: formateado.length),
      );
    }

    int ajustarCursor(int posicion) {
      final limite = posicion.clamp(0, newValue.text.length);
      final digitosAntes = newValue.text
          .substring(0, limite)
          .replaceAll(RegExp(r'[^0-9Xx]'), '')
          .length;
      var desplazamiento = 0;
      var contados = 0;
      while (desplazamiento < formateado.length && contados < digitosAntes) {
        if (formateado[desplazamiento] != '-') contados++;
        desplazamiento++;
      }
      while (desplazamiento < formateado.length &&
          formateado[desplazamiento] == '-') {
        desplazamiento++;
      }
      return desplazamiento;
    }

    return TextEditingValue(
      text: formateado,
      selection: TextSelection(
        baseOffset: ajustarCursor(newValue.selection.baseOffset),
        extentOffset: ajustarCursor(newValue.selection.extentOffset),
        affinity: newValue.selection.affinity,
        isDirectional: newValue.selection.isDirectional,
      ),
    );
  }
}
