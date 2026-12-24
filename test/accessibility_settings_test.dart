import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:step_counting/screens/settings/settings_enhancement_pages.dart';
import 'package:step_counting/services/settings_store.dart';

void main() {
  testWidgets('text size options stay centered on one line on narrow screens', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await SettingsStore.instance.reload();
    tester.view.physicalSize = const Size(288, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(splashFactory: NoSplash.splashFactory),
        home: AccessibilitySettingsPage(initial: SettingsStore.instance.value),
      ),
    );
    await tester.pumpAndSettle();

    for (final label in ['Small', 'Default', 'Large', 'XL']) {
      final paragraph = tester.renderObject<RenderParagraph>(find.text(label));
      final textPainter = TextPainter(
        text: paragraph.text,
        textDirection: paragraph.textDirection,
        textAlign: paragraph.textAlign,
        maxLines: paragraph.maxLines,
        textScaler: paragraph.textScaler,
      )..layout(maxWidth: paragraph.size.width);
      expect(textPainter.computeLineMetrics(), hasLength(1), reason: label);
      expect(paragraph.didExceedMaxLines, isFalse, reason: label);
    }

    await tester.tap(find.text('Default'));
    await tester.pumpAndSettle();
    expect(SettingsStore.instance.value.accessibilityTextScale, 1);

    await tester.tap(find.text('Large'));
    await tester.pumpAndSettle();
    expect(SettingsStore.instance.value.accessibilityTextScale, 1.15);
    expect(tester.takeException(), isNull);
  });
}
