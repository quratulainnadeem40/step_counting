import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:step_counting/l10n/app_strings.dart';
import 'package:step_counting/models/activity_record.dart';
import 'package:step_counting/theme/app_colors.dart';

enum WalkingSessionPhase { idle, running, paused }

class ActivityGridDay {
  const ActivityGridDay({
    required this.date,
    required this.steps,
    required this.goal,
    required this.hasRecord,
    required this.isToday,
  });

  final DateTime date;
  final int steps;
  final int goal;
  final bool hasRecord;
  final bool isToday;
}

List<ActivityGridDay> buildActivityGridDays(
  List<ActivityRecord> records,
  DateTime today,
) {
  final current = DateTime(today.year, today.month, today.day);
  final byDate = <String, ActivityRecord>{
    for (final record in records) ActivityRecord.dateKey(record.date): record,
  };
  return List.generate(28, (index) {
    final date = current.subtract(Duration(days: 27 - index));
    final record = byDate[ActivityRecord.dateKey(date)];
    return ActivityGridDay(
      date: date,
      steps: record?.steps ?? 0,
      goal: record?.goal ?? 0,
      hasRecord: record != null,
      isToday: date == current,
    );
  });
}

class ActivityGridCard extends StatefulWidget {
  const ActivityGridCard({super.key, required this.records});

  final List<ActivityRecord> records;

  @override
  State<ActivityGridCard> createState() => _ActivityGridCardState();
}

class _ActivityGridCardState extends State<ActivityGridCard> {
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final days = buildActivityGridDays(widget.records, today);
    final selected = days.firstWhere(
      (day) => day.date == _selectedDate,
      orElse: () => days.last,
    );
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LocalizedText(
            'Daily Activity',
            style: TextStyle(
              color: AppColors.textOf(context),
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          LocalizedText(
            'Tap a square for details',
            style: TextStyle(
              color: AppColors.secondaryTextOf(context),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 14),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: days.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
            ),
            itemBuilder: (context, index) {
              final day = days[index];
              final selectedDay = day.date == selected.date;
              return Semantics(
                button: true,
                label:
                    '${_gridDate(day.date)}: '
                    '${day.hasRecord ? '${day.steps} steps' : 'no saved record'}',
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => setState(() => _selectedDate = day.date),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    decoration: BoxDecoration(
                      color: _gridColor(context, day),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: day.isToday
                            ? AppColors.accent
                            : selectedDay
                            ? AppColors.primaryOf(context)
                            : Colors.transparent,
                        width: day.isToday ? 2 : 1,
                      ),
                      boxShadow: selectedDay
                          ? [
                              BoxShadow(
                                color: AppColors.primaryOf(context)
                                    .withValues(alpha: .22),
                                blurRadius: 8,
                              ),
                            ]
                          : null,
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.secondaryOf(context),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Expanded(
                  child: LocalizedText(
                    _gridDate(selected.date),
                    style: TextStyle(
                      color: AppColors.textOf(context),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                LocalizedText(
                  selected.hasRecord
                      ? '${_number(selected.steps)} steps'
                      : 'No saved record',
                  style: TextStyle(
                    color: AppColors.primaryOf(context),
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

  Color _gridColor(BuildContext context, ActivityGridDay day) {
    if (!day.hasRecord || day.steps == 0) {
      return AppColors.secondaryOf(context).withValues(alpha: .42);
    }
    if (day.goal <= 0) {
      return AppColors.primaryOf(context);
    }
    final progress = day.steps / day.goal;
    if (progress <= .25) {
      return AppColors.primaryOf(context).withValues(alpha: .28);
    }
    if (progress <= .5) {
      return AppColors.primaryOf(context).withValues(alpha: .48);
    }
    if (progress <= .75) {
      return AppColors.primaryOf(context).withValues(alpha: .68);
    }
    return AppColors.primaryOf(context);
  }

  String _gridDate(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

class StreakRecordCard extends StatelessWidget {
  const StreakRecordCard({
    super.key,
    required this.streak,
    required this.personalBest,
  });

  final int streak;
  final ActivityRecord? personalBest;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _MetricCard(
            icon: Icons.local_fire_department_rounded,
            label: 'Walking Streak',
            value: '$streak days',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _MetricCard(
            icon: Icons.emoji_events_rounded,
            label: 'Personal Record',
            value: personalBest == null
                ? 'No record'
                : '${_number(personalBest!.steps)} steps',
          ),
        ),
      ],
    );
  }
}

class WalkingSessionCard extends StatelessWidget {
  const WalkingSessionCard({
    super.key,
    required this.phase,
    required this.steps,
    required this.elapsedSeconds,
    required this.onStart,
    required this.onPause,
    required this.onResume,
    required this.onFinish,
  });

  final WalkingSessionPhase phase;
  final int steps;
  final int elapsedSeconds;
  final VoidCallback onStart;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final minutes = elapsedSeconds ~/ 60;
    final seconds = elapsedSeconds % 60;
    final active = phase != WalkingSessionPhase.idle;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryOf(context).withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.secondaryOf(context),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.directions_run_rounded,
                  color: AppColors.primaryOf(context),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LocalizedText(
                      'Walking Session',
                      style: TextStyle(
                        color: AppColors.textOf(context),
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      active
                          ? phase == WalkingSessionPhase.running
                                ? 'Session in progress'
                                : 'Session paused'
                          : 'Start a verified sensor session',
                      style: TextStyle(
                        color: AppColors.secondaryTextOf(context),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _SessionMetric(label: 'Steps', value: _number(steps)),
              _SessionMetric(
                label: 'Active time',
                value:
                    '${minutes.toString().padLeft(2, '0')}:'
                    '${seconds.toString().padLeft(2, '0')}',
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (!active)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onStart,
                icon: const Icon(Icons.play_arrow_rounded),
                label: LocalizedText('Start Walking Session'),
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: phase == WalkingSessionPhase.running
                        ? onPause
                        : onResume,
                    icon: Icon(
                      phase == WalkingSessionPhase.running
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                    ),
                    label: Text(
                      phase == WalkingSessionPhase.running ? 'Pause' : 'Resume',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: onFinish,
                    icon: const Icon(Icons.stop_rounded),
                    label: LocalizedText('Finish'),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class HourlySummaryCard extends StatelessWidget {
  const HourlySummaryCard({super.key, required this.hourlySteps});

  final Map<int, int> hourlySteps;

  @override
  Widget build(BuildContext context) {
    final entries = hourlySteps.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    final recent = entries.length > 6
        ? entries.sublist(entries.length - 6)
        : entries;
    return _Card(
      title: 'Hourly Activity',
      child: recent.isEmpty
          ? LocalizedText(
              'Hourly activity appears when the Android sensor provides reliable hourly data.',
              style: TextStyle(
                color: AppColors.secondaryTextOf(context),
                height: 1.45,
              ),
            )
          : Column(
              children: recent.map((entry) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 52,
                        child: LocalizedText(
                          '${entry.key.toString().padLeft(2, '0')}:00',
                          style: TextStyle(
                            color: AppColors.secondaryTextOf(context),
                            fontSize: 12,
                          ),
                        ),
                      ),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: (entry.value / 1000).clamp(0.0, 1.0),
                            minHeight: 8,
                            backgroundColor: AppColors.secondaryOf(context),
                            color: AppColors.primaryOf(context),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      LocalizedText(
                        '${entry.value}',
                        style: TextStyle(
                          color: AppColors.textOf(context),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
    );
  }
}

class SevenDayChartCard extends StatelessWidget {
  const SevenDayChartCard({super.key, required this.records});

  final List<ActivityRecord> records;

  @override
  Widget build(BuildContext context) {
    final points = _sevenDayPoints(records);
    final total = points.fold<int>(0, (sum, point) => sum + point.steps);
    final activeDays = points.where((point) => point.steps > 0).length;
    return _Card(
      title: 'Last 7 Days',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: LocalizedText(
                  '${_number(total)} steps',
                  style: TextStyle(
                    color: AppColors.textOf(context),
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.secondaryOf(context),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: LocalizedText(
                  '$activeDays active ${activeDays == 1 ? 'day' : 'days'}',
                  style: TextStyle(
                    color: AppColors.primaryOf(context),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 176,
            child: CustomPaint(
              painter: _MiniChartPainter(
                points: points,
                barColor: AppColors.primaryOf(context),
                todayColor: AppColors.accent,
                backgroundColor: AppColors.secondaryOf(context),
                gridColor: AppColors.secondaryOf(context),
                labelColor: AppColors.secondaryTextOf(context),
              ),
              size: Size.infinite,
            ),
          ),
          if (records.isEmpty) ...[
            const SizedBox(height: 10),
            LocalizedText(
              'No saved activity is available for the last seven days.',
              style: TextStyle(
                color: AppColors.secondaryTextOf(context),
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class DailyMotivationCard extends StatelessWidget {
  const DailyMotivationCard({super.key, required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final message = progress >= 1
        ? 'Daily goal completed. You made every step count!'
        : progress >= .5
        ? 'You are halfway there. Keep your momentum going.'
        : 'Every step makes a difference. Keep moving forward.';
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.secondaryOf(context),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Icon(Icons.auto_awesome_rounded, color: AppColors.primaryOf(context)),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: AppColors.textOf(context),
                fontWeight: FontWeight.w700,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primaryOf(context)),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              color: AppColors.textOf(context),
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: AppColors.secondaryTextOf(context),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _SessionMetric extends StatelessWidget {
  const _SessionMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color: AppColors.textOf(context),
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: AppColors.secondaryTextOf(context),
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: AppColors.textOf(context),
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _MiniChartPainter extends CustomPainter {
  _MiniChartPainter({
    required this.points,
    required this.barColor,
    required this.todayColor,
    required this.backgroundColor,
    required this.gridColor,
    required this.labelColor,
  });

  final List<_SevenDayPoint> points;
  final Color barColor;
  final Color todayColor;
  final Color backgroundColor;
  final Color gridColor;
  final Color labelColor;

  @override
  void paint(Canvas canvas, Size size) {
    final maxValue = points.fold<int>(
      0,
      (value, point) => math.max(value, math.max(point.steps, point.goal)),
    );
    final chartTop = 8.0;
    final chartBottom = size.height - 28;
    final chartHeight = chartBottom - chartTop;
    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: .55)
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = chartTop + chartHeight * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final space = size.width / points.length;
    final width = math.min(26.0, space * .48);
    final textPainter = TextPainter(textDirection: TextDirection.ltr);
    for (var i = 0; i < points.length; i++) {
      final point = points[i];
      final height = maxValue == 0
          ? 0.0
          : (point.steps / maxValue) * chartHeight;
      final left = i * space + (space - width) / 2;
      final barHeight = point.steps == 0 ? 4.0 : height;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, chartBottom - barHeight, width, barHeight),
          const Radius.circular(8),
        ),
        Paint()
          ..color = point.steps == 0
              ? backgroundColor
              : point.isToday
              ? todayColor
              : barColor,
      );

      if (point.steps > 0) {
        textPainter
          ..text = TextSpan(
            text: _compactNumber(point.steps),
            style: TextStyle(
              color: labelColor,
              fontSize: 8,
              fontWeight: FontWeight.w700,
            ),
          )
          ..layout();
        textPainter.paint(
          canvas,
          Offset(
            left + (width - textPainter.width) / 2,
            math.max(0.0, chartBottom - barHeight - textPainter.height - 3),
          ),
        );
      }

      textPainter
        ..text = TextSpan(
          text: _weekday(point.date),
          style: TextStyle(
            color: point.isToday ? todayColor : labelColor,
            fontSize: 9,
            fontWeight: point.isToday ? FontWeight.w800 : FontWeight.w600,
          ),
        )
        ..layout();
      textPainter.paint(
        canvas,
        Offset(
          left + (width - textPainter.width) / 2,
          size.height - textPainter.height,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MiniChartPainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.barColor != barColor ||
      oldDelegate.todayColor != todayColor ||
      oldDelegate.backgroundColor != backgroundColor ||
      oldDelegate.gridColor != gridColor ||
      oldDelegate.labelColor != labelColor;
}

class _SevenDayPoint {
  const _SevenDayPoint({
    required this.date,
    required this.steps,
    required this.goal,
    required this.isToday,
  });

  final DateTime date;
  final int steps;
  final int goal;
  final bool isToday;
}

List<_SevenDayPoint> _sevenDayPoints(List<ActivityRecord> records) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final byDate = <String, ActivityRecord>{
    for (final record in records) ActivityRecord.dateKey(record.date): record,
  };
  return List.generate(7, (index) {
    final date = today.subtract(Duration(days: 6 - index));
    final record = byDate[ActivityRecord.dateKey(date)];
    return _SevenDayPoint(
      date: date,
      steps: record?.steps ?? 0,
      goal: record?.goal ?? 8000,
      isToday: index == 6,
    );
  });
}

String _weekday(DateTime date) =>
    const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][date.weekday - 1];

String _compactNumber(int value) {
  if (value >= 1000) {
    final thousands = value / 1000;
    return '${thousands.toStringAsFixed(thousands.truncateToDouble() == thousands ? 0 : 1)}k';
  }
  return value.toString();
}

String _number(int value) => value.toString().replaceAllMapped(
  RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
  (match) => '${match[1]},',
);
