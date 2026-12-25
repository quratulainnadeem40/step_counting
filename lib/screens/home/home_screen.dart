import 'dart:async';

import 'package:flutter/material.dart';
import 'package:step_counting/l10n/app_strings.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:step_counting/services/preferences_service.dart';
import 'package:step_counting/services/notification_service.dart';
import 'package:step_counting/services/goal_completion_service.dart';
import 'package:step_counting/services/activity_repository.dart';
import 'package:step_counting/services/activity_analytics.dart';
import 'package:step_counting/services/session_repository.dart';
import 'package:step_counting/services/step_tracking_service.dart';
import 'package:step_counting/services/settings_store.dart';
import 'package:step_counting/services/activity_calculations.dart';
import 'package:step_counting/services/measurement_formatters.dart';
import 'package:step_counting/models/activity_record.dart';
import 'package:step_counting/models/achievement_model.dart';
import 'package:step_counting/models/walking_session.dart';
import 'package:step_counting/screens/home/home_enhancement_widgets.dart';
import 'package:step_counting/screens/settings/settings_detail_screens.dart';
import 'package:step_counting/theme/app_colors.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.firstName,
    required this.gender,
    required this.heightCm,
    this.weightKg = 70,
    required this.initialGoal,
    required this.waterGoal,
    required this.distanceUnit,
    required this.waterUnit,
    required this.onOpenReports,
    required this.homeKey,
    required this.stepCounterKey,
    required this.dailyGoalKey,
    required this.waterKey,
    required this.streakKey,
    required this.scrollController,
  });
  final String firstName;
  final String gender;
  final double heightCm;
  final double weightKg;
  final int initialGoal;
  final int waterGoal;
  final DistanceUnit distanceUnit;
  final WaterUnit waterUnit;
  final VoidCallback onOpenReports;
  final GlobalKey homeKey;
  final GlobalKey stepCounterKey;
  final GlobalKey dailyGoalKey;
  final GlobalKey waterKey;
  final GlobalKey streakKey;
  final ScrollController scrollController;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final _preferences = PreferencesService();
  final _tracking = StepTrackingService();
  final _activityRepository = ActivityRepository();
  final _sessionRepository = SessionRepository();
  final _analytics = ActivityAnalytics();
  final _goalCompletionService = GoalCompletionService();
  StreamSubscription<StepTrackingState>? _trackingSubscription;
  Timer? _sessionTimer;
  int _steps = 0;
  int _goal = 8000;
  int _waterGoal = 2000;
  List<int> _waterEntries = [];
  StepTrackingStatus _trackingStatus = StepTrackingStatus.initializing;
  String? _trackingMessage;
  bool _stepCompletionInProgress = false;
  bool _waterCompletionInProgress = false;
  List<ActivityRecord> _records = [];
  WalkingSessionPhase _sessionPhase = WalkingSessionPhase.idle;
  int _sessionSteps = 0;
  int _sessionElapsedSeconds = 0;
  int _sessionBaseline = 0;
  int _pausedSessionSteps = 0;
  DateTime? _sessionStartedAt;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _goal = widget.initialGoal;
    _initialize();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refreshWaterForToday());
      unawaited(_tracking.start());
    }
  }

  Future<void> _initialize() async {
    final goal = await _preferences.getDailyGoal(widget.initialGoal);
    final water = await _preferences.getWaterEntries();
    await _refreshActivityData();
    if (!mounted) return;
    setState(() {
      _goal = goal;
      _waterGoal = widget.waterGoal;
      _waterEntries = water;
    });
    _trackingSubscription = _tracking.stream.listen(_onTrackingState);
    final waterCompletion = _handleWaterCompletion();
    await _tracking.start();
    await waterCompletion;
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialGoal != widget.initialGoal) {
      setState(() {
        _goal = widget.initialGoal;
      });
      _handleGoalCompletion();
    }
    if (oldWidget.waterGoal != widget.waterGoal) {
      setState(() => _waterGoal = widget.waterGoal);
      _handleWaterCompletion();
    }
  }

  void _onTrackingState(StepTrackingState state) {
    if (!mounted) return;
    setState(() {
      _steps = state.steps;
      _trackingStatus = state.status;
      _trackingMessage = state.message;
    });
    if (state.status == StepTrackingStatus.connected) {
      _handleGoalCompletion();
      _refreshActivityData();
      if (_sessionPhase == WalkingSessionPhase.running) {
        setState(
          () => _sessionSteps = (_steps - _sessionBaseline).clamp(0, 999999),
        );
      }
    }
  }

  Future<void> _refreshActivityData() async {
    final records = await _activityRepository.getRecords();
    if (!mounted) return;
    setState(() => _records = records);
  }

  Future<void> _handleGoalCompletion() async {
    if (_steps < _goal || _stepCompletionInProgress) return;
    _stepCompletionInProgress = true;
    try {
      final completion = await _goalCompletionService.recordIfReached(
        kind: GoalCompletionKind.steps,
        goal: _goal,
        progress: _steps,
      );
      if (completion == null || !mounted) return;
      await _preferences.saveAchievement(_steps, _goal);
      await NotificationService.instance.showGoalCompleted(_steps);
      await _showGoalCompletion(
        kind: GoalCompletionKind.steps,
        goal: _goal,
        progress: _steps,
      );
    } finally {
      _stepCompletionInProgress = false;
    }
  }

  Future<void> _handleWaterCompletion() async {
    if (_waterIntake < _waterGoal || _waterCompletionInProgress) return;
    _waterCompletionInProgress = true;
    try {
      final completion = await _goalCompletionService.recordIfReached(
        kind: GoalCompletionKind.water,
        goal: _waterGoal,
        progress: _waterIntake,
      );
      if (completion == null || !mounted) return;
      await _showGoalCompletion(
        kind: GoalCompletionKind.water,
        goal: _waterGoal,
        progress: _waterIntake,
      );
    } finally {
      _waterCompletionInProgress = false;
    }
  }

  Future<void> _showGoalCompletion({
    required GoalCompletionKind kind,
    required int goal,
    required int progress,
  }) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) => GoalCompletionDialog(
        kind: kind,
        goal: goal,
        progress: progress,
        waterUnit: widget.waterUnit,
        onReview: () {
          if (kind == GoalCompletionKind.steps) {
            _openGoalSettings();
          } else {
            _openWaterSettings();
          }
        },
      ),
    );
  }

  void _openWaterSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            WaterPreferencesPage(initial: SettingsStore.instance.value),
      ),
    );
  }

  Future<void> _saveGoal(int goal) async {
    await SettingsStore.instance.update(
      SettingsStore.instance.value.copyWith(dailyGoal: goal),
    );
    if (!mounted) return;
    setState(() => _goal = goal);
    await _handleGoalCompletion();
  }

  Future<void> _addWater(int amount) async {
    await _preferences.addWater(amount);
    final entries = await _preferences.getWaterEntries();
    if (!mounted) return;
    setState(() => _waterEntries = entries);
    await _handleWaterCompletion();
  }

  Future<void> _removeWater() async {
    await _preferences.removeLastWater();
    final entries = await _preferences.getWaterEntries();
    if (!mounted) return;
    setState(() => _waterEntries = entries);
  }

  Future<void> _refreshWaterForToday() async {
    final entries = await _preferences.getWaterEntries();
    if (!mounted) return;
    setState(() => _waterEntries = entries);
    await _handleWaterCompletion();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_trackingSubscription?.cancel());
    unawaited(_tracking.dispose());
    _sessionTimer?.cancel();
    super.dispose();
  }

  double get _progress => (_steps / _goal).clamp(0.0, 1.0);
  int get _remaining => (_goal - _steps).clamp(0, _goal);
  int get _waterIntake => _waterEntries.fold(0, (sum, item) => sum + item);
  double get _distanceKm =>
      ActivityCalculations.distanceKm(steps: _steps, heightCm: widget.heightCm);
  int get _calories => ActivityCalculations.estimatedCalories(
    steps: _steps,
    weightKg: widget.weightKg,
  );
  int get _activeMinutes => ActivityCalculations.activeMinutesForSteps(_steps);

  ActivityRecord? get _todayRecord {
    final today = DateTime.now();
    for (final record in _records) {
      if (record.date.year == today.year &&
          record.date.month == today.month &&
          record.date.day == today.day) {
        return record;
      }
    }
    return null;
  }

  int get _streak => _analytics.streaks(_records).$1;

  ActivityRecord? get _personalBest => _analytics.personalBest(_records);

  List<ActivityRecord> get _lastSeven => _analytics.lastSevenDays(_records);

  Map<int, int> get _hourlySteps => _todayRecord?.hourlySteps ?? {};
  String get _dateLabel {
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
    final now = DateTime.now();
    return '${months[now.month - 1]} ${now.day}, ${now.year}';
  }

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  void _startSession() {
    _sessionTimer?.cancel();
    setState(() {
      _sessionPhase = WalkingSessionPhase.running;
      _sessionBaseline = _steps;
      _sessionSteps = 0;
      _sessionElapsedSeconds = 0;
      _pausedSessionSteps = 0;
      _sessionStartedAt = DateTime.now();
    });
    _sessionTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _sessionElapsedSeconds++);
    });
  }

  void _pauseSession() {
    _sessionTimer?.cancel();
    setState(() {
      _pausedSessionSteps = _sessionSteps;
      _sessionPhase = WalkingSessionPhase.paused;
    });
  }

  void _resumeSession() {
    _sessionTimer?.cancel();
    setState(() {
      _sessionBaseline = _steps - _pausedSessionSteps;
      _sessionPhase = WalkingSessionPhase.running;
    });
    _sessionTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _sessionElapsedSeconds++);
    });
  }

  Future<void> _finishSession() async {
    _sessionTimer?.cancel();
    final startedAt = _sessionStartedAt;
    final finishedAt = DateTime.now();
    final steps = _sessionPhase == WalkingSessionPhase.paused
        ? _pausedSessionSteps
        : _sessionSteps;
    if (startedAt != null && (steps > 0 || _sessionElapsedSeconds > 0)) {
      await _sessionRepository.saveSession(
        WalkingSession(
          id: '${startedAt.microsecondsSinceEpoch}',
          startedAt: startedAt,
          finishedAt: finishedAt,
          steps: steps,
          activeMinutes: (_sessionElapsedSeconds / 60).floor(),
        ),
      );
    }
    await _refreshActivityData();
    if (!mounted) return;
    setState(() {
      _sessionPhase = WalkingSessionPhase.idle;
      _sessionSteps = 0;
      _sessionElapsedSeconds = 0;
      _sessionStartedAt = null;
      _pausedSessionSteps = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundOf(context),
      body: SafeArea(
        child: CustomScrollView(
          controller: widget.scrollController,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              sliver: SliverToBoxAdapter(
                child: _Header(
                  key: widget.homeKey,
                  greeting: _greeting,
                  firstName: widget.firstName,
                  dateLabel: _dateLabel,
                  onNotifications: _openNotifications,
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              sliver: SliverToBoxAdapter(
                child: _StepCounterCard(
                  key: widget.stepCounterKey,
                  gender: widget.gender,
                  steps: _steps,
                  goal: _goal,
                  progress: _progress,
                  remaining: _remaining,
                  status: _trackingStatus,
                  message: _trackingMessage,
                  onRetry: _tracking.start,
                  onOpenSettings: openAppSettings,
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              sliver: SliverToBoxAdapter(
                child: StreakRecordCard(
                  key: widget.streakKey,
                  streak: _streak,
                  personalBest: _personalBest,
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              sliver: SliverToBoxAdapter(
                child: WalkingSessionCard(
                  phase: _sessionPhase,
                  steps: _sessionSteps,
                  elapsedSeconds: _sessionElapsedSeconds,
                  onStart: _startSession,
                  onPause: _pauseSession,
                  onResume: _resumeSession,
                  onFinish: _finishSession,
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              sliver: SliverToBoxAdapter(
                child: HourlySummaryCard(hourlySteps: _hourlySteps),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              sliver: SliverToBoxAdapter(
                child: SevenDayChartCard(records: _lastSeven),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              sliver: SliverToBoxAdapter(
                child: DailyMotivationCard(progress: _progress),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              sliver: SliverToBoxAdapter(
                child: _ActivityStats(
                  distanceKm: _distanceKm,
                  calories: _calories,
                  activeMinutes: _activeMinutes,
                  distanceUnit: widget.distanceUnit,
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              sliver: SliverToBoxAdapter(
                child: _DailyGoalCard(
                  key: widget.dailyGoalKey,
                  goal: _goal,
                  steps: _steps,
                  progress: _progress,
                  onEdit: _openGoalSettings,
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              sliver: SliverToBoxAdapter(
                child: _WaterCard(
                  key: widget.waterKey,
                  intake: _waterIntake,
                  goal: _waterGoal,
                  unit: widget.waterUnit,
                  entries: _waterEntries,
                  onAdd: _openWaterSheet,
                  onRemove: _removeWater,
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              sliver: SliverToBoxAdapter(
                child: _TodayActivity(
                  steps: _steps,
                  distanceKm: _distanceKm,
                  activeMinutes: _activeMinutes,
                  goal: _goal,
                  distanceUnit: widget.distanceUnit,
                  onOpenReports: widget.onOpenReports,
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              sliver: SliverToBoxAdapter(
                child: ActivityGridCard(records: _records),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 96),
              sliver: const SliverToBoxAdapter(child: _MotivationCard()),
            ),
          ],
        ),
      ),
    );
  }

  void _openNotifications() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const NotificationsPage()));
  }

  void _openGoalSettings() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => GoalSelectionSheet(
        selectedGoal: _goal,
        onSelected: (goal) {
          Navigator.pop(context);
          _saveGoal(goal);
        },
        onCustom: _showCustomGoal,
      ),
    );
  }

  Future<void> _showCustomGoal() async {
    final controller = TextEditingController();
    final result = await showDialog<int>(
      context: context,
      builder: (_) => AlertDialog(
        title: LocalizedText('Custom daily goal'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            hintText: 'e.g. 7500',
            suffixText: 'steps',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: LocalizedText('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final value = int.tryParse(controller.text.trim());
              Navigator.pop(context, value);
            },
            child: LocalizedText('Save'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (result != null && result > 0) {
      Navigator.pop(context);
      await _saveGoal(result);
    }
  }

  void _openWaterSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => WaterSelectionSheet(
        onAmount: (amount) {
          Navigator.pop(context);
          _addWater(amount);
        },
        onCustom: _showCustomWater,
      ),
    );
  }

  Future<void> _showCustomWater() async {
    final controller = TextEditingController();
    final result = await showDialog<int>(
      context: context,
      builder: (_) => AlertDialog(
        title: LocalizedText('Custom water amount'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            hintText: 'e.g. 350',
            suffixText: 'ml',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: LocalizedText('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final value = int.tryParse(controller.text.trim());
              Navigator.pop(context, value);
            },
            child: LocalizedText('Add'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (result != null && result > 0) {
      Navigator.pop(context);
      await _addWater(result);
    }
  }
}

class _Header extends StatelessWidget {
  const _Header({
    super.key,
    required this.greeting,
    required this.firstName,
    required this.dateLabel,
    required this.onNotifications,
  });
  final String greeting;
  final String firstName;
  final String dateLabel;
  final VoidCallback onNotifications;
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                greeting,
                style: TextStyle(
                  color: AppColors.secondaryTextOf(context),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                firstName,
                style: TextStyle(
                  color: AppColors.textOf(context),
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                dateLabel,
                style: TextStyle(
                  color: AppColors.secondaryTextOf(context),
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: onNotifications,
          icon: const Icon(Icons.notifications_none_rounded),
          color: AppColors.textOf(context),
          tooltip: 'Notifications',
        ),
      ],
    );
  }
}

class GoalCompletionDialog extends StatelessWidget {
  const GoalCompletionDialog({
    super.key,
    required this.kind,
    required this.goal,
    required this.progress,
    required this.waterUnit,
    required this.onReview,
  });

  final GoalCompletionKind kind;
  final int goal;
  final int progress;
  final WaterUnit waterUnit;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    final isSteps = kind == GoalCompletionKind.steps;
    final title = isSteps ? 'Step Goal Completed!' : 'Water Goal Completed!';
    final message = isSteps
        ? 'Every step counts. Ready to set your next goal?'
        : 'Great progress. Would you like to review your next daily water goal?';
    final goalLabel = isSteps
        ? '${_formatNumber(goal)} steps'
        : _waterLabel(goal, waterUnit);
    final progressLabel = isSteps
        ? '${_formatNumber(progress)} steps'
        : _waterLabel(progress, waterUnit);
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: TweenAnimationBuilder<double>(
        duration: const Duration(milliseconds: 420),
        tween: Tween(begin: .92, end: 1),
        curve: Curves.easeOutBack,
        builder: (context, scale, child) {
          return Transform.scale(scale: scale, child: child);
        },
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.cardOf(context),
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryOf(context).withValues(alpha: .28),
                blurRadius: 32,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 74,
                height: 74,
                decoration: BoxDecoration(
                  color: AppColors.secondaryOf(context),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isSteps
                      ? Icons.emoji_events_rounded
                      : Icons.water_drop_rounded,
                  color: AppColors.primaryOf(context),
                  size: 38,
                ),
              ),
              const SizedBox(height: 18),
              LocalizedText(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textOf(context),
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              LocalizedText(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.secondaryTextOf(context),
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.secondaryOf(context),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _CompletionMetric(label: 'Goal', value: goalLabel),
                    ),
                    Container(
                      width: 1,
                      height: 34,
                      color: AppColors.secondaryTextOf(context)
                          .withValues(alpha: .25),
                    ),
                    Expanded(
                      child: _CompletionMetric(
                        label: 'Completed',
                        value: progressLabel,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    onReview();
                  },
                  child: LocalizedText(
                    isSteps ? 'Review Next Goal' : 'Review Water Goal',
                  ),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: LocalizedText('Not now'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompletionMetric extends StatelessWidget {
  const _CompletionMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          textAlign: TextAlign.center,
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
    );
  }
}

class _StepCounterCard extends StatelessWidget {
  const _StepCounterCard({
    super.key,
    required this.gender,
    required this.steps,
    required this.goal,
    required this.progress,
    required this.remaining,
    required this.status,
    required this.message,
    required this.onRetry,
    required this.onOpenSettings,
  });
  final String gender;
  final int steps;
  final int goal;
  final double progress;
  final int remaining;
  final StepTrackingStatus status;
  final String? message;
  final Future<void> Function() onRetry;
  final Future<bool> Function() onOpenSettings;
  @override
  Widget build(BuildContext context) {
    final isReady =
        status == StepTrackingStatus.connected ||
        status == StepTrackingStatus.initializing;
    final isLoading = status == StepTrackingStatus.initializing;
    const cardColor = Color(0xFF003D35);
    const cardAccent = Color(0xFF19D3A2);
    const cardText = Color(0xFFF4FFFC);
    const cardSecondaryText = Color(0xFFA7CCC4);
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF00483E), cardColor],
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: cardColor.withValues(alpha: 0.28),
            blurRadius: 28,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          if (isReady)
            SizedBox(
              width: double.infinity,
              height: 302,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned(
                    top: 0,
                    child: CustomPaint(
                      size: const Size(230, 178),
                      painter: _WalkingCardBackdropPainter(
                        glowColor: cardAccent,
                      ),
                    ),
                  ),
                  Positioned(
                    top: 0,
                    child: SizedBox(
                      width: 230,
                      height: 178,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(28),
                        child: gender == 'Female'
                            ? CustomPaint(
                                size: const Size(230, 178),
                                painter: _FemaleWalkingPainter(
                                  accentColor: cardAccent,
                                ),
                              )
                            : Transform.scale(
                                scale: 1.65,
                                child: Image.asset(
                                  'assets/images/walking_person.png',
                                  fit: BoxFit.contain,
                                  alignment: Alignment.center,
                                  filterQuality: FilterQuality.high,
                                  errorBuilder: (context, error, stackTrace) {
                                    return ColoredBox(
                                      color: AppColors.secondaryOf(context),
                                      child: Center(
                                        child: Icon(
                                          Icons.directions_walk_rounded,
                                          color: AppColors.primaryOf(context),
                                          size: 56,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 178,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          steps.toString().replaceAllMapped(
                            RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
                            (match) => '${match[1]},',
                          ),
                          style: const TextStyle(
                            color: cardText,
                            fontSize: 62,
                            height: 1,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -2,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          isLoading
                              ? 'INITIALIZING SENSOR...'
                              : 'TODAY\'S STEPS',
                          style: const TextStyle(
                            color: cardSecondaryText,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else
            SizedBox(
              height: 302,
              child: _SensorStatus(
                status: status,
                message: message,
                onRetry: onRetry,
                onOpenSettings: onOpenSettings,
                foreground: cardText,
                secondaryForeground: cardSecondaryText,
              ),
            ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _CounterMetric(
                  label: 'Daily Goal',
                  foreground: cardText,
                  secondaryForeground: cardSecondaryText,
                  value: goal.toString().replaceAllMapped(
                    RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
                    (match) => '${match[1]},',
                  ),
                ),
              ),
              Container(
                width: 1,
                height: 38,
                margin: const EdgeInsets.symmetric(horizontal: 10),
                color: cardSecondaryText.withValues(alpha: 0.25),
              ),
              Expanded(
                child: _CounterMetric(
                  label: 'Completed',
                  foreground: cardText,
                  secondaryForeground: cardSecondaryText,
                  value: '${(progress * 100).round()}%',
                ),
              ),
              Container(
                width: 1,
                height: 38,
                margin: const EdgeInsets.symmetric(horizontal: 10),
                color: cardSecondaryText.withValues(alpha: 0.25),
              ),
              Expanded(
                child: _CounterMetric(
                  label: 'Remaining',
                  foreground: cardText,
                  secondaryForeground: cardSecondaryText,
                  value: remaining.toString().replaceAllMapped(
                    RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
                    (match) => '${match[1]},',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FemaleWalkingPainter extends CustomPainter {
  const _FemaleWalkingPainter({required this.accentColor});

  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 230;
    canvas
      ..save()
      ..scale(scale);

    final skin = const Color(0xFFD7A27D);
    final hair = const Color(0xFF25343A);
    final pants = const Color(0xFF20383E);
    final shirtHighlight = Color.lerp(accentColor, Colors.white, 0.25)!;
    final shirtShadow = Color.lerp(accentColor, const Color(0xFF006B5C), 0.48)!;

    void drawLimb(
      List<Offset> points,
      Color color,
      double width, {
      Color? highlight,
    }) {
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (var i = 1; i < points.length; i++) {
        path.lineTo(points[i].dx, points[i].dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      if (highlight != null) {
        canvas.drawPath(
          path,
          Paint()
            ..color = highlight.withValues(alpha: 0.55)
            ..style = PaintingStyle.stroke
            ..strokeWidth = width * 0.22
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      }
    }

    final backLeg = Path()
      ..moveTo(109, 105)
      ..lineTo(124, 109)
      ..lineTo(105, 139)
      ..lineTo(82, 157)
      ..lineTo(73, 150)
      ..lineTo(91, 128)
      ..close();
    canvas.drawPath(backLeg, Paint()..color = pants);
    canvas.drawPath(
      backLeg,
      Paint()
        ..color = const Color(0xFF527078).withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    canvas.drawPath(
      Path()
        ..moveTo(114, 118)
        ..lineTo(102, 138)
        ..lineTo(82, 153),
      Paint()
        ..color = const Color(0xFF527078)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round,
    );
    drawLimb(
      const [Offset(120, 107), Offset(134, 133), Offset(151, 155)],
      pants,
      13,
      highlight: const Color(0xFF527078),
    );

    final backShoe = Path()
      ..moveTo(78, 148)
      ..lineTo(86, 154)
      ..lineTo(78, 163)
      ..quadraticBezierTo(69, 164, 64, 158)
      ..lineTo(72, 150)
      ..close();
    canvas.drawPath(backShoe, Paint()..color = const Color(0xFFF2F7F5));
    canvas.drawPath(
      backShoe,
      Paint()
        ..color = const Color(0xFFB7D2CC)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    final frontShoe = Path()
      ..moveTo(146, 151)
      ..lineTo(155, 153)
      ..quadraticBezierTo(169, 155, 172, 161)
      ..quadraticBezierTo(170, 166, 157, 165)
      ..lineTo(145, 162)
      ..lineTo(140, 157)
      ..close();
    canvas.drawPath(frontShoe, Paint()..color = const Color(0xFFF2F7F5));
    canvas.drawPath(
      frontShoe,
      Paint()
        ..color = const Color(0xFFB7D2CC)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    canvas.drawLine(
      const Offset(148, 159),
      const Offset(163, 161),
      Paint()
        ..color = accentColor
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );

    drawLimb(
      const [Offset(99, 54), Offset(88, 77), Offset(80, 99)],
      skin,
      8.5,
      highlight: const Color(0xFFF0BE9B),
    );
    drawLimb(
      const [Offset(128, 56), Offset(140, 75), Offset(153, 85)],
      skin,
      8.5,
      highlight: const Color(0xFFF0BE9B),
    );
    canvas.drawCircle(const Offset(79, 101), 4.5, Paint()..color = skin);
    canvas.drawCircle(const Offset(154, 87), 4.5, Paint()..color = skin);

    final torso = Path()
      ..moveTo(101, 48)
      ..quadraticBezierTo(113, 42, 128, 48)
      ..quadraticBezierTo(134, 53, 134, 65)
      ..lineTo(139, 99)
      ..quadraticBezierTo(119, 109, 97, 99)
      ..lineTo(96, 65)
      ..quadraticBezierTo(95, 55, 101, 48)
      ..close();
    canvas.drawPath(
      torso,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [shirtHighlight, accentColor, shirtShadow],
        ).createShader(const Rect.fromLTWH(94, 42, 48, 69)),
    );
    canvas.drawPath(
      Path()
        ..moveTo(101, 51)
        ..quadraticBezierTo(98, 72, 102, 96),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.7
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      const Offset(132, 58),
      const Offset(136, 89),
      Paint()
        ..color = shirtShadow.withValues(alpha: 0.75)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      const Offset(101, 99),
      const Offset(137, 99),
      Paint()
        ..color = shirtShadow
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawRect(
      const Rect.fromLTWH(109, 39, 12, 14),
      Paint()..color = skin,
    );
    canvas.drawOval(
      const Rect.fromLTWH(101, 13, 30, 34),
      Paint()..color = skin,
    );
    final profile = Path()
      ..moveTo(126, 28)
      ..lineTo(135, 32)
      ..lineTo(130, 36)
      ..lineTo(135, 39)
      ..lineTo(129, 42)
      ..quadraticBezierTo(125, 48, 117, 47)
      ..lineTo(111, 42)
      ..close();
    canvas.drawPath(profile, Paint()..color = skin);
    canvas.drawOval(
      const Rect.fromLTWH(125, 28, 4, 17),
      Paint()..color = const Color(0xFFC78966),
    );
    final hairShape = Path()
      ..moveTo(102, 34)
      ..quadraticBezierTo(98, 19, 109, 13)
      ..quadraticBezierTo(122, 6, 132, 18)
      ..quadraticBezierTo(138, 23, 134, 33)
      ..lineTo(128, 31)
      ..quadraticBezierTo(123, 23, 114, 25)
      ..quadraticBezierTo(107, 26, 105, 39)
      ..close();
    canvas.drawPath(hairShape, Paint()..color = hair);
    canvas.drawOval(const Rect.fromLTWH(95, 24, 15, 8), Paint()..color = hair);
    canvas.drawCircle(const Offset(134, 25), 6, Paint()..color = hair);
    canvas.drawCircle(
      const Offset(131, 34),
      1.1,
      Paint()..color = const Color(0xFF26343A),
    );
    canvas.drawLine(
      const Offset(135, 39),
      const Offset(132, 40),
      Paint()
        ..color = const Color(0xFF8A5845)
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FemaleWalkingPainter oldDelegate) =>
      oldDelegate.accentColor != accentColor;
}

class _WalkingCardBackdropPainter extends CustomPainter {
  const _WalkingCardBackdropPainter({required this.glowColor});

  final Color glowColor;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 230;
    canvas.scale(scale);

    final glow = Paint()
      ..color = glowColor.withValues(alpha: 0.15)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);
    canvas.drawOval(const Rect.fromLTWH(35, 43, 160, 116), glow);

    final arcPaint = Paint()
      ..color = glowColor.withValues(alpha: 0.78)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(const Offset(115, 87), 74, arcPaint);
    canvas.drawCircle(
      const Offset(115, 87),
      60,
      Paint()
        ..color = glowColor.withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    final floorGlow = Paint()
      ..color = glowColor.withValues(alpha: 0.55)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawOval(const Rect.fromLTWH(56, 150, 118, 18), floorGlow);
    canvas.drawOval(
      const Rect.fromLTWH(56, 151, 118, 14),
      Paint()
        ..color = glowColor.withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant _WalkingCardBackdropPainter oldDelegate) =>
      oldDelegate.glowColor != glowColor;
}

class _SensorStatus extends StatelessWidget {
  const _SensorStatus({
    required this.status,
    required this.message,
    required this.onRetry,
    required this.onOpenSettings,
    this.foreground,
    this.secondaryForeground,
  });
  final StepTrackingStatus status;
  final String? message;
  final Future<void> Function() onRetry;
  final Future<bool> Function() onOpenSettings;
  final Color? foreground;
  final Color? secondaryForeground;
  @override
  Widget build(BuildContext context) {
    if (status == StepTrackingStatus.initializing) {
      return CircularProgressIndicator(
        color: foreground ?? AppColors.primaryOf(context),
      );
    }
    final denied = status == StepTrackingStatus.permissionDenied;
    final permissionRequired = status == StepTrackingStatus.permissionRequired;
    final unavailable = status == StepTrackingStatus.sensorUnavailable;
    final title = denied
        ? 'Permission denied'
        : permissionRequired
        ? 'Permission required'
        : unavailable
        ? 'Sensor unavailable'
        : 'Sensor error';
    final action = denied
        ? 'Open settings'
        : permissionRequired
        ? 'Allow access'
        : 'Retry';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              denied ? Icons.lock_outline_rounded : Icons.sensors_off_rounded,
              color: AppColors.primaryOf(context),
              size: 34,
            ),
            const SizedBox(height: 10),
            LocalizedText(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: foreground ?? AppColors.textOf(context),
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            LocalizedText(
              message ?? 'Step tracking is not available right now.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color:
                    secondaryForeground ?? AppColors.secondaryTextOf(context),
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: denied ? onOpenSettings : onRetry,
              child: LocalizedText(action),
            ),
          ],
        ),
      ),
    );
  }
}

class _CounterMetric extends StatelessWidget {
  const _CounterMetric({
    required this.label,
    required this.value,
    this.foreground,
    this.secondaryForeground,
  });
  final String label;
  final String value;
  final Color? foreground;
  final Color? secondaryForeground;
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color: foreground ?? AppColors.textOf(context),
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: TextStyle(
            color: secondaryForeground ?? AppColors.secondaryTextOf(context),
            fontSize: 10,
          ),
        ),
      ],
    );
  }
}

class _ActivityStats extends StatelessWidget {
  const _ActivityStats({
    required this.distanceKm,
    required this.calories,
    required this.activeMinutes,
    required this.distanceUnit,
  });
  final double distanceKm;
  final int calories;
  final int activeMinutes;
  final DistanceUnit distanceUnit;
  @override
  Widget build(BuildContext context) {
    final hours = activeMinutes ~/ 60;
    final minutes = activeMinutes % 60;
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            icon: Icons.route_rounded,
            label: 'Distance',
            value: _distanceLabel(distanceKm, distanceUnit),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            icon: Icons.local_fire_department_rounded,
            label: 'Calories',
            value: '$calories kcal',
            estimate: true,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            icon: Icons.timer_outlined,
            label: 'Walking Time',
            value: hours > 0 ? '${hours}h ${minutes}m' : '${minutes}m',
          ),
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
    this.estimate = false,
  });
  final IconData icon;
  final String label;
  final String value;
  final bool estimate;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryOf(context).withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primaryOf(context), size: 22),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              color: AppColors.textOf(context),
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            estimate ? '$label · estimate' : label,
            style: TextStyle(
              color: AppColors.secondaryTextOf(context),
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyGoalCard extends StatelessWidget {
  const _DailyGoalCard({
    super.key,
    required this.goal,
    required this.steps,
    required this.progress,
    required this.onEdit,
  });
  final int goal;
  final int steps;
  final double progress;
  final VoidCallback onEdit;
  @override
  Widget build(BuildContext context) {
    return _DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: LocalizedText(
                  'Daily Goal',
                  style: TextStyle(
                    color: AppColors.textOf(context),
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              TextButton(onPressed: onEdit, child: LocalizedText('Edit Goal')),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              LocalizedText(
                '$steps / ${goal.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (match) => '${match[1]},')} steps',
                style: TextStyle(
                  color: AppColors.textOf(context),
                  fontWeight: FontWeight.w700,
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
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 600),
              tween: Tween(begin: 0, end: progress),
              builder: (_, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 10,
                backgroundColor: AppColors.secondaryOf(context),
                color: AppColors.primaryOf(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WaterCard extends StatelessWidget {
  const _WaterCard({
    super.key,
    required this.intake,
    required this.goal,
    required this.unit,
    required this.entries,
    required this.onAdd,
    required this.onRemove,
  });
  final int intake;
  final int goal;
  final WaterUnit unit;
  final List<int> entries;
  final VoidCallback onAdd;
  final VoidCallback onRemove;
  @override
  Widget build(BuildContext context) {
    final progress = (intake / goal).clamp(0.0, 1.0);
    return _DashboardCard(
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
                  Icons.water_drop_rounded,
                  color: AppColors.primaryOf(context),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LocalizedText(
                      'Water Intake',
                      style: TextStyle(
                        color: AppColors.textOf(context),
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    LocalizedText(
                      '${_waterLabel(intake, unit)} / ${_waterLabel(goal, unit)}',
                      style: TextStyle(
                        color: AppColors.secondaryTextOf(context),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: entries.isEmpty ? null : onRemove,
                tooltip: 'Remove last entry',
                icon: const Icon(Icons.undo_rounded),
                color: AppColors.secondaryTextOf(context),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 500),
              tween: Tween(begin: 0, end: progress),
              builder: (_, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 10,
                backgroundColor: AppColors.secondaryOf(context),
                color: AppColors.accent,
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded),
              label: LocalizedText('Add Water'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryOf(context),
                side: BorderSide(color: AppColors.secondaryOf(context)),
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TodayActivity extends StatelessWidget {
  const _TodayActivity({
    required this.steps,
    required this.distanceKm,
    required this.activeMinutes,
    required this.goal,
    required this.distanceUnit,
    required this.onOpenReports,
  });
  final int steps;
  final double distanceKm;
  final int activeMinutes;
  final int goal;
  final DistanceUnit distanceUnit;
  final VoidCallback onOpenReports;
  @override
  Widget build(BuildContext context) {
    final hours = activeMinutes ~/ 60;
    final minutes = activeMinutes % 60;
    return InkWell(
      onTap: onOpenReports,
      borderRadius: BorderRadius.circular(22),
      child: _DashboardCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: LocalizedText(
                    "Today's Activity",
                    style: TextStyle(
                      color: AppColors.textOf(context),
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Icon(
                  Icons.arrow_forward_rounded,
                  color: AppColors.primaryOf(context),
                  size: 20,
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _ActivityMetric(
                    icon: Icons.directions_walk_rounded,
                    label: 'Steps',
                    value: steps.toString(),
                  ),
                ),
                Expanded(
                  child: _ActivityMetric(
                    icon: Icons.route_rounded,
                    label: 'Distance',
                    value: _distanceLabel(distanceKm, distanceUnit),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _ActivityMetric(
                    icon: Icons.timer_outlined,
                    label: 'Duration',
                    value: hours > 0 ? '${hours}h ${minutes}m' : '${minutes}m',
                  ),
                ),
                Expanded(
                  child: _ActivityMetric(
                    icon: Icons.flag_rounded,
                    label: 'Goal',
                    value: steps >= goal ? 'Completed' : 'In progress',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityMetric extends StatelessWidget {
  const _ActivityMetric({
    required this.icon,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primaryOf(context), size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.textOf(context),
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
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
          ),
        ),
      ],
    );
  }
}

class _MotivationCard extends StatelessWidget {
  const _MotivationCard();
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.secondaryOf(context),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Icon(
            Icons.auto_awesome_rounded,
            color: AppColors.primaryOf(context),
            size: 30,
          ),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LocalizedText(
                  'Every Step Makes a Difference',
                  style: TextStyle(
                    color: AppColors.textOf(context),
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 4),
                LocalizedText(
                  'Keep moving. You are making progress.',
                  style: TextStyle(
                    color: AppColors.secondaryTextOf(context),
                    fontSize: 13,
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

class _DashboardCard extends StatelessWidget {
  const _DashboardCard({required this.child});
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
      child: child,
    );
  }
}

class GoalSelectionSheet extends StatelessWidget {
  const GoalSelectionSheet({
    super.key,
    required this.selectedGoal,
    required this.onSelected,
    required this.onCustom,
  });
  final int selectedGoal;
  final ValueChanged<int> onSelected;
  final VoidCallback onCustom;
  @override
  Widget build(BuildContext context) {
    final options = [3000, 5000, 8000, 10000];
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
              'Choose your daily goal',
              style: TextStyle(
                color: AppColors.textOf(context),
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 16),
            ...options.map(
              (goal) => ListTile(
                onTap: () => onSelected(goal),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                leading: Icon(
                  Icons.directions_walk_rounded,
                  color: AppColors.primaryOf(context),
                ),
                title: LocalizedText(
                  '${goal.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (match) => '${match[1]},')} Steps',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                trailing: selectedGoal == goal
                    ? Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.primaryOf(context),
                      )
                    : null,
              ),
            ),
            ListTile(
              onTap: onCustom,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              leading: Icon(
                Icons.tune_rounded,
                color: AppColors.primaryOf(context),
              ),
              title: LocalizedText(
                'Custom Goal',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class WaterSelectionSheet extends StatelessWidget {
  const WaterSelectionSheet({
    super.key,
    required this.onAmount,
    required this.onCustom,
  });
  final ValueChanged<int> onAmount;
  final VoidCallback onCustom;
  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.cardOf(context),
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.secondaryOf(context),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 18),
              Align(
                alignment: Alignment.centerLeft,
                child: LocalizedText(
                  'Add water',
                  style: TextStyle(
                    color: AppColors.textOf(context),
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              ...[150, 250, 500].map(
                (amount) => ListTile(
                  onTap: () => onAmount(amount),
                  leading: Icon(
                    Icons.water_drop_rounded,
                    color: AppColors.primaryOf(context),
                  ),
                  title: LocalizedText(
                    '$amount ml',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              ListTile(
                onTap: onCustom,
                leading: Icon(
                  Icons.tune_rounded,
                  color: AppColors.primaryOf(context),
                ),
                title: LocalizedText(
                  'Custom Amount',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({
    super.key,
    required this.firstName,
    required this.gender,
    required this.heightCm,
    required this.goal,
  });
  final String firstName;
  final String gender;
  final double heightCm;
  final int goal;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: LocalizedText('Profile'),
        backgroundColor: AppColors.backgroundOf(context),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          CircleAvatar(
            radius: 42,
            backgroundColor: AppColors.secondaryOf(context),
            child: Icon(
              gender == 'Female'
                  ? Icons.female_rounded
                  : gender == 'Male'
                  ? Icons.male_rounded
                  : Icons.person_rounded,
              color: AppColors.primaryOf(context),
              size: 42,
            ),
          ),
          const SizedBox(height: 18),
          Center(
            child: Text(
              firstName,
              style: TextStyle(
                color: AppColors.textOf(context),
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 28),
          _DetailTile(label: 'Gender', value: gender),
          _DetailTile(
            label: 'Height',
            value: MeasurementFormatters.heightFeetInches(heightCm),
          ),
          _DetailTile(label: 'Daily Goal', value: '$goal steps'),
        ],
      ),
    );
  }
}

class _DetailTile extends StatelessWidget {
  const _DetailTile({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: AppColors.secondaryTextOf(context)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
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

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});
  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  PermissionStatus _status = PermissionStatus.denied;
  @override
  void initState() {
    super.initState();
    Permission.notification.status.then((status) {
      if (mounted) setState(() => _status = status);
    });
  }

  Future<void> _request() async {
    final status = await Permission.notification.request();
    if (mounted) setState(() => _status = status);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: LocalizedText('Notifications'),
        backgroundColor: AppColors.backgroundOf(context),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: _DashboardCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.notifications_none_rounded,
                color: AppColors.primaryOf(context),
                size: 42,
              ),
              const SizedBox(height: 14),
              LocalizedText(
                'StepTrack reminders',
                style: TextStyle(
                  color: AppColors.textOf(context),
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _status.isGranted ? 'Notifications are enabled.' : 'Enable optional reminders to keep your walking habit going.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.secondaryTextOf(context)),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: _status.isGranted ? null : _request,
                child: Text(
                  _status.isGranted ? 'Enabled' : 'Enable Notifications',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class WidgetSelectionPage extends StatelessWidget {
  const WidgetSelectionPage({
    super.key,
    required this.steps,
    required this.goal,
    required this.waterIntake,
    required this.waterUnit,
  });
  final int steps;
  final int goal;
  final int waterIntake;
  final WaterUnit waterUnit;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: LocalizedText('Home Screen Widgets'),
        backgroundColor: AppColors.backgroundOf(context),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _WidgetPreview(
            title: 'Small Steps Widget',
            icon: Icons.directions_walk_rounded,
            value: '$steps steps',
            subtitle: 'Synced from today',
          ),
          const SizedBox(height: 14),
          _WidgetPreview(
            title: 'Medium Steps Widget',
            icon: Icons.donut_large_rounded,
            value: '${((steps / goal).clamp(0.0, 1.0) * 100).round()}%',
            subtitle: 'Daily goal progress',
          ),
          const SizedBox(height: 14),
          _WidgetPreview(
            title: 'Water Widget',
            icon: Icons.water_drop_rounded,
            value: _waterLabel(waterIntake, waterUnit),
            subtitle: 'Today\'s water intake',
          ),
        ],
      ),
    );
  }
}

class _WidgetPreview extends StatelessWidget {
  const _WidgetPreview({
    required this.title,
    required this.icon,
    required this.value,
    required this.subtitle,
  });
  final String title;
  final IconData icon;
  final String value;
  final String subtitle;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: AppColors.secondaryOf(context),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.primaryOf(context)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: AppColors.textOf(context),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: AppColors.secondaryTextOf(context),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: AppColors.primaryOf(context),
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

String _distanceLabel(double kilometers, DistanceUnit unit) {
  if (unit == DistanceUnit.miles) {
    return '${(kilometers * 0.621371).toStringAsFixed(2)} mi';
  }
  return '${kilometers.toStringAsFixed(2)} km';
}

String _formatNumber(int value) => value.toString().replaceAllMapped(
  RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
  (match) => '${match[1]},',
);

String _waterLabel(int milliliters, WaterUnit unit) {
  if (unit == WaterUnit.fluidOunces) {
    return '${(milliliters / 29.5735).toStringAsFixed(1)} fl oz';
  }
  return '$milliliters ml';
}
