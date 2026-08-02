import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'app_bottom_nav.dart';

class AppShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const AppShell({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F4FA),
      // Centralized Body: GoRouter injects the active tab's screen here.
      body: navigationShell,
      // Centralized Footer: Always stays at the bottom, never flickers on tab switch.
      bottomNavigationBar: AppBottomNav(
        selectedIndex: navigationShell.currentIndex,
        activeColor: const Color(0xFF4B1FBF),
        onTap: (index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
      ),
    );
  }
}
