import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../domain/weather.dart';
import 'sky_art.dart';

/// Céu animado sobre a silhueta de São Paulo. Ocupa toda a caixa que recebe,
/// com a cidade na borda de baixo. As cores do que vai por cima estão em
/// `SkyPalette.of`.
class AnimatedSky extends StatefulWidget {
  const AnimatedSky({super.key, required this.condition, required this.isDay});

  final SkyCondition condition;
  final bool isDay;

  @override
  State<AnimatedSky> createState() => _AnimatedSkyState();
}

class _AnimatedSkyState extends State<AnimatedSky>
    with SingleTickerProviderStateMixin {
  static const _fadeSeconds = .7;

  final _seconds = ValueNotifier(0.0);
  late final Ticker _ticker = createTicker(_tick);
  SkyArt? _art;
  ui.Image? _outgoing;
  double _fadeStart = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!MediaQuery.disableAnimationsOf(context)) {
      if (!_ticker.isActive) _ticker.start();
    } else {
      _ticker.stop();
      _seconds.value = 0;
      _dropOutgoing();
    }
  }

  void _tick(Duration elapsed) {
    _seconds.value = elapsed.inMicroseconds / Duration.microsecondsPerSecond;
    if (_outgoing != null && _seconds.value >= _fadeStart + _fadeSeconds) {
      setState(_dropOutgoing);
    }
  }

  void _dropOutgoing() {
    _outgoing?.dispose();
    _outgoing = null;
  }

  SkyArt _artFor(Size size, double pixelRatio) {
    final AnimatedSky(:condition, :isDay) = widget;
    final current = _art;
    final sameScene =
        current?.condition == condition && current?.isDay == isDay;
    if (current != null &&
        sameScene &&
        current.width == size.width &&
        current.pixelRatio == pixelRatio) {
      return current;
    }
    if (current != null && !sameScene && _ticker.isActive) {
      final recorder = ui.PictureRecorder();
      _painter(current).paint(Canvas(recorder)..scale(pixelRatio), size);
      final picture = recorder.endRecording();
      final snapshot = picture.toImageSync(
        (size.width * pixelRatio).ceil(),
        (size.height * pixelRatio).ceil(),
      );
      picture.dispose();
      _dropOutgoing();
      _outgoing = snapshot;
      _fadeStart = _seconds.value;
    }
    current?.dispose();
    return _art = SkyArt(
      condition: condition,
      isDay: isDay,
      width: size.width,
      pixelRatio: pixelRatio,
    );
  }

  _SkyPainter _painter(SkyArt art) => _SkyPainter(
    art: art,
    seconds: _seconds,
    outgoing: _outgoing,
    fadeStart: _fadeStart,
  );

  @override
  void dispose() {
    _ticker.dispose();
    _seconds.dispose();
    _art?.dispose();
    _dropOutgoing();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    return RepaintBoundary(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          // O Android pode entregar o primeiro quadro com a tela ainda em 0x0.
          if (size.isEmpty) return const SizedBox.expand();
          return CustomPaint(
            size: size,
            painter: _painter(_artFor(size, pixelRatio)),
          );
        },
      ),
    );
  }
}

class _SkyPainter extends CustomPainter {
  _SkyPainter({
    required this.art,
    required this.seconds,
    required this.outgoing,
    required this.fadeStart,
  }) : super(repaint: seconds);

  final SkyArt art;
  final ValueNotifier<double> seconds;
  final ui.Image? outgoing;
  final double fadeStart;

  @override
  void paint(Canvas canvas, Size size) {
    art.paint(canvas, size, seconds.value);
    final image = outgoing;
    if (image == null) return;
    final progress =
        (seconds.value - fadeStart) / _AnimatedSkyState._fadeSeconds;
    paintImage(
      canvas: canvas,
      rect: Offset.zero & size,
      image: image,
      fit: BoxFit.fill,
      opacity: (1 - progress).clamp(0, 1),
    );
  }

  @override
  bool shouldRepaint(_SkyPainter old) =>
      old.art != art || old.outgoing != outgoing;
}
