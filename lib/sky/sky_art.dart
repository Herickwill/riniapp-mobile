import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import '../domain/weather.dart';
import 'cloud.dart';
import 'lightning.dart';
import 'sky_palette.dart';
import 'skyline.dart';

/// Largura do desenho. A altura acompanha a proporção da caixa.
const _width = 360.0;

/// Uma cena do céu. Nuvens, astro e cidade viram imagens uma única vez, e
/// [paint] só depende do tamanho e do instante.
class SkyArt {
  SkyArt({
    required this.condition,
    required this.isDay,
    required this.width,
    required this.pixelRatio,
  }) : _palette = SkyPalette.of(condition, isDay: isDay) {
    _city = _sprite(skylineSize, (canvas) {
      _blinking = paintSkyline(
        canvas,
        _palette,
        isDay: isDay,
        windowOpacity: _windowOpacity,
      );
    });
    final random = Random(11);
    final count = switch (condition) {
      SkyCondition.clear => isDay ? 5 : 3,
      SkyCondition.cloudy || SkyCondition.rain => 10,
      SkyCondition.storm => 12,
    };
    for (var i = 0; i < count; i++) {
      final depth = i / count;
      final cloudWidth = _overcast
          ? 170 + 150 * random.nextDouble()
          : 84 + 92 * random.nextDouble();
      final size = Size(cloudWidth, cloudWidth * (_overcast ? .5 : .48));
      _clouds.add((
        sprite: _sprite(size, (c) => paintCloud(c, size, random, _palette)),
        start: (i * .618 % 1) * (_width + cloudWidth),
        top: _overcast
            ? -34 + (i % 4) * 34 + random.nextDouble() * 22
            : const [96.0, 172.0, 302.0, 360.0, 454.0][i] +
                  random.nextDouble() * 24,
        speed: (_overcast ? 5 : 4) + 9 * depth + 2 * random.nextDouble(),
        opacity: _overcast ? .78 + .22 * depth : (isDay ? .95 : .62),
      ));
    }
  }

  final SkyCondition condition;
  final bool isDay;
  final double width;
  final double pixelRatio;

  final SkyPalette _palette;
  final List<_Cloud> _clouds = [];
  late final _Sprite _city;
  late final List<CityWindow> _blinking;

  late final _Sprite? _disc = _overcast
      ? null
      : _sprite(
          const Size.square(2 * _discBox),
          isDay ? _paintSunDisc : _paintMoonDisc,
        );

  late final List<_Star> _stars = _buildStars();
  late final List<_RainLayer> _rain = _buildRain();

  bool get _overcast => condition != SkyCondition.clear;

  double get _windowOpacity => switch (condition) {
    _ when !isDay => .85,
    SkyCondition.rain || SkyCondition.storm => .5,
    _ => 0,
  };

  void dispose() {
    for (final cloud in _clouds) {
      cloud.sprite.image.dispose();
    }
    _city.image.dispose();
    _disc?.image.dispose();
  }

  /// Pinta a cena como ela é [t] segundos depois do início. No instante zero
  /// nunca há raio nem estrela cadente.
  void paint(Canvas canvas, Size size, double t) {
    final scale = size.width / _width;
    final height = size.height / scale;
    final box = Offset.zero & Size(_width, height);
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..scale(scale);

    canvas.drawRect(
      box,
      Paint()
        ..shader = Gradient.linear(
          Offset.zero,
          Offset(0, height),
          _palette.sky,
          const [0, .5, 1],
        ),
    );
    _paintStars(canvas, height, t);
    if (!_overcast && !isDay) _paintShootingStar(canvas, t);

    final strike = condition == SkyCondition.storm
        ? _occurrence(t, every: 7)
        : null;
    final flash = strike == null ? 0.0 : flashAt(strike.age);
    if (flash > 0) {
      canvas.drawRect(
        box,
        Paint()..color = Color.fromRGBO(205, 222, 255, .2 * flash),
      );
    }

    final lightCenter = Offset(276, height * .286);
    if (condition == SkyCondition.cloudy) {
      _paintVeiledLight(canvas, lightCenter.translate(0, -20));
    }
    if (_disc case final disc?) {
      _paintLight(canvas, lightCenter, t);
      disc.paint(
        canvas,
        lightCenter - const Offset(_discBox, _discBox),
        opacity: 1,
      );
    }

    final bolt = flash > 0 ? Bolt(strike!.random, height - 60) : null;
    bolt?.paint(canvas, min(1, flash * 1.3));

    for (final cloud in _clouds) {
      final width = cloud.sprite.size.width;
      cloud.sprite.paint(
        canvas,
        Offset(
          (cloud.start + cloud.speed * t) % (_width + width) - width,
          (_overcast ? cloud.top : cloud.top * height / 524) +
              sin(t * .25 + cloud.speed) * 2.2,
        ),
        opacity: cloud.opacity,
      );
    }
    if (bolt != null) {
      _paintGlow(
        canvas,
        Offset(bolt.trunk.first.dx, 80),
        210,
        Color.fromRGBO(225, 235, 255, .5 * flash),
      );
    }

    final cityTop = height - skylineSize.height;
    _city.paint(canvas, Offset(0, cityTop), opacity: 1);
    for (final window in _blinking) {
      final lit = sin(t * .7 + window.seed * 2 * pi) > 0;
      canvas.drawRect(
        window.rect.translate(0, cityTop),
        Paint()
          ..color = window.color.withValues(
            alpha: _windowOpacity * (lit ? 1 : .45),
          ),
      );
    }

    _paintRain(canvas, height, t);
    canvas.restore();
  }

  _Sprite _sprite(Size size, void Function(Canvas) draw) {
    final scale = width / _width * pixelRatio;
    final recorder = PictureRecorder();
    draw(Canvas(recorder)..scale(scale));
    final picture = recorder.endRecording();
    final image = picture.toImageSync(
      (size.width * scale).ceil(),
      (size.height * scale).ceil(),
    );
    picture.dispose();
    return _Sprite(image, Size(image.width / scale, image.height / scale));
  }

  List<_Star> _buildStars() {
    if (isDay) return const [];
    final random = Random(21);
    final count = switch (condition) {
      SkyCondition.clear => 120,
      SkyCondition.cloudy => 22,
      SkyCondition.rain || SkyCondition.storm => 0,
    };
    return [
      for (var i = 0; i < count; i++)
        (
          x: random.nextDouble() * _width,
          y: random.nextDouble() * .82,
          radius: .45 + 1.25 * pow(random.nextDouble(), 3),
          phase: random.nextDouble() * 2 * pi,
          speed: .6 + 1.8 * random.nextDouble(),
          sparkles: random.nextDouble() > .93,
        ),
    ];
  }

  void _paintStars(Canvas canvas, double height, double t) {
    for (final star in _stars) {
      final glow = .35 + .65 * (.5 + .5 * sin(t * star.speed + star.phase));
      final center = Offset(star.x, star.y * height);
      canvas.drawCircle(
        center,
        star.radius,
        Paint()..color = Color.fromRGBO(255, 255, 255, glow),
      );
      if (!star.sparkles) continue;
      final arm = 3 + 4 * glow;
      final paint = Paint()
        ..color = Color.fromRGBO(255, 255, 255, .75 * glow)
        ..strokeWidth = .7;
      canvas
        ..drawLine(center.translate(-arm, 0), center.translate(arm, 0), paint)
        ..drawLine(center.translate(0, -arm), center.translate(0, arm), paint);
    }
  }

  List<_RainLayer> _buildRain() {
    final random = Random(5);
    final count = switch (condition) {
      SkyCondition.clear || SkyCondition.cloudy => 0,
      SkyCondition.rain => 170,
      SkyCondition.storm => 280,
    };
    if (count == 0) return const [];
    return [
      for (final depth in const [.1, .35, .6, .9])
        (
          depth: depth,
          drops: [
            for (var i = 0; i < count ~/ 4; i++)
              (x: random.nextDouble(), phase: random.nextDouble()),
          ],
        ),
    ];
  }

  void _paintRain(Canvas canvas, double height, double t) {
    const top = 60.0;
    const splashSeconds = .28;
    final slant = condition == SkyCondition.storm ? .24 : .13;
    for (final (:depth, :drops) in _rain) {
      final length = 9 + 17 * depth;
      final speed = 420 + 430 * depth;
      final fallSeconds = (height - top) / speed;
      final cycleSeconds = fallSeconds + splashSeconds;
      final lines = Float32List(drops.length * 4);
      var used = 0;
      for (final drop in drops) {
        final cycles = t / cycleSeconds + drop.phase;
        final cycle = cycles.floor();
        final age = (cycles - cycle) * cycleSeconds;
        final reach = slant * height;
        final landing = (drop.x + cycle * .618) % 1 * (_width + reach) - reach;
        if (age < fallSeconds) {
          final y = top + speed * age;
          final x = landing + (height - y) * slant;
          lines[used++] = x;
          lines[used++] = y;
          lines[used++] = x + length * slant;
          lines[used++] = y - length;
        } else if (depth > .8) {
          final spread = (age - fallSeconds) / splashSeconds;
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(landing, height - 3),
              width: 4 + 12 * spread,
              height: 1.6 + 3.2 * spread,
            ),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = .9
              ..color = Color.fromRGBO(224, 238, 250, .5 * (1 - spread)),
          );
        }
      }
      canvas.drawRawPoints(
        PointMode.lines,
        Float32List.sublistView(lines, 0, used),
        Paint()
          ..color = Color.fromRGBO(214, 232, 248, .2 + .42 * depth)
          ..strokeWidth = .7 + 1.1 * depth
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _paintLight(Canvas canvas, Offset center, double t) {
    canvas
      ..save()
      ..translate(center.dx, center.dy);
    final glowRadius = 150 * (1 + .045 * sin(t * .9));
    canvas.drawCircle(
      Offset.zero,
      glowRadius,
      Paint()
        ..shader = Gradient.radial(
          Offset.zero,
          glowRadius,
          isDay
              ? const [
                  Color(0xF2FFF1B0),
                  Color(0x5CFFF0B4),
                  Color(0x1CFFF8DA),
                  Color(0x00FFFFFF),
                ]
              : const [
                  Color(0x5CCDE0FF),
                  Color(0x1FB4CEFA),
                  Color(0x0AB4CEFA),
                  Color(0x00B4CEFA),
                ],
          const [.17, .5, .77, 1],
        ),
    );
    if (isDay) {
      _paintRays(canvas, t, t * .05, 1.85, .15, const Color(0xBFFFE582));
      _paintRays(canvas, t + 1, t * -.035, 2.15, .1, const Color(0x80FFF7CD));
    }
    canvas.restore();
  }

  void _paintRays(
    Canvas canvas,
    double t,
    double turn,
    double reach,
    double halfWidth,
    Color color,
  ) {
    const base = _sunRadius * 1.1;
    final rays = Path();
    for (var i = 0; i < 12; i++) {
      final angle = turn + i * pi / 6;
      final tip = _sunRadius * (reach + .16 * sin(t * 1.3 + i * 1.7));
      final out = Offset.fromDirection(angle);
      final side = Offset(-out.dy, out.dx) * (_sunRadius * halfWidth);
      rays.addPolygon([out * base - side, out * base + side, out * tip], true);
    }
    canvas.drawPath(
      rays,
      Paint()
        ..shader = Gradient.radial(
          Offset.zero,
          _sunRadius * (reach + .16),
          [color, color.withValues(alpha: 0)],
          [1.1 / (reach + .16), 1],
        ),
    );
  }

  void _paintVeiledLight(Canvas canvas, Offset center) => _paintGlow(
    canvas,
    center,
    120,
    isDay ? const Color(0xD9FFFAE1) : const Color(0x4DE1EBFA),
  );
}

const _sunRadius = 36.0;
const _moonRadius = 31.0;
const _discBox = 38.0;

typedef _Cloud = ({
  _Sprite sprite,
  double start,
  double top,
  double speed,
  double opacity,
});

typedef _Star = ({
  double x,
  double y,
  double radius,
  double phase,
  double speed,
  bool sparkles,
});

typedef _RainLayer = ({double depth, List<({double x, double phase})> drops});

class _Sprite {
  _Sprite(this.image, this.size);

  final Image image;
  final Size size;

  void paint(Canvas canvas, Offset at, {required double opacity}) {
    canvas.drawImageRect(
      image,
      Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
      at & size,
      Paint()
        ..color = Color.fromRGBO(0, 0, 0, opacity)
        ..filterQuality = FilterQuality.low,
    );
  }
}

/// Sorteia um acontecimento por janela de [every] segundos, sempre entre o
/// primeiro e o terceiro segundo dela. Dois seguidos ficam a pelo menos
/// `every - 2` segundos um do outro.
({double age, Random random}) _occurrence(double t, {required double every}) {
  final slot = (t / every).floor();
  final random = Random(slot);
  final start = slot * every + 1 + 2 * random.nextDouble();
  return (age: t - start, random: random);
}

void _paintShootingStar(Canvas canvas, double t) {
  final (:age, :random) = _occurrence(t, every: 9);
  final progress = age / .9;
  if (progress < 0 || progress > 1) return;
  final head = Offset(
    40 + random.nextDouble() * 180 + progress * 150,
    50 + random.nextDouble() * 120 + progress * 64,
  );
  final tail = head - const Offset(58, 25);
  canvas.drawLine(
    head,
    tail,
    Paint()
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..shader = Gradient.linear(head, tail, [
        Color.fromRGBO(255, 255, 255, .9 * (1 - progress)),
        const Color(0x00FFFFFF),
      ]),
  );
}

void _paintGlow(Canvas canvas, Offset center, double radius, Color color) {
  canvas.drawCircle(
    center,
    radius,
    Paint()
      ..shader = Gradient.radial(center, radius, [
        color,
        color.withValues(alpha: 0),
      ]),
  );
}

void _paintSunDisc(Canvas canvas) => _paintDisc(
  canvas,
  _sunRadius,
  const Color(0xFFFFF6C9),
  const Color(0xFFFFD25A),
);

void _paintMoonDisc(Canvas canvas) {
  _paintDisc(
    canvas,
    _moonRadius,
    const Color(0xFFFDFBF0),
    const Color(0xFFD8DBE0),
  );
  const center = Offset(_discBox, _discBox);
  final disc = Path()
    ..addOval(Rect.fromCircle(center: center, radius: _moonRadius));
  canvas.clipPath(disc);
  for (final (x, y, radius) in const [
    (-.55, -.42, .2),
    (.58, -.5, .14),
    (.62, .45, .22),
    (-.6, .5, .15),
    (.08, .76, .13),
    (.1, -.8, .1),
  ]) {
    canvas.drawCircle(
      center + Offset(x, y) * _moonRadius,
      radius * _moonRadius,
      Paint()..color = const Color(0x2B7887A5),
    );
  }
  final lit = Path()
    ..addOval(
      Rect.fromCircle(
        center: center - const Offset(.28, .16) * _moonRadius,
        radius: _moonRadius * 1.02,
      ),
    );
  canvas.drawPath(
    Path.combine(PathOperation.difference, disc, lit),
    Paint()..color = const Color(0x3D1E3460),
  );
}

void _paintDisc(Canvas canvas, double radius, Color light, Color edge) {
  const center = Offset(_discBox, _discBox);
  canvas.drawCircle(
    center,
    radius,
    Paint()
      ..shader = Gradient.radial(
        center - Offset(radius * .35, radius * .4),
        radius * 1.5,
        [light, edge],
      ),
  );
}
