import 'place.dart';

enum Pollutant { pm25, pm10, o3, no2, so2, co }

/// Faixas do IQAr, o índice brasileiro de qualidade do ar.
enum AirLevel {
  good(maxIndex: 40),
  moderate(maxIndex: 80),
  bad(maxIndex: 120),
  veryBad(maxIndex: 200),
  terrible(maxIndex: null);

  const AirLevel({required this.maxIndex});

  final int? maxIndex;

  static AirLevel of(int index) =>
      values.firstWhere((l) => l.maxIndex == null || index <= l.maxIndex!);
}

class Station {
  const Station({
    required this.name,
    required this.city,
    required this.point,
    required this.reading,
  });

  final String name;
  final String city;
  final GeoPoint point;

  /// Nulo quando a estação não publicou índice na última medição.
  final AirReading? reading;
}

class AirReading {
  const AirReading({
    required this.index,
    required this.dominant,
    required this.pollutants,
    required this.measuredAt,
    required this.healthMessage,
  });

  final int index;
  final Pollutant dominant;

  /// Índice de cada poluente medido nesta hora. Contém sempre [dominant].
  final Map<Pollutant, int> pollutants;
  final DateTime measuredAt;

  /// Nulo quando a fonte não publica mensagem para o nível atual.
  final String? healthMessage;

  AirLevel get level => AirLevel.of(index);
}

abstract interface class AirSource {
  Future<List<Station>> stations();
}
