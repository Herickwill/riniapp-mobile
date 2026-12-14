import 'place.dart';
import 'sao_paulo_outline.dart';

/// Diz se o ponto fica no estado de São Paulo.
bool isInSaoPaulo(GeoPoint point) =>
    saoPauloOutline.any((ring) => _contains(ring, point));

/// Conta as arestas que uma semirreta para leste cruza. Ímpar é dentro.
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
