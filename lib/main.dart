import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import 'core/app_state.dart';
import 'core/theme.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'widgets/ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.white,
    systemNavigationBarIconBrightness: Brightness.dark,
  ));
  final state = AppState();
  runApp(HmMathsApp(state: state));
  await state.bootstrap();
}

class HmMathsApp extends StatelessWidget {
  const HmMathsApp({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: MaterialApp(
        title: 'HM Maths',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        builder: (context, child) {
          // Respect the phone's text size, but never so big that buttons break.
          final mq = MediaQuery.of(context);
          return MediaQuery(
            data: mq.copyWith(textScaler: mq.textScaler.clamp(minScaleFactor: 1.0, maxScaleFactor: 1.3)),
            child: child!,
          );
        },
        home: const RootGate(),
      ),
    );
  }
}

/// Splash while the saved session loads, then the login screen or the app.
class RootGate extends StatelessWidget {
  const RootGate({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final Widget page;
    if (!app.ready) {
      page = const SplashScreen(key: ValueKey('splash'));
    } else if (!app.signedIn) {
      page = const LoginScreen(key: ValueKey('login'));
    } else {
      page = const HomeShell(key: ValueKey('home'));
    }
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      switchInCurve: Curves.easeOutCubic,
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: ScaleTransition(scale: Tween(begin: 0.98, end: 1.0).animate(anim), child: child),
      ),
      child: page,
    );
  }
}

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: HM.heroGradient),
        child: Stack(children: [
          const Positioned.fill(child: GlowBackdrop(dark: true)),
          Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const AppLogo(size: 84)
                  .animate()
                  .fadeIn(duration: 400.ms)
                  .scale(begin: const Offset(0.85, 0.85), duration: 600.ms, curve: Curves.easeOutCubic),
              const SizedBox(height: 18),
              const Text('HM Maths', style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.8))
                  .animate()
                  .fadeIn(delay: 200.ms, duration: 400.ms)
                  .slideY(begin: 0.2, end: 0, curve: Curves.easeOutCubic),
              const SizedBox(height: 30),
              const LoadingDots(color: Colors.white).animate().fadeIn(delay: 450.ms),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// The round "hm" mark (the website's built-in logo), drawn in code so it stays crisp.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 64});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: [BoxShadow(color: const Color(0xFF0F172A).withValues(alpha: 0.18), blurRadius: 24, offset: const Offset(0, 10))],
      ),
      alignment: Alignment.center,
      child: Text('hm',
          style: TextStyle(color: HM.primary, fontSize: size * 0.44, fontWeight: FontWeight.w800, letterSpacing: -size * 0.04, height: 1)),
    );
  }
}
