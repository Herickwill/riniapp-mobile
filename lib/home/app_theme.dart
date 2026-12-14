import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/air.dart';
import '../sky/sky_palette.dart';

extension AirLevelColor on AirLevel {
  Color get color => switch (this) {
    AirLevel.good => const Color(0xFF2FB36B),
    AirLevel.moderate => const Color(0xFFF5C32C),
    AirLevel.bad => const Color(0xFFF5832C),
    AirLevel.veryBad => const Color(0xFFE2403F),
    AirLevel.terrible => const Color(0xFF8B4BB8),
  };
}

Brightness brightnessOf(Color color) =>
    ThemeData.estimateBrightnessForColor(color);

/// As cores do painel, da lista e das folhas acompanham o céu.
ThemeData themeFor(SkyPalette palette) {
  final SkyPalette(:ground, :onGround) = palette;
  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(14),
  );
  const buttonText = TextStyle(
    fontFamily: 'Outfit',
    fontSize: 16,
    fontWeight: FontWeight.w600,
  );
  // O Material afasta as letras, o que desfigura a Outfit.
  const flat = TextStyle(letterSpacing: 0);
  return ThemeData(
    fontFamily: 'Outfit',
    textTheme: const TextTheme(
      bodyLarge: flat,
      bodyMedium: flat,
      labelSmall: TextStyle(letterSpacing: 0, fontSize: 13),
    ),
    scaffoldBackgroundColor: ground,
    iconTheme: IconThemeData(color: onGround),
    colorScheme: ColorScheme(
      brightness: brightnessOf(ground),
      primary: onGround,
      onPrimary: ground,
      secondary: onGround,
      onSecondary: ground,
      error: AirLevel.veryBad.color,
      onError: Colors.white,
      surface: ground,
      onSurface: onGround,
      onSurfaceVariant: onGround.withValues(alpha: .8),
      outline: onGround.withValues(alpha: .4),
      surfaceTint: Colors.transparent,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: buttonShape,
        textStyle: buttonText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        shape: buttonShape,
        textStyle: buttonText,
      ),
    ),
  );
}

/// Ícones do sistema legíveis sobre o que fica no topo e na base da tela.
SystemUiOverlayStyle systemBarsFor({
  required Brightness top,
  required Brightness bottom,
}) {
  Brightness opposite(Brightness b) =>
      b == Brightness.dark ? Brightness.light : Brightness.dark;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: opposite(top),
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarContrastEnforced: false,
    systemNavigationBarIconBrightness: opposite(bottom),
  );
}
