import 'place.dart';
import 'sao_paulo_outline.dart';

bool isInSaoPaulo(GeoPoint point) =>
    saoPauloOutline.any((ring) => _contains(ring, point));

bool _contains(List<GeoPoint> ring, GeoPoint point) {
  var inside = false;
  var a = ring.last;
  for (final b in ring) {
    final crossesLatitude =
        (a.latitude > point.latitude) != (b.latitude > point.latitude);
    if (crossesLatitude &&
        point.longitude <
            a.longitude +
                (b.longitude - a.longitude) *
                    (point.latitude - a.latitude) /
                    (b.latitude - a.latitude)) {
      inside = !inside;
    }
    a = b;
  }
  return inside;
}
