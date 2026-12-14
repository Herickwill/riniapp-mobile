import 'package:flutter_test/flutter_test.dart';
import 'package:riniapp/domain/air.dart';
import 'package:riniapp/home/air_text.dart';

import 'fakes.dart';

void main() {
  test('escreve a hora da medição em São Paulo', () {
    final now = DateTime.utc(2026, 12, 14, 1, 30); // 22h30 do dia 13
    expect(measuredAtText(DateTime.utc(2026, 12, 14, 0), now), 'das 21h');
    expect(measuredAtText(DateTime.utc(2026, 12, 13, 4), now), 'da 1h');
    expect(
      measuredAtText(DateTime.utc(2026, 12, 13, 2), now),
      'de ontem às 23h',
    );
    expect(measuredAtText(DateTime.utc(2026, 12, 3, 4), now), 'de 03/12 à 1h');
  });

  test('escreve a hora de São Paulo a partir de um horário local', () {
    final instant = DateTime.utc(2026, 12, 13, 17).toLocal();
    expect(measuredAtText(instant, afternoon.toLocal()), 'das 14h');
  });

  test('avisa quando a medição passa de 3 horas', () {
    final reading = pinheiros().reading!;
    String? notice(Duration age, {required bool isSaved}) => readingNotice(
      reading,
      isSaved: isSaved,
      now: reading.measuredAt.add(age),
    );

    expect(notice(const Duration(hours: 3), isSaved: false), isNull);
    expect(
      notice(const Duration(hours: 3, minutes: 1), isSaved: false),
      contains('Medição antiga, das 14h'),
    );
    expect(
      notice(const Duration(hours: 1), isSaved: true),
      allOf(contains('salva das 14h'), isNot(contains('antiga'))),
    );
    expect(
      notice(const Duration(hours: 24), isSaved: true),
      contains('antiga, de ontem às 14h'),
    );
  });

  test('mostra quatro poluentes, do pior para o melhor', () {
    final reading = station(
      'X',
      index: 60,
      dominant: Pollutant.o3,
      pollutants: {
        Pollutant.co: 50,
        Pollutant.no2: 6,
        Pollutant.o3: 60,
        Pollutant.pm10: 18,
        Pollutant.pm25: 46,
        Pollutant.so2: 2,
      },
    ).reading!;

    expect(shownPollutants(reading), [
      (Pollutant.o3, 60),
      (Pollutant.pm25, 46),
      (Pollutant.pm10, 18),
      (Pollutant.no2, 6),
    ]);
  });

  test('mostra o SO2 quando ele define o índice', () {
    final reading = station('X', index: 50, dominant: Pollutant.so2).reading!;

    expect(shownPollutants(reading).first, (Pollutant.so2, 50));
  });

  test('escreve a distância com vírgula', () {
    expect(distanceText(1.23), 'a 1,2 km');
    expect(distanceText(12.6), 'a 13 km');
  });

  test('acentua a cidade que a CETESB publica em maiúsculas', () {
    expect(cityLabel('SAO JOSE DOS CAMPOS'), 'São José dos Campos');
    expect(cityLabel('LIMEIRA'), 'Limeira');
  });
}
