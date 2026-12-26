import 'package:flutter/material.dart';
import 'package:step_counting/l10n/app_strings.dart';
import 'package:share_plus/share_plus.dart';
import 'package:step_counting/models/achievement_model.dart';
import 'package:step_counting/services/activity_repository.dart';
import 'package:step_counting/services/achievement_repository.dart';
import 'package:step_counting/services/achievement_calculations.dart';
import 'package:step_counting/services/preferences_service.dart';
import 'package:step_counting/services/session_repository.dart';
import 'package:step_counting/services/settings_store.dart';
import 'package:step_counting/services/weight_record_repository.dart';
import 'package:step_counting/theme/app_colors.dart';

class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key, required this.heightCm});

  final double heightCm;

  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  final _activityRepository = ActivityRepository();
  final _sessionRepository = SessionRepository();
  final _preferences = PreferencesService();
  final _weightRepository = WeightRecordRepository();
  List<AchievementModel> _achievements = [];
  List<GoalCompletionModel> _goalCompletions = [];
  bool _loading = true;
  String? _error;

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
      final records = await _activityRepository.getRecords();
      final sessions = await _sessionRepository.getSessions();
      final waterLogs = await _preferences.getWaterLogCounts();
      final weightRecords = await _weightRepository.getRecords();
      final goalCompletions = await AchievementRepository()
          .getGoalCompletions();
      final achievements = await AchievementCalculations.calculate(
        records: records,
        sessions: sessions,
        waterLogs: waterLogs,
        weightRecords: weightRecords,
        heightCm: widget.heightCm,
        currentWeightKg: SettingsStore.instance.value.weightKg,
      );
      if (!mounted) return;
      setState(() {
        _achievements = achievements;
        _goalCompletions = goalCompletions;
        _loading = false;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load achievements. ${error.toString()}';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final unlocked = _achievements.where((item) => item.isUnlocked).length;
    final total = _achievements.length;
    final percent = total == 0 ? 0.0 : unlocked / total;
    return Scaffold(
      backgroundColor: AppColors.backgroundOf(context),
      appBar: AppBar(
        backgroundColor: AppColors.backgroundOf(context),
        foregroundColor: AppColors.textOf(context),
        title: LocalizedText('Your Achievements'),
        elevation: 0,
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          LocalizedText(
                            'Celebrate every milestone in your fitness journey.',
                            style: TextStyle(
                              color: AppColors.secondaryTextOf(context),
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 18),
                          _AchievementSummary(
                            unlocked: unlocked,
                            total: total,
                            percent: percent,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_goalCompletions.isNotEmpty)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                      sliver: SliverToBoxAdapter(
                        child: _GoalCompletionSection(
                          completions: _goalCompletions,
                        ),
                      ),
                    ),
                  if (unlocked == 0)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                      sliver: SliverToBoxAdapter(
                        child: _EmptyAchievements(onStart: _load),
                      ),
                    ),
                  ...AchievementCategory.values.map((category) {
                    final items = _achievements
                        .where((item) => item.category == category)
                        .toList();
                    return SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                      sliver: SliverToBoxAdapter(
                        child: _CategorySection(
                          category: category,
                          items: items,
                          onTap: _openDetails,
                        ),
                      ),
                    );
                  }),
                  const SliverPadding(padding: EdgeInsets.only(bottom: 28)),
                ],
              ),
            ),
    );
  }

  Future<void> _openDetails(AchievementModel achievement) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AchievementDetails(achievement: achievement),
    );
  }
}

class _GoalCompletionSection extends StatelessWidget {
  const _GoalCompletionSection({required this.completions});

  final List<GoalCompletionModel> completions;

  @override
  Widget build(BuildContext context) {
    final sorted = [...completions]
      ..sort((a, b) => b.completedAt.compareTo(a.completedAt));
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
            'Goal Completions',
            style: TextStyle(
              color: AppColors.textOf(context),
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          LocalizedText(
            'Your persisted step and water goal progress.',
            style: TextStyle(
              color: AppColors.secondaryTextOf(context),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 14),
          ...sorted.map(
            (completion) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _GoalCompletionCard(completion: completion),
            ),
          ),
        ],
      ),
    );
  }
}

class _GoalCompletionCard extends StatelessWidget {
  const _GoalCompletionCard({required this.completion});

  final GoalCompletionModel completion;

  @override
  Widget build(BuildContext context) {
    final isSteps = completion.kind == GoalCompletionKind.steps;
    final unit = isSteps ? 'steps' : 'ml';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.secondaryOf(context),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.cardOf(context),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isSteps
                  ? Icons.directions_walk_rounded
                  : Icons.water_drop_rounded,
              color: AppColors.primaryOf(context),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LocalizedText(
                  isSteps ? 'Step Goal Completed' : 'Water Goal Completed',
                  style: TextStyle(
                    color: AppColors.textOf(context),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                LocalizedText(
                  '${_date(completion.date)} · '
                  '${_number(completion.progress)} / '
                  '${_number(completion.goal)} $unit',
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
  }

  String _date(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

String _number(int value) => value.toString().replaceAllMapped(
  RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
  (match) => '${match[1]},',
);

class _AchievementSummary extends StatelessWidget {
  const _AchievementSummary({
    required this.unlocked,
    required this.total,
    required this.percent,
  });

  final int unlocked;
  final int total;
  final double percent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primaryOf(context),
            AppColors.primaryOf(context).withValues(alpha: .82),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LocalizedText(
                  'Total Achievements Unlocked',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 8),
                LocalizedText(
                  '$unlocked of $total',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                LocalizedText(
                  '${(percent * 100).round()}% overall completion',
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 86,
            height: 86,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: percent,
                  strokeWidth: 8,
                  backgroundColor: Colors.white24,
                  valueColor: const AlwaysStoppedAnimation(Colors.white),
                ),
                LocalizedText(
                  '${(percent * 100).round()}%',
                  style: const TextStyle(
                    color: Colors.white,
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
}

class _CategorySection extends StatefulWidget {
  const _CategorySection({
    required this.category,
    required this.items,
    required this.onTap,
  });

  final AchievementCategory category;
  final List<AchievementModel> items;
  final ValueChanged<AchievementModel> onTap;

  @override
  State<_CategorySection> createState() => _CategorySectionState();
}

class _CategorySectionState extends State<_CategorySection> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final unlocked = widget.items.where((item) => item.isUnlocked).length;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
              child: Row(
                children: [
                  Expanded(
                    child: LocalizedText(
                      _categoryTitle(widget.category),
                      style: TextStyle(
                        color: AppColors.textOf(context),
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  LocalizedText(
                    '$unlocked/${widget.items.length}',
                    style: TextStyle(
                      color: AppColors.secondaryTextOf(context),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedRotation(
                    turns: _expanded ? .5 : 0,
                    duration: const Duration(milliseconds: 220),
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: AppColors.primaryOf(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            crossFadeState: _expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 220),
            firstChild: const SizedBox(width: double.infinity),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: .82,
                ),
                itemCount: widget.items.length,
                itemBuilder: (_, index) => _AchievementBadge(
                  achievement: widget.items[index],
                  onTap: () => widget.onTap(widget.items[index]),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AchievementBadge extends StatelessWidget {
  const _AchievementBadge({required this.achievement, required this.onTap});

  final AchievementModel achievement;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final unlocked = achievement.isUnlocked;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: unlocked
              ? AppColors.secondaryOf(context)
              : AppColors.backgroundOf(context),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: unlocked
                ? AppColors.primaryOf(context).withValues(alpha: .18)
                : AppColors.secondaryTextOf(context).withValues(alpha: .12),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: unlocked
                    ? AppColors.primaryOf(context)
                    : AppColors.secondaryTextOf(context).withValues(alpha: .16),
                shape: BoxShape.circle,
              ),
              child: Icon(
                _iconFor(achievement.icon),
                color: unlocked
                    ? Colors.white
                    : AppColors.secondaryTextOf(context),
                size: 21,
              ),
            ),
            const SizedBox(height: 10),
            LocalizedText(
              achievement.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.textOf(context),
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 4),
            LocalizedText(
              achievement.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.secondaryTextOf(context),
                fontSize: 10,
                height: 1.25,
              ),
            ),
            const Spacer(),
            LinearProgressIndicator(
              value: achievement.progressPercent,
              minHeight: 5,
              backgroundColor: AppColors.secondaryTextOf(context)
                  .withValues(alpha: .15),
              valueColor: AlwaysStoppedAnimation(
                unlocked
                    ? AppColors.primaryOf(context)
                    : AppColors.secondaryTextOf(context),
              ),
            ),
            const SizedBox(height: 5),
            LocalizedText(
              unlocked ? 'Unlocked' : 'In progress',
              style: TextStyle(
                color: unlocked
                    ? AppColors.primaryOf(context)
                    : AppColors.secondaryTextOf(context),
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AchievementDetails extends StatelessWidget {
  const _AchievementDetails({required this.achievement});

  final AchievementModel achievement;

  @override
  Widget build(BuildContext context) {
    final remaining = (achievement.targetProgress - achievement.currentProgress)
        .clamp(0, achievement.targetProgress);
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.only(top: 70),
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 26),
        decoration: BoxDecoration(
          color: AppColors.cardOf(context),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SingleChildScrollView(
          child: Column(
            children: [
              Container(
                width: 46,
                height: 5,
                decoration: BoxDecoration(
                  color: AppColors.secondaryTextOf(context)
                      .withValues(alpha: .25),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(height: 22),
              TweenAnimationBuilder<double>(
                duration: const Duration(milliseconds: 420),
                tween: Tween(begin: .78, end: 1),
                curve: Curves.easeOutBack,
                builder: (_, scale, child) =>
                    Transform.scale(scale: scale, child: child),
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: achievement.isUnlocked
                        ? AppColors.primaryOf(context)
                        : AppColors.secondaryOf(context),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _iconFor(achievement.icon),
                    color: achievement.isUnlocked
                        ? Colors.white
                        : AppColors.secondaryTextOf(context),
                    size: 46,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              LocalizedText(
                achievement.title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textOf(context),
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              LocalizedText(
                achievement.description,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.secondaryTextOf(context),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              _DetailRow(
                label: 'Unlock requirement',
                value: achievement.requirement,
              ),
              const SizedBox(height: 12),
              _DetailRow(
                label: 'Current progress',
                value:
                    '${achievement.currentProgress} / ${achievement.targetProgress}',
              ),
              const SizedBox(height: 12),
              _DetailRow(
                label: 'Progress percentage',
                value: '${(achievement.progressPercent * 100).round()}%',
              ),
              const SizedBox(height: 12),
              _DetailRow(
                label: achievement.isUnlocked ? 'Status' : 'Remaining',
                value: achievement.isUnlocked
                    ? 'Achievement Unlocked!'
                    : '$remaining actions',
              ),
              if (achievement.unlockedAt != null) ...[
                const SizedBox(height: 12),
                _DetailRow(
                  label: 'Unlock date',
                  value: _dateLabel(achievement.unlockedAt!),
                ),
              ],
              const SizedBox(height: 22),
              if (achievement.isUnlocked)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => SharePlus.instance.share(
                      ShareParams(
                        text: 'I unlocked "${achievement.title}" in StepTrack!',
                      ),
                    ),
                    icon: const Icon(Icons.share_rounded),
                    label: LocalizedText('Share Achievement'),
                  ),
                ),
            ],
          ),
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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.backgroundOf(context),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LocalizedText(
            label,
            style: TextStyle(
              color: AppColors.secondaryTextOf(context),
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 4),
          LocalizedText(
            value,
            style: TextStyle(
              color: AppColors.textOf(context),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyAchievements extends StatelessWidget {
  const _EmptyAchievements({required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.secondaryOf(context),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Icon(
            Icons.directions_walk_rounded,
            color: AppColors.primaryOf(context),
            size: 34,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LocalizedText(
                  'No achievements yet. Start walking to unlock your first milestone.',
                  style: TextStyle(color: AppColors.textOf(context)),
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: onStart,
                  child: LocalizedText('Refresh activity'),
                ),
              ],
            ),
          ),
        ],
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

String _categoryTitle(AchievementCategory category) {
  switch (category) {
    case AchievementCategory.dailySteps:
      return 'DAILY STEPS';
    case AchievementCategory.comboDays:
      return 'COMBO DAYS';
    case AchievementCategory.totalDays:
      return 'TOTAL DAYS';
    case AchievementCategory.distance:
      return 'TOTAL DISTANCE';
    case AchievementCategory.majorMilestones:
      return 'MAJOR MILESTONES';
    case AchievementCategory.drinkingTimes:
      return 'DRINKING TIMES';
    case AchievementCategory.weightMilestones:
      return 'WEIGHT MILESTONES';
  }
}

IconData _iconFor(int icon) {
  const icons = [
    Icons.directions_walk_rounded,
    Icons.local_fire_department_rounded,
    Icons.calendar_month_rounded,
    Icons.route_rounded,
    Icons.workspace_premium_rounded,
    Icons.water_drop_rounded,
    Icons.monitor_weight_rounded,
  ];
  return icons[icon.clamp(0, icons.length - 1).toInt()];
}

String _dateLabel(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';
