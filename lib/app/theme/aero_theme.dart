import 'package:flutter/material.dart';

/// Nocturnal Cassette Archive design tokens for the Mixtape App Shell.
/// Built to frame authentic Pinterest cassette walls and photographic hardware
/// cutouts with warm dark anodized slate plates, archival cream ink, and
/// Braun / VU-meter amber tactile hardware keys.
class AeroColors {
  const AeroColors._();

  // Deep nocturnal obsidian canvas & matte charcoal hardware surfaces
  static const Color canvasLight = Color(0xFF1A1B1F);
  static const Color canvasMid = Color(0xFF121316);
  static const Color canvasDark = Color(0xFF0B0C0E);

  static const Color plateTop = Color(0xEE22242A);
  static const Color plateMid = Color(0xEE191B20);
  static const Color plateBottom = Color(0xEE131519);

  static const Color wellTop = Color(0xFF0E1013);
  static const Color wellBottom = Color(0xFF171A20);

  static const Color borderOuter = Color(0xFF343740);
  static const Color borderSoft = Color(0xFF282B33);
  static const Color specularWhite = Color(0x26FFFFFF);

  // Warm VU-amber & tangerine tactile hardware accents
  static const Color aquaTop = Color(0xFFF8AC4A);
  static const Color aquaMid = Color(0xFFE68324);
  static const Color aquaDeep = Color(0xFFF5A33F);
  static const Color aquaBounce = Color(0xFFC95E12);
  static const Color aquaRim = Color(0xFF9E4409);

  // Hardware status LEDs
  static const Color ledGreen = Color(0xFF34E57A);
  static const Color ledAqua = Color(0xFFF5A33F);
  static const Color ledAmber = Color(0xFFFFA826);
  static const Color ledOff = Color(0xFF565B66);

  // Warm archival cream typography on dark obsidian
  static const Color inkPrimary = Color(0xFFF2ECE1);
  static const Color inkSecondary = Color(0xFFA9A297);
  static const Color inkMuted = Color(0xFF736E66);

  // Recessed dark LCD / VFD readout
  static const Color lcdBgTop = Color(0xFF0B0D10);
  static const Color lcdBgBottom = Color(0xFF13171D);
  static const Color lcdCyan = Color(0xFF5CE1FF);
}

class AeroTheme {
  const AeroTheme._();

  static ThemeData build() {
    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: AeroColors.aquaMid,
      onPrimary: Color(0xFF140D05),
      primaryContainer: Color(0xFF3A2410),
      onPrimaryContainer: Color(0xFFFFD8A8),
      secondary: Color(0xFF8C877E),
      onSecondary: Color(0xFF121316),
      secondaryContainer: Color(0xFF252830),
      onSecondaryContainer: AeroColors.inkPrimary,
      tertiary: AeroColors.lcdCyan,
      onTertiary: Color(0xFF081920),
      error: Color(0xFFE05247),
      onError: Colors.white,
      surface: Color(0xFF191B20),
      onSurface: AeroColors.inkPrimary,
      surfaceContainerHighest: Color(0xFF24272F),
      onSurfaceVariant: AeroColors.inkSecondary,
      outline: AeroColors.borderOuter,
      outlineVariant: AeroColors.borderSoft,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AeroColors.canvasMid,
      dividerColor: AeroColors.borderOuter.withValues(alpha: 0.65),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          color: AeroColors.inkPrimary,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
        ),
        titleLarge: TextStyle(
          color: AeroColors.inkPrimary,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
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
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: const Color(0xFF1C1E24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AeroColors.borderOuter),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF24272F),
        contentTextStyle: const TextStyle(color: AeroColors.inkPrimary),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AeroColors.borderOuter),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        labelStyle: const TextStyle(color: AeroColors.inkSecondary),
        hintStyle: const TextStyle(color: AeroColors.inkMuted),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AeroColors.borderOuter),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AeroColors.aquaDeep, width: 1.4),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: AeroColors.aquaMid,
        inactiveTrackColor: const Color(0xFF2D313B),
        thumbColor: AeroColors.inkPrimary,
        overlayColor: AeroColors.aquaTop.withValues(alpha: 0.2),
        trackHeight: 4,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? const Color(0xFF18120B)
              : AeroColors.inkSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? AeroColors.aquaMid
              : const Color(0xFF262932);
        }),
        trackOutlineColor: WidgetStateProperty.all(AeroColors.borderOuter),
      ),
    );
  }
}
