import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:local_auth/local_auth.dart';
import 'package:step_counting/navigation/main_navigation.dart';
import 'package:step_counting/services/settings_store.dart';
import 'package:step_counting/theme/app_colors.dart';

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
  @override
  void initState() {
    super.initState();
    _store.load();
    _store.notifier.addListener(_onSettingsChanged);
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
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.backgroundOf(context),
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primaryOf(context),
          primary: AppColors.primaryOf(context),
          secondary: AppColors.accent,
          surface: AppColors.cardOf(context),
          contrastLevel: settings.highContrast ? 1 : 0,
        ),
        textTheme: TextTheme(
          headlineLarge: TextStyle(
            color: AppColors.textOf(context),
            fontSize: 32,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.8,
          ),
          headlineMedium: TextStyle(
            color: AppColors.textOf(context),
            fontSize: 24,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
          ),
          titleLarge: TextStyle(
            color: AppColors.textOf(context),
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
          bodyLarge: TextStyle(
            color: AppColors.textOf(context),
            fontSize: 16,
            height: 1.5,
          ),
          bodyMedium: TextStyle(
            color: AppColors.secondaryTextOf(context),
            fontSize: 14,
            height: 1.45,
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryOf(context),
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(56),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        pageTransitionsTheme: PageTransitionsTheme(
          builders: {
            TargetPlatform.android: settings.reduceMotion
                ? const _NoPageTransitionBuilder()
                : const FadeUpwardsPageTransitionsBuilder(),
          },
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF121A19),
        colorScheme: ColorScheme.fromSeed(
          brightness: Brightness.dark,
          seedColor: AppColors.primaryOf(context),
          primary: AppColors.primaryOf(context),
          secondary: AppColors.accent,
          surface: const Color(0xFF1E2927),
          contrastLevel: settings.highContrast ? 1 : 0,
        ),
        pageTransitionsTheme: PageTransitionsTheme(
          builders: {
            TargetPlatform.android: settings.reduceMotion
                ? const _NoPageTransitionBuilder()
                : const FadeUpwardsPageTransitionsBuilder(),
          },
        ),
      ),
      themeMode: settings.themeMode,
      locale: Locale(settings.localeCode),
      supportedLocales: const [Locale('en'), Locale('ur')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(settings.accessibilityTextScale),
        ),
        child: child!,
      ),
      home: const AppLockGate(child: OnboardingFlow()),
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
                Text(
                  'Unlock StepTrack',
                  style: TextStyle(
                    color: AppColors.textOf(context),
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Use your Android device authentication to continue.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.secondaryTextOf(context)),
                ),
                const SizedBox(height: 22),
                ElevatedButton(onPressed: _unlock, child: const Text('Unlock')),
              ],
            ),
          ),
        ),
      );
    }
    return widget.child;
  }
}

class _NoPageTransitionBuilder extends PageTransitionsBuilder {
  const _NoPageTransitionBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => child;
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
  String _firstName = 'Friend';
  void _next() {
    setState(() => _screen++);
  }

  void _openApp() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        pageBuilder: (_, animation, _) => MainNavigation(
          firstName: _firstName.trim().isEmpty ? 'Friend' : _firstName.trim(),
          gender: _gender,
          heightCm: _heightCm,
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
        onNameChanged: (value) => setState(() => _firstName = value),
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
        onActivityChanged: (value) =>
            setState(() => _activityPermission = value),
        onNotificationsChanged: (value) =>
            setState(() => _notificationPermission = value),
        onContinue: _next,
      ),
      ReadyScreen(dailyGoal: _dailyGoal, onStart: _openApp),
    ];
    return Scaffold(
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
          Text(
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

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({
    super.key,
    required this.onStart,
    required this.onNameChanged,
  });
  final VoidCallback onStart;
  final ValueChanged<String> onNameChanged;
  @override
  Widget build(BuildContext context) {
    return OnboardingPage(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
      child: Column(
        children: [
          const Spacer(),
          const StepTrackLogo(),
          const SizedBox(height: 16),
          Text(
            'StepTrack',
            style: TextStyle(
              color: AppColors.textOf(context),
              fontSize: 38,
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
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
            key: const Key('first_name'),
            onChanged: onNameChanged,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              hintText: 'Your first name',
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
          Text(
            'A simpler way to move more,\nbuild healthy habits, and celebrate every step.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.secondaryTextOf(context),
              fontSize: 15,
              height: 1.55,
            ),
          ),
          const Spacer(),
          ElevatedButton(
            key: const Key('get_started'),
            onPressed: onStart,
            child: const Text('Get Started'),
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
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.primaryOf(context),
        borderRadius: BorderRadius.circular(size * 0.31),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryOf(context).withValues(alpha: 0.22),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Icon(
        Icons.directions_walk_rounded,
        color: Colors.white,
        size: size * 0.58,
      ),
    );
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
      ('Male', Icons.male_rounded),
      ('Female', Icons.female_rounded),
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
            child: const Text('Continue'),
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
            label: const Text('Open date picker'),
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
          ElevatedButton(onPressed: onContinue, child: const Text('Continue')),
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
          Text(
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
                      child: Text(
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
                Text(
                  'Your age',
                  style: TextStyle(
                    color: AppColors.secondaryTextOf(context),
                    fontSize: 13,
                  ),
                ),
                Text(
                  '$age years',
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
    final displayHeight = inCm ? heightCm : heightCm / 2.54;
    final displayUnit = inCm ? 'CM' : 'IN';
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
                Text(
                  displayHeight.toStringAsFixed(inCm ? 0 : 1),
                  style: TextStyle(
                    color: AppColors.textOf(context),
                    fontSize: 64,
                    height: 1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -2,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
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
              Text(
                '120 CM',
                style: TextStyle(color: AppColors.secondaryTextOf(context)),
              ),
              Text(
                '220 CM',
                style: TextStyle(color: AppColors.secondaryTextOf(context)),
              ),
            ],
          ),
          const Spacer(),
          ElevatedButton(onPressed: onContinue, child: const Text('Continue')),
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
                Text(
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
                Text(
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
              Text(
                '35 KG',
                style: TextStyle(color: AppColors.secondaryTextOf(context)),
              ),
              Text(
                '180 KG',
                style: TextStyle(color: AppColors.secondaryTextOf(context)),
              ),
            ],
          ),
          const Spacer(),
          ElevatedButton(onPressed: onContinue, child: const Text('Continue')),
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
        child: Text(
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
            child: const Text('Continue'),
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
        title: const Text('Custom daily goal'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            hintText: 'e.g. 7,500',
            suffixText: 'steps',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final value = controller.text.trim();
              Navigator.pop(context, value.isEmpty ? null : '$value Steps');
            },
            child: const Text('Set Goal'),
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
          ElevatedButton(onPressed: onContinue, child: const Text('Continue')),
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
          ElevatedButton(onPressed: onContinue, child: const Text('Continue')),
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
  });
  final String dailyGoal;
  final VoidCallback onStart;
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
          Text(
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
          Text(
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
                      Text(
                        'Your daily goal',
                        style: TextStyle(
                          color: AppColors.secondaryTextOf(context),
                          fontSize: 13,
                        ),
                      ),
                      Text(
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
          ElevatedButton(
            onPressed: onStart,
            child: const Text('Start Walking'),
          ),
        ],
      ),
    );
  }
}

class OnboardingPage extends StatelessWidget {
  const OnboardingPage({super.key, required this.child, required this.padding});
  final Widget child;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: padding,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: constraints.maxHeight - padding.vertical,
            ),
            child: IntrinsicHeight(child: child),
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
        Text(title, style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 10),
        Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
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
              child: Text(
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
              child: Text(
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
                    Text(
                      title,
                      style: TextStyle(
                        color: AppColors.textOf(context),
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (optional)
                      Text(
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
          Text(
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
