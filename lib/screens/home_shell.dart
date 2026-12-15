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

class _NavBar extends StatelessWidget {
  const _NavBar({required this.index, required this.onTap, required this.items});
  final int index;
  final ValueChanged<int> onTap;
  final List<({IconData icon, IconData active, String label})> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: HM.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      if (i != index) HapticFeedback.selectionClick();
                      onTap(i);
                    },
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                        width: i == index ? 60 : 44,
                        height: 32,
                        decoration: BoxDecoration(
                          color: i == index ? HM.primarySoft : Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        alignment: Alignment.center,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: Icon(
                            i == index ? items[i].active : items[i].icon,
                            key: ValueKey(i == index),
                            size: 23,
                            color: i == index ? HM.primary : HM.muted,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 200),
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          fontWeight: i == index ? FontWeight.w700 : FontWeight.w500,
                          color: i == index ? HM.primary : HM.muted,
                        ),
                        child: Text(items[i].label, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                    ]),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
