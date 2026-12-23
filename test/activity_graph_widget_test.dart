import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:step_counting/models/activity_record.dart';
import 'package:step_counting/screens/reports/reports_screen.dart';
import 'package:step_counting/services/activity_repository.dart';
import 'package:step_counting/services/settings_store.dart';
import 'package:step_counting/services/report_data_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('selecting a daily graph point shows its actual time and steps', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await SettingsStore.instance.reload();
    final today = DateTime.now();
    await ActivityRepository().saveRecord(
      ActivityRecord(
        date: today,
        steps: 130,
        goal: 8000,
        activeMinutes: 2,
        hourlySteps: const {3: 130},
      ),
    );
    final controller = ScrollController();
    await tester.pumpWidget(
      MaterialApp(
        home: ReportsScreen(
          heightCm: 170,
          distanceUnit: DistanceUnit.kilometers,
          achievementsKey: GlobalKey(),
          scrollController: controller,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Activity Graph'));
    await tester.pumpAndSettle();
    final graphTitle = find.text('Activity Graph');
    final graphGesture = find
        .ancestor(of: graphTitle, matching: find.byType(GestureDetector))
        .first;
    final graphBounds = tester.getRect(graphGesture);
    final pointX = graphBounds.left + graphBounds.width * (3 / 23);
    await tester.tapAt(Offset(pointX, graphBounds.top + 80));
    await tester.pumpAndSettle();

    final dateKey = ActivityRecord.dateKey(today);
    expect(find.text('$dateKey · 03:00'), findsOneWidget);
    expect(find.text('130'), findsOneWidget);
    expect(tester.takeException(), isNull);
    controller.dispose();
  });

  testWidgets('selecting report periods keeps the graph responsive', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await SettingsStore.instance.reload();
    final controller = ScrollController();
    await tester.pumpWidget(
      MaterialApp(
        home: ReportsScreen(
          heightCm: 170,
          distanceUnit: DistanceUnit.kilometers,
          achievementsKey: GlobalKey(),
          scrollController: controller,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Activity Graph'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Monthly'));
    await tester.tap(find.text('Monthly').last);
    await tester.pumpAndSettle();
    expect(find.text('Activity Graph'), findsOneWidget);
    expect(find.text('No activity available for this period.'), findsNothing);
    expect(tester.takeException(), isNull);
    controller.dispose();
  });
}
