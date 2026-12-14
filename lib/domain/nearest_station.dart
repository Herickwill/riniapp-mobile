import 'air.dart';
import 'place.dart';

/// A estação com índice mais próxima, ou nulo se nenhuma publicou índice.
Station? nearestWithReading(List<Station> stations, GeoPoint point) {
  Station? nearest;
  var nearestKm = double.infinity;
  for (final station in stations) {
    final km = point.kmTo(station.point);
    if (station.reading != null && km < nearestKm) {
      nearest = station;
      nearestKm = km;
    }
  }
  return nearest;
}
