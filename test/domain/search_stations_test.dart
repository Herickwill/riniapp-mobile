import 'package:flutter_test/flutter_test.dart';
import 'package:riniapp/domain/air.dart';
import 'package:riniapp/domain/place.dart';
import 'package:riniapp/domain/search_stations.dart';

void main() {
  Station station(String name, String city) => Station(
    name: name,
    city: city,
    point: const GeoPoint(0, 0),
    reading: null,
  );
  final stations = [
    station('Santos', 'SANTOS'),
    station('S.Bernardo-Centro', 'SAO BERNARDO DO CAMPO'),
    station('Capão Redondo', 'SAO PAULO'),
    station('Araçatuba', 'ARACATUBA'),
  ];
  List<String> search(String query) => [
    for (final station in searchStations(stations, query)) station.name,
  ];

  test('sem busca, lista todas em ordem alfabética', () {
    expect(search(' '), [
      'Araçatuba',
      'Capão Redondo',
      'S.Bernardo-Centro',
      'Santos',
    ]);
  });

  test('ignora acento e maiúscula no nome', () {
    expect(search('CAPAO'), ['Capão Redondo']);
    expect(search('araçat'), ['Araçatuba']);
  });

  test('encontra pela cidade', () {
    expect(search('são bernardo'), ['S.Bernardo-Centro']);
  });

  test('não inventa resultado', () {
    expect(search('curitiba'), isEmpty);
  });
}
