import 'dart:async';

import 'package:riniapp/data/station_cache.dart';
import 'package:riniapp/domain/air.dart';
import 'package:riniapp/domain/location.dart';
import 'package:riniapp/domain/place.dart';
import 'package:riniapp/domain/source_exception.dart';
import 'package:riniapp/domain/weather.dart';
import 'package:riniapp/home/home_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

const pracaDaSe = GeoPoint(-23.5503, -46.6339);
const rioDeJaneiro = GeoPoint(-22.9068, -43.1729);

/// 14h20 em São Paulo.
final afternoon = DateTime.utc(2026, 12, 13, 17, 20);

/// 20h20 em São Paulo.
final evening = DateTime.utc(2026, 12, 13, 23, 20);

const moderateMessage =
    'Pessoas com doenças cardíacas ou pulmonares, procurem reduzir esforço '
    'pesado ao ar livre.';

const clearDay = Weather(
  condition: SkyCondition.clear,
  isDay: true,
  temperatureC: 24.4,
  humidityPercent: 42,
);

Station station(
  String name, {
  String city = 'SAO PAULO',
  GeoPoint point = pracaDaSe,
  int? index = 46,
  Pollutant dominant = Pollutant.pm25,
  Map<Pollutant, int>? pollutants,
  DateTime? measuredAt,
  String? healthMessage = moderateMessage,
}) => Station(
  name: name,
  city: city,
  point: point,
  reading: index == null
      ? null
      : AirReading(
          index: index,
          dominant: dominant,
          pollutants:
              pollutants ??
              {
                dominant: index,
                Pollutant.o3: 31,
                Pollutant.pm10: 18,
                Pollutant.no2: 6,
              },
          measuredAt: measuredAt ?? DateTime.utc(2026, 12, 13, 17),
          healthMessage: healthMessage,
        ),
);

/// A cerca de 1,2 km da Praça da Sé.
Station pinheiros({int index = 46, DateTime? measuredAt}) => station(
  'Pinheiros',
  point: const GeoPoint(-23.5611, -46.6339),
  index: index,
  measuredAt: measuredAt,
);

final santos = station(
  'Santos-Ponta da Praia',
  city: 'SANTOS',
  point: const GeoPoint(-23.9816, -46.2996),
  index: 20,
  healthMessage: null,
);

final tatuiSemIndice = station(
  'Tatuí',
  city: 'TATUI',
  point: const GeoPoint(-23.3607, -47.8707),
  index: null,
);

class FakeAir implements AirSource {
  FakeAir(this.answer);

  Future<List<Station>> Function() answer;
  int calls = 0;

  @override
  Future<List<Station>> stations() {
    calls++;
    return answer();
  }
}

class FakeWeather implements WeatherSource {
  FakeWeather(this.answer);

  Future<Weather> Function(GeoPoint) answer;
  final points = <GeoPoint>[];

  @override
  Future<Weather> at(GeoPoint point) {
    points.add(point);
    return answer(point);
  }
}

class FakeLocation implements LocationSource {
  FakeLocation(this.result);

  LocationResult result;
  final asked = <bool>[];

  @override
  Future<LocationResult> locate({required bool askPermission}) async {
    asked.add(askPermission);
    return result;
  }
}

Future<Never> offline([Object? _]) async =>
    throw const SourceException('sem internet');

/// Um controlador com fontes falsas. Por padrão, tudo funciona e o aparelho
/// está na Praça da Sé.
class World {
  World._(this.cache);

  static Future<World> create({List<Station>? saved, String? chosen}) async {
    SharedPreferences.setMockInitialValues({});
    final cache = StationCache(await SharedPreferences.getInstance());
    if (saved != null) await cache.save(saved);
    if (chosen != null) await cache.choose(chosen);
    return World._(cache);
  }

  final StationCache cache;
  DateTime now = afternoon;
  final air = FakeAir(() async => [pinheiros(), santos, tatuiSemIndice]);
  final weather = FakeWeather((_) async => clearDay);
  final location = FakeLocation(const LocationFound(pracaDaSe));

  late final controller = HomeController(
    air: air,
    weather: weather,
    location: location,
    cache: cache,
    now: () => now,
  );
}
