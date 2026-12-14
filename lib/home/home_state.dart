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

/// A fonte de ar falhou e não há nada salvo.
final class HomeFailed extends HomeState {
  const HomeFailed({required super.sky});
}

/// Estados em que a pessoa pode abrir a lista de estações.
sealed class HomeWithStations extends HomeState {
  const HomeWithStations({
    required super.sky,
    required this.stations,
    required this.isSaved,
  });

  final List<Station> stations;

  /// A fonte de ar falhou e esta é a última lista salva.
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

/// A estação escolhida não publicou índice.
final class HomeStationSilent extends HomeWithStations {
  const HomeStationSilent({
    required super.sky,
    required super.stations,
    required super.isSaved,
    required this.station,
    required this.nearest,
  });

  final Station station;

  /// A estação com índice mais próxima da escolhida.
  final Station nearest;
}

final class HomeOutsideSaoPaulo extends HomeWithStations {
  const HomeOutsideSaoPaulo({
    required super.sky,
    required super.stations,
    required super.isSaved,
  });
}

/// Sem localização e sem estação escolhida.
final class HomeNeedsStation extends HomeWithStations {
  const HomeNeedsStation({
    required super.sky,
    required super.stations,
    required super.isSaved,
    required this.problem,
  });

  final LocationProblem problem;
}
