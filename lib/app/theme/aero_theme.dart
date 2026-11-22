import 'package:flutter/material.dart';

/// Y2K Skeuomorphic / Frutiger Aero design tokens for the Mixtape App Shell.
/// Inspired by brushed metallic aluminum, frosted silver plates, subtle
/// micro-dot mesh surfaces, and glossy Mac OS X Aqua cobalt pills.
class AeroColors {
  const AeroColors._();

  // Metallic silver canvas & surfaces
  static const Color canvasLight = Color(0xFFD8DCE1);
  static const Color canvasMid = Color(0xFFC8CDD4);
  static const Color canvasDark = Color(0xFFB5BCC5);

  static const Color plateTop = Color(0xFFECEFF2);
  static const Color plateMid = Color(0xFFDCDFE4);
  static const Color plateBottom = Color(0xFFC9CFD7);

  static const Color wellTop = Color(0xFFB3B9C2);
  static const Color wellBottom = Color(0xFFD1D6DD);

  static const Color borderOuter = Color(0xFF8F97A2);
  static const Color borderSoft = Color(0xFFA6AEB8);
  static const Color specularWhite = Color(0xCCFFFFFF);

  // Glossy Aqua / Frutiger Aero blue accents
  static const Color aquaTop = Color(0xFF63B8FF);
  static const Color aquaMid = Color(0xFF1D7AE6);
  static const Color aquaDeep = Color(0xFF0E57BA);
  static const Color aquaBounce = Color(0xFF47A3FF);
  static const Color aquaRim = Color(0xFF0A4394);

  // Hardware status LEDs
  static const Color ledGreen = Color(0xFF2AD968);
  static const Color ledAqua = Color(0xFF31B8FF);
  static const Color ledAmber = Color(0xFFFFA826);
  static const Color ledOff = Color(0xFF7B838E);

  // Crisp ink typography on metallic silver
  static const Color inkPrimary = Color(0xFF1A2028);
  static const Color inkSecondary = Color(0xFF47515E);
  static const Color inkMuted = Color(0xFF65707E);

  // Recessed LCD readout
  static const Color lcdBgTop = Color(0xFF18222C);
  static const Color lcdBgBottom = Color(0xFF212E3B);
  static const Color lcdCyan = Color(0xFF6BE0FF);
}

class AeroTheme {
  const AeroTheme._();

  static ThemeData build() {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AeroColors.aquaMid,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFFD6EAFF),
      onPrimaryContainer: Color(0xFF083473),
      secondary: Color(0xFF4D5866),
      onSecondary: Colors.white,
      secondaryContainer: AeroColors.plateBottom,
      onSecondaryContainer: AeroColors.inkPrimary,
      tertiary: Color(0xFF1995B8),
      onTertiary: Colors.white,
      error: Color(0xFFC9342B),
      onError: Colors.white,
      surface: AeroColors.plateMid,
      onSurface: AeroColors.inkPrimary,
      surfaceContainerHighest: AeroColors.wellBottom,
      onSurfaceVariant: AeroColors.inkSecondary,
      outline: AeroColors.borderOuter,
      outlineVariant: AeroColors.borderSoft,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AeroColors.canvasMid,
      dividerColor: AeroColors.borderSoft.withValues(alpha: 0.65),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          color: AeroColors.inkPrimary,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
        ),
        titleLarge: TextStyle(
          color: AeroColors.inkPrimary,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
        titleMedium: TextStyle(
          color: AeroColors.inkPrimary,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.1,
        ),
        titleSmall: TextStyle(
          color: AeroColors.inkPrimary,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(color: AeroColors.inkPrimary),
        bodyMedium: TextStyle(color: AeroColors.inkPrimary),
        bodySmall: TextStyle(color: AeroColors.inkSecondary),
        labelLarge: TextStyle(
          color: AeroColors.inkPrimary,
          fontWeight: FontWeight.w600,
        ),
        labelSmall: TextStyle(
          color: AeroColors.inkSecondary,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AeroColors.plateTop,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AeroColors.borderOuter),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AeroColors.lcdBgBottom,
        contentTextStyle: const TextStyle(color: Colors.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: AeroColors.aquaMid,
        inactiveTrackColor: AeroColors.wellTop,
        thumbColor: AeroColors.plateTop,
        overlayColor: AeroColors.aquaTop.withValues(alpha: 0.2),
        trackHeight: 5,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? Colors.white
              : AeroColors.plateTop;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? AeroColors.aquaMid
              : AeroColors.wellTop;
        }),
        trackOutlineColor: WidgetStateProperty.all(AeroColors.borderOuter),
      ),
    );
  }
}
