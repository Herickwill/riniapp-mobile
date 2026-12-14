import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:riniapp/domain/air.dart';
import 'package:riniapp/domain/location.dart';
import 'package:riniapp/domain/source_exception.dart';
import 'package:riniapp/domain/weather.dart';
import 'package:riniapp/home/home_state.dart';

import 'fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('começa carregando, com o céu do relógio de São Paulo', () async {
    final world = await World.create();

    expect(world.controller.state, isA<HomeLoading>());
    expect(world.controller.state.sky, (
      condition: SkyCondition.clear,
      isDay: true,
    ));
  });

  test('com localização, mostra a estação com índice mais próxima', () async {
    final world = await World.create();

    await world.controller.start();

    final state = world.controller.state as HomeReading;
    expect(state.station.name, 'Pinheiros');
    expect(state.distanceKm, closeTo(1.2, .01));
    expect(state.weather, clearDay);
    expect(state.isSaved, isFalse);
    expect(world.weather.points, [pracaDaSe]);
  });

  test('só pede permissão ao abrir e quando a pessoa quer', () async {
    final world = await World.create();
    world.location.result = const LocationUnavailable(LocationProblem.denied);

    await world.controller.start();
    await world.controller.refresh();
    await world.controller.useLocation();

    expect(world.location.asked, [true, false, true]);
  });

  for (final problem in LocationProblem.values) {
    test('sem localização (${problem.name}), pede uma estação', () async {
      final world = await World.create();
      world.location.result = LocationUnavailable(problem);

      await world.controller.start();

      final state = world.controller.state as HomeNeedsStation;
      expect(state.problem, problem);
      expect(state.stations, hasLength(3));
      expect(world.weather.points, isEmpty);
    });
  }

  test(
    'sem sinal depois de já ter localizado, mantém o último ponto',
    () async {
      final world = await World.create();
      await world.controller.start();
      world.location.result = const LocationUnavailable(LocationProblem.noFix);

      await world.controller.refresh();

      expect(world.controller.state, isA<HomeReading>());
    },
  );

  test('a estação escolhida vale sem distância e com o clima dela', () async {
    final world = await World.create();
    world.location.result = const LocationUnavailable(LocationProblem.denied);
    await world.controller.start();

    await world.controller.choose(santos);

    final state = world.controller.state as HomeReading;
    expect(state.station.name, santos.name);
    expect(state.distanceKm, isNull);
    expect(world.weather.points.last, santos.point);
  });

  test('lembra a escolha e não usa a localização', () async {
    final world = await World.create(chosen: santos.name);

    await world.controller.start();

    expect((world.controller.state as HomeReading).station.name, santos.name);
    expect(world.location.asked, isEmpty);
  });

  test('a escolha aparece antes de a rede responder', () async {
    final world = await World.create();
    await world.controller.start();
    world.air.answer = () => Completer<List<Station>>().future;

    unawaited(world.controller.choose(santos));
    await pumpEventQueue();

    expect((world.controller.state as HomeReading).station.name, santos.name);
  });

  test('voltar à localização esquece a escolha', () async {
    final world = await World.create(chosen: santos.name);
    await world.controller.start();

    await world.controller.useLocation();

    expect((world.controller.state as HomeReading).station.name, 'Pinheiros');
    expect(world.cache.chosenStation, isNull);
  });

  test('usa a localização se a estação escolhida saiu da lista', () async {
    final world = await World.create(chosen: 'Estação extinta');

    await world.controller.start();

    expect((world.controller.state as HomeReading).station.name, 'Pinheiros');
  });

  test(
    'estação escolhida sem índice oferece a mais próxima com índice',
    () async {
      final world = await World.create(chosen: tatuiSemIndice.name);

      await world.controller.start();

      final state = world.controller.state as HomeStationSilent;
      expect(state.station.name, 'Tatuí');
      expect(state.nearest.name, 'Pinheiros');
    },
  );

  test('fora de São Paulo, avisa e ainda entrega a lista', () async {
    final world = await World.create();
    world.location.result = const LocationFound(rioDeJaneiro);

    await world.controller.start();

    expect(
      (world.controller.state as HomeOutsideSaoPaulo).stations,
      hasLength(3),
    );
    expect(world.weather.points, [rioDeJaneiro]);
  });

  test('o ar aparece sem esperar o clima', () async {
    final world = await World.create();
    final weather = Completer<Weather>();
    world.weather.answer = (_) => weather.future;

    final loading = world.controller.start();
    await pumpEventQueue();
    expect((world.controller.state as HomeReading).weather, isNull);

    weather.complete(clearDay);
    await loading;
    expect((world.controller.state as HomeReading).weather, clearDay);
  });

  test('sem clima, o céu fica limpo e segue o relógio de São Paulo', () async {
    for (final (now, isDay) in [(afternoon, true), (evening, false)]) {
      final world = await World.create()
        ..now = now;
      world.weather.answer = offline;

      await world.controller.start();

      final state = world.controller.state as HomeReading;
      expect(state.weather, isNull);
      expect(state.sky, (condition: SkyCondition.clear, isDay: isDay));
    }
  });

  test('sem a CETESB, mostra a lista salva', () async {
    final world = await World.create(saved: [pinheiros(index: 71)]);
    world.air.answer = offline;

    await world.controller.start();

    final state = world.controller.state as HomeReading;
    expect(state.reading.index, 71);
    expect(state.isSaved, isTrue);
  });

  test('a carga boa fica salva para a próxima falha', () async {
    final world = await World.create();
    await world.controller.start();
    world.air.answer = offline;

    await world.controller.refresh();

    final state = world.controller.state as HomeReading;
    expect(state.reading.index, 46);
    expect(state.isSaved, isTrue);
  });

  test(
    'sem a CETESB e sem nada salvo, falha e aceita nova tentativa',
    () async {
      final world = await World.create();
      final working = world.air.answer;
      world.air.answer = offline;
      await world.controller.start();
      expect(world.controller.state, isA<HomeFailed>());

      world.air.answer = working;
      final retrying = world.controller.retry();
      expect(world.controller.state, isA<HomeLoading>());
      await retrying;

      expect(world.controller.state, isA<HomeReading>());
    },
  );

  test('mantém o conteúdo enquanto atualiza', () async {
    final world = await World.create();
    await world.controller.start();
    final seen = <HomeState>[];
    world.controller.addListener(() => seen.add(world.controller.state));

    await world.controller.refresh();

    expect(seen, isNotEmpty);
    expect(
      seen,
      everyElement(
        isA<HomeReading>().having((s) => s.weather, 'clima', clearDay),
      ),
    );
  });

  test('uma carga antiga não apaga a mais nova', () async {
    final world = await World.create();
    await world.controller.start();
    final slow = Completer<List<Station>>();
    final fast = Completer<List<Station>>();

    world.air.answer = () => slow.future;
    final older = world.controller.refresh();
    world.air.answer = () => fast.future;
    final newer = world.controller.refresh();
    fast.complete([pinheiros(index: 90)]);
    await newer;
    slow.complete([pinheiros(index: 10)]);
    await older;

    expect((world.controller.state as HomeReading).reading.index, 90);
    expect(world.cache.load()!.single.reading!.index, 90);
  });

  test('um clima atrasado não apaga o da estação escolhida depois', () async {
    const storm = Weather(
      condition: SkyCondition.storm,
      isDay: true,
      temperatureC: 18,
      humidityPercent: 90,
    );
    final world = await World.create();
    final slow = Completer<Weather>();
    world.weather.answer = (point) =>
        point == santos.point ? Future.value(clearDay) : slow.future;

    final first = world.controller.start();
    await pumpEventQueue();
    await world.controller.choose(santos);
    slow.complete(storm);
    await first;

    final state = world.controller.state as HomeReading;
    expect(state.station.name, santos.name);
    expect(state.weather, clearDay);
  });

  test('ao voltar, só recarrega depois de 10 minutos', () async {
    final world = await World.create();
    await world.controller.start();

    world.now = afternoon.add(const Duration(minutes: 10));
    await world.controller.resume();
    expect(world.air.calls, 1);

    world.now = afternoon.add(const Duration(minutes: 11));
    await world.controller.resume();
    expect(world.air.calls, 2);
  });

  test('ao voltar, tenta de novo logo depois de uma falha', () async {
    final world = await World.create();
    world.air.answer = () async => throw const SourceException('sem rede');
    await world.controller.start();
    expect(world.controller.state, isA<HomeFailed>());

    world.air.answer = () async => [pinheiros()];
    await world.controller.resume();

    expect(world.controller.state, isA<HomeReading>());
  });

  test('ao voltar, busca de novo o clima que falhou', () async {
    final world = await World.create();
    world.weather.answer = (_) async => throw const SourceException('sem rede');
    await world.controller.start();
    expect((world.controller.state as HomeReading).weather, isNull);

    world.weather.answer = (_) async => clearDay;
    await world.controller.resume();

    expect((world.controller.state as HomeReading).weather, clearDay);
  });

  test('voltar durante uma carga não começa outra', () async {
    final world = await World.create();
    final slow = Completer<List<Station>>();
    world.air.answer = () => slow.future;
    final first = world.controller.start();
    await world.controller.resume();
    expect(world.air.calls, 1);

    slow.complete([pinheiros()]);
    await first;
    expect(world.controller.state, isA<HomeReading>());
  });
}
