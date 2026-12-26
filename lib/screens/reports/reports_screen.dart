import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:step_counting/l10n/app_strings.dart';
import 'package:step_counting/models/activity_record.dart';
import 'package:step_counting/models/walking_session.dart';
import 'package:step_counting/services/activity_repository.dart';
import 'package:step_counting/services/report_data_service.dart';
import 'package:step_counting/services/report_export_service.dart';
import 'package:step_counting/services/activity_calculations.dart';
import 'package:step_counting/services/activity_chart_data.dart';
import 'package:step_counting/services/settings_store.dart';
import 'package:step_counting/services/activity_analytics.dart';
import 'package:step_counting/services/session_repository.dart';
import 'package:step_counting/services/preferences_service.dart';
import 'package:step_counting/services/weight_record_repository.dart';
import 'package:step_counting/services/achievement_calculations.dart';
import 'package:step_counting/services/streak_calculations.dart';
import 'package:step_counting/models/streak_model.dart';
import 'package:step_counting/screens/reports/achievements_screen.dart';
import 'package:step_counting/screens/reports/streaks_screen.dart';
import 'package:step_counting/screens/reports/reports_enhancement_widgets.dart';
import 'package:step_counting/theme/app_colors.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({
    super.key,
    required this.heightCm,
    this.weightKg = 70,
    required this.distanceUnit,
    required this.achievementsKey,
    required this.scrollController,
  });
  final double heightCm;
  final double weightKg;
  final DistanceUnit distanceUnit;
  final GlobalKey achievementsKey;
  final ScrollController scrollController;
  @override
  ReportsScreenState createState() => ReportsScreenState();
}

class ReportsScreenState extends State<ReportsScreen> {
  final _repository = ActivityRepository();
  final _sessionRepository = SessionRepository();
  final _dataService = ReportDataService();
  final _exportService = ReportExportService();
  final _analytics = ActivityAnalytics();
  ReportPeriod _period = ReportPeriod.daily;
  DateTime _selectedDate = DateTime.now();
  ReportRange? _customRange;
  List<ActivityRecord> _records = [];
  List<WalkingSession> _sessions = [];
  bool _loading = true;
  String? _error;
  int _selectedBar = -1;
  bool _exporting = false;
  int _achievementUnlocked = 0;
  int _achievementTotal = 0;
  StreakModel? _streak;
  StreamSubscription<ActivityRecord>? _activitySubscription;

  @override
  void initState() {
    super.initState();
    _activitySubscription = ActivityRepository.updates.listen(
      _onActivityRecordUpdated,
    );
    reload();
  }

  void _onActivityRecordUpdated(ActivityRecord record) {
    if (!mounted) return;
    setState(() {
      final key = ActivityRecord.dateKey(record.date);
      _records.removeWhere(
        (existing) => ActivityRecord.dateKey(existing.date) == key,
      );
      _records.add(record);
      _records.sort((a, b) => b.date.compareTo(a.date));
    });
    StreakCalculations.calculate(_records).then((streak) {
      if (mounted) setState(() => _streak = streak);
    });
  }

  @override
  void dispose() {
    _activitySubscription?.cancel();
    super.dispose();
  }

  Future<void> reload() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final records = await _repository.getRecords();
      final sessions = await _sessionRepository.getSessions();
      final waterLogs = await PreferencesService().getWaterLogCounts();
      final weightRecords = await WeightRecordRepository().getRecords();
      final achievements = await AchievementCalculations.calculate(
        records: records,
        sessions: sessions,
        waterLogs: waterLogs,
        weightRecords: weightRecords,
        heightCm: widget.heightCm,
        currentWeightKg: SettingsStore.instance.value.weightKg,
      );
      final streak = await StreakCalculations.calculate(records);
      if (!mounted) return;
      setState(() {
        _records = records;
        _sessions = sessions;
        _achievementUnlocked = achievements
            .where((achievement) => achievement.isUnlocked)
            .length;
        _achievementTotal = achievements.length;
        _streak = streak;
        _loading = false;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load activity records. ${error.toString()}';
        _loading = false;
      });
    }
  }

  ReportRange get _range =>
      _dataService.rangeFor(_period, _selectedDate, customRange: _customRange);
  ReportSummary get _summary => _dataService.summarize(
    _records,
    _range,
    widget.heightCm,
    weightKg: widget.weightKg,
  );
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundOf(context),
      body: SafeArea(
        child: _loading
            ? Center(
                child: CircularProgressIndicator(
                  color: AppColors.primaryOf(context),
                ),
              )
            : _error != null
            ? _ErrorState(message: _error!, onRetry: reload)
            : RefreshIndicator(
                color: AppColors.primaryOf(context),
                onRefresh: reload,
                child: CustomScrollView(
                  controller: widget.scrollController,
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                      sliver: SliverToBoxAdapter(
                        child: _ReportsHeader(
                          dateLabel: _rangeLabel,
                          onCalendar: _selectDateRange,
                          onExport: _openExportSheet,
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                      sliver: SliverToBoxAdapter(
                        child: PersonalRecordsCard(
                          best: _analytics.personalBest(_records),
                          totalGoals: _records
                              .where((record) => record.completed)
                              .length,
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                      sliver: SliverToBoxAdapter(
                        child: ActivityCalendarCard(
                          records: _records,
                          month: DateTime(
                            _selectedDate.year,
                            _selectedDate.month,
                          ),
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                      sliver: SliverToBoxAdapter(
                        child: MonthlyComparisonCard(
                          currentMonth: _analytics
                              .monthlyComparison(_records)
                              .$1,
                          previousMonth: _analytics
                              .monthlyComparison(_records)
                              .$2,
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                      sliver: SliverToBoxAdapter(
                        child: WalkingSessionsHistoryCard(sessions: _sessions),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                      sliver: SliverToBoxAdapter(
                        child: AverageDurationCard(
                          averageMinutes: _analytics.averageDuration(_records),
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                      sliver: SliverToBoxAdapter(
                        child: ActivityInsightsCard(
                          insights: _analytics.insights(_records),
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
                      sliver: SliverToBoxAdapter(
                        child: _PeriodSelector(
                          selected: _period,
                          onSelected: _selectPeriod,
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                      sliver: SliverToBoxAdapter(
                        child: _PeriodNavigation(
                          label: _periodLabel,
                          onPrevious: _previousPeriod,
                          onNext: _nextPeriod,
                          canNext: _canNext,
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                      sliver: SliverToBoxAdapter(
                        child: _SummaryCard(summary: _summary),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                      sliver: SliverToBoxAdapter(
                        child: _ActivityGraph(
                          period: _period,
                          selectedDate: _selectedDate,
                          range: _range,
                          records: _records,
                          selectedIndex: _selectedBar,
                          onSelected: (index) {
                            setState(() => _selectedBar = index);
                          },
                          heightCm: widget.heightCm,
                          weightKg: widget.weightKg,
                          distanceUnit: widget.distanceUnit,
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                      sliver: SliverToBoxAdapter(
                        child: _GoalProgressCard(summary: _summary),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                      sliver: SliverToBoxAdapter(
                        child: _WeeklyComparison(
                          records: _records,
                          heightCm: widget.heightCm,
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                      sliver: SliverToBoxAdapter(
                        child: _ActivityStatistics(
                          summary: _summary,
                          distanceUnit: widget.distanceUnit,
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                      sliver: SliverToBoxAdapter(
                        child: _BestDayCard(
                          summary: _summary,
                          heightCm: widget.heightCm,
                          distanceUnit: widget.distanceUnit,
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                      sliver: SliverToBoxAdapter(
                        child: _HistorySection(
                          summary: _summary,
                          heightCm: widget.heightCm,
                          distanceUnit: widget.distanceUnit,
                          onDate: _openHistoryDetail,
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                      sliver: SliverToBoxAdapter(
                        child: _AchievementSummaryCard(
                          key: widget.achievementsKey,
                          unlocked: _achievementUnlocked,
                          available: _achievementTotal,
                          onTap: _openAchievements,
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                      sliver: SliverToBoxAdapter(
                        child: _StreakSummaryCard(
                          streak: _streak!,
                          records: _records,
                          onTap: _openStreaks,
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                      sliver: SliverToBoxAdapter(
                        child: _ExportCard(
                          exporting: _exporting,
                          onTap: _openExportSheet,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  String get _rangeLabel {
    final start = _range.start;
    final end = _range.end;
    if (_period == ReportPeriod.daily && _customRange == null) {
      return _dateLabel(start);
    }
    return '${_shortDate(start)} - ${_shortDate(end)}';
  }

  String get _periodLabel {
    if (_customRange != null) return _rangeLabel;
    switch (_period) {
      case ReportPeriod.daily:
        return _dateLabel(_selectedDate);
      case ReportPeriod.weekly:
        final start = _range.start;
        return '${_shortDate(start)} - ${_shortDate(_range.end)}';
      case ReportPeriod.monthly:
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
        return '${months[_selectedDate.month - 1]} ${_selectedDate.year}';
    }
  }

  bool get _canNext {
    final today = _day(DateTime.now());
    return _range.end.isBefore(today);
  }

  void _selectPeriod(ReportPeriod period) {
    setState(() {
      _period = period;
      _customRange = null;
      _selectedBar = -1;
    });
  }

  void _previousPeriod() {
    setState(() {
      _customRange = null;
      switch (_period) {
        case ReportPeriod.daily:
          _selectedDate = _selectedDate.subtract(const Duration(days: 1));
        case ReportPeriod.weekly:
          _selectedDate = _selectedDate.subtract(const Duration(days: 7));
        case ReportPeriod.monthly:
          _selectedDate = DateTime(
            _selectedDate.year,
            _selectedDate.month - 1,
            1,
          );
      }
      _selectedBar = -1;
    });
  }

  void _nextPeriod() {
    if (!_canNext) return;
    setState(() {
      _customRange = null;
      switch (_period) {
        case ReportPeriod.daily:
          _selectedDate = _selectedDate.add(const Duration(days: 1));
        case ReportPeriod.weekly:
          _selectedDate = _selectedDate.add(const Duration(days: 7));
        case ReportPeriod.monthly:
          _selectedDate = DateTime(
            _selectedDate.year,
            _selectedDate.month + 1,
            1,
          );
      }
      _selectedBar = -1;
    });
  }

  Future<void> _selectDateRange() async {
    final result = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: _range.start, end: _range.end),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme
              .copyWith(primary: AppColors.primaryOf(context)),
        ),
        child: child!,
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _customRange = ReportRange(
        start: _day(result.start),
        end: _day(result.end),
      );
      _selectedDate = result.start;
      _selectedBar = -1;
    });
  }

  Future<void> _openHistoryDetail(ActivityRecord record) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _HistoryDetailSheet(
        record: record,
        heightCm: widget.heightCm,
        weightKg: widget.weightKg,
        distanceUnit: widget.distanceUnit,
      ),
    );
  }

  Future<void> _openExportSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _ExportSheet(
        exporting: _exporting,
        onExport: (period) async {
          Navigator.pop(context);
          await _export(period);
        },
        onCsv: () async {
          Navigator.pop(context);
          await _exportCsv();
        },
      ),
    );
  }

  Future<void> _export(ReportPeriod period) async {
    setState(() => _exporting = true);
    try {
      final range = _dataService.rangeFor(
        period,
        _selectedDate,
        customRange: _customRange,
      );
      final summary = _dataService.summarize(
        _records,
        range,
        widget.heightCm,
        weightKg: widget.weightKg,
      );
      await _exportService.exportAndShare(
        summary,
        'StepTrack $period report',
        widget.distanceUnit,
      );
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: LocalizedText('PDF export failed. ${error.toString()}'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _exportCsv() async {
    setState(() => _exporting = true);
    try {
      final summary = _dataService.summarize(
        _records,
        _range,
        widget.heightCm,
        weightKg: widget.weightKg,
      );
      await _exportService.exportCsvAndShare(summary, widget.distanceUnit);
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: LocalizedText('CSV export failed. ${error.toString()}'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _openAchievements() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => AchievementsScreen(heightCm: widget.heightCm),
      ),
    );
  }

  Future<void> _openStreaks() async {
    await Navigator.of(context)
        .push<void>(MaterialPageRoute(builder: (_) => const StreaksScreen()));
  }

  String _dateLabel(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  String _shortDate(DateTime date) => '${date.month}/${date.day}/${date.year}';
  DateTime _day(DateTime date) => DateTime(date.year, date.month, date.day);
}

class _ReportsHeader extends StatelessWidget {
  const _ReportsHeader({
    required this.dateLabel,
    required this.onCalendar,
    required this.onExport,
  });
  final String dateLabel;
  final VoidCallback onCalendar;
  final VoidCallback onExport;
  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LocalizedText(
                'Activity Reports',
                style: TextStyle(
                  color: AppColors.textOf(context),
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 5),
              LocalizedText(
                'Track your walking progress',
                style: TextStyle(
                  color: AppColors.secondaryTextOf(context),
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 10),
              LocalizedText(
                dateLabel,
                style: TextStyle(
                  color: AppColors.primaryOf(context),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: onCalendar,
          tooltip: 'Select date range',
          icon: const Icon(Icons.calendar_month_rounded),
          color: AppColors.primaryOf(context),
        ),
        IconButton(
          onPressed: onExport,
          tooltip: 'Export report',
          icon: const Icon(Icons.ios_share_rounded),
          color: AppColors.primaryOf(context),
        ),
      ],
    );
  }
}

class _PeriodSelector extends StatelessWidget {
  const _PeriodSelector({required this.selected, required this.onSelected});
  final ReportPeriod selected;
  final ValueChanged<ReportPeriod> onSelected;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: AppColors.secondaryOf(context),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: ReportPeriod.values.map((period) {
          final active = selected == period;
          final label = period.name[0].toUpperCase() + period.name.substring(1);
          return Expanded(
            child: InkWell(
              onTap: () => onSelected(period),
              borderRadius: BorderRadius.circular(12),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 11),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: active
                      ? AppColors.cardOf(context)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: LocalizedText(
                  label,
                  style: TextStyle(
                    color: active
                        ? AppColors.primaryOf(context)
                        : AppColors.secondaryTextOf(context),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _PeriodNavigation extends StatelessWidget {
  const _PeriodNavigation({
    required this.label,
    required this.onPrevious,
    required this.onNext,
    required this.canNext,
  });
  final String label;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final bool canNext;
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          onPressed: onPrevious,
          icon: const Icon(Icons.chevron_left_rounded),
          color: AppColors.primaryOf(context),
        ),
        Expanded(
          child: LocalizedText(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textOf(context),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        IconButton(
          onPressed: canNext ? onNext : null,
          icon: const Icon(Icons.chevron_right_rounded),
          color: AppColors.primaryOf(context),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.summary});
  final ReportSummary summary;
  @override
  Widget build(BuildContext context) {
    final progress = summary.goalProgress;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryOf(context).withValues(alpha: 0.07),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          LocalizedText(
            'Total Steps',
            style: TextStyle(
              color: AppColors.secondaryTextOf(context),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          LocalizedText(
            _number(summary.steps),
            style: TextStyle(
              color: AppColors.textOf(context),
              fontSize: 38,
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 5),
          summary.records.isEmpty
              ? LocalizedText(
                  'No activity recorded for this period',
                  style: TextStyle(
                    color: AppColors.secondaryTextOf(context),
                    fontSize: 12,
                  ),
                )
              : LocalizedText(
                  '${summary.averageSteps} average steps per recorded day',
                  style: TextStyle(
                    color: AppColors.secondaryTextOf(context),
                    fontSize: 12,
                  ),
                ),
          const SizedBox(height: 18),
          if (summary.records.isNotEmpty)
            LocalizedText(
              'Daily Goal: ${_number(summary.records.last.goal)} steps',
              style: TextStyle(
                color: AppColors.secondaryTextOf(context),
                fontSize: 12,
              ),
            ),
          if (summary.records.isNotEmpty) const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 9,
              backgroundColor: AppColors.secondaryOf(context),
              color: AppColors.primaryOf(context),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              LocalizedText(
                '${summary.completedDays} goals completed',
                style: TextStyle(
                  color: AppColors.secondaryTextOf(context),
                  fontSize: 12,
                ),
              ),
              LocalizedText(
                '${(progress * 100).round()}%',
                style: TextStyle(
                  color: AppColors.primaryOf(context),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActivityGraph extends StatelessWidget {
  const _ActivityGraph({
    required this.period,
    required this.selectedDate,
    required this.range,
    required this.records,
    required this.selectedIndex,
    required this.onSelected,
    required this.heightCm,
    required this.weightKg,
    required this.distanceUnit,
  });
  final ReportPeriod period;
  final DateTime selectedDate;
  final ReportRange range;
  final List<ActivityRecord> records;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final double heightCm;
  final double weightKg;
  final DistanceUnit distanceUnit;
  @override
  Widget build(BuildContext context) {
    final points = _points();
    final selected = selectedIndex >= 0 && selectedIndex < points.length
        ? points[selectedIndex]
        : null;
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
          LocalizedText(
            'Activity Graph',
            style: TextStyle(
              color: AppColors.textOf(context),
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          LocalizedText(
            'Tap a point for details',
            style: TextStyle(
              color: AppColors.secondaryTextOf(context),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 18),
          if (points.isEmpty)
            const _EmptyInline(
              message: 'No activity available for this period.',
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                return SizedBox(
                  height: 190,
                  child: GestureDetector(
                    key: const ValueKey('activity-graph-chart'),
                    onTapDown: (details) {
                      final index =
                          (details.localPosition.dx /
                                  (constraints.maxWidth / points.length))
                              .floor()
                              .clamp(0, points.length - 1);
                      onSelected(index);
                    },
                    child: CustomPaint(
                      painter: _LineChartPainter(
                        points: points,
                        selectedIndex: selectedIndex,
                        primaryColor: AppColors.primaryOf(context),
                        secondaryColor: AppColors.secondaryOf(context),
                        gridColor: AppColors.secondaryOf(context),
                        labelColor: AppColors.secondaryTextOf(context),
                      ),
                      size: Size.infinite,
                    ),
                  ),
                );
              },
            ),
          if (selected != null) ...[
            const SizedBox(height: 16),
            _SelectedBarDetails(
              point: selected,
              heightCm: heightCm,
              weightKg: weightKg,
              distanceUnit: distanceUnit,
            ),
          ],
        ],
      ),
    );
  }

  List<ActivityChartPoint> _points() => buildActivityChartPoints(
    period: period,
    selectedDate: selectedDate,
    range: range,
    records: records,
  );
}

class _LineChartPainter extends CustomPainter {
  _LineChartPainter({
    required this.points,
    required this.selectedIndex,
    required this.primaryColor,
    required this.secondaryColor,
    required this.gridColor,
    required this.labelColor,
  });
  final List<ActivityChartPoint> points;
  final int selectedIndex;
  final Color primaryColor;
  final Color secondaryColor;
  final Color gridColor;
  final Color labelColor;
  @override
  void paint(Canvas canvas, Size size) {
    final chartBottom = size.height - 26;
    final chartHeight = chartBottom - 8;
    final maxValue = points.fold<int>(0, (max, point) {
      return math.max(max, point.steps);
    });
    final scaleMax = math.max(1, maxValue);
    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: .55)
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = 8 + chartHeight * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final positions = <Offset>[];
    for (var i = 0; i < points.length; i++) {
      final x = points.length == 1
          ? size.width / 2
          : i * size.width / (points.length - 1);
      final y = chartBottom - (points[i].steps / scaleMax) * chartHeight;
      positions.add(Offset(x, y));
    }

    final line = Path()..moveTo(positions.first.dx, positions.first.dy);
    for (var i = 1; i < positions.length; i++) {
      final previous = positions[i - 1];
      final current = positions[i];
      final midpoint = (previous.dx + current.dx) / 2;
      line.cubicTo(
        midpoint,
        previous.dy,
        midpoint,
        current.dy,
        current.dx,
        current.dy,
      );
    }
    final fill = Path.from(line)
      ..lineTo(positions.last.dx, chartBottom)
      ..lineTo(positions.first.dx, chartBottom)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            primaryColor.withValues(alpha: .42),
            primaryColor.withValues(alpha: .04),
          ],
        ).createShader(Rect.fromLTWH(0, 8, size.width, chartHeight)),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = primaryColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    final textPainter = TextPainter(textDirection: TextDirection.ltr);
    for (var i = 0; i < points.length; i++) {
      final point = points[i];
      final position = positions[i];
      canvas.drawCircle(
        position,
        selectedIndex == i ? 5 : 3,
        Paint()..color = selectedIndex == i ? AppColors.accent : secondaryColor,
      );
      final showLabel =
          points.length != 24 || i % 6 == 0 || i == points.length - 1;
      if (showLabel) {
        textPainter
          ..text = TextSpan(
            text: point.label,
            style: TextStyle(color: labelColor, fontSize: 9),
          )
          ..layout();
        textPainter.paint(
          canvas,
          Offset(
            (position.dx - textPainter.width / 2).clamp(
              0.0,
              size.width - textPainter.width,
            ),
            size.height - textPainter.height,
          ),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.primaryColor != primaryColor ||
      oldDelegate.secondaryColor != secondaryColor ||
      oldDelegate.gridColor != gridColor ||
      oldDelegate.labelColor != labelColor;
}

class _SelectedBarDetails extends StatelessWidget {
  const _SelectedBarDetails({
    required this.point,
    required this.heightCm,
    required this.weightKg,
    required this.distanceUnit,
  });
  final ActivityChartPoint point;
  final double heightCm;
  final double weightKg;
  final DistanceUnit distanceUnit;
  @override
  Widget build(BuildContext context) {
    final distance = point.steps * (heightCm * .415 / 100) / 1000;
    final calories = ActivityCalculations.estimatedCalories(
      steps: point.steps,
      weightKg: weightKg,
    );
    final progress = point.goal <= 0
        ? 0
        : (point.steps / point.goal * 100).round();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.secondaryOf(context),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LocalizedText(
            periodLabel(point),
            style: TextStyle(
              color: AppColors.textOf(context),
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 18,
            runSpacing: 8,
            children: [
              _DetailChip(label: 'Steps', value: _number(point.steps)),
              _DetailChip(label: 'Goal', value: '$progress%'),
              _DetailChip(
                label: 'Distance',
                value: _distanceLabel(distance, distanceUnit),
              ),
              _DetailChip(label: 'Calories', value: '$calories kcal'),
            ],
          ),
        ],
      ),
    );
  }

  String periodLabel(ActivityChartPoint point) {
    final date =
        '${point.date.year}-${point.date.month.toString().padLeft(2, '0')}-'
        '${point.date.day.toString().padLeft(2, '0')}';
    return point.label.contains(':') ? '$date · ${point.label}' : date;
  }
}

class _DetailChip extends StatelessWidget {
  const _DetailChip({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LocalizedText(
          value,
          style: TextStyle(
            color: AppColors.primaryOf(context),
            fontWeight: FontWeight.w800,
          ),
        ),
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

class _GoalProgressCard extends StatelessWidget {
  const _GoalProgressCard({required this.summary});
  final ReportSummary summary;
  @override
  Widget build(BuildContext context) {
    return _ReportCard(
      title: 'Goal Progress',
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 92,
                height: 92,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      value: summary.completionPercent / 100,
                      strokeWidth: 9,
                      backgroundColor: AppColors.secondaryOf(context),
                      color: AppColors.primaryOf(context),
                    ),
                    LocalizedText(
                      '${summary.completionPercent}%',
                      style: TextStyle(
                        color: AppColors.textOf(context),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 22),
              Expanded(
                child: Column(
                  children: [
                    _ProgressMetric(
                      label: 'Completed',
                      value: summary.completedDays,
                    ),
                    Divider(color: AppColors.secondaryOf(context)),
                    _ProgressMetric(
                      label: 'Not completed',
                      value: summary.missedDays,
                    ),
                    Divider(color: AppColors.secondaryOf(context)),
                    _ProgressMetric(
                      label: 'Active days',
                      value: summary.records.length,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProgressMetric extends StatelessWidget {
  const _ProgressMetric({required this.label, required this.value});
  final String label;
  final int value;
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        LocalizedText(
          label,
          style: TextStyle(color: AppColors.secondaryTextOf(context)),
        ),
        LocalizedText(
          '$value',
          style: TextStyle(
            color: AppColors.textOf(context),
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _WeeklyComparison extends StatelessWidget {
  const _WeeklyComparison({required this.records, required this.heightCm});
  final List<ActivityRecord> records;
  final double heightCm;
  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final currentStart = today.subtract(Duration(days: today.weekday - 1));
    final previousStart = currentStart.subtract(const Duration(days: 7));
    final current = _sum(
      currentStart,
      currentStart.add(const Duration(days: 6)),
    );
    final previous = _sum(
      previousStart,
      previousStart.add(const Duration(days: 6)),
    );
    final difference = previous == 0
        ? 0.0
        : ((current - previous) / previous * 100);
    final neutral = difference.abs() < 0.1;
    return _ReportCard(
      title: 'Weekly Comparison',
      child: Column(
        children: [
          _ComparisonRow(
            label: 'This Week',
            value: '${_number(current)} Steps',
          ),
          const SizedBox(height: 12),
          _ComparisonRow(
            label: 'Last Week',
            value: '${_number(previous)} Steps',
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.secondaryOf(context),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(
                  neutral
                      ? Icons.remove_rounded
                      : difference > 0
                      ? Icons.trending_up_rounded
                      : Icons.trending_flat_rounded,
                  color: AppColors.primaryOf(context),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: LocalizedText(
                    neutral
                        ? 'Activity is steady compared with last week'
                        : difference > 0
                        ? 'Activity improved by ${difference.abs().toStringAsFixed(1)}%'
                        : 'Activity is steady compared with last week',
                    style: TextStyle(
                      color: AppColors.textOf(context),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          LocalizedText(
            'Average: ${current == 0 ? 0 : (current / 7).round()} steps/day',
            style: TextStyle(
              color: AppColors.secondaryTextOf(context),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  int _sum(DateTime start, DateTime end) {
    var total = 0;
    for (final record in records) {
      final date = DateTime(
        record.date.year,
        record.date.month,
        record.date.day,
      );
      if (!date.isBefore(start) && !date.isAfter(end)) {
        total += record.steps;
      }
    }
    return total;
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
        LocalizedText(
          label,
          style: TextStyle(color: AppColors.secondaryTextOf(context)),
        ),
        LocalizedText(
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

class _ActivityStatistics extends StatelessWidget {
  const _ActivityStatistics({
    required this.summary,
    required this.distanceUnit,
  });
  final ReportSummary summary;
  final DistanceUnit distanceUnit;
  @override
  Widget build(BuildContext context) {
    final duration = summary.activeMinutes;
    final hours = duration ~/ 60;
    final minutes = duration % 60;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LocalizedText(
          'Activity Statistics',
          style: TextStyle(
            color: AppColors.textOf(context),
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                icon: Icons.directions_walk_rounded,
                label: 'Total Steps',
                value: _number(summary.steps),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                icon: Icons.route_rounded,
                label: 'Distance',
                value: _distanceLabel(summary.distanceKm, distanceUnit),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                icon: Icons.local_fire_department_rounded,
                label: 'Est. Calories',
                value: '${summary.calories} kcal',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                icon: Icons.timer_outlined,
                label: 'Active Time',
                value: hours > 0 ? '${hours}h ${minutes}m' : '${minutes}m',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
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
          Icon(icon, color: AppColors.primaryOf(context), size: 22),
          const SizedBox(height: 12),
          LocalizedText(
            value,
            style: TextStyle(
              color: AppColors.textOf(context),
              fontSize: 16,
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

class _BestDayCard extends StatelessWidget {
  const _BestDayCard({
    required this.summary,
    required this.heightCm,
    required this.distanceUnit,
  });
  final ReportSummary summary;
  final double heightCm;
  final DistanceUnit distanceUnit;
  @override
  Widget build(BuildContext context) {
    final best = summary.bestDay;
    return _ReportCard(
      title: 'Your Best Day',
      child: best == null
          ? const _EmptyInline(message: 'No recorded day in this period.')
          : Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.secondaryOf(context),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.emoji_events_rounded,
                    color: AppColors.primaryOf(context),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LocalizedText(
                        _dateLabel(best.date),
                        style: TextStyle(
                          color: AppColors.textOf(context),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      LocalizedText(
                        '${_number(best.steps)} steps · '
                        '${_distanceLabel(best.steps * (heightCm * .415 / 100) / 1000, distanceUnit)}',
                        style: TextStyle(
                          color: AppColors.secondaryTextOf(context),
                          fontSize: 12,
                        ),
                      ),
                      LocalizedText(
                        best.completed ? 'Goal completed' : 'Goal in progress',
                        style: TextStyle(
                          color: AppColors.primaryOf(context),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _HistorySection extends StatelessWidget {
  const _HistorySection({
    required this.summary,
    required this.heightCm,
    required this.distanceUnit,
    required this.onDate,
  });
  final ReportSummary summary;
  final double heightCm;
  final DistanceUnit distanceUnit;
  final ValueChanged<ActivityRecord> onDate;
  @override
  Widget build(BuildContext context) {
    return _ReportCard(
      title: 'Daily Activity History',
      child: summary.records.isEmpty
          ? const _EmptyInline(
              message: 'No historical activity recorded for this period.',
            )
          : Column(
              children: summary.records.reversed.map((record) {
                final distance = record.steps * (heightCm * .415 / 100) / 1000;
                final progress = record.goal <= 0
                    ? 0
                    : (record.steps / record.goal * 100).round();
                return InkWell(
                  onTap: () => onDate(record),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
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
                            record.completed
                                ? Icons.check_rounded
                                : Icons.directions_walk_rounded,
                            color: AppColors.primaryOf(context),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              LocalizedText(
                                _dateLabel(record.date),
                                style: TextStyle(
                                  color: AppColors.textOf(context),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              LocalizedText(
                                '${_number(record.steps)} steps · '
                                '${_distanceLabel(distance, distanceUnit)}',
                                style: TextStyle(
                                  color: AppColors.secondaryTextOf(context),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            LocalizedText(
                              '$progress%',
                              style: TextStyle(
                                color: AppColors.primaryOf(context),
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            LocalizedText(
                              record.completed ? 'Completed' : 'In progress',
                              style: TextStyle(
                                color: AppColors.secondaryTextOf(context),
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
    );
  }
}

class _AchievementSummaryCard extends StatelessWidget {
  const _AchievementSummaryCard({
    super.key,
    required this.unlocked,
    required this.available,
    required this.onTap,
  });
  final int unlocked;
  final int available;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final percent = available == 0 ? 0.0 : unlocked / available;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: _ReportCard(
        title: 'Achievements',
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.secondaryOf(context),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.emoji_events_rounded,
                    color: AppColors.primaryOf(context),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LocalizedText(
                        '$unlocked / $available Achievements Unlocked',
                        style: TextStyle(
                          color: AppColors.textOf(context),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      LocalizedText(
                        '${(percent * 100).round()}% overall progress',
                        style: TextStyle(
                          color: AppColors.secondaryTextOf(context),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_rounded,
                  color: AppColors.primaryOf(context),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: percent,
                minHeight: 8,
                backgroundColor: AppColors.secondaryOf(context),
                valueColor: AlwaysStoppedAnimation(
                  AppColors.primaryOf(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StreakSummaryCard extends StatelessWidget {
  const _StreakSummaryCard({
    required this.streak,
    required this.records,
    required this.onTap,
  });

  final StreakModel streak;
  final List<ActivityRecord> records;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final today = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    );
    final recordMap = {
      for (final record in records)
        DateTime(record.date.year, record.date.month, record.date.day): record,
    };
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: _ReportCard(
        title: 'Walking Streaks',
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.secondaryOf(context),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.local_fire_department_rounded,
                    color: AppColors.primaryOf(context),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LocalizedText(
                        'Current Streak: ${streak.currentStreak} Days',
                        style: TextStyle(
                          color: AppColors.textOf(context),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      LocalizedText(
                        'Longest Streak: ${streak.longestStreak} Days',
                        style: TextStyle(
                          color: AppColors.secondaryTextOf(context),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_rounded,
                  color: AppColors.primaryOf(context),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(7, (index) {
                final date = today.subtract(Duration(days: 6 - index));
                final completed = recordMap[date]?.completed ?? false;
                return Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: completed
                        ? AppColors.primaryOf(context)
                        : AppColors.secondaryOf(context),
                    shape: BoxShape.circle,
                  ),
                  child: LocalizedText(
                    const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][date.weekday - 1],
                    style: TextStyle(
                      color: completed
                          ? Colors.white
                          : AppColors.secondaryTextOf(context),
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExportCard extends StatelessWidget {
  const _ExportCard({required this.exporting, required this.onTap});
  final bool exporting;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: exporting ? null : onTap,
      borderRadius: BorderRadius.circular(22),
      child: _ReportCard(
        title: 'Export Report',
        child: Row(
          children: [
            Icon(
              Icons.picture_as_pdf_rounded,
              color: AppColors.primaryOf(context),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: LocalizedText(
                'Create a PDF report and share it',
                style: TextStyle(color: AppColors.secondaryTextOf(context)),
              ),
            ),
            if (exporting)
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              Icon(
                Icons.arrow_forward_rounded,
                color: AppColors.primaryOf(context),
              ),
          ],
        ),
      ),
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

class _HistoryDetailSheet extends StatelessWidget {
  const _HistoryDetailSheet({
    required this.record,
    required this.heightCm,
    required this.weightKg,
    required this.distanceUnit,
  });
  final ActivityRecord record;
  final double heightCm;
  final double weightKg;
  final DistanceUnit distanceUnit;
  @override
  Widget build(BuildContext context) {
    final distance = record.steps * (heightCm * .415 / 100) / 1000;
    final calories = ActivityCalculations.estimatedCalories(
      steps: record.steps,
      weightKg: weightKg,
      activeMinutes: record.activeMinutes,
    );
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LocalizedText(
              _dateLabel(record.date),
              style: TextStyle(
                color: AppColors.textOf(context),
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 18),
            _DetailRow(label: 'Steps', value: _number(record.steps)),
            _DetailRow(
              label: 'Goal progress',
              value: '${(record.steps / record.goal * 100).round()}%',
            ),
            _DetailRow(
              label: 'Distance',
              value: _distanceLabel(distance, distanceUnit),
            ),
            _DetailRow(label: 'Estimated calories', value: '$calories kcal'),
            _DetailRow(
              label: 'Active time',
              value: _duration(record.activeMinutes),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          LocalizedText(
            label,
            style: TextStyle(color: AppColors.secondaryTextOf(context)),
          ),
          LocalizedText(
            value,
            style: TextStyle(
              color: AppColors.textOf(context),
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _ExportSheet extends StatelessWidget {
  const _ExportSheet({
    required this.exporting,
    required this.onExport,
    required this.onCsv,
  });

  final bool exporting;
  final ValueChanged<ReportPeriod> onExport;
  final VoidCallback onCsv;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.secondaryOf(context),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 18),
            LocalizedText(
              'Export report',
              style: TextStyle(
                color: AppColors.textOf(context),
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            ...ReportPeriod.values.map(
              (period) => ListTile(
                onTap: exporting ? null : () => onExport(period),
                leading: Icon(
                  Icons.picture_as_pdf_rounded,
                  color: AppColors.primaryOf(context),
                ),
                title: LocalizedText(
                  'Export ${period.name[0].toUpperCase()}${period.name.substring(1)} Report',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                trailing: Icon(
                  Icons.ios_share_rounded,
                  color: AppColors.primaryOf(context),
                ),
              ),
            ),
            ListTile(
              onTap: exporting ? null : onCsv,
              leading: Icon(
                Icons.table_view_rounded,
                color: AppColors.primaryOf(context),
              ),
              title: LocalizedText(
                'Export CSV',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              trailing: Icon(
                Icons.ios_share_rounded,
                color: AppColors.primaryOf(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyInline extends StatelessWidget {
  const _EmptyInline({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.secondaryOf(context),
        borderRadius: BorderRadius.circular(16),
      ),
      child: LocalizedText(
        message,
        textAlign: TextAlign.center,
        style: TextStyle(color: AppColors.secondaryTextOf(context)),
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
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              color: AppColors.primaryOf(context),
              size: 42,
            ),
            const SizedBox(height: 14),
            LocalizedText(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.secondaryTextOf(context)),
            ),
            const SizedBox(height: 18),
            ElevatedButton(onPressed: onRetry, child: LocalizedText('Retry')),
          ],
        ),
      ),
    );
  }
}

String _number(int value) => value.toString().replaceAllMapped(
  RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
  (match) => '${match[1]},',
);
String _dateLabel(DateTime date) {
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${days[date.weekday - 1]}, ${months[date.month - 1]} ${date.day}, ${date.year}';
}

String _duration(int minutes) {
  final hours = minutes ~/ 60;
  final remaining = minutes % 60;
  return hours > 0 ? '${hours}h ${remaining}m' : '${remaining}m';
}

String _distanceLabel(double kilometers, DistanceUnit unit) {
  if (unit == DistanceUnit.miles) {
    return '${(kilometers * 0.621371).toStringAsFixed(2)} mi';
  }
  return '${kilometers.toStringAsFixed(2)} km';
}
