import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:step_counting/main.dart';
import 'package:step_counting/l10n/app_localizations.dart';
import 'package:step_counting/navigation/main_navigation.dart';
import 'package:step_counting/navigation/tutorial_overlay.dart';
import 'package:step_counting/screens/settings/settings_detail_screens.dart';
import 'package:step_counting/services/settings_store.dart';
import 'package:step_counting/theme/app_colors.dart';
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

    await tester.enterText(find.byKey(const Key('full_name')), 'Ada Lovelace');
    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    expect(find.text('Tell Us About Yourself'), findsOneWidget);
  });

  testWidgets('welcome rejects a single-character name', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await SettingsStore.instance.reload();
    await tester.pumpWidget(const StepTrackApp());
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('full_name')), 'A');
    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    expect(
      find.text('Please enter your full name, not a single character.'),
      findsOneWidget,
    );
    expect(find.text('Tell Us About Yourself'), findsNothing);
  });

  testWidgets('welcome name field accepts a first and last name', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await SettingsStore.instance.reload();
    await tester.pumpWidget(const StepTrackApp());
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('full_name')), 'Ada Lovelace');

    expect(
      tester.widget<EditableText>(find.byType(EditableText)).controller.text,
      'Ada Lovelace',
    );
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

  testWidgets('tutorial dialog text has no underline and uses app colors', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: TutorialOverlay(
          step: TutorialStep.stepCounter,
          targetRect: const Rect.fromLTWH(24, 120, 280, 220),
          onNext: () {},
          onSkip: () {},
          onClose: () {},
          onGetStarted: () {},
        ),
      ),
    );
    await tester.pump();

    final title = tester.widget<Text>(find.text('Home Step Counter'));
    final description = tester.widget<Text>(
      find.text(
        'Track your daily steps automatically and monitor your walking progress.',
      ),
    );
    expect(title.style?.decoration, TextDecoration.none);
    expect(description.style?.decoration, TextDecoration.none);

    final context = tester.element(find.byType(TutorialOverlay));
    final card = tester.widget<Container>(
      find.byKey(const ValueKey(TutorialStep.stepCounter)),
    );
    expect(
      (card.decoration! as BoxDecoration).color,
      AppColors.cardOf(context),
    );
    final nextButton = tester.widget<ElevatedButton>(
      find.ancestor(
        of: find.text('Next'),
        matching: find.byType(ElevatedButton),
      ),
    );
    expect(
      nextButton.style!.backgroundColor!.resolve({}),
      AppColors.primaryOf(context),
    );

    final spotlight = tester.widget<CustomPaint>(
      find.byKey(const ValueKey('tutorial-spotlight')),
    );
    expect(spotlight.painter, isNotNull);
    expect(tester.takeException(), isNull);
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
    expect(find.text('Add synced steps and water widgets'), findsNothing);

    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();
    expect(find.text('Notifications'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.person_outline_rounded), findsNothing);

    await tester.scrollUntilVisible(
      find.text('Walking Session'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pump(const Duration(milliseconds: 120));

    expect(find.text('Walking Session'), findsOneWidget);
    await tester.tap(find.text('Start Walking Session'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Session in progress'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('new user starts tutorial from Home', (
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
    await tester.pump();

    final image = tester.widget<Image>(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'assets/images/walking_person.png',
      ),
    );
    expect(image.fit, BoxFit.contain);
    expect(image.filterQuality, FilterQuality.high);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home step card renders complete male and female visuals', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'tutorial_completed': true,
      'profile_gender': 'Male',
    });
    await SettingsStore.instance.reload();

    await tester.pumpWidget(
      const MaterialApp(
        home: MainNavigation(
          firstName: 'Alex',
          gender: 'Male',
          heightCm: 170,
          initialGoal: 8000,
        ),
      ),
    );
    await tester.pump();

    final maleImage = tester.widget<Image>(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'assets/images/walking_person.png',
      ),
    );
    expect(maleImage.fit, BoxFit.contain);
    expect(maleImage.width, isNull);
    expect(maleImage.height, isNull);

    await SettingsStore.instance.update(
      SettingsStore.instance.value.copyWith(gender: 'Female'),
    );
    await tester.pump();

    final femaleImage = tester.widget<Image>(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'assets/images/walking_person_female.png',
      ),
    );
    expect(femaleImage.fit, BoxFit.contain);
    expect(femaleImage.alignment, Alignment.center);
    expect(femaleImage.filterQuality, FilterQuality.high);
    expect(femaleImage.width, isNull);
    expect(femaleImage.height, isNull);
    expect(tester.takeException(), isNull);
  });
}
