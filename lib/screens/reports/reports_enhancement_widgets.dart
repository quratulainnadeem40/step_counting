import 'package:flutter/material.dart';
import 'package:step_counting/models/activity_record.dart';
import 'package:step_counting/models/walking_session.dart';
import 'package:step_counting/theme/app_colors.dart';

class PersonalRecordsCard extends StatelessWidget {
  const PersonalRecordsCard({
    super.key,
    required this.best,
    required this.totalGoals,
  });

  final ActivityRecord? best;
  final int totalGoals;

  @override
  Widget build(BuildContext context) {
    return _ReportCard(
      title: 'Personal Records',
      child: Row(
        children: [
          Expanded(
            child: _RecordMetric(
              icon: Icons.emoji_events_rounded,
              label: 'Best recorded day',
              value: best == null ? 'No record' : _number(best!.steps),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _RecordMetric(
              icon: Icons.flag_rounded,
              label: 'Goals completed',
              value: '$totalGoals',
            ),
          ),
        ],
      ),
    );
  }
}

class ActivityCalendarCard extends StatelessWidget {
  const ActivityCalendarCard({
    super.key,
    required this.records,
    required this.month,
  });

  final List<ActivityRecord> records;
  final DateTime month;

  @override
  Widget build(BuildContext context) {
    final days = DateTime(month.year, month.month + 1, 0).day;
    final recordMap = <int, ActivityRecord>{};
    for (final record in records) {
      if (record.date.year == month.year &&
          record.date.month == month.month) {
        recordMap[record.date.day] = record;
      }
    }
    return _ReportCard(
      title: 'Activity & Goal Calendar',
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: const [
              Text('M'),
              Text('T'),
              Text('W'),
              Text('T'),
              Text('F'),
              Text('S'),
              Text('S'),
            ],
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
            ),
            itemCount: days,
            itemBuilder: (_, index) {
              final day = index + 1;
              final record = recordMap[day];
              final completed = record?.completed ?? false;
              final active = record != null && record.steps > 0;
              return Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: completed
                      ? AppColors.primaryOf(context)
                      : active
                      ? AppColors.secondaryOf(context)
                      : AppColors.cardOf(context),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.secondaryOf(context),
                  ),
                ),
                child: Text(
                  '$day',
                  style: TextStyle(
                    color: completed
                        ? Colors.white
                        : AppColors.textOf(context),
                    fontSize: 11,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _Legend(
                color: AppColors.primaryOf(context),
                label: 'Goal complete',
              ),
              const SizedBox(width: 14),
              _Legend(
                color: AppColors.secondaryOf(context),
                label: 'Activity recorded',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class MonthlyComparisonCard extends StatelessWidget {
  const MonthlyComparisonCard({
    super.key,
    required this.currentMonth,
    required this.previousMonth,
  });

  final int currentMonth;
  final int previousMonth;

  @override
  Widget build(BuildContext context) {
    final difference = previousMonth == 0
        ? 0.0
        : (currentMonth - previousMonth) / previousMonth * 100;
    return _ReportCard(
      title: 'Monthly Comparison',
      child: Column(
        children: [
          _ComparisonRow(
            label: 'Current month',
            value: '${_number(currentMonth)} steps',
          ),
          const SizedBox(height: 10),
          _ComparisonRow(
            label: 'Previous month',
            value: '${_number(previousMonth)} steps',
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.secondaryOf(context),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              previousMonth == 0
                  ? 'Previous month has no recorded activity.'
                  : difference >= 0
                  ? 'Activity is ${difference.toStringAsFixed(1)}% higher.'
                  : 'Activity is steady compared with the previous month.',
              style: TextStyle(
                color: AppColors.textOf(context),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class WalkingSessionsHistoryCard extends StatelessWidget {
  const WalkingSessionsHistoryCard({
    super.key,
    required this.sessions,
  });

  final List<WalkingSession> sessions;

  @override
  Widget build(BuildContext context) {
    return _ReportCard(
      title: 'Walking Sessions History',
      child: sessions.isEmpty
          ? Text(
              'No verified walking sessions have been saved.',
              style: TextStyle(
                color: AppColors.secondaryTextOf(context),
              ),
            )
          : Column(
              children: sessions.take(8).map((session) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.secondaryOf(context),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.directions_run_rounded,
                          color: AppColors.primaryOf(context),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _dateLabel(session.startedAt),
                              style: TextStyle(
                                color: AppColors.textOf(context),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${_number(session.steps)} steps · '
                              '${session.activeMinutes} min',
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
                );
              }).toList(),
            ),
    );
  }
}

class AverageDurationCard extends StatelessWidget {
  const AverageDurationCard({
    super.key,
    required this.averageMinutes,
  });

  final int averageMinutes;

  @override
  Widget build(BuildContext context) {
    return _ReportCard(
      title: 'Average Walking Duration',
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.secondaryOf(context),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.timer_outlined,
              color: AppColors.primaryOf(context),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              averageMinutes == 0
                  ? 'No reliable walking duration available.'
                  : '$averageMinutes minutes per recorded day',
              style: TextStyle(
                color: AppColors.textOf(context),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ActivityInsightsCard extends StatelessWidget {
  const ActivityInsightsCard({
    super.key,
    required this.insights,
  });

  final List<String> insights;

  @override
  Widget build(BuildContext context) {
    return _ReportCard(
      title: 'Activity Insights',
      child: Column(
        children: insights.map((message) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.insights_rounded,
                  color: AppColors.primaryOf(context),
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    message,
                    style: TextStyle(
                      color: AppColors.secondaryTextOf(context),
                      height: 1.45,
                    ),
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

class _RecordMetric extends StatelessWidget {
  const _RecordMetric({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.primaryOf(context)),
        const SizedBox(height: 10),
        Text(
          value,
          style: TextStyle(
            color: AppColors.textOf(context),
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

class _ComparisonRow extends StatelessWidget {
  const _ComparisonRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(color: AppColors.secondaryTextOf(context)),
        ),
        Text(
          value,
          style: TextStyle(
            color: AppColors.textOf(context),
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            color: AppColors.secondaryTextOf(context),
            fontSize: 10,
          ),
        ),
      ],
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.title, required this.child});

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

String _dateLabel(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

String _number(int value) => value.toString().replaceAllMapped(
  RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
  (match) => '${match[1]},',
);
