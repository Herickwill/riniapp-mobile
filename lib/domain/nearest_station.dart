import 'air.dart';
import 'place.dart';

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
