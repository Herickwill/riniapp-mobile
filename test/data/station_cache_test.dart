import 'package:flutter_test/flutter_test.dart';
import 'package:riniapp/data/station_cache.dart';
import 'package:riniapp/domain/air.dart';
import 'package:riniapp/domain/place.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _measuredAt = DateTime.utc(2026, 12, 13, 23);

final _stations = [
  Station(
    name: 'Taboão da Serra',
    city: 'TABOAO DA SERRA',
    point: const GeoPoint(-23.609, -46.758),
    reading: AirReading(
      index: 53,
      dominant: Pollutant.pm25,
      pollutants: const {Pollutant.co: 1, Pollutant.pm25: 53},
      measuredAt: _measuredAt,
      healthMessage: 'Reduza o esforço pesado ao ar livre.',
    ),
  ),
  const Station(
    name: 'Americana',
    city: 'AMERICANA',
    point: GeoPoint(-22.724, -47.347),
    reading: null,
  ),
];

/// Um cache novo sobre o mesmo armazenamento, como ao reabrir o app.
Future<StationCache> _open() async {
  SharedPreferences.resetStatic();
  return StationCache(await SharedPreferences.getInstance());
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('sem nada salvo devolve nulo', () async {
    expect((await _open()).load(), isNull);
  });

  test('devolve as estações salvas', () async {
    await (await _open()).save(_stations);

    final [withReading, withoutReading] = (await _open()).load()!;

    expect(withReading.name, 'Taboão da Serra');
    expect(withReading.city, 'TABOAO DA SERRA');
    expect(withReading.point.latitude, -23.609);
    expect(withReading.point.longitude, -46.758);
    expect(withReading.reading!.index, 53);
    expect(withReading.reading!.dominant, Pollutant.pm25);
    expect(withReading.reading!.pollutants, {
      Pollutant.co: 1,
      Pollutant.pm25: 53,
    });
    expect(withReading.reading!.measuredAt, _measuredAt);
    expect(
      withReading.reading!.healthMessage,
      'Reduza o esforço pesado ao ar livre.',
    );
    expect(withoutReading.name, 'Americana');
    expect(withoutReading.reading, isNull);
  });

  test('conteúdo ilegível devolve nulo', () async {
    await (await _open()).save(_stations);
    final preferences = await SharedPreferences.getInstance();
    final key = preferences.getKeys().single;
    final saved = preferences.getString(key)!;

    for (final broken in [
      saved.substring(0, saved.length ~/ 2),
      '{}',
      saved.replaceAll('"index"', '"indice"'),
      saved.replaceAll('"pm25"', '"pm1"'),
      saved.replaceAll('2026-12-13', 'ontem'),
    ]) {
      await preferences.setString(key, broken);

      expect((await _open()).load(), isNull, reason: broken);
    }
  });
}
