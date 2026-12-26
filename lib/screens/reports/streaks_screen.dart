import 'package:flutter/material.dart';
import 'package:step_counting/l10n/app_strings.dart';
import 'package:step_counting/models/activity_record.dart';
import 'package:step_counting/models/streak_model.dart';
import 'package:step_counting/services/activity_repository.dart';
import 'package:step_counting/services/streak_calculations.dart';
import 'package:step_counting/theme/app_colors.dart';

class StreaksScreen extends StatefulWidget {
  const StreaksScreen({super.key});

  @override
  State<StreaksScreen> createState() => _StreaksScreenState();
}

class _StreaksScreenState extends State<StreaksScreen> {
  final _repository = ActivityRepository();
  List<ActivityRecord> _records = [];
  StreakModel? _streak;
  bool _loading = true;
  String? _error;
  bool _weekly = true;
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime? _selectedDate;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final records = await _repository.getRecords();
      final streak = await StreakCalculations.calculate(records);
      if (!mounted) return;
      setState(() {
        _records = records;
        _streak = streak;
        _loading = false;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load streak records. ${error.toString()}';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundOf(context),
      appBar: AppBar(
        backgroundColor: AppColors.backgroundOf(context),
        foregroundColor: AppColors.textOf(context),
        elevation: 0,
        title: LocalizedText('Walking Streaks'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? _ErrorState(message: _error!, onRetry: _load)
          : RefreshIndicator(
              onRefresh: _load,
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                    sliver: SliverToBoxAdapter(
                      child: LocalizedText(
                        'Build consistency, one day at a time.',
                        style: TextStyle(
                          color: AppColors.secondaryTextOf(context),
                        ),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                    sliver: SliverToBoxAdapter(
                      child: _CurrentStreakCard(streak: _streak!),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                    sliver: SliverToBoxAdapter(
                      child: _LongestStreakCard(streak: _streak!),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                    sliver: SliverToBoxAdapter(
                      child: _CalendarCard(
                        records: _records,
                        weekly: _weekly,
                        month: _month,
                        selectedDate: _selectedDate,
                        onModeChanged: (weekly) =>
                            setState(() => _weekly = weekly),
                        onPrevious: () => setState(
                          () =>
                              _month = DateTime(_month.year, _month.month - 1),
                        ),
                        onNext: () => setState(
                          () =>
                              _month = DateTime(_month.year, _month.month + 1),
                        ),
                        onDateSelected: (date) =>
                            setState(() => _selectedDate = date),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                    sliver: SliverToBoxAdapter(
                      child: _Milestones(
                        streak: _streak!,
                        onTap: _showMilestone,
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                    sliver: SliverToBoxAdapter(
                      child: _StreakHistory(streak: _streak!),
                    ),
                  ),
                  const SliverPadding(padding: EdgeInsets.only(bottom: 28)),
                ],
              ),
            ),
    );
  }

  Future<void> _showMilestone(int milestone) async {
    final current = _streak!.currentStreak;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _MilestoneSheet(milestone: milestone, current: current),
    );
  }
}

class _CurrentStreakCard extends StatelessWidget {
  const _CurrentStreakCard({required this.streak});

  final StreakModel streak;

  @override
  Widget build(BuildContext context) {
    final milestone = streak.nextMilestone;
    final progress = (streak.currentStreak / milestone).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primaryOf(context),
            AppColors.primaryOf(context).withValues(alpha: .78),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: const BoxDecoration(
                  color: Colors.white24,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.local_fire_department_rounded,
                  color: Colors.white,
                  size: 34,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LocalizedText(
                      'Current Streak',
                      style: TextStyle(color: Colors.white70),
                    ),
                    LocalizedText(
                      '${streak.currentStreak} Days',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          LocalizedText(
            'Next Milestone: $milestone Days',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation(Colors.white),
            ),
          ),
          const SizedBox(height: 8),
          LocalizedText(
            'Progress: ${streak.currentStreak} / $milestone Days',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _LongestStreakCard extends StatelessWidget {
  const _LongestStreakCard({required this.streak});

  final StreakModel streak;

  @override
  Widget build(BuildContext context) {
    final longest = streak.streakHistory.where(
      (record) => record.duration == streak.longestStreak,
    );
    final record = longest.isEmpty ? null : longest.first;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(22),
      ),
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
              Icons.auto_awesome_rounded,
              color: AppColors.primaryOf(context),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LocalizedText(
                  'Longest Streak',
                  style: TextStyle(
                    color: AppColors.secondaryTextOf(context),
                    fontSize: 12,
                  ),
                ),
                LocalizedText(
                  '${streak.longestStreak} Days',
                  style: TextStyle(
                    color: AppColors.textOf(context),
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (record != null)
                  LocalizedText(
                    '${_dateLabel(record.startDate)} - '
                    '${_dateLabel(record.endDate)}',
                    style: TextStyle(
                      color: AppColors.secondaryTextOf(context),
                      fontSize: 11,
                    ),
                  ),
              ],
            ),
          ),
          LocalizedText(
            _milestoneLabel(streak.longestStreak),
            style: TextStyle(
              color: AppColors.primaryOf(context),
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _CalendarCard extends StatelessWidget {
  const _CalendarCard({
    required this.records,
    required this.weekly,
    required this.month,
    required this.selectedDate,
    required this.onModeChanged,
    required this.onPrevious,
    required this.onNext,
    required this.onDateSelected,
  });

  final List<ActivityRecord> records;
  final bool weekly;
  final DateTime month;
  final DateTime? selectedDate;
  final ValueChanged<bool> onModeChanged;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final ValueChanged<DateTime> onDateSelected;

  @override
  Widget build(BuildContext context) {
    final today = _day(DateTime.now());
    final recordMap = {for (final record in records) _day(record.date): record};
    final dates = weekly ? _weekDates(today) : _monthDates(month);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: LocalizedText(
                  weekly ? 'Weekly Streak' : 'Monthly Streak',
                  style: TextStyle(
                    color: AppColors.textOf(context),
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: LocalizedText('Week')),
                  ButtonSegment(value: false, label: LocalizedText('Month')),
                ],
                selected: {weekly},
                onSelectionChanged: (value) => onModeChanged(value.first),
                style: const ButtonStyle(visualDensity: VisualDensity.compact),
              ),
            ],
          ),
          if (!weekly) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: onPrevious,
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                LocalizedText(
                  _monthLabel(month),
                  style: TextStyle(
                    color: AppColors.textOf(context),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                IconButton(
                  onPressed: onNext,
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: const [
              LocalizedText('M'),
              LocalizedText('T'),
              LocalizedText('W'),
              LocalizedText('T'),
              LocalizedText('F'),
              LocalizedText('S'),
              LocalizedText('S'),
            ],
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: .9,
            ),
            itemCount: dates.length,
            itemBuilder: (_, index) {
              final date = dates[index];
              final record = recordMap[date];
              final future = date.isAfter(today);
              final completed = record?.completed ?? false;
              final selected =
                  selectedDate != null && _day(selectedDate!) == date;
              final color = future
                  ? AppColors.secondaryTextOf(context).withValues(alpha: .12)
                  : completed
                  ? AppColors.primaryOf(context)
                  : record == null
                  ? AppColors.backgroundOf(context)
                  : AppColors.secondaryOf(context);
              return InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => onDateSelected(date),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOut,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected
                          ? AppColors.accent
                          : date == today
                          ? AppColors.primaryOf(context)
                          : Colors.transparent,
                      width: selected || date == today ? 2 : 1,
                    ),
                  ),
                  child: LocalizedText(
                    '${date.day}',
                    style: TextStyle(
                      color: completed
                          ? Colors.white
                          : AppColors.textOf(context),
                      fontWeight: date == today
                          ? FontWeight.w800
                          : FontWeight.w600,
                      fontSize: 11,
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          _CalendarLegend(),
          if (selectedDate != null) ...[
            const SizedBox(height: 12),
            _SelectedDateInfo(
              date: selectedDate!,
              record: recordMap[_day(selectedDate!)],
            ),
          ],
        ],
      ),
    );
  }
}

class _CalendarLegend extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      children: [
        _LegendDot(
          color: AppColors.primaryOf(context),
          label: 'Goal completed',
        ),
        _LegendDot(
          color: AppColors.secondaryOf(context),
          label: 'Goal not completed',
        ),
        _LegendDot(
          color: AppColors.secondaryTextOf(context).withValues(alpha: .12),
          label: 'Future',
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        LocalizedText(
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

class _SelectedDateInfo extends StatelessWidget {
  const _SelectedDateInfo({required this.date, required this.record});

  final DateTime date;
  final ActivityRecord? record;

  @override
  Widget build(BuildContext context) {
    final state = date.isAfter(_day(DateTime.now()))
        ? 'Future day'
        : record == null
        ? 'No recorded data'
        : record!.completed
        ? 'Goal completed'
        : 'Goal not completed';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.backgroundOf(context),
        borderRadius: BorderRadius.circular(14),
      ),
      child: LocalizedText(
        '${_dateLabel(date)} · $state',
        style: TextStyle(
          color: AppColors.textOf(context),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _Milestones extends StatelessWidget {
  const _Milestones({required this.streak, required this.onTap});

  final StreakModel streak;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    const milestones = [3, 7, 14, 21, 30, 60, 100];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LocalizedText(
          'Streak Milestones',
          style: TextStyle(
            color: AppColors.textOf(context),
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        ...milestones.map(
          (milestone) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              onTap: () => onTap(milestone),
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.cardOf(context),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: streak.currentStreak >= milestone
                            ? AppColors.primaryOf(context)
                            : AppColors.secondaryOf(context),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.local_fire_department_rounded,
                        color: streak.currentStreak >= milestone
                            ? Colors.white
                            : AppColors.secondaryTextOf(context),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          LocalizedText(
                            '$milestone Days',
                            style: TextStyle(
                              color: AppColors.textOf(context),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          LocalizedText(
                            '${streak.currentStreak.clamp(0, milestone)} / '
                            '$milestone days',
                            style: TextStyle(
                              color: AppColors.secondaryTextOf(context),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    LocalizedText(
                      streak.currentStreak >= milestone ? 'Unlocked' : 'Locked',
                      style: TextStyle(
                        color: streak.currentStreak >= milestone
                            ? AppColors.primaryOf(context)
                            : AppColors.secondaryTextOf(context),
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StreakHistory extends StatelessWidget {
  const _StreakHistory({required this.streak});

  final StreakModel streak;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LocalizedText(
            'Streak History',
            style: TextStyle(
              color: AppColors.textOf(context),
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          if (streak.streakHistory.isEmpty)
            LocalizedText(
              'Your walking journey starts today. Complete your daily goal to begin your streak.',
              style: TextStyle(color: AppColors.secondaryTextOf(context)),
            )
          else
            ...streak.streakHistory.map(
              (record) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: LocalizedText(
                        '${_dateLabel(record.startDate)} - '
                        '${_dateLabel(record.endDate)}',
                        style: TextStyle(
                          color: AppColors.textOf(context),
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    LocalizedText(
                      '${record.duration} days · '
                      '${record.isActive ? 'Active' : 'Completed'}',
                      style: TextStyle(
                        color: AppColors.secondaryTextOf(context),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MilestoneSheet extends StatelessWidget {
  const _MilestoneSheet({required this.milestone, required this.current});

  final int milestone;
  final int current;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: TweenAnimationBuilder<double>(
        duration: const Duration(milliseconds: 360),
        tween: Tween(begin: .9, end: 1),
        curve: Curves.easeOutBack,
        builder: (_, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: AppColors.cardOf(context),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LocalizedText(
                '$milestone-Day Streak',
                style: TextStyle(
                  color: AppColors.textOf(context),
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              LocalizedText(
                'Complete your applicable daily step goal for $milestone '
                'consecutive days.',
                style: TextStyle(
                  color: AppColors.secondaryTextOf(context),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 18),
              LocalizedText(
                'Current progress: ${current.clamp(0, milestone)} / '
                '$milestone',
                style: TextStyle(
                  color: AppColors.primaryOf(context),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LocalizedText(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: onRetry, child: LocalizedText('Retry')),
          ],
        ),
      ),
    );
  }
}

List<DateTime> _weekDates(DateTime today) {
  final monday = today.subtract(Duration(days: today.weekday - 1));
  return List.generate(7, (index) => monday.add(Duration(days: index)));
}

List<DateTime> _monthDates(DateTime month) {
  final first = DateTime(month.year, month.month);
  final days = DateTime(month.year, month.month + 1, 0).day;
  final leading = first.weekday - 1;
  return [
    for (var index = 0; index < leading; index++)
      first.subtract(Duration(days: leading - index)),
    for (var day = 1; day <= days; day++)
      DateTime(month.year, month.month, day),
  ];
}

DateTime _day(DateTime date) => DateTime(date.year, date.month, date.day);

String _dateLabel(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

String _monthLabel(DateTime date) {
  const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  return '${months[date.month - 1]} ${date.year}';
}

String _milestoneLabel(int streak) {
  if (streak >= 100) return '100-day achievement';
  if (streak >= 60) return '60-day achievement';
  if (streak >= 30) return '30-day achievement';
  if (streak >= 21) return '21-day achievement';
  if (streak >= 14) return '14-day achievement';
  if (streak >= 7) return '7-day achievement';
  if (streak >= 3) return '3-day achievement';
  return 'Keep going';
}
