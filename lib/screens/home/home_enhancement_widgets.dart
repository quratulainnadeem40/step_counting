import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:step_counting/models/activity_record.dart';
import 'package:step_counting/theme/app_colors.dart';

enum WalkingSessionPhase { idle, running, paused }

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
                    Text(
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
                label: const Text('Start Walking Session'),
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
                    label: const Text('Finish'),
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
          ? Text(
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
                        child: Text(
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
                      Text(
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
    return _Card(
      title: 'Last 7 Days',
      child: records.isEmpty
          ? Text(
              'No saved activity is available for the last seven days.',
              style: TextStyle(color: AppColors.secondaryTextOf(context)),
            )
          : SizedBox(
              height: 150,
              child: CustomPaint(
                painter: _MiniChartPainter(
                  records: records,
                  barColor: AppColors.primaryOf(context),
                  backgroundColor: AppColors.secondaryOf(context),
                  labelColor: AppColors.secondaryTextOf(context),
                ),
                size: Size.infinite,
              ),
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
    required this.records,
    required this.barColor,
    required this.backgroundColor,
    required this.labelColor,
  });

  final List<ActivityRecord> records;
  final Color barColor;
  final Color backgroundColor;
  final Color labelColor;

  @override
  void paint(Canvas canvas, Size size) {
    final max = records.fold<int>(
      0,
      (value, record) => math.max(value, record.steps),
    );
    final space = size.width / records.length;
    final width = math.min(22.0, space * .55);
    final textPainter = TextPainter(textDirection: TextDirection.ltr);
    for (var i = 0; i < records.length; i++) {
      final record = records[i];
      final height = max == 0 ? 0.0 : (record.steps / max) * (size.height - 30);
      final left = i * space + (space - width) / 2;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, size.height - 24 - height, width, height),
          const Radius.circular(7),
        ),
        Paint()..color = record.steps > 0 ? barColor : backgroundColor,
      );
      textPainter
        ..text = TextSpan(
          text: _weekday(record.date),
          style: TextStyle(color: labelColor, fontSize: 9),
        )
        ..layout();
      textPainter.paint(
        canvas,
        Offset(left + (width - textPainter.width) / 2, size.height - 18),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MiniChartPainter oldDelegate) =>
      oldDelegate.records != records ||
      oldDelegate.barColor != barColor ||
      oldDelegate.backgroundColor != backgroundColor ||
      oldDelegate.labelColor != labelColor;
}

String _weekday(DateTime date) =>
    const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][date.weekday - 1];

String _number(int value) => value.toString().replaceAllMapped(
  RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
  (match) => '${match[1]},',
);
