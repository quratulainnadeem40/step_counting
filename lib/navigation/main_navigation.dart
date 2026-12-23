import 'package:flutter/material.dart';
import 'package:step_counting/screens/home/home_screen.dart';
import 'package:step_counting/screens/reports/reports_screen.dart';
import 'package:step_counting/screens/settings/settings_screen.dart';
import 'package:step_counting/theme/app_colors.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({
    super.key,
    required this.firstName,
    required this.gender,
    required this.heightCm,
    required this.initialGoal,
  });

  final String firstName;
  final String gender;
  final double heightCm;
  final int initialGoal;

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;

  void _openReports() {
    setState(() => _selectedIndex = 1);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(
        firstName: widget.firstName,
        gender: widget.gender,
        heightCm: widget.heightCm,
        initialGoal: widget.initialGoal,
        onOpenReports: _openReports,
      ),
      ReportsScreen(heightCm: widget.heightCm),
      const SettingsScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: pages),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.card,
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.08),
              blurRadius: 24,
              offset: const Offset(0, -6),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: NavigationBar(
            height: 74,
            selectedIndex: _selectedIndex,
            backgroundColor: AppColors.card,
            indicatorColor: AppColors.secondary,
            elevation: 0,
            onDestinationSelected: (index) {
              setState(() => _selectedIndex = index);
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.directions_walk_outlined),
                selectedIcon: Icon(Icons.directions_walk_rounded),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.analytics_outlined),
                selectedIcon: Icon(Icons.analytics_rounded),
                label: 'Reports',
              ),
              NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings_rounded),
                label: 'Settings',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
