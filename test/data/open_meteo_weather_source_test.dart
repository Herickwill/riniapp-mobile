import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:riniapp/data/open_meteo_weather_source.dart';
import 'package:riniapp/domain/place.dart';
import 'package:riniapp/domain/source_exception.dart';
import 'package:riniapp/domain/weather.dart';

const _pracaDaSe = GeoPoint(-23.5503, -46.6339);

final _recorded = File('test/fixtures/open_meteo.json').readAsStringSync();

OpenMeteoWeatherSource _openMeteo(String body, {int status = 200}) =>
    OpenMeteoWeatherSource(
      MockClient(
        (_) async => http.Response(
          body,
          status,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      ),
    );

void main() {
  test('entrega temperatura, umidade e noite', () async {
    final weather = await _openMeteo(_recorded).at(_pracaDaSe);

    expect(weather.temperatureC, 23.6);
    expect(weather.humidityPercent, 89);
    expect(weather.isDay, isFalse);
    expect(weather.condition, SkyCondition.cloudy);
  });

  test('reconhece o dia', () async {
    final body = _recorded.replaceAll('"is_day": 0', '"is_day": 1');

    expect((await _openMeteo(body).at(_pracaDaSe)).isDay, isTrue);
  });

  test('pede o clima com a posição arredondada', () async {
    late Uri asked;
    final source = OpenMeteoWeatherSource(
      MockClient((request) async {
        asked = request.url;
        return http.Response.bytes(utf8.encode(_recorded), 200);
      }),
    );

    await source.at(_pracaDaSe);

    expect(asked.queryParameters['latitude'], '-23.55');
    expect(asked.queryParameters['longitude'], '-46.63');
  });

  for (final (condition, codes) in [
    (SkyCondition.clear, [0, 1, 2]),
    (SkyCondition.cloudy, [3, 45, 48]),
    (SkyCondition.rain, [51, 57, 61, 67, 71, 77, 80, 86]),
    (SkyCondition.storm, [95, 96, 99]),
    (SkyCondition.cloudy, [-1, 50, 68, 100]),
  ]) {
    test('códigos $codes são ${condition.name}', () async {
      for (final code in codes) {
        final body = _recorded.replaceAll(
          '"weather_code": 3',
          '"weather_code": $code',
        );
        final weather = await _openMeteo(body).at(_pracaDaSe);

        expect(weather.condition, condition, reason: 'código $code');
      }
    });
  }

  test('status de erro ou formato inesperado é falha', () async {
    for (final source in [
      _openMeteo(_recorded, status: 429),
      _openMeteo('{"current": {}}'),
      _openMeteo('[]'),
      _openMeteo('fora do ar'),
    ]) {
      await expectLater(source.at(_pracaDaSe), throwsA(isA<SourceException>()));
    }
  });
}
