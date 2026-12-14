import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riniapp/domain/location.dart';
import 'package:riniapp/domain/weather.dart';
import 'package:riniapp/main.dart';

import 'fakes.dart';

Future<void> _open(
  WidgetTester tester,
  World world, {
  Size size = const Size(360, 780),
  double textScale = 1,
  bool load = true,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1
    ..padding = const FakeViewPadding(top: 28, bottom: 20)
    ..viewPadding = const FakeViewPadding(top: 28, bottom: 20);
  tester.platformDispatcher
    ..textScaleFactorTestValue = textScale
    ..accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  if (load) await world.controller.start();
  await tester.pumpWidget(RiniApp(controller: world.controller));
  await tester.pumpAndSettle();
}

Future<void> _expectGolden(String name) =>
    expectLater(find.byType(RiniApp), matchesGoldenFile('goldens/$name.png'));

const _clearNight = Weather(
  condition: SkyCondition.clear,
  isDay: false,
  temperatureC: 18,
  humidityPercent: 42,
);

const _stormDay = Weather(
  condition: SkyCondition.storm,
  isDay: true,
  temperatureC: 19,
  humidityPercent: 88,
);

void main() {
  group('imagens de referência', () {
    testWidgets('dia limpo, ar moderado', (tester) async {
      await _open(tester, await World.create());
      await _expectGolden('dia_moderada');
    });

    testWidgets('noite limpa, ar bom', (tester) async {
      final world = await World.create()
        ..now = evening;
      world.weather.answer = (_) async => _clearNight;
      world.air.answer = () async => [
        station(
          'Pinheiros',
          point: pinheiros().point,
          index: 28,
          measuredAt: DateTime.utc(2026, 12, 13, 23),
          healthMessage: null,
        ),
      ];
      await _open(tester, world);
      await _expectGolden('noite_boa');
    });

    testWidgets('tempestade de dia, ar ruim', (tester) async {
      final world = await World.create();
      world.weather.answer = (_) async => _stormDay;
      world.air.answer = () async => [pinheiros(index: 118)];
      await _open(tester, world);
      await _expectGolden('tempestade_ruim');
    });

    testWidgets('medição salva', (tester) async {
      final world = await World.create(
        saved: [pinheiros(measuredAt: DateTime.utc(2026, 12, 12, 23))],
      );
      world.air.answer = offline;
      world.weather.answer = offline;
      await _open(tester, world);
      await _expectGolden('medicao_salva');
    });

    testWidgets('erro sem nada salvo', (tester) async {
      final world = await World.create();
      world.air.answer = offline;
      await _open(tester, world);
      await _expectGolden('erro');
    });

    testWidgets('lista de estações', (tester) async {
      await _open(tester, await World.create());
      await tester.tap(find.text('Pinheiros'));
      await tester.pumpAndSettle();
      await _expectGolden('lista');
    });

    testWidgets('fora do estado', (tester) async {
      final world = await World.create();
      world.location.result = const LocationFound(rioDeJaneiro);
      await _open(tester, world);
      await _expectGolden('fora_do_estado');
    });

    testWidgets('texto 1,5 vez maior', (tester) async {
      await _open(tester, await World.create(), textScale: 1.5);
      await _expectGolden('texto_grande');
    });

    testWidgets('carregando', (tester) async {
      await _open(tester, await World.create(), load: false);
      await _expectGolden('carregando');
    });

    testWidgets('estação sem medição', (tester) async {
      await _open(tester, await World.create(chosen: tatuiSemIndice.name));
      await _expectGolden('sem_medicao');
    });

    testWidgets('detalhe do poluente', (tester) async {
      await _open(tester, await World.create());
      await tester.tap(find.text('Ozônio'));
      await tester.pumpAndSettle();
      await _expectGolden('poluente');
    });
  });

  testWidgets('a pessoa busca e escolhe uma estação', (tester) async {
    final world = await World.create();
    world.location.result = const LocationUnavailable(LocationProblem.denied);
    await _open(tester, world);

    await tester.tap(find.text('Escolher estação'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'SANTOS');
    await tester.pumpAndSettle();
    expect(find.text('Pinheiros'), findsNothing);
    await tester.tap(find.text('Santos-Ponta da Praia'));
    await tester.pumpAndSettle();

    expect(find.text('Santos-Ponta da Praia'), findsOneWidget);
    expect(find.text('Medição das 14h'), findsOneWidget);
  });

  testWidgets('a lista volta para a localização', (tester) async {
    final world = await World.create(chosen: santos.name);
    await _open(tester, world);

    await tester.tap(find.text(santos.name));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Usar minha localização'));
    await tester.pumpAndSettle();

    expect(find.text('Estação a 1,2 km, medição das 14h'), findsOneWidget);
  });

  testWidgets('estação sem medição leva à mais próxima', (tester) async {
    await _open(tester, await World.create(chosen: tatuiSemIndice.name));

    await tester.tap(find.text('Ver Pinheiros'));
    await tester.pumpAndSettle();

    expect(find.text('46'), findsWidgets);
    expect(find.text('Moderada'), findsOneWidget);
  });

  testWidgets('sem clima, esconde temperatura e umidade', (tester) async {
    final world = await World.create();
    world.weather.answer = offline;
    await _open(tester, world);

    expect(find.text('Moderada'), findsOneWidget);
    expect(find.textContaining('°C'), findsNothing);
    expect(find.textContaining('Umidade'), findsNothing);
  });

  testWidgets('puxar para baixo atualiza', (tester) async {
    final world = await World.create();
    await _open(tester, world);
    world.air.answer = () async => [pinheiros(index: 90)];

    await tester.fling(find.text('Moderada'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    expect(find.text('Ruim'), findsOneWidget);
  });

  testWidgets('voltar para o app depois de 10 minutos atualiza', (
    tester,
  ) async {
    final world = await World.create();
    await _open(tester, world);
    world.air.answer = () async => [pinheiros(index: 90)];
    world.now = afternoon.add(const Duration(minutes: 11));

    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();

    expect(find.text('Ruim'), findsOneWidget);
  });

  testWidgets('o leitor de tela ouve índice, nível e poluentes', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _open(tester, await World.create());

    expect(
      find.bySemanticsLabel('Índice da qualidade do ar 46, Moderada'),
      findsOneWidget,
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Ozônio, índice 31, Boa')),
      isSemantics(isButton: true, hasTapAction: true),
    );
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    semantics.dispose();
  });

  testWidgets('os ícones do sistema acompanham o céu', (tester) async {
    final world = await World.create();
    await _open(tester, world);
    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.dark);

    world.weather.answer = (_) async => _clearNight;
    await world.controller.refresh();
    await tester.pumpAndSettle();
    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.light);
  });

  for (final width in [320.0, 360.0, 430.0]) {
    for (final textScale in [1.0, 1.5]) {
      testWidgets('cabe em $width de largura com texto $textScale', (
        tester,
      ) async {
        final size = Size(width, 640);
        final long = station(
          'Av.Salim F.Maluf-Pte Tatuapé',
          index: 128,
          measuredAt: DateTime.utc(2026, 12, 2, 23),
        );
        for (final world in [
          await World.create(saved: [long])
            ..air.answer = offline,
          await World.create(saved: [tatuiSemIndice, long], chosen: 'Tatuí')
            ..air.answer = offline,
          await World.create()
            ..air.answer = offline,
          await World.create()
            ..location.result = const LocationUnavailable(
              LocationProblem.deniedForever,
            ),
        ]) {
          await _open(tester, world, size: size, textScale: textScale);
          expect(tester.takeException(), isNull);
        }
      });
    }
  }
}
