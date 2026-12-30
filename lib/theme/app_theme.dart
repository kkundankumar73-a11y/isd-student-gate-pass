import 'package:material_ui/material_ui.dart';

/// Official International School of Dumka colour palette & Material 3 theme.
/// Primary colours: Bottle Green, Golden Yellow, and White.
class IsdTheme {
  static const Color bottleGreen = Color(0xFF0A5C36);
  static const Color bottleGreenDark = Color(0xFF064226);
  static const Color bottleGreenLight = Color(0xFFE7F3EC);
  static const Color shieldTeal = Color(0xFF005B73);
  static const Color goldenYellow = Color(0xFFE6A117);
  static const Color goldenYellowLight = Color(0xFFFFF6DF);
  static const Color pureWhite = Color(0xFFFFFFFF);
  static const Color surfaceBg = Color(0xFFF4F7F5);

  // Status colours as specified by ISD requirements
  static const Color statusInsideGreen = Color(0xFF15803D);
  static const Color statusOutsideRed = Color(0xFFDC2626);
  static const Color statusOverdueOrange = Color(0xFFEA580C);
  static const Color statusVisitorBlue = Color(0xFF1D4ED8);
  static const Color statusInactiveGrey = Color(0xFF6B7280);

  static ThemeData buildTheme() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: bottleGreen,
      primary: bottleGreen,
      onPrimary: pureWhite,
      secondary: goldenYellow,
      onSecondary: const Color(0xFF1F2937),
      surface: pureWhite,
      error: statusOutsideRed,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: surfaceBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: bottleGreen,
        foregroundColor: pureWhite,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: pureWhite,
        elevation: 1,
        margin: const EdgeInsets.symmetric(vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFFE2E8E4)),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: bottleGreen,
          foregroundColor: pureWhite,
          minimumSize: const Size(double.infinity, 50),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: bottleGreen,
          side: const BorderSide(color: bottleGreen, width: 1.5),
          minimumSize: const Size(0, 44),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: pureWhite,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFCBD5CE)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFCBD5CE)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: bottleGreen, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }
}
