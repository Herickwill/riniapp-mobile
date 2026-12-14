import 'package:http/http.dart' as http;

import '../domain/place.dart';
import '../domain/source_exception.dart';
import '../domain/weather.dart';
import 'fetch_json.dart';

class OpenMeteoWeatherSource implements WeatherSource {
  const OpenMeteoWeatherSource(this._client);

  final http.Client _client;

  @override
  Future<Weather> at(GeoPoint point) async {
    final json = await fetchJson(
      _client,
      Uri.https('api.open-meteo.com', '/v1/forecast', {
        // Cerca de 1 km: basta para o clima e expõe menos a pessoa.
        'latitude': point.latitude.toStringAsFixed(2),
        'longitude': point.longitude.toStringAsFixed(2),
        'current': 'temperature_2m,relative_humidity_2m,is_day,weather_code',
      }),
    );
    if (json case {
      'current': {
        'temperature_2m': final num temperature,
        'relative_humidity_2m': final num humidity,
        'is_day': final int isDay,
        'weather_code': final int code,
      },
    }) {
      return Weather(
        condition: _condition(code),
        isDay: isDay == 1,
        temperatureC: temperature.toDouble(),
        humidityPercent: humidity.round(),
      );
    }
    throw const SourceException('A Open-Meteo mudou o formato da resposta');
  }
}

/// Códigos WMO 4677, no subconjunto que a Open-Meteo usa.
SkyCondition _condition(int code) => switch (code) {
  >= 0 && <= 2 => SkyCondition.clear,
  >= 51 && <= 67 || >= 71 && <= 77 || >= 80 && <= 86 => SkyCondition.rain,
  >= 95 && <= 99 => SkyCondition.storm,
  _ => SkyCondition.cloudy,
};
