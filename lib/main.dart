import 'dart:async';

import 'package:flutter/material.dart';
import 'package:step_counting/l10n/app_strings.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:local_auth/local_auth.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:step_counting/l10n/app_localizations.dart';
import 'package:step_counting/navigation/main_navigation.dart';
import 'package:step_counting/services/measurement_formatters.dart';
import 'package:step_counting/services/settings_store.dart';
import 'package:step_counting/services/step_tracking_service.dart';
import 'package:step_counting/theme/app_colors.dart';
import 'package:step_counting/theme/app_theme.dart';
import 'package:step_counting/widgets/step_track_logo.dart';

void main() {
  runApp(const StepTrackApp());
}

class StepTrackApp extends StatefulWidget {
  const StepTrackApp({super.key});
  @override
  State<StepTrackApp> createState() => _StepTrackAppState();
}

class _StepTrackAppState extends State<StepTrackApp> {
  final _store = SettingsStore.instance;
  bool _loading = true;
  String? _initializationError;

  @override
  void initState() {
    super.initState();
    unawaited(StepTrackingService.instance.start());
    _initialize();
    _store.notifier.addListener(_onSettingsChanged);
  }

  Future<void> _initialize() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _initializationError = null;
      });
    }
    try {
      await _store.load();
      if (mounted) setState(() => _loading = false);
    } catch (error, stackTrace) {
      debugPrint('StepTrack startup failed: $error\n$stackTrace');
      if (mounted) {
        setState(() {
          _loading = false;
          _initializationError = 'Unable to restore saved app data.';
        });
      }
    }
  }

  void _onSettingsChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _store.notifier.removeListener(_onSettingsChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = _store.value;
    return MaterialApp(
      title: 'StepTrack',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const _StepTrackScrollBehavior(),
      theme: AppTheme.light(
        highContrast: settings.highContrast,
        reduceMotion: settings.reduceMotion,
      ),
      darkTheme: AppTheme.dark(
        highContrast: settings.highContrast,
        reduceMotion: settings.reduceMotion,
      ),
      themeMode: settings.themeMode,
      locale: Locale(settings.localeCode),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        final isRtl = settings.localeCode == 'ur';
        return Directionality(
          textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(settings.accessibilityTextScale),
            ),
            child: child!,
          ),
        );
      },
      home: _loading
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : _initializationError != null
          ? StartupErrorScreen(
              message: _initializationError!,
              onRetry: _initialize,
            )
          : AppLockGate(
              child: _store.onboardingCompleted
                  ? MainNavigation(
                      firstName: settings.fullName,
                      gender: settings.gender,
                      heightCm: settings.heightCm,
                      weightKg: settings.weightKg,
                      birthday: settings.birthday,
                      initialGoal: settings.dailyGoal,
                    )
                  : const OnboardingFlow(),
            ),
    );
  }
}

class StartupErrorScreen extends StatelessWidget {
  const StartupErrorScreen({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, size: 48),
              const SizedBox(height: 16),
              LocalizedText(message, textAlign: TextAlign.center),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: () async => onRetry(),
                child: const LocalizedText('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AppLockGate extends StatefulWidget {
  const AppLockGate({super.key, required this.child});

  final Widget child;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> {
  final _store = SettingsStore.instance;
  final _auth = LocalAuthentication();
  bool _checking = true;
  bool _unlocked = false;

  @override
  void initState() {
    super.initState();
    _store.load().then((_) => _check());
  }

  Future<void> _check() async {
    if (!_store.value.appLockEnabled) {
      if (mounted) setState(() => _checking = false);
      return;
    }
    await _unlock();
  }

  Future<void> _unlock() async {
    final authenticated = await _auth.authenticate(
      localizedReason: 'Unlock StepTrack',
      biometricOnly: false,
      persistAcrossBackgrounding: true,
    );
    if (!mounted) return;
    setState(() {
      _unlocked = authenticated;
      _checking = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return Scaffold(
        backgroundColor: AppColors.backgroundOf(context),
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primaryOf(context)),
        ),
      );
    }
    if (_store.value.appLockEnabled && !_unlocked) {
      return Scaffold(
        backgroundColor: AppColors.backgroundOf(context),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  color: AppColors.primaryOf(context),
                  size: 52,
                ),
                const SizedBox(height: 18),
                LocalizedText(
                  'Unlock StepTrack',
                  style: TextStyle(
                    color: AppColors.textOf(context),
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                LocalizedText(
                  'Use your Android device authentication to continue.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.secondaryTextOf(context)),
                ),
                const SizedBox(height: 22),
                ElevatedButton(
                  onPressed: _unlock,
                  child: LocalizedText('Unlock'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return widget.child;
  }
}

class _StepTrackScrollBehavior extends MaterialScrollBehavior {
  const _StepTrackScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    if (getPlatform(context) == TargetPlatform.android) {
      return const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      );
    }
    return super.getScrollPhysics(context);
  }
}

class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({super.key});
  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  int _screen = 0;
  String _gender = '';
  DateTime _birthday = DateTime(DateTime.now().year - 30, 6, 15);
  bool _heightInCm = true;
  double _heightCm = 170;
  bool _weightInKg = true;
  double _weightKg = 70;
  String _fitnessGoal = '';
  String _dailyGoal = '8,000 Steps';
  bool _activityPermission = false;
  bool _notificationPermission = false;
  String _fullName = 'Friend';
  void _next() {
    setState(() => _screen++);
  }

  void _previous() {
    if (_screen > 0) setState(() => _screen--);
  }

  bool _saving = false;
  String? _saveError;

  Future<void> _openApp() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      final activityStatus = await Permission.activityRecognition.status;
      final notificationStatus = await Permission.notification.status;
      final fullName = _fullName.trim();
      final separator = fullName.indexOf(RegExp(r'\s'));
      final firstName = separator < 0
          ? (fullName.isEmpty ? 'Friend' : fullName)
          : fullName.substring(0, separator);
      final lastName = separator < 0
          ? ''
          : fullName.substring(separator).trim();
      await SettingsStore.instance.completeOnboarding(
        firstName: firstName,
        lastName: lastName,
        gender: _gender,
        heightCm: _heightCm,
        weightKg: _weightKg,
        birthday: _birthday,
        fitnessGoal: _fitnessGoal,
        goal: _parseStepGoal(_dailyGoal),
        heightUnit: _heightInCm
            ? HeightUnit.centimeters
            : HeightUnit.feetInches,
        weightUnit: _weightInKg ? WeightUnit.kilograms : WeightUnit.pounds,
        activityPermissionGranted: activityStatus.isGranted,
        notificationPermissionGranted: notificationStatus.isGranted,
      );
      if (!mounted) return;
      _navigateToMain();
    } catch (error, stackTrace) {
      debugPrint('StepTrack onboarding save failed: $error\n$stackTrace');
      if (!mounted) return;
      _navigateToMain();
    }
  }

  void _navigateToMain() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        pageBuilder: (_, animation, _) => MainNavigation(
          firstName: _fullName.trim().isEmpty ? 'Friend' : _fullName.trim(),
          gender: _gender,
          heightCm: _heightCm,
          weightKg: _weightKg,
          birthday: _birthday,
          initialGoal: _parseStepGoal(_dailyGoal),
        ),
        transitionDuration: const Duration(milliseconds: 450),
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
            child: child,
          );
        },
      ),
    );
  }

  int _parseStepGoal(String value) {
    final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(digits) ?? 8000;
  }

  @override
  Widget build(BuildContext context) {
    final screens = <Widget>[
      WelcomeScreen(
        onStart: _next,
        onNameChanged: (value) => setState(() => _fullName = value),
      ),
      GenderScreen(
        selected: _gender,
        onSelected: (value) => setState(() => _gender = value),
        onContinue: _next,
      ),
      BirthdayScreen(
        birthday: _birthday,
        onChanged: (value) => setState(() => _birthday = value),
        onContinue: _next,
      ),
      HeightScreen(
        heightCm: _heightCm,
        inCm: _heightInCm,
        onUnitChanged: (value) => setState(() => _heightInCm = value),
        onChanged: (value) => setState(() => _heightCm = value),
        onContinue: _next,
      ),
      WeightScreen(
        weightKg: _weightKg,
        inKg: _weightInKg,
        onUnitChanged: (value) => setState(() => _weightInKg = value),
        onChanged: (value) => setState(() => _weightKg = value),
        onContinue: _next,
      ),
      FitnessGoalScreen(
        selected: _fitnessGoal,
        onSelected: (value) => setState(() => _fitnessGoal = value),
        onContinue: _next,
      ),
      DailyGoalScreen(
        selected: _dailyGoal,
        onSelected: (value) => setState(() => _dailyGoal = value),
        onContinue: _next,
      ),
      PermissionsScreen(
        activityGranted: _activityPermission,
        notificationsGranted: _notificationPermission,
        onActivityChanged: (value) async {
          if (!value) {
            setState(() => _activityPermission = false);
            return;
          }
          final status = await Permission.activityRecognition.request();
          if (mounted) {
            setState(() => _activityPermission = status.isGranted);
          }
          if (status.isGranted) {
            unawaited(StepTrackingService.instance.start());
          }
        },
        onNotificationsChanged: (value) async {
          if (!value) {
            setState(() => _notificationPermission = false);
            return;
          }
          final status = await Permission.notification.request();
          if (mounted) {
            setState(() => _notificationPermission = status.isGranted);
          }
        },
        onContinue: _next,
      ),
      ReadyScreen(
        dailyGoal: _dailyGoal,
        onStart: _openApp,
        saving: _saving,
        errorText: _saveError,
      ),
    ];
    return PopScope(
      canPop: _screen == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _previous();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              if (_screen > 0 && _screen < screens.length - 1)
                OnboardingHeader(currentStep: _screen, totalSteps: 7),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 320),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) {
                    final offset = Tween<Offset>(
                      begin: const Offset(0.08, 0),
                      end: Offset.zero,
                    ).animate(animation);
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(position: offset, child: child),
                    );
                  },
                  child: KeyedSubtree(
                    key: ValueKey(_screen),
                    child: screens[_screen],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class OnboardingHeader extends StatelessWidget {
  const OnboardingHeader({
    super.key,
    required this.currentStep,
    required this.totalSteps,
  });
  final int currentStep;
  final int totalSteps;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Row(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: currentStep / totalSteps,
                minHeight: 6,
                backgroundColor: AppColors.secondaryOf(context),
                color: AppColors.primaryOf(context),
              ),
            ),
          ),
          const SizedBox(width: 16),
          LocalizedText(
            '${currentStep + 1} of ${totalSteps + 1}',
            style: TextStyle(
              color: AppColors.secondaryTextOf(context),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({
    super.key,
    required this.onStart,
    required this.onNameChanged,
  });
  final VoidCallback onStart;
  final ValueChanged<String> onNameChanged;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  String _name = '';
  String? _error;

  void _submit() {
    final name = _name.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Please enter your full name.');
      return;
    }
    if (name.runes.length < 2) {
      setState(
        () => _error = 'Please enter your full name, not a single character.',
      );
      return;
    }
    setState(() => _error = null);
    widget.onNameChanged(name);
    widget.onStart();
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingPage(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
      useIntrinsicHeight: false,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const SizedBox.shrink(),
          Column(
            children: [
              const StepTrackLogo(),
              const SizedBox(height: 16),
              LocalizedText(
                'StepTrack',
                style: TextStyle(
                  color: AppColors.textOf(context),
                  fontSize: 38,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1,
                ),
              ),
              const SizedBox(height: 4),
              LocalizedText(
                'Every Step Counts',
                style: TextStyle(
                  color: AppColors.primaryOf(context),
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 30),
              const WalkingIllustration(),
              const SizedBox(height: 22),
              TextField(
                key: const Key('full_name'),
                onChanged: (value) {
                  _name = value;
                  widget.onNameChanged(value);
                  if (_error != null) {
                    setState(() => _error = null);
                  }
                },
                onSubmitted: (_) => _submit(),
                keyboardType: TextInputType.name,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  hintText: AppStrings.translate(context, 'Your full name'),
                  errorText: _error == null
                      ? null
                      : AppStrings.translate(context, _error!),
                  prefixIcon: Icon(
                    Icons.person_outline_rounded,
                    color: AppColors.primaryOf(context),
                  ),
                  filled: true,
                  fillColor: AppColors.cardOf(context),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: AppColors.secondaryOf(context)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: AppColors.secondaryOf(context)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: AppColors.primaryOf(context)),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              LocalizedText(
                'A simpler way to move more,\nbuild healthy habits, and celebrate every step.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.secondaryTextOf(context),
                  fontSize: 15,
                  height: 1.55,
                ),
              ),
            ],
          ),
          ElevatedButton(
            key: const Key('get_started'),
            onPressed: _submit,
            child: LocalizedText('Get Started'),
          ),
        ],
      ),
    );
  }
}

class StepTrackLogo extends StatelessWidget {
  const StepTrackLogo({super.key, this.size = 72});
  final double size;
  @override
  Widget build(BuildContext context) {
    return StepTrackLogoMark(size: size);
  }
}

class WalkingIllustration extends StatelessWidget {
  const WalkingIllustration({super.key});
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 190,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 245,
            height: 150,
            decoration: BoxDecoration(
              color: AppColors.secondaryOf(context),
              borderRadius: BorderRadius.all(Radius.circular(80)),
            ),
          ),
          Positioned(
            right: 30,
            top: 20,
            child: Container(
              width: 46,
              height: 46,
              decoration: const BoxDecoration(
                color: AppColors.accent,
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            left: 32,
            bottom: 22,
            child: Container(
              width: 30,
              height: 30,
              decoration: const BoxDecoration(
                color: Color(0xFFA9DCCB),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Container(
            width: 128,
            height: 128,
            decoration: BoxDecoration(
              color: AppColors.cardOf(context),
              borderRadius: BorderRadius.circular(64),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryOf(context).withValues(alpha: 0.12),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Icon(
              Icons.directions_walk_rounded,
              color: AppColors.primaryOf(context),
              size: 72,
            ),
          ),
        ],
      ),
    );
  }
}

class GenderScreen extends StatelessWidget {
  const GenderScreen({
    super.key,
    required this.selected,
    required this.onSelected,
    required this.onContinue,
  });
  final String selected;
  final ValueChanged<String> onSelected;
  final VoidCallback onContinue;
  @override
  Widget build(BuildContext context) {
    final options = [
      ('Male', Icons.man_rounded),
      ('Female', Icons.woman_rounded),
      ('Prefer Not to Say', Icons.person_outline_rounded),
    ];
    return OnboardingPage(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const OnboardingTitle(
            title: 'Tell Us About Yourself',
            subtitle: 'This helps us personalize your step goals.',
          ),
          const SizedBox(height: 28),
          ...options.map(
            (option) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: SelectionCard(
                label: option.$1,
                icon: option.$2,
                selected: selected == option.$1,
                onTap: () => onSelected(option.$1),
              ),
            ),
          ),
          const Spacer(),
          ElevatedButton(
            onPressed: selected.isEmpty ? null : onContinue,
            child: LocalizedText('Continue'),
          ),
        ],
      ),
    );
  }
}

class BirthdayScreen extends StatelessWidget {
  const BirthdayScreen({
    super.key,
    required this.birthday,
    required this.onChanged,
    required this.onContinue,
  });
  final DateTime birthday;
  final ValueChanged<DateTime> onChanged;
  final VoidCallback onContinue;
  int get age {
    final now = DateTime.now();
    var result = now.year - birthday.year;
    if (now.month < birthday.month ||
        (now.month == birthday.month && now.day < birthday.day)) {
      result--;
    }
    return result;
  }

  Future<void> _pickDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: birthday,
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme
              .copyWith(primary: AppColors.primaryOf(context)),
        ),
        child: child!,
      ),
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final years = List.generate(100, (i) => DateTime.now().year - i);
    final months = List.generate(12, (i) => i + 1);
    final days = List.generate(
      DateUtils.getDaysInMonth(birthday.year, birthday.month),
      (i) => i + 1,
    );
    return OnboardingPage(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const OnboardingTitle(
            title: 'When Is Your Birthday?',
            subtitle: 'Your age helps us calculate a healthy pace.',
          ),
          const SizedBox(height: 30),
          Row(
            children: [
              Expanded(
                child: DateDropdown(
                  label: 'Day',
                  value: birthday.day,
                  values: days,
                  onChanged: (value) =>
                      onChanged(DateTime(birthday.year, birthday.month, value)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DateDropdown(
                  label: 'Month',
                  value: birthday.month,
                  values: months,
                  onChanged: (value) =>
                      onChanged(DateTime(birthday.year, value, birthday.day)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DateDropdown(
                  label: 'Year',
                  value: birthday.year,
                  values: years,
                  onChanged: (value) =>
                      onChanged(DateTime(value, birthday.month, birthday.day)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: () => _pickDate(context),
            icon: const Icon(Icons.calendar_month_rounded),
            label: LocalizedText('Open date picker'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primaryOf(context),
              minimumSize: const Size.fromHeight(52),
              side: BorderSide(color: AppColors.secondaryOf(context)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          const SizedBox(height: 24),
          AgeCard(age: age),
          const Spacer(),
          ElevatedButton(
            onPressed: onContinue,
            child: LocalizedText('Continue'),
          ),
        ],
      ),
    );
  }
}

class DateDropdown extends StatelessWidget {
  const DateDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.values,
    required this.onChanged,
  });
  final String label;
  final int value;
  final List<int> values;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.secondaryOf(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LocalizedText(
            label,
            style: TextStyle(
              color: AppColors.secondaryTextOf(context),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              value: value,
              isExpanded: true,
              icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
              items: values
                  .map(
                    (item) => DropdownMenuItem(
                      value: item,
                      child: LocalizedText(
                        item.toString().padLeft(2, '0'),
                        style: TextStyle(
                          color: AppColors.textOf(context),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) onChanged(value);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class AgeCard extends StatelessWidget {
  const AgeCard({super.key, required this.age});
  final int age;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.secondaryOf(context),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.cardOf(context),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.cake_rounded,
              color: AppColors.primaryOf(context),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LocalizedText(
                  'Your age',
                  style: TextStyle(
                    color: AppColors.secondaryTextOf(context),
                    fontSize: 13,
                  ),
                ),
                LocalizedText(
                  '$age ${AppStrings.translate(context, 'years')}',
                  style: TextStyle(
                    color: AppColors.textOf(context),
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class HeightScreen extends StatelessWidget {
  const HeightScreen({
    super.key,
    required this.heightCm,
    required this.inCm,
    required this.onUnitChanged,
    required this.onChanged,
    required this.onContinue,
  });
  final double heightCm;
  final bool inCm;
  final ValueChanged<bool> onUnitChanged;
  final ValueChanged<double> onChanged;
  final VoidCallback onContinue;
  @override
  Widget build(BuildContext context) {
    final displayHeight = inCm
        ? heightCm.toStringAsFixed(0)
        : MeasurementFormatters.heightFeetInches(heightCm);
    final displayUnit = inCm ? 'CM' : 'FT / IN';
    return OnboardingPage(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const OnboardingTitle(
            title: 'How Tall Are You?',
            subtitle: 'We use this to estimate your walking stride.',
          ),
          const SizedBox(height: 24),
          UnitToggle(
            first: 'CM',
            second: 'FT / IN',
            firstSelected: inCm,
            onChanged: onUnitChanged,
          ),
          const SizedBox(height: 42),
          Center(
            child: Column(
              children: [
                LocalizedText(
                  displayHeight,
                  style: TextStyle(
                    color: AppColors.textOf(context),
                    fontSize: 64,
                    height: 1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -2,
                  ),
                ),
                const SizedBox(height: 8),
                LocalizedText(
                  displayUnit,
                  style: TextStyle(
                    color: AppColors.secondaryTextOf(context),
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 42),
          Slider(
            value: heightCm,
            min: 120,
            max: 220,
            divisions: 100,
            activeColor: AppColors.primaryOf(context),
            inactiveColor: AppColors.secondaryOf(context),
            onChanged: onChanged,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              LocalizedText(
                inCm ? '120 CM' : MeasurementFormatters.heightFeetInches(120),
                style: TextStyle(color: AppColors.secondaryTextOf(context)),
              ),
              LocalizedText(
                inCm ? '220 CM' : MeasurementFormatters.heightFeetInches(220),
                style: TextStyle(color: AppColors.secondaryTextOf(context)),
              ),
            ],
          ),
          const Spacer(),
          ElevatedButton(
            onPressed: onContinue,
            child: LocalizedText('Continue'),
          ),
        ],
      ),
    );
  }
}

class WeightScreen extends StatelessWidget {
  const WeightScreen({
    super.key,
    required this.weightKg,
    required this.inKg,
    required this.onUnitChanged,
    required this.onChanged,
    required this.onContinue,
  });
  final double weightKg;
  final bool inKg;
  final ValueChanged<bool> onUnitChanged;
  final ValueChanged<double> onChanged;
  final VoidCallback onContinue;
  @override
  Widget build(BuildContext context) {
    final displayWeight = inKg ? weightKg : weightKg * 2.20462;
    return OnboardingPage(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const OnboardingTitle(
            title: "What's Your Weight?",
            subtitle: 'This helps us better understand your activity.',
          ),
          const SizedBox(height: 24),
          UnitToggle(
            first: 'KG',
            second: 'LB',
            firstSelected: inKg,
            onChanged: onUnitChanged,
          ),
          const SizedBox(height: 42),
          Center(
            child: Column(
              children: [
                LocalizedText(
                  displayWeight.toStringAsFixed(1),
                  style: TextStyle(
                    color: AppColors.textOf(context),
                    fontSize: 64,
                    height: 1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -2,
                  ),
                ),
                const SizedBox(height: 8),
                LocalizedText(
                  inKg ? 'KG' : 'LB',
                  style: TextStyle(
                    color: AppColors.secondaryTextOf(context),
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 42),
          Slider(
            value: weightKg,
            min: 35,
            max: 180,
            divisions: 145,
            activeColor: AppColors.primaryOf(context),
            inactiveColor: AppColors.secondaryOf(context),
            onChanged: onChanged,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              LocalizedText(
                '35 KG',
                style: TextStyle(color: AppColors.secondaryTextOf(context)),
              ),
              LocalizedText(
                '180 KG',
                style: TextStyle(color: AppColors.secondaryTextOf(context)),
              ),
            ],
          ),
          const Spacer(),
          ElevatedButton(
            onPressed: onContinue,
            child: LocalizedText('Continue'),
          ),
        ],
      ),
    );
  }
}

class UnitToggle extends StatelessWidget {
  const UnitToggle({
    super.key,
    required this.first,
    required this.second,
    required this.firstSelected,
    required this.onChanged,
  });
  final String first;
  final String second;
  final bool firstSelected;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: AppColors.secondaryOf(context),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: UnitButton(
              label: first,
              selected: firstSelected,
              onTap: () => onChanged(true),
            ),
          ),
          Expanded(
            child: UnitButton(
              label: second,
              selected: !firstSelected,
              onTap: () => onChanged(false),
            ),
          ),
        ],
      ),
    );
  }
}

class UnitButton extends StatelessWidget {
  const UnitButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.cardOf(context) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.primaryOf(context).withValues(alpha: 0.08),
                    blurRadius: 8,
                  ),
                ]
              : null,
        ),
        alignment: Alignment.center,
        child: LocalizedText(
          label,
          style: TextStyle(
            color: selected
                ? AppColors.primaryOf(context)
                : AppColors.secondaryTextOf(context),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class FitnessGoalScreen extends StatelessWidget {
  const FitnessGoalScreen({
    super.key,
    required this.selected,
    required this.onSelected,
    required this.onContinue,
  });
  final String selected;
  final ValueChanged<String> onSelected;
  final VoidCallback onContinue;
  @override
  Widget build(BuildContext context) {
    final options = [
      ('Daily Walking', Icons.directions_walk_rounded),
      ('Improve Daily Activity', Icons.trending_up_rounded),
      ('Build a Walking Habit', Icons.calendar_month_rounded),
      ('General Fitness', Icons.favorite_rounded),
    ];
    return OnboardingPage(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const OnboardingTitle(
            title: "What's Your Fitness Goal?",
            subtitle: 'Choose the goal that feels right for you.',
          ),
          const SizedBox(height: 24),
          ...options.map(
            (option) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SelectionCard(
                label: option.$1,
                icon: option.$2,
                selected: selected == option.$1,
                onTap: () => onSelected(option.$1),
              ),
            ),
          ),
          const Spacer(),
          ElevatedButton(
            onPressed: selected.isEmpty ? null : onContinue,
            child: LocalizedText('Continue'),
          ),
        ],
      ),
    );
  }
}

class DailyGoalScreen extends StatelessWidget {
  const DailyGoalScreen({
    super.key,
    required this.selected,
    required this.onSelected,
    required this.onContinue,
  });
  final String selected;
  final ValueChanged<String> onSelected;
  final VoidCallback onContinue;
  Future<void> _showCustomGoal(BuildContext context) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: LocalizedText('Custom daily goal'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            hintText: AppStrings.translate(context, 'e.g. 7,500'),
            suffixText: AppStrings.translate(context, 'steps'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: LocalizedText('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final value = controller.text.trim();
              Navigator.pop(context, value.isEmpty ? null : '$value Steps');
            },
            child: LocalizedText('Set Goal'),
          ),
        ],
      ),
    );
    if (result != null) onSelected(result);
  }

  @override
  Widget build(BuildContext context) {
    final options = [
      '3,000 Steps',
      '5,000 Steps',
      '8,000 Steps',
      '10,000 Steps',
    ];
    return OnboardingPage(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const OnboardingTitle(
            title: 'Set Your Daily Goal',
            subtitle: 'Start with a goal that feels achievable.',
          ),
          const SizedBox(height: 24),
          ...options.map(
            (option) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: GoalCard(
                label: option,
                selected: selected == option,
                onTap: () => onSelected(option),
              ),
            ),
          ),
          GoalCard(
            label: selected.contains('Steps') && !options.contains(selected)
                ? selected
                : 'Custom Goal',
            icon: Icons.tune_rounded,
            selected: selected.contains('Steps') && !options.contains(selected),
            onTap: () => _showCustomGoal(context),
          ),
          const Spacer(),
          ElevatedButton(
            onPressed: onContinue,
            child: LocalizedText('Continue'),
          ),
        ],
      ),
    );
  }
}

class PermissionsScreen extends StatelessWidget {
  const PermissionsScreen({
    super.key,
    required this.activityGranted,
    required this.notificationsGranted,
    required this.onActivityChanged,
    required this.onNotificationsChanged,
    required this.onContinue,
  });
  final bool activityGranted;
  final bool notificationsGranted;
  final ValueChanged<bool> onActivityChanged;
  final ValueChanged<bool> onNotificationsChanged;
  final VoidCallback onContinue;
  @override
  Widget build(BuildContext context) {
    return OnboardingPage(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const OnboardingTitle(
            title: "Let's Track Your Steps",
            subtitle: 'A couple of permissions help StepTrack work smoothly.',
          ),
          const SizedBox(height: 28),
          PermissionCard(
            icon: Icons.directions_walk_rounded,
            title: 'Physical Activity',
            description: 'Count your steps throughout the day and keep your progress up to date.',
            granted: activityGranted,
            onChanged: onActivityChanged,
          ),
          const SizedBox(height: 16),
          PermissionCard(
            icon: Icons.notifications_none_rounded,
            title: 'Notifications',
            description:
                'Get gentle reminders to move. This permission is optional.',
            granted: notificationsGranted,
            optional: true,
            onChanged: onNotificationsChanged,
          ),
          const Spacer(),
          ElevatedButton(
            onPressed: onContinue,
            child: LocalizedText('Continue'),
          ),
        ],
      ),
    );
  }
}

class ReadyScreen extends StatelessWidget {
  const ReadyScreen({
    super.key,
    required this.dailyGoal,
    required this.onStart,
    required this.saving,
    this.errorText,
  });
  final String dailyGoal;
  final Future<void> Function() onStart;
  final bool saving;
  final String? errorText;
  @override
  Widget build(BuildContext context) {
    return OnboardingPage(
      padding: const EdgeInsets.fromLTRB(24, 34, 24, 28),
      child: Column(
        children: [
          const Spacer(),
          Container(
            width: 116,
            height: 116,
            decoration: BoxDecoration(
              color: AppColors.secondaryOf(context),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.verified_rounded,
              size: 64,
              color: AppColors.primaryOf(context),
            ),
          ),
          const SizedBox(height: 28),
          LocalizedText(
            'Your journey is ready',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textOf(context),
              fontSize: 30,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.7,
            ),
          ),
          const SizedBox(height: 10),
          LocalizedText(
            'Welcome to StepTrack. Every step you take\nmoves you closer to a healthier you.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.secondaryTextOf(context),
              fontSize: 15,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 34),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: AppColors.cardOf(context),
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryOf(context).withValues(alpha: 0.08),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.secondaryOf(context),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.flag_rounded,
                    color: AppColors.primaryOf(context),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LocalizedText(
                        'Your daily goal',
                        style: TextStyle(
                          color: AppColors.secondaryTextOf(context),
                          fontSize: 13,
                        ),
                      ),
                      LocalizedText(
                        dailyGoal,
                        style: TextStyle(
                          color: AppColors.textOf(context),
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          if (errorText != null) ...[
            LocalizedText(
              errorText!,
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textOf(context), fontSize: 13),
            ),
            const SizedBox(height: 12),
          ],
          ElevatedButton(
            onPressed: saving ? null : () async => onStart(),
            child: saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : LocalizedText('Start Walking'),
          ),
        ],
      ),
    );
  }
}

class OnboardingPage extends StatelessWidget {
  const OnboardingPage({
    super.key,
    required this.child,
    required this.padding,
    this.useIntrinsicHeight = true,
  });
  final Widget child;
  final EdgeInsets padding;
  final bool useIntrinsicHeight;
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final minHeight = (constraints.maxHeight - padding.vertical)
            .clamp(0.0, double.infinity);
        return SingleChildScrollView(
          padding: padding,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: useIntrinsicHeight ? IntrinsicHeight(child: child) : child,
          ),
        );
      },
    );
  }
}

class OnboardingTitle extends StatelessWidget {
  const OnboardingTitle({
    super.key,
    required this.title,
    required this.subtitle,
  });
  final String title;
  final String subtitle;
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LocalizedText(title, style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 10),
        LocalizedText(subtitle, style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }
}

class SelectionCard extends StatelessWidget {
  const SelectionCard({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.secondaryOf(context)
              : AppColors.cardOf(context),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected
                ? AppColors.primaryOf(context)
                : AppColors.secondaryOf(context),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: selected
                    ? AppColors.cardOf(context)
                    : AppColors.secondaryOf(context),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.primaryOf(context)),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: LocalizedText(
                label,
                style: TextStyle(
                  color: AppColors.textOf(context),
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: selected
                  ? Icon(
                      Icons.check_circle_rounded,
                      key: ValueKey(true),
                      color: AppColors.primaryOf(context),
                    )
                  : Icon(
                      Icons.circle_outlined,
                      key: ValueKey(false),
                      color: AppColors.secondaryTextOf(context),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class GoalCard extends StatelessWidget {
  const GoalCard({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon = Icons.directions_walk_rounded,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.secondaryOf(context)
              : AppColors.cardOf(context),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected
                ? AppColors.primaryOf(context)
                : AppColors.secondaryOf(context),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primaryOf(context)),
            const SizedBox(width: 14),
            Expanded(
              child: LocalizedText(
                label,
                style: TextStyle(
                  color: AppColors.textOf(context),
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (selected)
              Icon(
                Icons.check_circle_rounded,
                color: AppColors.primaryOf(context),
              )
            else
              Icon(
                Icons.circle_outlined,
                color: AppColors.secondaryTextOf(context),
              ),
          ],
        ),
      ),
    );
  }
}

class PermissionCard extends StatelessWidget {
  const PermissionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.granted,
    required this.onChanged,
    this.optional = false,
  });
  final IconData icon;
  final String title;
  final String description;
  final bool granted;
  final ValueChanged<bool> onChanged;
  final bool optional;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.secondaryOf(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.secondaryOf(context),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: AppColors.primaryOf(context)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LocalizedText(
                      title,
                      style: TextStyle(
                        color: AppColors.textOf(context),
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (optional)
                      LocalizedText(
                        'Optional',
                        style: TextStyle(
                          color: AppColors.secondaryTextOf(context),
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: granted,
                activeTrackColor: AppColors.accent,
                activeThumbColor: AppColors.cardOf(context),
                onChanged: onChanged,
              ),
            ],
          ),
          const SizedBox(height: 12),
          LocalizedText(
            description,
            style: TextStyle(
              color: AppColors.secondaryTextOf(context),
              fontSize: 13,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}
