import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/cetesb_air_source.dart';
import 'data/device_location.dart';
import 'data/open_meteo_weather_source.dart';
import 'data/station_cache.dart';
import 'home/app_theme.dart';
import 'home/home_controller.dart';
import 'home/home_screen.dart';
import 'sky/sky_palette.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Outfit',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  final controller = HomeController(
    air: CetesbAirSource(),
    weather: OpenMeteoWeatherSource(http.Client()),
    location: const DeviceLocation(),
    cache: StationCache(await SharedPreferences.getInstance()),
    now: DateTime.now,
  );
  unawaited(controller.start());
  runApp(RiniApp(controller: controller));
}

class RiniApp extends StatelessWidget {
  const RiniApp({super.key, required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, home) {
      final (:condition, :isDay) = controller.state.sky;
      return MaterialApp(
        title: 'RiniApp',
        debugShowCheckedModeBanner: false,
        theme: themeFor(SkyPalette.of(condition, isDay: isDay)),
        home: home,
      );
    },
    child: HomeScreen(controller: controller),
  );
}
