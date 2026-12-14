import 'package:flutter_test/flutter_test.dart';
import 'package:riniapp/domain/place.dart';
import 'package:riniapp/domain/sao_paulo.dart';

void main() {
  const inside = {
    'São Paulo': GeoPoint(-23.5503, -46.6339),
    'Presidente Prudente': GeoPoint(-22.1207, -51.3925),
    'Ilhabela': GeoPoint(-23.7785, -45.3552),
    'Praia Grande': GeoPoint(-24.0084, -46.4121),
  };
  const outside = {
    'Rio de Janeiro': GeoPoint(-22.9129, -43.2003),
    'Curitiba': GeoPoint(-25.4195, -49.2646),
    'Poços de Caldas': GeoPoint(-21.78, -46.5692),
    'alto-mar': GeoPoint(-25, -45),
  };

  for (final MapEntry(key: name, value: point) in inside.entries) {
    test('$name fica no estado', () => expect(isInSaoPaulo(point), isTrue));
  }
  for (final MapEntry(key: name, value: point) in outside.entries) {
    test('$name fica fora', () => expect(isInSaoPaulo(point), isFalse));
  }
}
