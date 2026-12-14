import 'dart:async';

import 'package:geolocator/geolocator.dart';

import '../domain/location.dart';
import '../domain/place.dart';

class DeviceLocation implements LocationSource {
  /// O Google pode abrir um aviso para melhorar a precisão. Depois de uma
  /// recusa, só um pedido da pessoa pode abrir o aviso de novo.
  bool _declinedAccuracy = false;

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
      if (_declinedAccuracy && !askPermission) return await _lastKnown();
      return await _current();
    } on Exception {
      return const LocationUnavailable(LocationProblem.noFix);
    }
  }

  Future<LocationResult> _current() async {
    try {
      final position = await Geolocator.getCurrentPosition(
        // A permissão já limita o ponto ao aproximado. Com menos precisão, o
        // Android não liga o GPS, e falta ponto onde não há localização por
        // rede.
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      _declinedAccuracy = false;
      return _found(position);
    } on LocationServiceDisabledException {
      // A localização está ligada, então esta é a recusa do aviso de precisão.
      _declinedAccuracy = true;
      return _lastKnown();
    } on TimeoutException {
      return _lastKnown();
    }
  }

  Future<LocationResult> _lastKnown() async {
    final position = await Geolocator.getLastKnownPosition();
    if (position == null ||
        DateTime.now().difference(position.timestamp) >
            const Duration(hours: 1)) {
      return const LocationUnavailable(LocationProblem.noFix);
    }
    return _found(position);
  }

  LocationFound _found(Position position) =>
      LocationFound(GeoPoint(position.latitude, position.longitude));
}
