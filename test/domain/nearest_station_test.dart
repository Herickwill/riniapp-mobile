import 'package:flutter_test/flutter_test.dart';
import 'package:riniapp/domain/air.dart';
import 'package:riniapp/domain/nearest_station.dart';
import 'package:riniapp/domain/place.dart';

Station _station(String name, double longitude, {bool hasReading = true}) =>
    Station(
      name: name,
      city: 'SAO PAULO',
      point: GeoPoint(-23.5, longitude),
      reading: hasReading
          ? AirReading(
              index: 20,
              dominant: Pollutant.o3,
              pollutants: const {Pollutant.o3: 20},
              measuredAt: DateTime.utc(2026, 12, 13, 23),
              healthMessage: null,
            )
          : null,
    );

void main() {
  const here = GeoPoint(-23.5, -46.60);

  test('escolhe a estação mais próxima', () {
    final stations = [_station('longe', -46.9), _station('perto', -46.65)];

    expect(nearestWithReading(stations, here)?.name, 'perto');
  });

  test('pula a estação sem índice', () {
    final stations = [
      _station('sem índice', -46.61, hasReading: false),
      _station('longe', -46.9),
      _station('perto', -46.65),
    ];

    expect(nearestWithReading(stations, here)?.name, 'perto');
  });

  test('nenhuma estação com índice devolve nulo', () {
    final stations = [_station('sem índice', -46.61, hasReading: false)];

    expect(nearestWithReading(stations, here), isNull);
  });
}
