import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../core/theme.dart';
import 'classes_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'tests_screen.dart';

/// The four big tabs at the bottom: Home, Classes, Tests, Me.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  int _testsTab = 0;

  void go(int tab, {int testsTab = 0}) {
    HapticFeedback.selectionClick();
    setState(() {
      _tab = tab;
      _testsTab = testsTab;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(onGo: go),
      const ClassesScreen(),
      TestsScreen(key: ValueKey('tests$_testsTab'), initialTab: _testsTab),
      const ProfileScreen(),
    ];
    return Scaffold(
      extendBody: true,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 320),
        switchInCurve: Curves.easeOutCubic,
        transitionBuilder: (child, anim) => FadeTransition(
          opacity: anim,
          child: SlideTransition(position: Tween(begin: const Offset(0, 0.02), end: Offset.zero).animate(anim), child: child),
        ),
        child: KeyedSubtree(key: ValueKey(_tab), child: pages[_tab]),
      ),
      bottomNavigationBar: _NavBar(
        index: _tab,
        onTap: (i) => go(i),
        items: [
          (icon: Icons.home_outlined, active: Icons.home_rounded, label: context.t('home')),
          (icon: Icons.menu_book_outlined, active: Icons.menu_book_rounded, label: context.t('classes')),
          (icon: Icons.assignment_outlined, active: Icons.assignment_rounded, label: context.t('tests')),
          (icon: Icons.person_outline_rounded, active: Icons.person_rounded, label: context.t('me')),
        ],
      ),
    );
  }
}

/// Floating pill at the bottom. The active tab sits in a white circle.
class _NavBar extends StatelessWidget {
  const _NavBar({required this.index, required this.onTap, required this.items});
  final int index;
  final ValueChanged<int> onTap;
  final List<({IconData icon, IconData active, String label})> items;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 14),
      child: Center(
        heightFactor: 1,
        child: Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: const Color(0xF22A2A2F),
            borderRadius: BorderRadius.circular(40),
            border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.5), blurRadius: 30, offset: const Offset(0, 12))],
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            for (var i = 0; i < items.length; i++)
              Semantics(
                button: true,
                selected: i == index,
                label: items[i].label,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    if (i != index) HapticFeedback.selectionClick();
                    onTap(i);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    width: 58,
                    height: 58,
                    margin: EdgeInsets.only(right: i == items.length - 1 ? 0 : 6),
                    decoration: BoxDecoration(color: i == index ? Colors.white : Colors.transparent, shape: BoxShape.circle),
                    alignment: Alignment.center,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: Icon(
                        i == index ? items[i].active : items[i].icon,
                        key: ValueKey(i == index),
                        size: 25,
                        color: i == index ? HM.paperInk : HM.ink.withValues(alpha: 0.85),
                      ),
                    ),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}
