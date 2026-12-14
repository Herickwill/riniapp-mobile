import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/air.dart';
import '../domain/place.dart';

const _key = 'stations';
const _chosenKey = 'chosenStation';

/// Guarda no aparelho a última lista de estações e a estação que a pessoa
/// escolheu.
class StationCache {
  const StationCache(this._preferences);

  final SharedPreferences _preferences;

  Future<void> save(List<Station> stations) =>
      _preferences.setString(_key, jsonEncode(stations.map(_toJson).toList()));

  /// Nulo quando não há nada salvo ou quando o conteúdo está ilegível.
  List<Station>? load() {
    final saved = _preferences.getString(_key);
    if (saved == null) return null;
    try {
      if (jsonDecode(saved) case final List<Object?> stations) {
        return stations.map(_stationFromJson).toList();
      }
      return null;
    } on FormatException {
      return null;
    }
  }

  /// Nome da estação escolhida, ou nulo quando vale a localização do aparelho.
  String? get chosenStation => _preferences.getString(_chosenKey);

  Future<void> choose(String station) =>
      _preferences.setString(_chosenKey, station);

  Future<void> clearChoice() => _preferences.remove(_chosenKey);
}

Map<String, Object?> _toJson(Station station) => {
  'name': station.name,
  'city': station.city,
  'latitude': station.point.latitude,
  'longitude': station.point.longitude,
  'reading': switch (station.reading) {
    null => null,
    final reading => {
      'index': reading.index,
      'dominant': reading.dominant.name,
      'pollutants': {
        for (final MapEntry(:key, :value) in reading.pollutants.entries)
          key.name: value,
      },
      'measuredAt': reading.measuredAt.toIso8601String(),
      'healthMessage': reading.healthMessage,
    },
  },
};

Station _stationFromJson(Object? json) {
  if (json case {
    'name': final String name,
    'city': final String city,
    'latitude': final num latitude,
    'longitude': final num longitude,
    'reading': final Object? reading,
  }) {
    return Station(
      name: name,
      city: city,
      point: GeoPoint(latitude.toDouble(), longitude.toDouble()),
      reading: reading == null ? null : _readingFromJson(reading),
    );
  }
  throw const FormatException('estação');
}

AirReading _readingFromJson(Object json) {
  if (json case {
    'index': final int index,
    'dominant': final String dominant,
    'pollutants': final Map<String, Object?> pollutants,
    'measuredAt': final String measuredAt,
    'healthMessage': final String? healthMessage,
  }) {
    return AirReading(
      index: index,
      dominant: _pollutant(dominant),
      pollutants: {
        for (final MapEntry(:key, :value) in pollutants.entries)
          _pollutant(key): value is int
              ? value
              : throw const FormatException('índice'),
      },
      measuredAt: DateTime.parse(measuredAt),
      healthMessage: healthMessage,
    );
  }
  throw const FormatException('medição');
}

Pollutant _pollutant(String name) =>
    Pollutant.values.asNameMap()[name] ??
    (throw FormatException('poluente', name));
