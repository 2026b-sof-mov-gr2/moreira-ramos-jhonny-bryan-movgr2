import 'package:flutter_test/flutter_test.dart';
import 'package:intents_nativos/intents/dato_compartido.dart';

void main() {
  test('formatoBytes', () {
    expect(formatoBytes(500), '500 B');
    expect(formatoBytes(2048), '2.0 KB');
  });
}
