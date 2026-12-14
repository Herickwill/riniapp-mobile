import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riniapp/domain/weather.dart';
import 'package:riniapp/sky/animated_sky.dart';

const _conditionNames = {
  SkyCondition.clear: 'limpo',
  SkyCondition.cloudy: 'nublado',
  SkyCondition.rain: 'chuva',
  SkyCondition.storm: 'tempestade',
};

Future<void> _pumpSky(
  WidgetTester tester,
  SkyCondition condition, {
  required bool isDay,
  bool disableAnimations = false,
}) async {
  tester.view
    ..physicalSize = const Size(360, 560)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(disableAnimations: disableAnimations),
      child: AnimatedSky(condition: condition, isDay: isDay),
    ),
  );
}

Future<Uint8List> _pixels(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byType(RepaintBoundary),
  );
  return (await tester.runAsync(() async {
    final image = await boundary.toImage();
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    image.dispose();
    return data!.buffer.asUint8List();
  }))!;
}

/// Maior diferença entre canais de cor. Misturar imagens arredonda, então duas
/// cenas iguais podem diferir em um nível.
int _largestGap(Uint8List a, Uint8List b) =>
    [for (var i = 0; i < a.length; i++) (a[i] - b[i]).abs()].reduce(max);

void main() {
  Future<void> expectGolden(
    WidgetTester tester,
    SkyCondition condition,
    bool isDay,
    Duration instant, [
    String suffix = '',
  ]) async {
    await _pumpSky(tester, condition, isDay: isDay);
    await tester.pump(instant);
    final name = '${_conditionNames[condition]}_${isDay ? 'dia' : 'noite'}';
    await expectLater(
      find.byType(AnimatedSky),
      matchesGoldenFile('goldens/$name$suffix.png'),
    );
  }

  for (final condition in SkyCondition.values) {
    for (final isDay in [true, false]) {
      testWidgets(
        'desenha ${_conditionNames[condition]} de ${isDay ? 'dia' : 'noite'}',
        (tester) => expectGolden(
          tester,
          condition,
          isDay,
          // Pega a estrela cadente no céu limpo e a tempestade sem raio.
          Duration(seconds: condition == SkyCondition.clear ? 3 : 5),
        ),
      );
    }
  }

  testWidgets(
    'desenha o raio na tempestade',
    (tester) => expectGolden(
      tester,
      SkyCondition.storm,
      false,
      const Duration(milliseconds: 2800),
      '_raio',
    ),
  );

  testWidgets('se mexe com o tempo', (tester) async {
    await _pumpSky(tester, SkyCondition.clear, isDay: true);
    await tester.pump(const Duration(seconds: 1));
    final before = await _pixels(tester);
    await tester.pump(const Duration(seconds: 1));

    expect(await _pixels(tester), isNot(equals(before)));
  });

  testWidgets('troca de cena aos poucos, em 700 ms', (tester) async {
    await _pumpSky(tester, SkyCondition.clear, isDay: true);
    await tester.pump(const Duration(milliseconds: 1700));
    final clearDay = await _pixels(tester);
    await tester.pumpWidget(const SizedBox());

    await _pumpSky(tester, SkyCondition.cloudy, isDay: false);
    await tester.pump(const Duration(seconds: 1));
    final cloudyNight = await _pixels(tester);

    await _pumpSky(tester, SkyCondition.clear, isDay: true);
    expect(_largestGap(await _pixels(tester), cloudyNight), lessThan(3));

    await tester.pump(const Duration(milliseconds: 350));
    final halfway = await _pixels(tester);
    expect(_largestGap(halfway, cloudyNight), greaterThan(40));
    expect(_largestGap(halfway, clearDay), greaterThan(40));

    await tester.pump(const Duration(milliseconds: 350));
    expect(_largestGap(await _pixels(tester), clearDay), lessThan(3));
  });

  testWidgets('fica parado quando o sistema desativa animações', (
    tester,
  ) async {
    await _pumpSky(
      tester,
      SkyCondition.storm,
      isDay: true,
      disableAnimations: true,
    );
    expect(tester.binding.hasScheduledFrame, isFalse);

    await _pumpSky(
      tester,
      SkyCondition.clear,
      isDay: false,
      disableAnimations: true,
    );
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
