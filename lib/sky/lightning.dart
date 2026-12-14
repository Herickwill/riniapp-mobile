import 'dart:math';
import 'dart:ui';

/// Sobe em um décimo de segundo e some devagar, sem piscar.
double flashAt(double age) => switch (age) {
  < 0 || > .9 => 0,
  < .1 => age / .1,
  _ => exp(-5 * (age - .1)),
};

class Bolt {
  Bolt(Random random, double end) {
    var point = Offset(70 + random.nextDouble() * 220, 92);
    trunk.add(point);
    while (point.dy < end) {
      point += Offset(
        (random.nextDouble() - .5) * 38,
        13 + random.nextDouble() * 19,
      );
      trunk.add(point);
      if (random.nextDouble() < .22) {
        final side = random.nextBool() ? 1 : -1;
        var tip = point;
        branches.add([
          tip,
          for (var i = 0; i < 4; i++)
            tip += Offset(
              side * (6 + random.nextDouble() * 14),
              8 + random.nextDouble() * 13,
            ),
        ]);
      }
    }
  }

  final List<Offset> trunk = [];
  final List<List<Offset>> branches = [];

  void paint(Canvas canvas, double opacity) {
    void stroke(List<Offset> points, double width, double alpha) {
      canvas.drawPath(
        Path()..addPolygon(points, false),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = Color.fromRGBO(240, 246, 255, alpha * opacity),
      );
    }

    stroke(trunk, 9, .13);
    stroke(trunk, 4.5, .28);
    stroke(trunk, 1.9, 1);
    for (final branch in branches) {
      stroke(branch, 1, .75);
    }
  }
}
