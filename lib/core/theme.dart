import 'package:material_ui/material_ui.dart';

/// HM Maths colours: a near-black app with #2563eb as the main colour and lime as the one bright highlight.
class HM {
  HM._();
  // Brand
  static const Color primary = Color(0xFF2563EB);
  static const Color primaryDark = Color(0xFF1D4ED8);
  static const Color primaryDeep = Color(0xFF1E3A8A);
  static const Color primarySoft = Color(0xFF1A2A52); // blue tint on dark
  static const Color primaryMist = Color(0xFF121B33);
  static const Color lime = Color(0xFFD4F35A);
  static const Color onLime = Color(0xFF0D0D0F);

  // Dark surfaces
  static const Color bg = Color(0xFF0D0D0F);
  static const Color surface = Color(0xFF1A1A1D);
  static const Color surface2 = Color(0xFF25252A);
  static const Color line = Color(0xFF2C2C31);

  // Light surfaces (headers of detail screens, the sign-in top)
  static const Color paper = Color(0xFFF4F4F5);
  static const Color paperInk = Color(0xFF0D0D0F);
  static const Color paperMuted = Color(0xFF6B6B73);

  // Text on dark
  static const Color ink = Color(0xFFF5F5F7);
  static const Color body = Color(0xFFCFCFD5);
  static const Color muted = Color(0xFF8E8E97);
  static const Color subtle = Color(0xFF5F5F68);

  // Status
  static const Color success = Color(0xFF34D399);
  static const Color successSoft = Color(0xFF0F2E22);
  static const Color warning = Color(0xFFFBBF24);
  static const Color warningSoft = Color(0xFF33290E);
  static const Color danger = Color(0xFFF87171);
  static const Color dangerSoft = Color(0xFF3A1717);
  static const Color sun = Color(0xFFFACC15);
  static const Color pink = Color(0xFFF472B6);
  static const Color violet = Color(0xFFA78BFA);
  static const Color teal = Color(0xFF2DD4BF);
  static const Color orange = Color(0xFFFB923C);

  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2F6BF0), primary, Color(0xFF1C47C9)],
  );

  static const double radius = 24;
  static const double radiusLg = 30;

  /// Cards sit flat on the dark background.
  static List<BoxShadow> softShadow([Color c = Colors.black]) => const [];

  /// A coloured glow under the main buttons.
  static List<BoxShadow> glow(Color c) => [BoxShadow(color: c.withValues(alpha: 0.35), blurRadius: 24, offset: const Offset(0, 10))];
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: HM.primary,
    brightness: Brightness.dark,
    primary: HM.primary,
    surface: HM.surface,
    onSurface: HM.ink,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, scaffoldBackgroundColor: HM.bg, fontFamily: 'Inter');
  final text = base.textTheme.apply(bodyColor: HM.ink, displayColor: HM.ink, fontFamily: 'Inter');
  return base.copyWith(
    textTheme: text.copyWith(
      displaySmall: text.displaySmall?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -1.2, height: 1.1),
      headlineMedium: text.headlineMedium?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.9, fontSize: 28),
      headlineSmall: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.6, fontSize: 23),
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.4, fontSize: 20),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600, letterSpacing: -0.2),
      bodyLarge: text.bodyLarge?.copyWith(fontSize: 16, height: 1.5, color: HM.body),
      bodyMedium: text.bodyMedium?.copyWith(fontSize: 14.5, height: 1.5, color: HM.body),
      labelLarge: text.labelLarge?.copyWith(fontWeight: FontWeight.w600),
    ),
    iconTheme: const IconThemeData(color: HM.ink),
    dividerTheme: const DividerThemeData(color: HM.line, thickness: 1, space: 1),
    appBarTheme: const AppBarTheme(
      backgroundColor: HM.bg,
      surfaceTintColor: Colors.transparent,
      foregroundColor: HM.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(fontFamily: 'Inter', fontSize: 19, fontWeight: FontWeight.w700, color: HM.ink, letterSpacing: -0.4),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: HM.surface2,
      contentPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 19),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: const BorderSide(color: HM.primary, width: 1.6)),
      hintStyle: const TextStyle(color: HM.muted, fontWeight: FontWeight.w500),
      labelStyle: const TextStyle(color: HM.muted, fontWeight: FontWeight.w500),
      floatingLabelStyle: const TextStyle(color: HM.ink, fontWeight: FontWeight.w600),
      prefixIconColor: HM.muted,
      suffixIconColor: HM.muted,
    ),
    textSelectionTheme: const TextSelectionThemeData(cursorColor: HM.lime, selectionHandleColor: HM.lime),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      backgroundColor: HM.paper,
      contentTextStyle: const TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w600, color: HM.paperInk),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: HM.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: HM.subtle,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: HM.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: HM.ink)),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: HM.lime, linearTrackColor: HM.surface2),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(backgroundColor: HM.bg),
      TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(backgroundColor: HM.bg),
    }),
  );
}
