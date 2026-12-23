import 'package:flutter/material.dart';
import 'package:step_counting/screens/home/home_screen.dart';
import 'package:step_counting/screens/reports/reports_screen.dart';
import 'package:step_counting/screens/settings/settings_screen.dart';
import 'package:step_counting/services/settings_store.dart';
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
  final _store = SettingsStore.instance;

  @override
  void initState() {
    super.initState();
    _store.notifier.addListener(_onSettingsChanged);
    _store.initializeOnboarding(
      firstName: widget.firstName,
      gender: widget.gender,
      heightCm: widget.heightCm,
      goal: widget.initialGoal,
    );
  }

  void _onSettingsChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _store.notifier.removeListener(_onSettingsChanged);
    super.dispose();
  }

  void _openReports() {
    setState(() => _selectedIndex = 1);
  }

  @override
  Widget build(BuildContext context) {
    final settings = _store.value;
    final urdu = settings.localeCode == 'ur';
    final pages = [
      HomeScreen(
        firstName: settings.firstName,
        gender: settings.gender,
        heightCm: settings.heightCm,
        initialGoal: settings.dailyGoal,
        waterGoal: settings.waterGoal,
        distanceUnit: settings.distanceUnit,
        waterUnit: settings.waterUnit,
        onOpenReports: _openReports,
      ),
      ReportsScreen(
        heightCm: settings.heightCm,
        distanceUnit: settings.distanceUnit,
      ),
      const SettingsScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: pages),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.cardOf(context),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryOf(context).withValues(alpha: 0.08),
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
            backgroundColor: AppColors.cardOf(context),
            indicatorColor: AppColors.secondaryOf(context),
            elevation: 0,
            onDestinationSelected: (index) {
              setState(() => _selectedIndex = index);
            },
            destinations: [
              NavigationDestination(
                icon: const Icon(Icons.directions_walk_outlined),
                selectedIcon: const Icon(Icons.directions_walk_rounded),
                label: urdu ? 'گھر' : 'Home',
              ),
              NavigationDestination(
                icon: const Icon(Icons.analytics_outlined),
                selectedIcon: const Icon(Icons.analytics_rounded),
                label: urdu ? 'رپورٹس' : 'Reports',
              ),
              NavigationDestination(
                icon: const Icon(Icons.settings_outlined),
                selectedIcon: const Icon(Icons.settings_rounded),
                label: urdu ? 'ترتیبات' : 'Settings',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
