import 'package:material_ui/material_ui.dart';

/// Cores e letras da Acendia (docs/MARCA-ACENDIA.md no AcendiaShop).
/// Chama nos destaques, Brasa nos botões (texto branco passa 4,5:1), Carvão e Fuligem no texto e no tema escuro.
class Ac {
  static const chama = Color(0xFFD97757);
  static const brasa = Color(0xFFB5532E);
  static const carvao = Color(0xFF141413);
  static const fuligem = Color(0xFF1F1E1D);
  static const brilho = Color(0xFFFBE9E1);
  static const papel = Color(0xFFFAF9F7);
  static const linha = Color(0xFFE9E5DF);
  static const cinza = Color(0xFF6B6760);
  static const aberta = Color(0xFF2F7D4F);
  static const fechada = Color(0xFF9A3B2E);

  static const display = 'Fraunces';
  static const text = 'Familjen Grotesk';

  /// Texto legível sobre uma cor (branco ou carvão, pela luminância).
  static Color on(Color c) => c.computeLuminance() > 0.45 ? carvao : Colors.white;

  static Color hex(String? h, [Color fallback = brasa]) {
    if (h == null || h.length != 7 || !h.startsWith('#')) return fallback;
    final v = int.tryParse(h.substring(1), radix: 16);
    return v == null ? fallback : Color(0xFF000000 | v);
  }
}

ThemeData acTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: Ac.brasa,
    brightness: b,
    primary: dark ? Ac.chama : Ac.brasa,
    onPrimary: dark ? Ac.carvao : Colors.white,
    surface: dark ? Ac.carvao : Ac.papel,
    onSurface: dark ? const Color(0xFFF3EFEA) : Ac.carvao,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: Ac.text, brightness: b);
  final t = base.textTheme;
  TextStyle disp(TextStyle? s, double size) =>
      (s ?? const TextStyle()).copyWith(fontFamily: Ac.display, fontWeight: FontWeight.w600, fontSize: size, height: 1.12, letterSpacing: -0.4);
  return base.copyWith(
    scaffoldBackgroundColor: scheme.surface,
    textTheme: t.copyWith(
      displaySmall: disp(t.displaySmall, 34),
      headlineMedium: disp(t.headlineMedium, 28),
      headlineSmall: disp(t.headlineSmall, 23),
      titleLarge: disp(t.titleLarge, 20),
      titleMedium: (t.titleMedium ?? const TextStyle()).copyWith(fontWeight: FontWeight.w600),
      bodyMedium: (t.bodyMedium ?? const TextStyle()).copyWith(height: 1.4),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      centerTitle: false,
      titleTextStyle: TextStyle(fontFamily: Ac.display, fontWeight: FontWeight.w600, fontSize: 20, color: scheme.onSurface),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: dark ? Ac.fuligem : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: dark ? const Color(0xFF2C2A28) : Ac.linha),
      ),
      clipBehavior: Clip.antiAlias,
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(40)),
      side: BorderSide(color: dark ? const Color(0xFF3A3835) : Ac.linha),
      labelStyle: const TextStyle(fontFamily: Ac.text, fontWeight: FontWeight.w500),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(44, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontFamily: Ac.text, fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(44, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontFamily: Ac.text, fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: dark ? Ac.fuligem : Colors.white,
      indicatorColor: dark ? const Color(0xFF3B2A22) : Ac.brilho,
      surfaceTintColor: Colors.transparent,
      labelTextStyle: WidgetStatePropertyAll(const TextStyle(fontFamily: Ac.text, fontSize: 12, fontWeight: FontWeight.w600)),
    ),
    navigationRailTheme: NavigationRailThemeData(backgroundColor: dark ? Ac.fuligem : Colors.white, indicatorColor: dark ? const Color(0xFF3B2A22) : Ac.brilho),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    dividerTheme: DividerThemeData(color: dark ? const Color(0xFF2C2A28) : Ac.linha, space: 1),
  );
}
