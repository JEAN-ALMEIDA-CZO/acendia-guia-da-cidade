import 'package:flutter_test/flutter_test.dart';
import 'package:guia_da_cidade/api.dart';
import 'package:guia_da_cidade/state.dart';

void main() {
  test('versão menor que a mínima pede atualização', () {
    expect(versionLess('1.0.0', '1.0.1'), isTrue);
    expect(versionLess('1.2.0', '1.10.0'), isTrue);
    expect(versionLess('2.0.0', '1.9.9'), isFalse);
    expect(versionLess('1.0.0+3', '1.0.0'), isFalse);
  });

  test('dinheiro e distância no jeito brasileiro', () {
    expect(money(1234.5), r'R$ 1.234,50');
    expect(money(39.9), r'R$ 39,90');
    expect(fmtKm(0.42), '420 m');
    expect(fmtKm(3.25), '3,3 km');
    expect(dateBr('2026-12-31'), '31/12');
  });

  test('distância entre Itapema e Balneário Camboriú', () {
    final d = km(-27.1286, -48.6050, -26.9906, -48.6348);
    expect(d, inInclusiveRange(14, 17));
  });
}
