import 'package:flutter/material.dart';
import 'package:step_counting/l10n/app_localizations.dart';
import 'package:step_counting/screens/home/home_screen.dart';
import 'package:step_counting/screens/reports/reports_screen.dart';
import 'package:step_counting/screens/settings/settings_screen.dart';
import 'package:step_counting/navigation/tutorial_overlay.dart';
import 'package:step_counting/services/settings_store.dart';
import 'package:step_counting/theme/app_colors.dart';
import 'package:step_counting/widgets/step_track_logo.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({
    super.key,
    required this.firstName,
    required this.gender,
    required this.heightCm,
    required this.initialGoal,
    this.weightKg = 70,
    this.birthday,
  });

  final String firstName;
  final String gender;
  final double heightCm;
  final int initialGoal;
  final double weightKg;
  final DateTime? birthday;

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;
  final _store = SettingsStore.instance;
  final _stepCounterKey = GlobalKey();
  final _dailyGoalKey = GlobalKey();
  final _waterKey = GlobalKey();
  final _homeKey = GlobalKey();
  final _streakKey = GlobalKey();
  final _reportsKey = GlobalKey();
  final _achievementsKey = GlobalKey();
  final _settingsKey = GlobalKey();
  final _homeScrollController = ScrollController();
  final _reportsScrollController = ScrollController();
  bool _tutorialVisible = false;
  TutorialStep _tutorialStep = TutorialStep.home;
  Rect _tutorialTarget = Rect.zero;

  @override
  void initState() {
    super.initState();
    _store.notifier.addListener(_onSettingsChanged);
    _store
        .initializeOnboarding(
          firstName: widget.firstName,
          gender: widget.gender,
          heightCm: widget.heightCm,
          goal: widget.initialGoal,
          birthday: widget.birthday,
          weightKg: widget.weightKg,
        )
        .then((_) => _checkTutorial());
  }

  void _onSettingsChanged() {
    if (!mounted) return;
    final shouldReplay = !_store.value.tutorialCompleted;
    final shouldStart = shouldReplay && !_tutorialVisible;
    setState(() {
      if (shouldStart) {
        _tutorialStep = TutorialStep.home;
        _selectedIndex = 0;
        _tutorialTarget = Rect.zero;
        _tutorialVisible = true;
      }
    });
    if (shouldStart) {
      _scheduleTutorialTargetUpdate();
    }
  }

  void _checkTutorial() {
    if (!mounted || _store.value.tutorialCompleted) return;
    setState(() {
      _tutorialStep = TutorialStep.home;
      _selectedIndex = 0;
      _tutorialTarget = Rect.zero;
      _tutorialVisible = true;
    });
    _scheduleTutorialTargetUpdate();
  }

  Future<void> _completeTutorial() async {
    if (!mounted) return;
    setState(() {
      _tutorialVisible = false;
      _tutorialTarget = Rect.zero;
    });
    await _store.completeTutorial();
  }

  Future<void> _finishTutorial() async {
    if (!mounted) return;
    setState(() {
      _selectedIndex = 0;
      _tutorialStep = TutorialStep.home;
      _tutorialTarget = Rect.zero;
    });
    await _completeTutorial();
  }

  void _goTutorialStep(TutorialStep step) {
    if (!mounted) return;
    setState(() {
      _tutorialStep = step;
      _selectedIndex = step.tabIndex;
      _tutorialTarget = Rect.zero;
    });
    _scrollToTutorialTarget(step);
  }

  void _scrollToTutorialTarget(TutorialStep step) {
    final controller = switch (step) {
      TutorialStep.home ||
      TutorialStep.stepCounter ||
      TutorialStep.dailyGoal ||
      TutorialStep.water ||
      TutorialStep.streak => _homeScrollController,
      TutorialStep.reports ||
      TutorialStep.achievements => _reportsScrollController,
      TutorialStep.settings => null,
    };
    if (controller == null || !controller.hasClients) {
      _scheduleTutorialTargetUpdate();
      return;
    }
    final fraction = switch (step) {
      TutorialStep.dailyGoal => .55,
      TutorialStep.water => 1.0,
      TutorialStep.achievements => 1.0,
      _ => 0.0,
    };
    final offset = controller.position.maxScrollExtent * fraction;
    controller
        .animateTo(
          offset,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
        )
        .whenComplete(_scheduleTutorialTargetUpdate);
  }

  void _scheduleTutorialTargetUpdate({int attempt = 0}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_tutorialVisible) return;
      final found = _updateTutorialTarget();
      if (!found && attempt < 8) {
        Future<void>.delayed(const Duration(milliseconds: 80), () {
          if (mounted && _tutorialVisible) {
            _scheduleTutorialTargetUpdate(attempt: attempt + 1);
          }
        });
      }
    });
  }

  bool _updateTutorialTarget() {
    final key = switch (_tutorialStep) {
      TutorialStep.home => _homeKey,
      TutorialStep.stepCounter => _stepCounterKey,
      TutorialStep.dailyGoal => _dailyGoalKey,
      TutorialStep.water => _waterKey,
      TutorialStep.reports => _reportsKey,
      TutorialStep.achievements => _achievementsKey,
      TutorialStep.streak => _streakKey,
      TutorialStep.settings => _settingsKey,
    };
    final renderObject = key.currentContext?.findRenderObject();
    if (renderObject is! RenderBox ||
        !renderObject.hasSize ||
        renderObject.size.isEmpty) {
      return false;
    }
    final rect = renderObject.localToGlobal(Offset.zero) & renderObject.size;
    if (!mounted) return false;
    setState(() => _tutorialTarget = rect);
    return true;
  }

  @override
  void dispose() {
    _store.notifier.removeListener(_onSettingsChanged);
    _homeScrollController.dispose();
    _reportsScrollController.dispose();
    super.dispose();
  }

  void _openReports() {
    setState(() => _selectedIndex = 1);
  }

  @override
  Widget build(BuildContext context) {
    final settings = _store.value;
    final l10n = Localizations.of<AppLocalizations>(
      context,
      AppLocalizations,
    );
    final pages = [
      HomeScreen(
        firstName: settings.firstName,
        gender: settings.gender,
        heightCm: settings.heightCm,
        weightKg: settings.weightKg,
        initialGoal: settings.dailyGoal,
        waterGoal: settings.waterGoal,
        distanceUnit: settings.distanceUnit,
        waterUnit: settings.waterUnit,
        onOpenReports: _openReports,
        homeKey: _homeKey,
        stepCounterKey: _stepCounterKey,
        dailyGoalKey: _dailyGoalKey,
        waterKey: _waterKey,
        streakKey: _streakKey,
        scrollController: _homeScrollController,
      ),
      ReportsScreen(
        heightCm: settings.heightCm,
        weightKg: settings.weightKg,
        distanceUnit: settings.distanceUnit,
        achievementsKey: _achievementsKey,
        scrollController: _reportsScrollController,
      ),
      const SettingsScreen(),
    ];

    return PopScope(
      canPop: !_tutorialVisible,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _tutorialVisible) {
          _completeTutorial();
        }
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          Scaffold(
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
                      icon: const StepTrackLogoMark(size: 24, compact: true),
                      selectedIcon: const StepTrackLogoMark(size: 24),
                      label: l10n?.home ?? 'Home',
                    ),
                    NavigationDestination(
                      key: _reportsKey,
                      icon: const Icon(Icons.analytics_outlined),
                      selectedIcon: const Icon(Icons.analytics_rounded),
                      label: l10n?.reports ?? 'Reports',
                    ),
                    NavigationDestination(
                      key: _settingsKey,
                      icon: const Icon(Icons.settings_outlined),
                      selectedIcon: const Icon(Icons.settings_rounded),
                      label: l10n?.settings ?? 'Settings',
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_tutorialVisible)
            Positioned.fill(
              child: TutorialOverlay(
                step: _tutorialStep,
                targetRect: _tutorialTarget,
                onNext: () {
                  final next = _tutorialStep.next;
                  if (next != null) _goTutorialStep(next);
                },
                onBack: () {
                  final previous = _tutorialStep.previous;
                  if (previous != null) _goTutorialStep(previous);
                },
                onSkip: _completeTutorial,
                onClose: _completeTutorial,
                onGetStarted: _finishTutorial,
              ),
            ),
        ],
      ),
    );
  }
}
