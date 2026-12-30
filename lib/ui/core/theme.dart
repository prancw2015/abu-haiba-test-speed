import 'package:material_ui/material_ui.dart';

class NetPulseColors {
  static const Color bgDark = Color(0xFF080D18);
  static const Color surfaceDark = Color(0xFF101829);
  static const Color surfaceAltDark = Color(0xFF152036);
  static const Color borderDark = Color(0xFF1F2E4D);

  // Dark-surface vibrant accents (WCAG >= 4.5:1 on #101829)
  static const Color cyan = Color(0xFF00E5FF);
  static const Color emerald = Color(0xFF34D399);
  static const Color amber = Color(0xFFFBBF24);
  static const Color coral = Color(0xFFF87171);
  static const Color indigo = Color(0xFF818CF8);

  // Theme-adaptive semantic colors for foreground text/icons
  static Color cyanFor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? cyan
          : const Color(0xFF0E7490); // 5.36:1 on white

  static Color emeraldFor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? emerald
          : const Color(0xFF047857); // 5.48:1 on white

  static Color amberFor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? amber
          : const Color(0xFFB45309); // 5.02:1 on white

  static Color coralFor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? coral
          : const Color(0xFFB91C1C); // 6.47:1 on white

  static Color indigoFor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? indigo
          : const Color(0xFF4338CA);

  static ThemeData darkTheme() {
    const scheme = ColorScheme.dark(
      primary: cyan,
      onPrimary: Color(0xFF04131D),
      secondary: emerald,
      onSecondary: Color(0xFF041811),
      surface: surfaceDark,
      onSurface: Color(0xFFF1F5F9),
      error: Color(0xFFDC2626),
      onError: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      colorScheme: scheme,
      scaffoldBackgroundColor: bgDark,
      cardTheme: CardThemeData(
        color: surfaceDark,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: borderDark, width: 1),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: bgDark,
        foregroundColor: Color(0xFFF1F5F9),
        elevation: 0,
        centerTitle: false,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surfaceDark,
        indicatorColor: cyan.withValues(alpha: 0.16),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? cyan : const Color(0xFF94A3B8),
          );
        }),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceAltDark,
        selectedColor: cyan.withValues(alpha: 0.2),
        side: const BorderSide(color: borderDark),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  static ThemeData lightTheme() {
    const scheme = ColorScheme.light(
      primary: Color(0xFF0369A1), // 5.93:1 with white
      onPrimary: Colors.white,
      secondary: Color(0xFF047857), // 5.48:1 with white
      onSecondary: Colors.white,
      surface: Colors.white,
      onSurface: Color(0xFF0F172A),
      error: Color(0xFFDC2626), // 4.83:1 with white
      onError: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFFF1F5F9),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFFE2E8F0), width: 1),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFF1F5F9),
        foregroundColor: Color(0xFF0F172A),
        elevation: 0,
        centerTitle: false,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFF0369A1).withValues(alpha: 0.14),
      ),
    );
  }
}
