import '../domain/air.dart';
import '../domain/location.dart';
import '../domain/weather.dart';

typedef Sky = ({SkyCondition condition, bool isDay});

sealed class HomeState {
  const HomeState({required this.sky});

  final Sky sky;
}

final class HomeLoading extends HomeState {
  const HomeLoading({required super.sky});
}

final class HomeFailed extends HomeState {
  const HomeFailed({required super.sky});
}

sealed class HomeWithStations extends HomeState {
  const HomeWithStations({
    required super.sky,
    required this.stations,
    required this.isSaved,
  });

  final List<Station> stations;

  final bool isSaved;
}

final class HomeReading extends HomeWithStations {
  const HomeReading({
    required super.sky,
    required super.stations,
    required super.isSaved,
    required this.station,
    required this.reading,
    required this.distanceKm,
    required this.weather,
  });

  final Station station;
  final AirReading reading;

  /// Nulo quando a pessoa escolheu a estação.
  final double? distanceKm;

  /// Nulo quando a fonte de clima falhou ou ainda não respondeu.
  final Weather? weather;
}

final class HomeStationSilent extends HomeWithStations {
  const HomeStationSilent({
    required super.sky,
    required super.stations,
    required super.isSaved,
    required this.station,
    required this.nearest,
  });

  final Station station;

  final Station nearest;
}

final class HomeOutsideSaoPaulo extends HomeWithStations {
  const HomeOutsideSaoPaulo({
    required super.sky,
    required super.stations,
    required super.isSaved,
  });
}

final class HomeNeedsStation extends HomeWithStations {
  const HomeNeedsStation({
    required super.sky,
    required super.stations,
    required super.isSaved,
    required this.problem,
  });

  final LocationProblem problem;
}
