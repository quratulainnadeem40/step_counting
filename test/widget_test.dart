import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:step_counting/main.dart';
import 'package:step_counting/l10n/app_localizations.dart';
import 'package:step_counting/navigation/main_navigation.dart';
import 'package:step_counting/screens/settings/settings_detail_screens.dart';
import 'package:step_counting/services/settings_store.dart';
import 'package:step_counting/theme/app_theme.dart';

void main() {
  testWidgets('renders all four locale and theme combinations', (
    WidgetTester tester,
  ) async {
    const combinations = [
      ('en', ThemeMode.light, Brightness.light, 'Home'),
      ('en', ThemeMode.dark, Brightness.dark, 'Home'),
      ('ur', ThemeMode.light, Brightness.light, 'گھر'),
      ('ur', ThemeMode.dark, Brightness.dark, 'گھر'),
    ];

    for (final combination in combinations) {
      SharedPreferences.setMockInitialValues({
        'locale_code': combination.$1,
        'theme_mode': combination.$2.name,
        'tutorial_completed': true,
      });
      await SettingsStore.instance.reload();
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(combination.$1),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: AppTheme.light(highContrast: false, reduceMotion: false),
          darkTheme: AppTheme.dark(highContrast: false, reduceMotion: false),
          themeMode: combination.$2,
          home: const MainNavigation(
            firstName: 'Alex',
            gender: 'Prefer Not to Say',
            heightCm: 170,
            initialGoal: 8000,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(combination.$4), findsWidgets);
      final context = tester.element(find.byType(MainNavigation));
      expect(Theme.of(context).brightness, combination.$3);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile(
          'goldens/${combination.$1}_${combination.$2.name}.png',
        ),
      );
    }

    SharedPreferences.setMockInitialValues({});
    await SettingsStore.instance.reload();
  });

  testWidgets('welcome starts onboarding', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await SettingsStore.instance.reload();
    await tester.pumpWidget(const StepTrackApp());
    await tester.pumpAndSettle();

    expect(find.text('StepTrack'), findsOneWidget);
    expect(find.text('Every Step Counts'), findsOneWidget);

    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    expect(find.text('Tell Us About Yourself'), findsOneWidget);
  });

  testWidgets('returning user opens home directly', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
      'profile_schema_version': 1,
      'profile_initialized': true,
      'profile_first_name': 'Alex',
      'profile_gender': 'Male',
      'profile_birthday': '1992-08-20T00:00:00.000',
      'profile_height_cm': 178.0,
      'profile_weight_kg': 74.0,
      'daily_step_goal': 10000,
      'tutorial_completed': true,
    });
    await SettingsStore.instance.reload();
    await tester.pumpWidget(const StepTrackApp());
    await tester.pumpAndSettle();

    expect(find.byType(MainNavigation), findsOneWidget);
    expect(find.byType(OnboardingFlow), findsNothing);
  });

  testWidgets('main navigation has exactly three tabs', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({'tutorial_completed': true});
    await SettingsStore.instance.reload();
    await tester.pumpWidget(
      const MaterialApp(
        home: MainNavigation(
          firstName: 'Alex',
          gender: 'Prefer Not to Say',
          heightCm: 170,
          initialGoal: 8000,
        ),
      ),
    );

    expect(find.byType(NavigationDestination), findsNWidgets(3));
    expect(find.text('Home'), findsOneWidget);

    await tester.tap(find.text('Reports'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Reports'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Settings'), findsNWidgets(2));
  });

  testWidgets('privacy policy tile opens local policy', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: PrivacyPermissionsPage()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Privacy Policy'));
    await tester.pumpAndSettle();

    expect(find.text('Privacy Policy'), findsOneWidget);
    expect(find.textContaining('stores profile details'), findsOneWidget);
  });

  testWidgets('tutorial navigates across all tutorial screens', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({'tutorial_completed': false});
    await SettingsStore.instance.reload();
    await tester.pumpWidget(
      const MaterialApp(
        home: MainNavigation(
          firstName: 'Alex',
          gender: 'Prefer Not to Say',
          heightCm: 170,
          initialGoal: 8000,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));

    expect(find.text('Welcome to Home').last, findsOneWidget);
    await tester.tap(find.text('Next').last);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Home Step Counter'), findsOneWidget);

    await tester.tap(find.text('Next').last);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Daily Goal').last, findsOneWidget);

    await tester.tap(find.text('Next').last);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Water Tracking'), findsOneWidget);

    await tester.tap(find.text('Next').last);
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Reports').last, findsOneWidget);

    await tester.tap(find.text('Next').last);
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Achievements').last, findsOneWidget);

    await tester.tap(find.text('Next').last);
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Walking Streak').last, findsOneWidget);

    await tester.tap(find.text('Next').last);
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Settings').last, findsOneWidget);

    await tester.tap(find.text('Finish'));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Welcome to Home'), findsNothing);
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('tutorial close and skip complete immediately', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({'tutorial_completed': false});
    await SettingsStore.instance.reload();
    await tester.pumpWidget(
      const MaterialApp(
        home: MainNavigation(
          firstName: 'Alex',
          gender: 'Prefer Not to Say',
          heightCm: 170,
          initialGoal: 8000,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));

    await tester.tap(find.byTooltip('Close tutorial'));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Welcome to Home'), findsNothing);
    await tester.tap(find.text('Reports'));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Reports'), findsWidgets);

    SharedPreferences.setMockInitialValues({'tutorial_completed': false});
    await SettingsStore.instance.reload();
    await tester.pumpWidget(
      const MaterialApp(
        home: MainNavigation(
          firstName: 'Alex',
          gender: 'Prefer Not to Say',
          heightCm: 170,
          initialGoal: 8000,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));
    await tester.tap(find.text('Skip'));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Welcome to Home'), findsNothing);
  });

  testWidgets('home scrolls and restores controls after tutorial dismissal', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({'tutorial_completed': true});
    await SettingsStore.instance.reload();
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      const MaterialApp(
        home: MainNavigation(
          firstName: 'Alex',
          gender: 'Prefer Not to Say',
          heightCm: 170,
          initialGoal: 8000,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));

    expect(tester.takeException(), isNull);
    expect(find.text('Home'), findsOneWidget);

    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();
    expect(find.text('Notifications'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.person_outline_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Profile'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -700));
    await tester.pump(const Duration(milliseconds: 120));

    expect(find.text('Walking Session'), findsOneWidget);
    await tester.tap(find.text('Start Walking Session'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Session in progress'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('replay tutorial starts from Home', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'tutorial_completed': true});
    await SettingsStore.instance.reload();
    await tester.pumpWidget(
      const MaterialApp(
        home: MainNavigation(
          firstName: 'Alex',
          gender: 'Prefer Not to Say',
          heightCm: 170,
          initialGoal: 8000,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Welcome to Home'), findsNothing);

    await SettingsStore.instance.replayTutorial();
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Home'), findsWidgets);
  });

  testWidgets('tutorial overlay allows Home scrolling', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({'tutorial_completed': false});
    await SettingsStore.instance.reload();
    await tester.pumpWidget(
      const MaterialApp(
        home: MainNavigation(
          firstName: 'Alex',
          gender: 'Prefer Not to Say',
          heightCm: 170,
          initialGoal: 8000,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));

    expect(find.text('Welcome to Home').last, findsOneWidget);

    final scrollView = tester.widget<CustomScrollView>(
      find.byType(CustomScrollView),
    );
    final scrollBox = tester.getTopLeft(find.byType(CustomScrollView));
    await tester.dragFrom(
      scrollBox + const Offset(10, 500),
      const Offset(0, -700),
    );
    await tester.pump(const Duration(milliseconds: 120));

    expect(scrollView.controller!.position.pixels, greaterThan(0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('home step card uses bundled realistic visual', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({'tutorial_completed': true});
    await SettingsStore.instance.reload();
    await tester.pumpWidget(
      const MaterialApp(
        home: MainNavigation(
          firstName: 'Alex',
          gender: 'Prefer Not to Say',
          heightCm: 170,
          initialGoal: 8000,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));

    final image = tester.widget<Image>(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'assets/images/walking_person.png',
      ),
    );
    expect(image.fit, BoxFit.cover);
    expect(image.filterQuality, FilterQuality.high);
    expect(tester.takeException(), isNull);
  });
}
