import 'package:http/http.dart' as http;

import '../domain/air.dart';
import '../domain/place.dart';
import '../domain/source_exception.dart';
import 'cetesb_client.dart';
import 'fetch_json.dart';

const _stationLayer = 6;

const _pollutantLayers = {
  Pollutant.co: 0,
  Pollutant.pm10: 1,
  Pollutant.pm25: 2,
  Pollutant.no2: 3,
  Pollutant.o3: 4,
  Pollutant.so2: 5,
};

const _pollutantCodes = {
  'CO': Pollutant.co,
  'MP10': Pollutant.pm10,
  'MP2.5': Pollutant.pm25,
  'NO2': Pollutant.no2,
  'O3': Pollutant.o3,
  'SO2': Pollutant.so2,
};

/// Índices de um poluente por estação e hora local.
typedef _Indexes = Map<(String, DateTime), int>;

const _unexpected = SourceException('A CETESB mudou o formato da resposta');

class CetesbAirSource implements AirSource {
  CetesbAirSource([http.Client? client]) : _client = client ?? cetesbClient();

  final http.Client _client;

  @override
  Future<List<Station>> stations() async {
    final stationRows = _rows(_stationLayer, const Duration(seconds: 15), {
      'outFields': 'Nome,Municipio,DATA,Indice,POLUENTE,MsgSaude',
      'outSR': '4326',
    });
    final indexes = Future.wait([
      for (final MapEntry(key: pollutant, value: layer)
          in _pollutantLayers.entries)
        _indexes(layer).then((indexes) => MapEntry(pollutant, indexes)),
    ]);

    final rows = await stationRows;
    final byPollutant = Map.fromEntries(await indexes);
    final stations = [for (final row in rows) ?_station(row, byPollutant)];
    // Uma lista sem medições apagaria o último dado salvo.
    if (stations.every((s) => s.reading == null)) throw _unexpected;
    return stations;
  }

  /// Vazio se a camada falhar: o índice geral vale mais que o detalhe.
  Future<_Indexes> _indexes(int layer) async {
    try {
      final rows = await _rows(layer, const Duration(seconds: 5), {
        'outFields': 'STATNM,M1,TM1',
        'returnGeometry': 'false',
      });
      return Map.fromEntries(rows.map(_index).nonNulls);
    } on SourceException {
      return const {};
    }
  }

  Future<List<Object?>> _rows(
    int layer,
    Duration timeout,
    Map<String, String> query,
  ) async {
    final json = await fetchJson(
      _client,
      Uri.https(
        'arcgis.cetesb.sp.gov.br',
        '/server/rest/services/QUALAR/CETESB_QUALAR/MapServer/$layer/query',
        {'where': '1=1', 'f': 'json', ...query},
      ),
      timeout: timeout,
    );
    // O ArcGIS responde 200 com {"error": ...} quando falha.
    if (json case {'features': final List<Object?> rows}) return rows;
    throw _unexpected;
  }
}

/// Nulo quando a linha está incompleta. Assim, ela não derruba as outras.
Station? _station(Object? row, Map<Pollutant, _Indexes> byPollutant) {
  if (row case {
    'attributes': {
      'Nome': final String name,
      'Municipio': final String city,
      'DATA': final String? date,
      'Indice': final int? index,
      'POLUENTE': final String? code,
      'MsgSaude': final String? message,
    },
    'geometry': {'x': final num longitude, 'y': final num latitude},
  }) {
    return Station(
      name: name,
      city: city,
      point: GeoPoint(latitude.toDouble(), longitude.toDouble()),
      reading: index == null
          ? null
          : _reading(name, index, code, date, message, byPollutant),
    );
  }
  return null;
}

/// Nulo quando o poluente ou a hora são desconhecidos.
AirReading? _reading(
  String station,
  int index,
  String? code,
  String? date,
  String? message,
  Map<Pollutant, _Indexes> byPollutant,
) {
  final dominant = _pollutantCodes[code];
  // A hora é a de São Paulo. O "Z" só impede que o fuso do aparelho entre na
  // conta e deixa a hora comparável com TM1.
  final localHour = DateTime.tryParse('${date}Z');
  if (dominant == null || localHour == null) return null;

  final healthMessage = message?.trim();
  return AirReading(
    index: index,
    dominant: dominant,
    pollutants: {
      for (final MapEntry(key: pollutant, value: indexes)
          in byPollutant.entries)
        pollutant: ?indexes[(station, localHour)],
      dominant: index,
    },
    measuredAt: localHour.add(const Duration(hours: 3)),
    healthMessage: healthMessage == '--' || healthMessage == ''
        ? null
        : healthMessage,
  );
}

/// Nulo quando a estação não mediu o poluente ou a linha está incompleta.
MapEntry<(String, DateTime), int>? _index(Object? row) {
  if (row case {
    'attributes': {
      'STATNM': final String station,
      'M1': final int? index,
      'TM1': final int? localMillis,
    },
  }) {
    if (index == null || localMillis == null) return null;
    final localHour = DateTime.fromMillisecondsSinceEpoch(
      localMillis,
      isUtc: true,
    );
    return MapEntry((station, localHour), index);
  }
  return null;
}
