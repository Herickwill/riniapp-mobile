import 'dart:math';
import 'dart:ui';

import 'sky_palette.dart';

/// Nuvem chapada de três tons, com a base reta.
void paintCloud(Canvas canvas, Size size, Random random, SkyPalette palette) {
  final Size(:width, :height) = size;
  final count = 5 + random.nextInt(3);
  final baseline = height * .82;
  final raw = [
    for (var i = 0; i < count; i++)
      () {
        final t = i / (count - 1);
        final swell = sin(pi * (.12 + .76 * t));
        final radius =
            height * (.2 + .27 * swell * (.75 + .4 * random.nextDouble()));
        return (
          x: width * (.13 + .74 * t),
          rise: radius + swell * height * .12 * random.nextDouble(),
          radius: radius,
        );
      }(),
  ];
  final fit = height * .79 / raw.map((l) => l.rise + l.radius).reduce(max);
  final lobes = [
    for (final lobe in raw)
      Rect.fromCircle(
        center: Offset(lobe.x, baseline - lobe.rise * fit),
        radius: lobe.radius * fit,
      ),
  ];

  final body = Path()
    ..addRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(width * .06, height * .56, width * .88, height * .27),
        Radius.circular(height * .135),
      ),
    );
  final light = Path();
  for (final lobe in lobes) {
    body.addOval(lobe);
    final radius = lobe.width / 2;
    light.addOval(
      Rect.fromCircle(
        center: lobe.center - Offset(radius * .16, radius * .2),
        radius: radius * .74,
      ),
    );
  }

  canvas.drawPath(body, Paint()..color = palette.cloudShade);
  canvas.drawPath(
    body.shift(Offset(-width * .012, -height * .085)),
    Paint()
      ..color = palette.cloudBase
      ..blendMode = BlendMode.srcATop,
  );
  canvas.drawPath(
    light,
    Paint()
      ..color = palette.cloudLight
      ..blendMode = BlendMode.srcATop,
  );
}
