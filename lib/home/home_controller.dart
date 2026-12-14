import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/station_cache.dart';
import '../domain/air.dart';
import '../domain/location.dart';
import '../domain/nearest_station.dart';
import '../domain/place.dart';
import '../domain/sao_paulo.dart';
import '../domain/sao_paulo_time.dart';
import '../domain/source_exception.dart';
import '../domain/weather.dart';
import 'home_state.dart';

typedef _Air = ({List<Station> stations, bool isSaved});

/// De onde vem a medição: de uma estação escolhida ou da localização.
sealed class _Origin {
  const _Origin();
}

final class _Chosen extends _Origin {
  const _Chosen(this.station);

  final Station station;
}

final class _Located extends _Origin {
  const _Located(this.result);

  final LocationResult result;
}

class HomeController extends ChangeNotifier {
  HomeController({
    required this._air,
    required this._weather,
    required this._location,
    required this._cache,
    required this.now,
  });

  static const _staleAfter = Duration(minutes: 10);

  final AirSource _air;
  final WeatherSource _weather;
  final LocationSource _location;
  final StationCache _cache;
  final DateTime Function() now;

  late HomeState _state = HomeLoading(sky: _skyWithoutWeather());
  late DateTime _loadedAt;
  GeoPoint? _lastPoint;
  bool _isLoading = false;

  /// Cada carga recebe um número. Só a mais nova pode mudar o estado.
  int _turn = 0;

  HomeState get state => _state;

  Future<void> start() => _load(askPermission: true);

  Future<void> refresh() => _load();

  /// O app voltou para a frente.
  Future<void> resume() async {
    // A idade da medição muda mesmo sem carga nova.
    notifyListeners();
    // Fechar a janela de permissão também traz o app de volta.
    if (_isLoading) return;
    final failed = switch (_state) {
      HomeFailed() || HomeNeedsStation() => true,
      HomeReading(weather: null) => true,
      HomeWithStations(:final isSaved) => isSaved,
      HomeLoading() => false,
    };
    if (failed || now().difference(_loadedAt) > _staleAfter) await _load();
  }

  Future<void> retry() {
    _emit(HomeLoading(sky: _state.sky));
    return _load();
  }

  Future<void> choose(Station station) async {
    await _cache.choose(station.name);
    if (_state case HomeWithStations(
      :final stations,
      :final isSaved,
      :final sky,
    )) {
      _emit(
        _resolve(
          (stations: stations, isSaved: isSaved),
          _Chosen(station),
          weather: null,
          sky: sky,
        ),
      );
    }
    await _load();
  }

  Future<void> useLocation() async {
    await _cache.clearChoice();
    _emit(HomeLoading(sky: _state.sky));
    await _load(askPermission: true);
  }

  Future<void> _load({bool askPermission = false}) async {
    final turn = ++_turn;
    _loadedAt = now();
    _isLoading = true;
    try {
      await _run(turn, askPermission);
    } finally {
      if (turn == _turn) _isLoading = false;
    }
  }

  Future<void> _run(int turn, bool askPermission) async {
    final choice = _cache.chosenStation;
    final locating = choice == null ? _locate(askPermission) : null;

    final air = await _fetchAir(turn);
    if (turn != _turn) return;
    if (air == null) {
      _emit(HomeFailed(sky: _skyWithoutWeather()));
      return;
    }

    final chosen = air.stations.where((s) => s.name == choice).firstOrNull;
    final origin = chosen != null
        ? _Chosen(chosen)
        // A CETESB pode tirar do ar a estação escolhida.
        : _Located(await (locating ?? _locate(askPermission)));
    if (turn != _turn) return;

    final previousWeather = switch (_state) {
      HomeReading(:final weather) => weather,
      _ => null,
    };
    _emit(_resolve(air, origin, weather: previousWeather, sky: _state.sky));

    final point = switch (origin) {
      _Chosen(:final station) => station.point,
      _Located(result: LocationFound(:final point)) => point,
      _Located(result: LocationUnavailable()) => null,
    };
    final weather = point == null ? null : await _fetchWeather(point);
    if (turn != _turn) return;
    final sky = weather == null
        ? _skyWithoutWeather()
        : (condition: weather.condition, isDay: weather.isDay);
    _emit(_resolve(air, origin, weather: weather, sky: sky));
  }

  HomeState _resolve(
    _Air air,
    _Origin origin, {
    required Weather? weather,
    required Sky sky,
  }) {
    final (:stations, :isSaved) = air;

    HomeState reading(Station station, AirReading reading, double? km) =>
        HomeReading(
          sky: sky,
          stations: stations,
          isSaved: isSaved,
          station: station,
          reading: reading,
          distanceKm: km,
          weather: weather,
        );

    switch (origin) {
      case _Chosen(:final station):
        if (station.reading case final published?) {
          return reading(station, published, null);
        }
        final nearest = nearestWithReading(stations, station.point);
        if (nearest == null) return HomeFailed(sky: sky);
        return HomeStationSilent(
          sky: sky,
          stations: stations,
          isSaved: isSaved,
          station: station,
          nearest: nearest,
        );
      case _Located(result: LocationUnavailable(:final problem)):
        return HomeNeedsStation(
          sky: sky,
          stations: stations,
          isSaved: isSaved,
          problem: problem,
        );
      case _Located(result: LocationFound(:final point)):
        if (!isInSaoPaulo(point)) {
          return HomeOutsideSaoPaulo(
            sky: sky,
            stations: stations,
            isSaved: isSaved,
          );
        }
        final nearest = nearestWithReading(stations, point);
        if (nearest == null) return HomeFailed(sky: sky);
        return reading(nearest, nearest.reading!, point.kmTo(nearest.point));
    }
  }

  /// Nulo quando a fonte falha e não há nada salvo.
  Future<_Air?> _fetchAir(int turn) async {
    try {
      final stations = await _air.stations();
      if (turn == _turn) unawaited(_cache.save(stations));
      return (stations: stations, isSaved: false);
    } on SourceException {
      final saved = _cache.load();
      return saved == null ? null : (stations: saved, isSaved: true);
    }
  }

  Future<Weather?> _fetchWeather(GeoPoint point) async {
    try {
      return await _weather.at(point);
    } on SourceException {
      return null;
    }
  }

  /// Sem sinal por um momento, vale o último ponto desta sessão.
  Future<LocationResult> _locate(bool askPermission) async {
    final result = await _location.locate(askPermission: askPermission);
    switch (result) {
      case LocationFound(:final point):
        _lastPoint = point;
      case LocationUnavailable(problem: LocationProblem.noFix):
        if (_lastPoint case final point?) return LocationFound(point);
      case LocationUnavailable():
        _lastPoint = null;
    }
    return result;
  }

  Sky _skyWithoutWeather() {
    final hour = saoPauloTime(now()).hour;
    return (condition: SkyCondition.clear, isDay: hour >= 6 && hour < 18);
  }

  void _emit(HomeState state) {
    _state = state;
    notifyListeners();
  }
}
