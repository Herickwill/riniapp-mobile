import 'dart:math';
import 'dart:ui';

import 'sky_palette.dart';

const skylineSize = Size(360, 230);

typedef CityWindow = ({Rect rect, Color color, double seed});

/// Desenha São Paulo em [skylineSize], com o chão na borda de baixo, e devolve
/// as poucas janelas que piscam. As outras já ficam no desenho.
List<CityWindow> paintSkyline(
  Canvas canvas,
  SkyPalette palette, {
  required bool isDay,
  required double windowOpacity,
}) {
  const base = 230.0;
  final random = Random(8);
  final hill = Paint()..color = palette.hill;
  final city = Paint()..color = palette.city;
  final steady = <CityWindow>[];
  final blinking = <CityWindow>[];

  canvas.drawPath(
    Path()
      ..moveTo(0, base)
      ..lineTo(0, 128)
      ..cubicTo(40, 118, 64, 84, 96, 82)
      ..cubicTo(128, 82, 150, 122, 196, 124)
      ..cubicTo(250, 126, 290, 104, 360, 112)
      ..lineTo(360, base),
    hill,
  );
  for (final (x, top) in const [(90.0, 50.0), (100.0, 58.0)]) {
    canvas.drawRect(Rect.fromLTRB(x, top, x + 1.6, 86), hill);
  }

  final distant = Path();
  for (var x = 0.0; x < 360;) {
    final width = 13 + random.nextDouble() * 17;
    final height = 48 + random.nextDouble() * 56;
    distant.addRect(Rect.fromLTWH(x, base - height, width + .5, height));
    x += width;
  }
  canvas.drawPath(
    distant,
    Paint()..color = palette.city.withValues(alpha: .55),
  );

  void building(double x, double width, double height, {bool windows = true}) {
    final top = base - height;
    canvas.drawRect(Rect.fromLTWH(x, top, width, height), city);
    if (!windows || windowOpacity == 0) return;
    for (var wx = x + 4; wx < x + width - 4; wx += 6) {
      for (var wy = top + 7; wy < base - 8; wy += 8) {
        if (random.nextDouble() > .48) continue;
        final blinks = random.nextDouble() < .1;
        (blinks ? blinking : steady).add((
          rect: Rect.fromLTWH(wx, wy, 2.4, 3.4),
          color: random.nextBool()
              ? const Color(0xFFFFD98A)
              : const Color(0xFFFFEABF),
          seed: random.nextDouble(),
        ));
      }
    }
  }

  building(0, 26, 84);
  building(26, 20, 58);

  // Altino Arantes.
  building(50, 44, 104);
  building(55, 34, 126, windows: false);
  building(60, 24, 142, windows: false);
  building(66, 12, 152, windows: false);
  canvas.drawRect(const Rect.fromLTWH(71.2, 56, 1.8, 24), city);
  canvas.drawPath(
    Path()
      ..moveTo(73, 56)
      ..lineTo(83, 59.5)
      ..lineTo(73, 63),
    city,
  );

  building(96, 20, 66);

  // Copan.
  canvas.drawPath(
    Path()
      ..moveTo(118, base)
      ..lineTo(118, 146)
      ..cubicTo(134, 138, 146, 154, 162, 147)
      ..cubicTo(174, 142, 180, 143, 186, 147)
      ..lineTo(186, base),
    city,
  );
  final brises = Path();
  for (var y = 154.0; y < 226; y += 8) {
    brises
      ..moveTo(118, y)
      ..cubicTo(134, y - 8, 146, y + 8, 162, y + 1)
      ..cubicTo(174, y - 4, 180, y - 3, 186, y + 1);
  }
  canvas.drawPath(
    brises,
    Paint()
      ..color = palette.hill.withValues(alpha: .75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3,
  );

  building(188, 17, 50);

  // MASP.
  final pillar = Paint()
    ..color = isDay ? const Color(0xFFB8473F) : const Color(0xFF7D2F33);
  canvas.drawRect(const Rect.fromLTWH(209, 178, 5, 52), pillar);
  canvas.drawRect(const Rect.fromLTWH(255, 178, 5, 52), pillar);
  canvas.drawRect(const Rect.fromLTWH(206, 183, 57, 21), city);
  canvas.drawRect(
    const Rect.fromLTWH(210, 187, 49, 6),
    Paint()..color = palette.hill.withValues(alpha: .8),
  );
  canvas.drawRect(const Rect.fromLTWH(204, 219, 61, 11), city);

  building(268, 16, 70);

  // Ponte Estaiada.
  final tower = Paint()
    ..color = palette.city
    ..strokeWidth = 5;
  canvas.drawLine(const Offset(304, base), const Offset(331, 92), tower);
  canvas.drawLine(const Offset(340, base), const Offset(313, 92), tower);
  final cable = Paint()
    ..color = palette.city
    ..strokeWidth = .8;
  for (var i = 0; i < 9; i++) {
    final y = 96.0 + i * 8;
    canvas.drawLine(Offset(313 + i * 1.3, y), Offset(284 + i * 3, 215), cable);
    canvas.drawLine(Offset(331 - i * 1.3, y), Offset(360 - i * 2, 215), cable);
  }
  canvas.drawRect(const Rect.fromLTWH(282, 213, 78, 5), city);

  for (final window in steady) {
    canvas.drawRect(
      window.rect,
      Paint()..color = window.color.withValues(alpha: windowOpacity),
    );
  }
  return blinking;
}
