import 'package:material_ui/material_ui.dart';

/// Paleta de BunkerAudio (la misma de la app de escritorio, index.css).
abstract final class AppColors {
  static const bg = Color(0xFF08090B);
  static const surface = Color(0xFF121418);
  static const surface2 = Color(0xFF181B21);
  static const surface3 = Color(0xFF20242C);
  static const hover = Color(0x0FFFFFFF); // rgba(255,255,255,.06)
  static const border = Color(0x12FFFFFF); // rgba(255,255,255,.07)

  static const text = Color(0xFFF3F5F8);
  static const textDim = Color(0xFFA3ABB8);
  static const textFaint = Color(0xFF6C7480);

  static const accent = Color(0xFF22A6F2);
  static const accentHover = Color(0xFF4DBCF8);
  static const accentSoft = Color(0x2422A6F2); // rgba(34,166,242,.14)
  static const accentInk = Color(0xFF021420);

  static const like = Color(0xFFF0457A);
  static const danger = Color(0xFFEF4C4C);
  static const warn = Color(0xFFF5B041);

  /// Degradado del logo: #4dbcf8 → #1b6fb5 (135°).
  static const logoGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF4DBCF8), Color(0xFF1B6FB5)],
  );
}

/// Radios y tiempos del escritorio.
abstract final class AppRadius {
  static const sm = 6.0;
  static const md = 10.0;
  static const lg = 14.0;
}

abstract final class AppMotion {
  static const fast = Duration(milliseconds: 120);
  static const normal = Duration(milliseconds: 220);
  static const curve = Cubic(.2, .8, .2, 1);
}

/// [black]: fondo "Negro" (barras negras). Las pantallas son transparentes: debajo se ve el
/// fondo elegido en Ajustes (ver AppBackdrop).
ThemeData buildTheme({bool black = false}) {
  final barColor = black ? Colors.black : const Color(0xE6121418); // surface, casi opaca
  final scrolledBar = black ? Colors.black : const Color(0xEB08090B);
  const scheme = ColorScheme.dark(
    primary: AppColors.accent,
    onPrimary: AppColors.accentInk,
    secondary: AppColors.accentHover,
    surface: AppColors.surface,
    onSurface: AppColors.text,
    onSurfaceVariant: AppColors.textDim,
    surfaceContainerHighest: AppColors.surface3,
    surfaceContainerHigh: AppColors.surface2,
    surfaceContainer: AppColors.surface,
    outline: AppColors.border,
    outlineVariant: AppColors.border,
    error: AppColors.danger,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, brightness: Brightness.dark);
  return base.copyWith(
    scaffoldBackgroundColor: Colors.transparent,
    canvasColor: black ? Colors.black : AppColors.bg,
    // Las páginas se funden (son transparentes: con otras transiciones se verían encimadas).
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(backgroundColor: Colors.transparent),
    }),
    splashFactory: InkSparkle.splashFactory,
    textTheme: base.textTheme.apply(bodyColor: AppColors.text, displayColor: AppColors.text),
    appBarTheme: AppBarTheme(
      // Transparente sobre el fondo; al desplazar el contenido por debajo se oscurece para leerse.
      backgroundColor: WidgetStateColor.resolveWith(
          (s) => s.contains(WidgetState.scrolledUnder) ? scrolledBar : Colors.transparent),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.text),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: barColor,
      indicatorColor: AppColors.accentSoft,
      surfaceTintColor: Colors.transparent,
      height: 64,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontSize: 12,
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500,
          color: s.contains(WidgetState.selected) ? AppColors.text : AppColors.textFaint,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          size: 22,
          color: s.contains(WidgetState.selected) ? AppColors.accent : AppColors.textFaint,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface2,
      hintStyle: const TextStyle(color: AppColors.textFaint),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        borderSide: const BorderSide(color: AppColors.accent, width: 1.2),
      ),
    ),
    listTileTheme: const ListTileThemeData(
      iconColor: AppColors.textDim,
      textColor: AppColors.text,
      subtitleTextStyle: TextStyle(color: AppColors.textDim, fontSize: 13),
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: AppColors.accent,
      inactiveTrackColor: AppColors.surface3,
      thumbColor: AppColors.text,
      overlayColor: AppColors.accentSoft,
      trackHeight: 3,
      thumbShape: RoundSliderThumbShape(enabledThumbRadius: 6),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.surface3,
      contentTextStyle: const TextStyle(color: AppColors.text),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: AppColors.textFaint,
    ),
    dividerTheme: const DividerThemeData(color: AppColors.border, thickness: 1),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.accentInk,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.surface2,
      side: BorderSide.none,
      labelStyle: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w500),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    ),
  );
}
