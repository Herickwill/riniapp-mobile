import 'place.dart';

enum SkyCondition { clear, cloudy, rain, storm }

class Weather {
  const Weather({
    required this.condition,
    required this.isDay,
    required this.temperatureC,
    required this.humidityPercent,
  });

  final SkyCondition condition;
  final bool isDay;
  final double temperatureC;
  final int humidityPercent;
}

abstract interface class WeatherSource {
  Future<Weather> at(GeoPoint point);
}
