import 'package:flutter/material.dart';

void main() {
  runApp(const StepTrackApp());
}

class StepTrackApp extends StatelessWidget {
  const StepTrackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'StepTrack',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          primary: AppColors.primary,
          secondary: AppColors.accent,
          surface: AppColors.card,
        ),
        textTheme: const TextTheme(
          headlineLarge: TextStyle(
            color: AppColors.text,
            fontSize: 32,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.8,
          ),
          headlineMedium: TextStyle(
            color: AppColors.text,
            fontSize: 24,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
          ),
          titleLarge: TextStyle(
            color: AppColors.text,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
          bodyLarge: TextStyle(
            color: AppColors.text,
            fontSize: 16,
            height: 1.5,
          ),
          bodyMedium: TextStyle(
            color: AppColors.secondaryText,
            fontSize: 14,
            height: 1.45,
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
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
      ),
      home: const OnboardingFlow(),
    );
  }
}

abstract final class AppColors {
  static const primary = Color(0xFF176B63);
  static const secondary = Color(0xFFDDF2EB);
  static const accent = Color(0xFF48A88A);
  static const background = Color(0xFFF7F9F8);
  static const card = Color(0xFFFFFFFF);
  static const text = Color(0xFF202B2A);
  static const secondaryText = Color(0xFF84918E);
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

  void _next() {
    setState(() => _screen++);
  }

  void _back() {
    if (_screen > 0) {
      setState(() => _screen--);
    }
  }

  void _openApp() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        pageBuilder: (_, animation, __) => const MainNavigation(),
        transitionDuration: const Duration(milliseconds: 450),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
            child: child,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screens = <Widget>[
      WelcomeScreen(onStart: _next),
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
              OnboardingHeader(
                currentStep: _screen,
                totalSteps: 7,
                onBack: _back,
              ),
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
    required this.onBack,
  });

  final int currentStep;
  final int totalSteps;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_rounded),
            color: AppColors.text,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: currentStep / totalSteps,
                minHeight: 6,
                backgroundColor: AppColors.secondary,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Text(
            '${currentStep + 1} of ${totalSteps + 1}',
            style: const TextStyle(
              color: AppColors.secondaryText,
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
  const WelcomeScreen({super.key, required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return OnboardingPage(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
      child: Column(
        children: [
          const Spacer(),
          const StepTrackLogo(),
          const SizedBox(height: 16),
          const Text(
            'StepTrack',
            style: TextStyle(
              color: AppColors.text,
              fontSize: 38,
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Every Step Counts',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 30),
          const WalkingIllustration(),
          const SizedBox(height: 28),
          const Text(
            'A simpler way to move more,\nbuild healthy habits, and celebrate every step.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.secondaryText,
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
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(size * 0.31),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.22),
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
            decoration: const BoxDecoration(
              color: AppColors.secondary,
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
              color: AppColors.card,
              borderRadius: BorderRadius.circular(64),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const Icon(
              Icons.directions_walk_rounded,
              color: AppColors.primary,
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
              .copyWith(primary: AppColors.primary),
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
              foregroundColor: AppColors.primary,
              minimumSize: const Size.fromHeight(52),
              side: const BorderSide(color: AppColors.secondary),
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
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.secondary),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.secondaryText,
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
                        style: const TextStyle(
                          color: AppColors.text,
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
        color: AppColors.secondary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: AppColors.card,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.cake_rounded, color: AppColors.primary),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your age',
                  style: TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 13,
                  ),
                ),
                Text(
                  '$age years',
                  style: const TextStyle(
                    color: AppColors.text,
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
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 64,
                    height: 1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -2,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  displayUnit,
                  style: const TextStyle(
                    color: AppColors.secondaryText,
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
            activeColor: AppColors.primary,
            inactiveColor: AppColors.secondary,
            onChanged: onChanged,
          ),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('120 CM', style: TextStyle(color: AppColors.secondaryText)),
              Text('220 CM', style: TextStyle(color: AppColors.secondaryText)),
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
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 64,
                    height: 1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -2,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  inKg ? 'KG' : 'LB',
                  style: const TextStyle(
                    color: AppColors.secondaryText,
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
            activeColor: AppColors.primary,
            inactiveColor: AppColors.secondary,
            onChanged: onChanged,
          ),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('35 KG', style: TextStyle(color: AppColors.secondaryText)),
              Text('180 KG', style: TextStyle(color: AppColors.secondaryText)),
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
        color: AppColors.secondary,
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
          color: selected ? AppColors.card : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    blurRadius: 8,
                  ),
                ]
              : null,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppColors.primary : AppColors.secondaryText,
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
            decoration: const BoxDecoration(
              color: AppColors.secondary,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.verified_rounded,
              size: 64,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 28),
          const Text(
            'Your journey is ready',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.text,
              fontSize: 30,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.7,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Welcome to StepTrack. Every step you take\nmoves you closer to a healthier you.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.secondaryText,
              fontSize: 15,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 34),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.08),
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
                  decoration: const BoxDecoration(
                    color: AppColors.secondary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.flag_rounded,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Your daily goal',
                        style: TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        dailyGoal,
                        style: const TextStyle(
                          color: AppColors.text,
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

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;

  final _pages = const [
    PlaceholderTab(title: 'Home', icon: Icons.directions_walk_rounded),
    PlaceholderTab(title: 'Reports', icon: Icons.analytics_rounded),
    PlaceholderTab(title: 'Settings', icon: Icons.settings_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: _pages),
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

class PlaceholderTab extends StatelessWidget {
  const PlaceholderTab({super.key, required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: const BoxDecoration(
                color: AppColors.secondary,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 42, color: AppColors.primary),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              style: const TextStyle(
                color: AppColors.text,
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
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
          color: selected ? AppColors.secondary : AppColors.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.secondary,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: selected ? AppColors.card : AppColors.secondary,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.primary),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: selected
                  ? const Icon(
                      Icons.check_circle_rounded,
                      key: ValueKey(true),
                      color: AppColors.primary,
                    )
                  : const Icon(
                      Icons.circle_outlined,
                      key: ValueKey(false),
                      color: AppColors.secondaryText,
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
          color: selected ? AppColors.secondary : AppColors.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.secondary,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primary),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (selected)
              const Icon(Icons.check_circle_rounded, color: AppColors.primary)
            else
              const Icon(Icons.circle_outlined, color: AppColors.secondaryText),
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
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.secondary),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: AppColors.secondary,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: AppColors.primary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (optional)
                      const Text(
                        'Optional',
                        style: TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: granted,
                activeTrackColor: AppColors.accent,
                activeThumbColor: AppColors.card,
                onChanged: onChanged,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            description,
            style: const TextStyle(
              color: AppColors.secondaryText,
              fontSize: 13,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}
