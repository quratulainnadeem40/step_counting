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
  late final PageController _weekController;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    _weekController = PageController(initialPage: 3);
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
  }

  @override
  void dispose() {
    _weekController.dispose();
    super.dispose();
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
      padding: const EdgeInsets.all(14),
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
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          LocalizedText(
            'Tap a square for details',
            style: TextStyle(
              color: AppColors.secondaryTextOf(context),
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 48,
            child: PageView.builder(
              controller: _weekController,
              itemCount: 4,
              onPageChanged: (weekIndex) {
                setState(() {
                  _selectedDate = days[(weekIndex + 1) * 7 - 1].date;
                });
              },
              itemBuilder: (context, weekIndex) {
                final visibleDays = days.skip(weekIndex * 7).take(7).toList();
                return Row(
                  children: [
                    for (
                      var index = 0;
                      index < visibleDays.length;
                      index++
                    ) ...[
                      if (index > 0) const SizedBox(width: 5),
                      Expanded(
                        child: _buildDayTile(
                          context,
                          visibleDays[index],
                          selected,
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.secondaryOf(context),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_month_rounded,
                  size: 14,
                  color: AppColors.primaryOf(context),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: LocalizedText(
                    _gridDate(selected.date),
                    style: TextStyle(
                      color: AppColors.textOf(context),
                      fontSize: 10,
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
                    fontSize: 10,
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

  Widget _buildDayTile(
    BuildContext context,
    ActivityGridDay day,
    ActivityGridDay selected,
  ) {
    final selectedDay = day.date == selected.date;
    final foreground = selectedDay
        ? AppColors.primaryOf(context)
        : AppColors.textOf(context);
    return Semantics(
      button: true,
      label:
          '${_gridDate(day.date)}: '
          '${day.hasRecord ? '${day.steps} steps' : 'no saved record'}',
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => setState(() => _selectedDate = day.date),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 48,
          decoration: BoxDecoration(
            color: selectedDay
                ? AppColors.secondaryOf(context)
                : _gridColor(context, day).withValues(alpha: .48),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selectedDay
                  ? AppColors.primaryOf(context)
                  : Colors.transparent,
              width: 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              LocalizedText(
                _weekday(day.date).substring(0, 3),
                style: TextStyle(
                  color: AppColors.secondaryTextOf(context),
                  fontSize: 8,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 3),
              LocalizedText(
                day.hasRecord ? _compactNumber(day.steps) : '0',
                maxLines: 1,
                overflow: TextOverflow.clip,
                style: TextStyle(
                  color: foreground,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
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
                    LocalizedText(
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
                    label: LocalizedText(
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
    final average = total / points.length;
    final averageLabel = average >= 1000
        ? '${(average / 1000).toStringAsFixed(1).replaceFirst(RegExp(r'\.0$'), '')}k'
        : average.toStringAsFixed(1).replaceFirst(RegExp(r'\.0$'), '');
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: AppColors.secondaryOf(context),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.calendar_month_rounded,
                  size: 17,
                  color: AppColors.primaryOf(context),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: LocalizedText(
                  'Last 7 Days',
                  style: TextStyle(
                    color: AppColors.textOf(context),
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.secondaryOf(context),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    LocalizedText(
                      '$activeDays active ${activeDays == 1 ? 'day' : 'days'}',
                      style: TextStyle(
                        color: AppColors.primaryOf(context),
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Icon(
                      Icons.check_circle_rounded,
                      size: 12,
                      color: AppColors.accent,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Spacer(),
              Column(
                children: [
                  LocalizedText(
                    _number(total),
                    style: TextStyle(
                      color: AppColors.textOf(context),
                      fontSize: 26,
                      height: 1,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  LocalizedText(
                    'Steps',
                    style: TextStyle(
                      color: AppColors.secondaryTextOf(context),
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.secondaryOf(context).withValues(alpha: .72),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.directions_walk_rounded,
                      size: 17,
                      color: AppColors.primaryOf(context),
                    ),
                    const SizedBox(width: 6),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LocalizedText(
                          'Avg.',
                          style: TextStyle(
                            color: AppColors.textOf(context),
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        LocalizedText(
                          '$averageLabel steps/day',
                          style: TextStyle(
                            color: AppColors.secondaryTextOf(context),
                            fontSize: 8,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 118,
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
            const SizedBox(height: 6),
            LocalizedText(
              'No saved activity is available for the last seven days.',
              style: TextStyle(
                color: AppColors.secondaryTextOf(context),
                fontSize: 10,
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
            child: LocalizedText(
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
          LocalizedText(
            value,
            style: TextStyle(
              color: AppColors.textOf(context),
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          LocalizedText(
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
        LocalizedText(
          value,
          style: TextStyle(
            color: AppColors.textOf(context),
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
        ),
        LocalizedText(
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
          LocalizedText(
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
    final maxSteps = points.fold<int>(
      0,
      (value, point) => math.max(value, point.steps),
    );
    final interval = maxSteps == 0 ? 1 : _niceChartInterval(maxSteps / 4);
    final maxValue = interval * 4;
    const chartLeft = 28.0;
    const chartTop = 8.0;
    final chartRight = size.width - 2;
    final chartBottom = size.height - 20;
    final chartHeight = chartBottom - chartTop;
    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: .55)
      ..strokeWidth = 1;
    final textPainter = TextPainter(
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.right,
    );
    for (var i = 0; i <= 4; i++) {
      final y = chartTop + chartHeight * i / 4;
      canvas.drawLine(Offset(chartLeft, y), Offset(chartRight, y), gridPaint);
      textPainter
        ..text = TextSpan(
          text: _compactNumber(maxValue - interval * i),
          style: TextStyle(
            color: labelColor,
            fontSize: 8,
            fontWeight: FontWeight.w500,
          ),
        )
        ..layout(maxWidth: chartLeft - 4);
      textPainter.paint(canvas, Offset(0, y - textPainter.height / 2));
    }

    final space = (chartRight - chartLeft) / (points.length - 1);
    final positions = <Offset>[];
    for (var i = 0; i < points.length; i++) {
      final point = points[i];
      final x = chartLeft + i * space;
      final y = chartBottom - (point.steps / maxValue) * chartHeight;
      positions.add(Offset(x, y));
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
        Offset(x - textPainter.width / 2, size.height - textPainter.height),
      );
    }

    final linePath = Path()..moveTo(positions.first.dx, positions.first.dy);
    for (var i = 1; i < positions.length; i++) {
      final previous = positions[i - 1];
      final current = positions[i];
      final controlOffset = (current.dx - previous.dx) * .38;
      linePath.cubicTo(
        previous.dx + controlOffset,
        previous.dy,
        current.dx - controlOffset,
        current.dy,
        current.dx,
        current.dy,
      );
    }

    final areaPath = Path.from(linePath)
      ..lineTo(positions.last.dx, chartBottom)
      ..lineTo(positions.first.dx, chartBottom)
      ..close();
    canvas.drawPath(
      areaPath,
      Paint()
        ..shader =
            LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                barColor.withValues(alpha: .28),
                backgroundColor.withValues(alpha: .12),
              ],
            ).createShader(
              Rect.fromLTRB(chartLeft, chartTop, chartRight, chartBottom),
            ),
    );
    canvas.drawPath(
      linePath,
      Paint()
        ..color = barColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    for (final position in positions) {
      canvas.drawCircle(position, 3.2, Paint()..color = barColor);
      canvas.drawCircle(position, 1.4, Paint()..color = backgroundColor);
    }

    final latest = points.last;
    if (latest.steps > 0) {
      final lastPosition = positions.last;
      textPainter
        ..text = TextSpan(
          text: _compactNumber(latest.steps),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 8,
            fontWeight: FontWeight.w800,
          ),
        )
        ..layout();
      final bubbleWidth = textPainter.width + 10;
      final bubbleLeft = (lastPosition.dx - bubbleWidth / 2)
          .clamp(chartLeft, chartRight - bubbleWidth)
          .toDouble();
      final bubbleRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          bubbleLeft,
          math.max(0, lastPosition.dy - 21),
          bubbleWidth,
          15,
        ),
        const Radius.circular(99),
      );
      canvas.drawRRect(bubbleRect, Paint()..color = todayColor);
      textPainter.paint(
        canvas,
        Offset(
          bubbleRect.left + (bubbleWidth - textPainter.width) / 2,
          bubbleRect.top + (15 - textPainter.height) / 2,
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

int _niceChartInterval(double value) {
  final magnitude = math.pow(10, (math.log(value) / math.ln10).floor()).toInt();
  final normalized = value / magnitude;
  final niceNumber = normalized <= 1
      ? 1
      : normalized <= 2
      ? 2
      : normalized <= 5
      ? 5
      : 10;
  return niceNumber * magnitude;
}

String _number(int value) => value.toString().replaceAllMapped(
  RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
  (match) => '${match[1]},',
);
