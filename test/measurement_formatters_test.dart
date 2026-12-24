import 'package:flutter_test/flutter_test.dart';
import 'package:step_counting/services/measurement_formatters.dart';

void main() {
  test('formats height as rounded feet and inches', () {
    expect(MeasurementFormatters.heightFeetInches(170), '5 ft 7 in');
    expect(MeasurementFormatters.heightFeetInches(180), '5 ft 11 in');
    expect(MeasurementFormatters.heightFeetInches(182.88), '6 ft 0 in');
  });
}
