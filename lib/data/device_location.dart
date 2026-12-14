import 'package:geolocator/geolocator.dart';

import '../domain/location.dart';
import '../domain/place.dart';

class DeviceLocation implements LocationSource {
  const DeviceLocation();

  @override
  Future<LocationResult> locate({required bool askPermission}) async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied && askPermission) {
        permission = await Geolocator.requestPermission();
      }
      switch (permission) {
        case LocationPermission.denied || LocationPermission.unableToDetermine:
          return const LocationUnavailable(LocationProblem.denied);
        case LocationPermission.deniedForever:
          return const LocationUnavailable(LocationProblem.deniedForever);
        case LocationPermission.whileInUse || LocationPermission.always:
          break;
      }
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const LocationUnavailable(LocationProblem.serviceOff);
      }
      final position = await Geolocator.getCurrentPosition(
        // A permissão já limita o ponto ao aproximado. Com menos precisão, o
        // Android não liga o GPS, e falta ponto onde não há localização por
        // rede.
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      return LocationFound(GeoPoint(position.latitude, position.longitude));
    } on LocationServiceDisabledException {
      return const LocationUnavailable(LocationProblem.serviceOff);
    } on Exception {
      return const LocationUnavailable(LocationProblem.noFix);
    }
  }
}
