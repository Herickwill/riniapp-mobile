import 'dart:math';

class GeoPoint {
  const GeoPoint(this.latitude, this.longitude);

  final double latitude;
  final double longitude;

  double kmTo(GeoPoint other) {
    double rad(double degrees) => degrees * pi / 180;
    final a =
        pow(sin(rad(other.latitude - latitude) / 2), 2) +
        cos(rad(latitude)) *
            cos(rad(other.latitude)) *
            pow(sin(rad(other.longitude - longitude) / 2), 2);
    return 2 * 6371 * asin(sqrt(a));
  }
}
