import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/air.dart';
import '../domain/weather.dart';
import '../sky/animated_sky.dart';
import '../sky/sky_palette.dart';
import 'air_panel.dart';
import 'air_text.dart';
import 'app_theme.dart';
import 'home_controller.dart';
import 'home_state.dart';
import 'station_list_screen.dart';

const _margin = 24.0;

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.controller});

  final HomeController controller;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final AppLifecycleListener _lifecycle;

  HomeController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _controller.resume);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _openList(List<Station> stations) {
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => StationListScreen(
            stations: stations,
            onChoose: _controller.choose,
            onUseLocation: _controller.useLocation,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final state = _controller.state;
      final (Widget header, Widget panel) = switch (state) {
        HomeLoading() => (const SizedBox.shrink(), const LoadingPanel()),
        HomeReading() => (
          _ReadingHeader(
            state,
            now: _controller.now(),
            onChangeStation: () => _openList(state.stations),
          ),
          AirPanel(
            reading: state.reading,
            notice: readingNotice(
              state.reading,
              isSaved: state.isSaved,
              now: _controller.now(),
            ),
          ),
        ),
        HomeStationSilent(:final station, :final nearest) => (
          _Headline('${station.name} está sem medição'),
          MessagePanel(
            message:
                'A CETESB não publicou o índice desta estação na última medição. '
                'A mais próxima dela com medição é ${nearest.name}, '
                '${distanceText(station.point.kmTo(nearest.point))}.',
            action: 'Ver ${nearest.name}',
            onAction: () => _controller.choose(nearest),
            secondAction: 'Escolher outra estação',
            onSecondAction: () => _openList(state.stations),
          ),
        ),
        HomeOutsideSaoPaulo() => (
          const _Headline('O app ainda não atende a sua região'),
          MessagePanel(
            message:
                'Por enquanto, o RiniApp mostra só a qualidade do ar no estado '
                'de São Paulo. Você pode ver qualquer estação paulista.',
            action: 'Escolher estação',
            onAction: () => _openList(state.stations),
          ),
        ),
        HomeNeedsStation(:final problem) => (
          const _Headline('Escolha uma estação'),
          MessagePanel(
            message: problem.explanation,
            action: 'Escolher estação',
            onAction: () => _openList(state.stations),
            secondAction: 'Usar minha localização',
            onSecondAction: _controller.useLocation,
          ),
        ),
        HomeFailed() => (
          const _Headline('Não foi possível buscar a medição'),
          MessagePanel(
            message:
                'A CETESB não respondeu e não há medição salva neste aparelho. '
                'Confira a internet e tente de novo.',
            action: 'Tentar de novo',
            onAction: _controller.retry,
          ),
        ),
      };
      return _Horizon(
        sky: state.sky,
        header: header,
        panel: panel,
        onRefresh: _controller.refresh,
      );
    },
  );
}

/// O céu ocupa o que sobra acima do painel. Se não couber, a tela rola.
class _Horizon extends StatelessWidget {
  const _Horizon({
    required this.sky,
    required this.header,
    required this.panel,
    required this.onRefresh,
  });

  /// Em 360 de largura, deixa o texto acima do prédio mais alto.
  static const _cityHeight = 176.0;

  final Sky sky;
  final Widget header;
  final Widget panel;
  final RefreshCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final palette = SkyPalette.of(sky.condition, isDay: sky.isDay);
    final insets = MediaQuery.viewPaddingOf(context);
    final width = MediaQuery.sizeOf(context).width;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: systemBarsFor(
        top: brightnessOf(palette.sky.first),
        bottom: brightnessOf(palette.ground),
      ),
      child: Scaffold(
        body: RefreshIndicator(
          onRefresh: onRefresh,
          edgeOffset: insets.top,
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: AnimatedSky(
                                condition: sky.condition,
                                isDay: sky.isDay,
                              ),
                            ),
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                _margin,
                                insets.top + 14,
                                _margin,
                                _cityHeight * width / 360,
                              ),
                              child: DefaultTextStyle.merge(
                                style: TextStyle(color: palette.ink),
                                child: IconTheme.merge(
                                  data: IconThemeData(color: palette.ink),
                                  child: header,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      ColoredBox(
                        color: palette.ground,
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            _margin,
                            18,
                            _margin,
                            insets.bottom + 14,
                          ),
                          child: panel,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Headline extends StatelessWidget {
  const _Headline(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 18),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 30,
          fontWeight: FontWeight.w600,
          height: 1.15,
        ),
      ),
    ),
  );
}

class _ReadingHeader extends StatelessWidget {
  const _ReadingHeader(
    this.state, {
    required this.now,
    required this.onChangeStation,
  });

  final HomeReading state;
  final DateTime now;
  final VoidCallback onChangeStation;

  @override
  Widget build(BuildContext context) {
    final HomeReading(:station, :reading, :distanceKm, :weather) = state;
    final measured = 'medição ${measuredAtText(reading.measuredAt, now)}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _StationButton(
          name: station.name,
          detail: distanceKm == null
              ? 'M${measured.substring(1)}'
              : 'Estação ${distanceText(distanceKm)}, $measured',
          onTap: onChangeStation,
        ),
        const SizedBox(height: 18),
        Semantics(
          label:
              'Índice da qualidade do ar ${reading.index}, '
              '${reading.level.label}',
          excludeSemantics: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Desfaz a folga que a fonte deixa à esquerda do número.
              Transform.translate(
                offset: const Offset(-3, 0),
                child: Text(
                  '${reading.index}',
                  // Já é enorme. Crescer mais tiraria o resto da tela.
                  textScaler: TextScaler.noScaling,
                  style: const TextStyle(
                    fontSize: 138,
                    fontWeight: FontWeight.w300,
                    height: .92,
                    letterSpacing: -6.2,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              Text(
                reading.level.label,
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w600,
                  height: 1.15,
                ),
              ),
            ],
          ),
        ),
        if (weather case Weather(:final temperatureC, :final humidityPercent))
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Wrap(
              spacing: 16,
              children: [
                Text(
                  '${temperatureC.round()} °C',
                  semanticsLabel: 'Temperatura ${temperatureC.round()} graus',
                ),
                Text('Umidade $humidityPercent%'),
              ],
            ),
          ),
      ],
    );
  }
}

class _StationButton extends StatelessWidget {
  const _StationButton({
    required this.name,
    required this.detail,
    required this.onTap,
  });

  final String name;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    onTapHint: 'trocar de estação',
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    name,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                    ),
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(Icons.expand_more, size: 22),
              ],
            ),
            Text(detail, style: const TextStyle(fontSize: 13.5, height: 1.3)),
          ],
        ),
      ),
    ),
  );
}
