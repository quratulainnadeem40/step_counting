import 'package:flutter_test/flutter_test.dart';
import 'package:step_counting/services/measurement_formatters.dart';

void main() {
  test('formats height as rounded feet and inches', () {
    expect(MeasurementFormatters.heightFeetInches(170), '5\'7"');
    expect(MeasurementFormatters.heightFeetInches(180), '5\'11"');
    expect(MeasurementFormatters.heightFeetInches(182.88), '6\'0"');
  });
}
