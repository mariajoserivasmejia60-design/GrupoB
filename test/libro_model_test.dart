import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:sistema_integral_de_gestion_de_biblioteca/models/libro.dart';
import 'package:sistema_integral_de_gestion_de_biblioteca/utils/isbn_input_formatter.dart';

void main() {
  test('validates ISBN-10 and ISBN-13 check digits', () {
    expect(Libro.isbnValido('0-306-40615-2'), isTrue);
    expect(Libro.isbnValido('978-0-306-40615-7'), isTrue);
    expect(Libro.isbnValido('ISBN- 978-0-306-40615-7'), isTrue);
    expect(Libro.isbnValido('0306406153'), isFalse);
    expect(Libro.isbnValido('9780306406158'), isFalse);
    expect(Libro.isbnValido('12345'), isFalse);
  });

  test('automatically adds hyphens for ISBN-10 and ISBN-13', () {
    final formatter = IsbnInputFormatter();

    TextEditingValue formatear(String entrada) => formatter.formatEditUpdate(
      TextEditingValue.empty,
      TextEditingValue(
        text: entrada,
        selection: TextSelection.collapsed(offset: entrada.length),
      ),
    );

    expect(formatear('9780306406157').text, '978-0-306-40615-7');
    expect(formatear('0306406152').text, '0-306-40615-2');
  });
}
