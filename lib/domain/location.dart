import 'place.dart';

enum LocationProblem { denied, deniedForever, serviceOff, noFix }

sealed class LocationResult {
  const LocationResult();
}

final class LocationFound extends LocationResult {
  const LocationFound(this.point);

  final GeoPoint point;
}

final class LocationUnavailable extends LocationResult {
  const LocationUnavailable(this.problem);

  final LocationProblem problem;
}

abstract interface class LocationSource {
  /// Nunca falha. Só mostra o pedido de permissão se [askPermission] for
  /// verdadeiro.
  Future<LocationResult> locate({required bool askPermission});
}
