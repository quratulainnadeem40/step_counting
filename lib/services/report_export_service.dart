import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:step_counting/services/report_data_service.dart';
import 'package:step_counting/services/settings_store.dart';

class ReportExportService {
  Future<void> exportAndShare(
    ReportSummary summary,
    String title,
    DistanceUnit distanceUnit,
  ) async {
    final pdf = pw.Document();
    final range = summary.range;
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (_) => [
          pw.Text(
            title,
            style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            '${_date(range.start)} - ${_date(range.end)}',
            style: const pw.TextStyle(fontSize: 12),
          ),
          pw.SizedBox(height: 24),
          _metric('Total Steps', summary.steps.toString()),
          _metric('Average Steps', summary.averageSteps.toString()),
          _metric(
            'Distance',
            '${_distance(summary.distanceKm, distanceUnit)} '
                '${_distanceUnitLabel(distanceUnit)}',
          ),
          _metric('Estimated Calories', '${summary.calories} kcal (estimate)'),
          _metric('Active Time', _duration(summary.activeMinutes)),
          _metric(
            'Goal Completion',
            '${summary.completionPercent}% '
                '(${summary.completedDays} completed)',
          ),
          pw.SizedBox(height: 24),
          pw.Text(
            'Activity Graph',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 12),
          pw.Container(
            height: 180,
            child: pw.CustomPaint(
              painter: (PdfGraphics canvas, PdfPoint size) {
                final max = summary.records.fold<int>(
                  0,
                  (value, record) =>
                      record.steps > value ? record.steps : value,
                );
                final barWidth = size.x / (summary.records.length + 1);
                for (var i = 0; i < summary.records.length; i++) {
                  final record = summary.records[i];
                  final height = max == 0
                      ? 0.0
                      : (record.steps / max) * (size.y - 20);
                  canvas
                    ..setColor(PdfColor.fromHex('#176B63'))
                    ..drawRect(
                      barWidth * i + barWidth * .2,
                      0,
                      barWidth * .6,
                      height,
                    )
                    ..fillPath();
                }
              },
            ),
          ),
          pw.SizedBox(height: 24),
          pw.Text(
            'Daily records',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          ...summary.records.map(
            (record) => pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 3),
              child: pw.Text(
                '${_date(record.date)} - ${record.steps} steps - '
                '${_distance(summary.distanceForSteps(record.steps), distanceUnit)} '
                '${_distanceUnitLabel(distanceUnit)} - '
                '${summary.caloriesForSteps(record.steps, record.activeMinutes)} '
                'kcal estimate - '
                '${record.completed ? 'Goal completed' : 'In progress'}',
              ),
            ),
          ),
        ],
      ),
    );

    final directory = await getTemporaryDirectory();
    final file = File(
      '${directory.path}/steptrack_${DateTime.now().millisecondsSinceEpoch}.pdf',
    );
    await file.writeAsBytes(await pdf.save());
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path)], text: 'StepTrack activity report'),
    );
  }

  Future<void> exportCsvAndShare(
    ReportSummary summary,
    DistanceUnit distanceUnit,
  ) async {
    final unit = _distanceUnitLabel(distanceUnit);
    final buffer = StringBuffer()
      ..writeln(
        'Date,Steps,Goal,Completed,Active Minutes,Distance ($unit),'
        'Estimated Calories (kcal)',
      )
      ..writeAll(
        summary.records.map(
          (record) =>
              '${_date(record.date)},${record.steps},${record.goal},'
              '${record.completed ? 'Yes' : 'No'},'
              '${record.activeMinutes},'
              '${_distance(summary.distanceForSteps(record.steps), distanceUnit)},'
              '${summary.caloriesForSteps(record.steps, record.activeMinutes)}\n',
        ),
      );
    final directory = await getTemporaryDirectory();
    final file = File(
      '${directory.path}/steptrack_${DateTime.now().millisecondsSinceEpoch}.csv',
    );
    await file.writeAsString(buffer.toString());
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path)], text: 'StepTrack activity CSV'),
    );
  }

  pw.Widget _metric(String label, String value) => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 8),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label),
        pw.Text(value, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
      ],
    ),
  );

  String _date(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  String _duration(int minutes) {
    final hours = minutes ~/ 60;
    final remaining = minutes % 60;
    return hours > 0 ? '${hours}h ${remaining}m' : '${remaining}m';
  }

  String _distance(double kilometers, DistanceUnit unit) {
    final value = unit == DistanceUnit.miles
        ? kilometers * 0.621371
        : kilometers;
    return value.toStringAsFixed(2);
  }

  String _distanceUnitLabel(DistanceUnit unit) =>
      unit == DistanceUnit.miles ? 'mi' : 'km';
}
