import 'dart:io';

import 'package:riniapp/data/cetesb_air_source.dart';
import 'package:riniapp/data/cetesb_client.dart';
import 'package:riniapp/data/open_meteo_weather_source.dart';
import 'package:riniapp/domain/nearest_station.dart';
import 'package:riniapp/domain/place.dart';
import 'package:riniapp/domain/sao_paulo.dart';

const _pracaDaSe = GeoPoint(-23.5503, -46.6339);

/// Consulta as fontes reais. Uso: `dart run tool/conferir_fontes.dart`.
Future<void> main() async {
  final client = cetesbClient();
  try {
    final stations = await CetesbAirSource(client).stations();
    final withReading = stations.where((s) => s.reading != null).length;
    final outside = stations.where((s) => !isInSaoPaulo(s.point));
    stdout
      ..writeln('Estações com índice: $withReading de ${stations.length}')
      ..writeln('Fora do contorno: ${outside.map((s) => s.name).toList()}');

    final nearest = nearestWithReading(stations, _pracaDaSe);
    final reading = nearest?.reading;
    if (nearest != null && reading != null) {
      final km = _pracaDaSe.kmTo(nearest.point).toStringAsFixed(1);
      stdout
        ..writeln(
          'Perto da Praça da Sé: ${nearest.name}, ${nearest.city}, $km km',
        )
        ..writeln(
          '  Índice ${reading.index} (${reading.level.name}), ${reading.dominant.name}',
        )
        ..writeln(
          '  Poluentes: ${reading.pollutants.map((p, i) => MapEntry(p.name, i))}',
        )
        ..writeln('  Medido em ${reading.measuredAt.toIso8601String()}')
        ..writeln('  Mensagem: ${reading.healthMessage}');
    }

    final weather = await OpenMeteoWeatherSource(client).at(_pracaDaSe);
    stdout.writeln(
      'Clima: ${weather.condition.name}, ${weather.isDay ? 'dia' : 'noite'}, '
      '${weather.temperatureC} °C, umidade ${weather.humidityPercent}%',
    );
  } finally {
    client.close();
  }
}
