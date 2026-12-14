import 'dart:ui';

import '../domain/weather.dart';

class SkyPalette {
  const SkyPalette({
    required this.sky,
    required this.cloudLight,
    required this.cloudBase,
    required this.cloudShade,
    required this.hill,
    required this.city,
    required this.ink,
    required this.ground,
    required this.onGround,
  });

  factory SkyPalette.of(SkyCondition condition, {required bool isDay}) =>
      switch ((condition, isDay)) {
        (SkyCondition.clear, true) => const SkyPalette(
          sky: [Color(0xFF5DB4EE), Color(0xFF9BD3F7), Color(0xFFDFF2FD)],
          cloudLight: Color(0xFFFFFFFF),
          cloudBase: Color(0xFFF3FAFF),
          cloudShade: Color(0xFFCFE6F6),
          hill: Color(0xFFA5CFE9),
          city: Color(0xFF5F9CC4),
          ink: Color(0xFF0D3150),
          ground: Color(0xFFFFFFFF),
          onGround: Color(0xFF0D3150),
        ),
        (SkyCondition.clear, false) => const SkyPalette(
          sky: [Color(0xFF081530), Color(0xFF14305C), Color(0xFF3A5F92)],
          cloudLight: Color(0xFF5D7AA6),
          cloudBase: Color(0xFF466390),
          cloudShade: Color(0xFF30497A),
          hill: Color(0xFF2C4B7B),
          city: Color(0xFF122746),
          ink: Color(0xFFF2F7FF),
          ground: Color(0xFF0B1A33),
          onGround: Color(0xFFEAF2FF),
        ),
        (SkyCondition.cloudy, true) => const SkyPalette(
          sky: [Color(0xFF9FB9CC), Color(0xFFBDD0DD), Color(0xFFDDE7EE)],
          cloudLight: Color(0xFFFBFDFE),
          cloudBase: Color(0xFFE6EEF3),
          cloudShade: Color(0xFFC0CFDA),
          hill: Color(0xFFADC0CD),
          city: Color(0xFF748E9F),
          ink: Color(0xFF142D40),
          ground: Color(0xFFF7FAFC),
          onGround: Color(0xFF142D40),
        ),
        (SkyCondition.cloudy, false) => const SkyPalette(
          sky: [Color(0xFF141D2C), Color(0xFF26354A), Color(0xFF42546B)],
          cloudLight: Color(0xFF5B6C83),
          cloudBase: Color(0xFF48596F),
          cloudShade: Color(0xFF344357),
          hill: Color(0xFF35465C),
          city: Color(0xFF17212F),
          ink: Color(0xFFF0F5FA),
          ground: Color(0xFF111A27),
          onGround: Color(0xFFE9F0F7),
        ),
        (SkyCondition.rain, true) => const SkyPalette(
          sky: [Color(0xFF4B6073), Color(0xFF5B7184), Color(0xFF7089A0)],
          cloudLight: Color(0xFF667887),
          cloudBase: Color(0xFF5A6B7B),
          cloudShade: Color(0xFF455565),
          hill: Color(0xFF5A7084),
          city: Color(0xFF384C5E),
          ink: Color(0xFFFFFFFF),
          ground: Color(0xFF22374A),
          onGround: Color(0xFFF1F6FA),
        ),
        (SkyCondition.rain, false) => const SkyPalette(
          sky: [Color(0xFF0D1622), Color(0xFF1A2838), Color(0xFF2F4256)],
          cloudLight: Color(0xFF4C5D6F),
          cloudBase: Color(0xFF3B4B5C),
          cloudShade: Color(0xFF2A3847),
          hill: Color(0xFF2A3B4D),
          city: Color(0xFF111B27),
          ink: Color(0xFFF0F6FB),
          ground: Color(0xFF0C141E),
          onGround: Color(0xFFE6EFF6),
        ),
        (SkyCondition.storm, true) => const SkyPalette(
          sky: [Color(0xFF2D3846), Color(0xFF445262), Color(0xFF66788A)],
          cloudLight: Color(0xFF66727F),
          cloudBase: Color(0xFF535F6C),
          cloudShade: Color(0xFF39444F),
          hill: Color(0xFF465565),
          city: Color(0xFF27323F),
          ink: Color(0xFFFFFFFF),
          ground: Color(0xFF1A2531),
          onGround: Color(0xFFF1F6FA),
        ),
        (SkyCondition.storm, false) => const SkyPalette(
          sky: [Color(0xFF080C15), Color(0xFF141D2B), Color(0xFF2A3648)],
          cloudLight: Color(0xFF434F60),
          cloudBase: Color(0xFF323D4C),
          cloudShade: Color(0xFF212A37),
          hill: Color(0xFF222E3D),
          city: Color(0xFF0B111B),
          ink: Color(0xFFF0F5FA),
          ground: Color(0xFF070C14),
          onGround: Color(0xFFE6EDF5),
        ),
      };

  /// Do topo ao horizonte.
  final List<Color> sky;
  final Color cloudLight;
  final Color cloudBase;
  final Color cloudShade;
  final Color hill;
  final Color city;

  /// Texto sobre o céu.
  final Color ink;

  /// Painel abaixo do horizonte e o texto sobre ele.
  final Color ground;
  final Color onGround;
}
