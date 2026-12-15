import 'package:material_ui/material_ui.dart';

/// HM Maths brand colours. Primary is #2563eb.
class HM {
  HM._();
  static const Color primary = Color(0xFF2563EB);
  static const Color primaryDark = Color(0xFF1D4ED8);
  static const Color primaryDeep = Color(0xFF1E3A8A);
  static const Color primarySoft = Color(0xFFDBEAFE);
  static const Color primaryMist = Color(0xFFEFF6FF);
  static const Color bg = Color(0xFFF6F7F9);
  static const Color surface = Colors.white;
  static const Color line = Color(0xFFE5E7EB);
  static const Color ink = Color(0xFF0B1220);
  static const Color body = Color(0xFF334155);
  static const Color muted = Color(0xFF64748B);
  static const Color subtle = Color(0xFF94A3B8);
  static const Color success = Color(0xFF16A34A);
  static const Color successSoft = Color(0xFFDCFCE7);
  static const Color warning = Color(0xFFD97706);
  static const Color warningSoft = Color(0xFFFEF3C7);
  static const Color danger = Color(0xFFDC2626);
  static const Color dangerSoft = Color(0xFFFEE2E2);
  static const Color sun = Color(0xFFEAB308);
  static const Color pink = Color(0xFFDB2777);
  static const Color violet = Color(0xFF7C3AED);
  static const Color teal = Color(0xFF0D9488);
  static const Color orange = Color(0xFFEA580C);

  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF3B82F6), primary, Color(0xFF1E40AF)],
  );

  static const double radius = 18;

  /// A light, neutral elevation for cards.
  static List<BoxShadow> softShadow([Color c = const Color(0xFF0F172A)]) => [
        BoxShadow(color: c.withValues(alpha: 0.05), blurRadius: 16, offset: const Offset(0, 6)),
        BoxShadow(color: c.withValues(alpha: 0.03), blurRadius: 2, offset: const Offset(0, 1)),
      ];

  /// A coloured glow under primary buttons.
  static List<BoxShadow> glow(Color c) => [BoxShadow(color: c.withValues(alpha: 0.28), blurRadius: 18, offset: const Offset(0, 8))];
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: HM.primary, primary: HM.primary, surface: HM.surface);
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, scaffoldBackgroundColor: HM.bg, fontFamily: 'Inter');
  final text = base.textTheme.apply(bodyColor: HM.ink, displayColor: HM.ink, fontFamily: 'Inter');
  return base.copyWith(
    textTheme: text.copyWith(
      displaySmall: text.displaySmall?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -1.2),
      headlineMedium: text.headlineMedium?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.8, fontSize: 26),
      headlineSmall: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.5, fontSize: 22),
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.3, fontSize: 18),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600, letterSpacing: -0.1),
      bodyLarge: text.bodyLarge?.copyWith(fontSize: 16, height: 1.45, color: HM.body),
      bodyMedium: text.bodyMedium?.copyWith(fontSize: 14.5, height: 1.45, color: HM.body),
      labelLarge: text.labelLarge?.copyWith(fontWeight: FontWeight.w600),
    ),
    dividerTheme: const DividerThemeData(color: HM.line, thickness: 1, space: 1),
    appBarTheme: const AppBarTheme(
      backgroundColor: HM.bg,
      surfaceTintColor: Colors.transparent,
      foregroundColor: HM.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(fontFamily: 'Inter', fontSize: 18, fontWeight: FontWeight.w700, color: HM.ink, letterSpacing: -0.3),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: HM.line)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: HM.line)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: HM.primary, width: 1.6)),
      labelStyle: const TextStyle(color: HM.muted, fontWeight: FontWeight.w500),
      prefixIconColor: HM.muted,
      suffixIconColor: HM.muted,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      backgroundColor: HM.ink,
      contentTextStyle: const TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w500, color: Colors.white),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: HM.primary, linearTrackColor: HM.primarySoft),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
    }),
  );
}
