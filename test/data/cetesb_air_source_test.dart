import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:riniapp/data/cetesb_air_source.dart';
import 'package:riniapp/domain/air.dart';
import 'package:riniapp/domain/source_exception.dart';

String _fixture(String name) => File('test/fixtures/$name').readAsStringSync();

/// CETESB com as respostas gravadas. [bodies] troca a resposta de uma camada.
CetesbAirSource _cetesb({
  Map<int, String> bodies = const {},
  int? offline,
  int status = 200,
}) => CetesbAirSource(
  MockClient((request) async {
    final layer = int.parse(request.url.pathSegments.reversed.elementAt(1));
    if (layer == offline) throw http.ClientException('sem rede');
    return http.Response(
      bodies[layer] ?? _fixture('cetesb_$layer.json'),
      status,
      headers: {'content-type': 'application/json; charset=UTF-8'},
    );
  }),
);

Future<Station> _station(CetesbAirSource source, String name) async =>
    (await source.stations()).singleWhere((s) => s.name == name);

final _failsWithSourceException = throwsA(isA<SourceException>());

void main() {
  test('entrega a estação com local, índice e poluentes', () async {
    final station = await _station(_cetesb(), 'Parque D.Pedro II');

    expect(station.city, 'SAO PAULO');
    expect(station.point.latitude, closeTo(-23.545, 0.01));
    expect(station.point.longitude, closeTo(-46.628, 0.01));
    expect(station.reading!.index, 40);
    expect(station.reading!.dominant, Pollutant.pm25);
    expect(station.reading!.pollutants, {
      Pollutant.co: 2,
      Pollutant.pm10: 21,
      Pollutant.pm25: 40,
      Pollutant.no2: 5,
      Pollutant.o3: 38,
    });
  });

  test('converte a hora de São Paulo no instante correto', () async {
    final station = await _station(_cetesb(), 'Parque D.Pedro II');

    // A CETESB publicou 20:00 em São Paulo, que é UTC-3.
    expect(station.reading!.measuredAt, DateTime.utc(2026, 12, 13, 23));
  });

  test('estação sem índice fica sem medição', () async {
    final station = await _station(_cetesb(), 'Americana');

    expect(station.reading, isNull);
  });

  test('mensagem "--" vira nula', () async {
    final station = await _station(_cetesb(), 'Araçatuba');

    expect(station.reading!.healthMessage, isNull);
  });

  test('mensagem de saúde vem sem espaços nas pontas', () async {
    final station = await _station(_cetesb(), 'Taboão da Serra');

    expect(
      station.reading!.healthMessage,
      'Pessoas com doenças cardíacas ou pulmonares, procurem reduzir esforço '
      'pesado ao ar livre.',
    );
  });

  test('ignora o poluente medido em outra hora', () async {
    const eightPm = 1797192000000;
    const sevenPm = eightPm - 3600000;
    final source = _cetesb(
      bodies: {4: _fixture('cetesb_4.json').replaceAll('$eightPm', '$sevenPm')},
    );

    final station = await _station(source, 'Parque D.Pedro II');

    expect(station.reading!.pollutants, isNot(contains(Pollutant.o3)));
    expect(station.reading!.pollutants, contains(Pollutant.no2));
  });

  test('camada do poluente dominante fora do ar mantém o índice', () async {
    for (final source in [
      _cetesb(offline: 2),
      _cetesb(bodies: {2: _fixture('cetesb_erro.json')}),
    ]) {
      final station = await _station(source, 'Parque D.Pedro II');

      expect(station.reading!.index, 40);
      expect(station.reading!.pollutants, {
        Pollutant.co: 2,
        Pollutant.pm10: 21,
        Pollutant.pm25: 40,
        Pollutant.no2: 5,
        Pollutant.o3: 38,
      });
    }
  });

  test('poluente desconhecido afeta só a estação dele', () async {
    final stations = jsonDecode(_fixture('cetesb_6.json'));
    final rows = (stations['features'] as List).map((f) => f['attributes']);
    rows.singleWhere((a) => a['Nome'] == 'Parque D.Pedro II')['POLUENTE'] =
        'MP1';
    final source = _cetesb(bodies: {6: jsonEncode(stations)});

    expect((await _station(source, 'Parque D.Pedro II')).reading, isNull);
    expect(
      (await source.stations()).where((s) => s.reading != null),
      isNotEmpty,
    );
  });

  test('linha incompleta some sem afetar as outras estações', () async {
    final stations = jsonDecode(_fixture('cetesb_6.json'));
    final rows = (stations['features'] as List).map((f) => f['attributes']);
    final broken = rows.firstWhere((a) => a['Nome'] != 'Parque D.Pedro II');
    final name = broken['Nome'];
    broken['Municipio'] = null;

    final result = await _cetesb(bodies: {6: jsonEncode(stations)}).stations();

    expect(result.map((s) => s.name), contains('Parque D.Pedro II'));
    expect(result.map((s) => s.name), isNot(contains(name)));
  });

  test('erro do ArcGIS com HTTP 200 é falha', () {
    final source = _cetesb(bodies: {6: _fixture('cetesb_erro.json')});

    expect(source.stations(), _failsWithSourceException);
  });

  test('falta de rede é falha', () {
    expect(_cetesb(offline: 6).stations(), _failsWithSourceException);
  });

  test('status diferente de 200 é falha', () {
    expect(_cetesb(status: 503).stations(), _failsWithSourceException);
  });

  test('resposta em formato inesperado é falha', () async {
    final recorded = _fixture('cetesb_6.json');
    for (final body in [
      '<html>manutenção</html>',
      '{"features": []}',
      recorded.replaceAll('"Indice"', '"IQAr"'),
      recorded.replaceAll('2026-12-13 20:00:00.000', '13/12/2026 20h'),
    ]) {
      await expectLater(
        _cetesb(bodies: {6: body}).stations(),
        _failsWithSourceException,
        reason: body,
      );
    }
  });

  testWidgets('desiste depois de 15 segundos sem resposta', (tester) async {
    final source = CetesbAirSource(
      MockClient((_) => Completer<http.Response>().future),
    );

    final failure = expectLater(source.stations(), _failsWithSourceException);
    await tester.pump(const Duration(seconds: 15));
    await failure;
  });
}
