import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:step_counting/screens/settings/settings_screen.dart';
import 'package:step_counting/services/settings_store.dart';

void main() {
  testWidgets(
    'settings keeps the remaining sections and removes requested cards',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await SettingsStore.instance.reload();
      tester.view.physicalSize = const Size(600, 4000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
      await tester.pumpAndSettle();

      for (final removedLabel in [
        'Measurement Preferences',
        'Units',
        'Widgets',
        'Widget Customization',
        'Privacy Controls',
      ]) {
        expect(find.text(removedLabel), findsNothing, reason: removedLabel);
      }

      for (final remainingLabel in [
        'Personal Information',
        'Daily Step Goal',
        'Tracking Settings',
        'Reminder Preferences',
        'Theme',
        'Application Language',
        'Manage App Data',
        'Optional App Lock',
        'FAQs and Troubleshooting',
        'About StepTrack',
        'Rate & Share',
      ]) {
        expect(find.text(remainingLabel), findsWidgets, reason: remainingLabel);
      }

      expect(tester.takeException(), isNull);
    },
  );
}
