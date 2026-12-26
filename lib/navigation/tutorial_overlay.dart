import 'package:flutter/material.dart';
import 'package:step_counting/l10n/app_strings.dart';
import 'package:step_counting/theme/app_colors.dart';

enum TutorialStep {
  home,
  stepCounter,
  dailyGoal,
  water,
  reports,
  achievements,
  streak,
  settings,
}

extension TutorialStepExtension on TutorialStep {
  IconData get icon => switch (this) {
    TutorialStep.home => Icons.home_rounded,
    TutorialStep.stepCounter => Icons.directions_walk_rounded,
    TutorialStep.dailyGoal => Icons.flag_rounded,
    TutorialStep.water => Icons.water_drop_rounded,
    TutorialStep.reports => Icons.analytics_rounded,
    TutorialStep.achievements => Icons.emoji_events_rounded,
    TutorialStep.streak => Icons.local_fire_department_rounded,
    TutorialStep.settings => Icons.settings_rounded,
  };

  int get tabIndex => switch (this) {
    TutorialStep.home ||
    TutorialStep.stepCounter ||
    TutorialStep.dailyGoal ||
    TutorialStep.water ||
    TutorialStep.streak => 0,
    TutorialStep.reports || TutorialStep.achievements => 1,
    TutorialStep.settings => 2,
  };

  TutorialStep? get previous => switch (this) {
    TutorialStep.home => null,
    _ => TutorialStep.values[index - 1],
  };

  TutorialStep? get next => switch (this) {
    TutorialStep.settings => null,
    _ => TutorialStep.values[index + 1],
  };

  String get title => switch (this) {
    TutorialStep.home => 'Welcome to Home',
    TutorialStep.stepCounter => 'Home Step Counter',
    TutorialStep.dailyGoal => 'Daily Goal',
    TutorialStep.water => 'Water Tracking',
    TutorialStep.reports => 'Reports',
    TutorialStep.achievements => 'Achievements',
    TutorialStep.streak => 'Walking Streak',
    TutorialStep.settings => 'Settings',
  };

  String get description => switch (this) {
    TutorialStep.home => 'Your Home dashboard brings today’s walking and wellness information together.',
    TutorialStep.stepCounter =>
      'Track your daily steps automatically and monitor your walking progress.',
    TutorialStep.dailyGoal =>
      'Set your daily walking goal and see how much remains.',
    TutorialStep.water =>
      'Add water entries and monitor your daily hydration progress.',
    TutorialStep.reports =>
      'Explore daily, weekly and monthly activity reports.',
    TutorialStep.achievements =>
      'Review verified goal achievements and personal records.',
    TutorialStep.streak =>
      'Keep your verified walking streak growing one completed day at a time.',
    TutorialStep.settings =>
      'Manage personal information, goals, notifications and preferences.',
  };
}

class TutorialOverlay extends StatelessWidget {
  const TutorialOverlay({
    super.key,
    required this.step,
    required this.targetRect,
    required this.onNext,
    required this.onSkip,
    required this.onClose,
    required this.onGetStarted,
  });

  final TutorialStep step;
  final Rect targetRect;
  final VoidCallback onNext;
  final VoidCallback onSkip;
  final VoidCallback onClose;
  final VoidCallback onGetStarted;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final mediaPadding = MediaQuery.paddingOf(context);
        final screen = constraints.biggest;
        final usableTop = mediaPadding.top + 16;
        final usableBottom = screen.height - 90 - mediaPadding.bottom;
        final target = _visibleTarget(targetRect, screen);
        final card = _TutorialCard(
          step: step,
          onNext: onNext,
          onSkip: onSkip,
          onClose: onClose,
          onGetStarted: onGetStarted,
        );

        final belowSpace = usableBottom - target.bottom - 12;
        final aboveSpace = target.top - usableTop - 12;
        final cardPlacement = belowSpace >= 180
            ? Positioned(
                left: 16,
                right: 16,
                top: target.bottom + 12,
                child: _CardContainer(maxHeight: belowSpace, child: card),
              )
            : aboveSpace >= 180
            ? Positioned(
                left: 16,
                right: 16,
                bottom: screen.height - target.top + 12,
                child: _CardContainer(maxHeight: aboveSpace, child: card),
              )
            : Positioned(
                left: 16,
                right: 16,
                top: usableTop,
                bottom: screen.height - usableBottom + 16,
                child: Center(
                  child: _CardContainer(
                    maxHeight: usableBottom - usableTop,
                    child: card,
                  ),
                ),
              );

        return Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  key: const ValueKey('tutorial-spotlight'),
                  painter: _SpotlightPainter(
                    target: target,
                    highlightColor: AppColors.primaryOf(context),
                  ),
                ),
              ),
            ),
            cardPlacement,
          ],
        );
      },
    );
  }

  Rect _visibleTarget(Rect targetRect, Size screen) {
    if (targetRect == Rect.zero ||
        targetRect.bottom <= 0 ||
        targetRect.top >= screen.height) {
      return Rect.fromCenter(
        center: Offset(screen.width / 2, screen.height * .42),
        width: 180,
        height: 180,
      );
    }
    return Rect.fromLTRB(
      targetRect.left.clamp(0.0, screen.width),
      targetRect.top.clamp(0.0, screen.height),
      targetRect.right.clamp(0.0, screen.width),
      targetRect.bottom.clamp(0.0, screen.height),
    );
  }
}

class _TutorialCard extends StatelessWidget {
  const _TutorialCard({
    required this.step,
    required this.onNext,
    required this.onSkip,
    required this.onClose,
    required this.onGetStarted,
  });

  final TutorialStep step;
  final VoidCallback onNext;
  final VoidCallback onSkip;
  final VoidCallback onClose;
  final VoidCallback onGetStarted;

  @override
  Widget build(BuildContext context) {
    final isLast = step == TutorialStep.settings;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        final slide = Tween<Offset>(
          begin: const Offset(0, .08),
          end: Offset.zero,
        ).animate(animation);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(position: slide, child: child),
        );
      },
      child: Container(
        key: ValueKey(step),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.cardOf(context),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: .18),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.secondaryOf(context),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(step.icon, color: AppColors.primaryOf(context)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LocalizedText(
                        step.title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          decoration: TextDecoration.none,
                        ).copyWith(color: AppColors.textOf(context)),
                      ),
                      const SizedBox(height: 4),
                      LocalizedText(
                        '${step.index + 1} of ${TutorialStep.values.length}',
                        style: TextStyle(
                          color: AppColors.primaryOf(context),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onClose,
                  tooltip: AppStrings.translate(context, 'Close tutorial'),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.secondaryOf(context),
                    foregroundColor: AppColors.primaryOf(context),
                  ),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 12),
            LocalizedText(
              step.description,
              style: TextStyle(
                color: AppColors.textOf(context),
                fontSize: 14,
                height: 1.45,
                decoration: TextDecoration.none,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                TextButton(
                  onPressed: onSkip,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primaryOf(context),
                  ),
                  child: LocalizedText(
                    'Skip',
                    style: const TextStyle(decoration: TextDecoration.none),
                  ),
                ),
                const Spacer(),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryOf(context),
                    foregroundColor: Colors.white,
                    minimumSize: const Size(88, 56),
                  ),
                  onPressed: isLast ? onGetStarted : onNext,
                  child: LocalizedText(
                    isLast ? 'Finish' : 'Next',
                    style: const TextStyle(decoration: TextDecoration.none),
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

class _CardContainer extends StatelessWidget {
  const _CardContainer({required this.maxHeight, required this.child});

  final double maxHeight;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.clamp(0.0, 480.0).toDouble();
        return ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: width,
            maxWidth: width,
            maxHeight: maxHeight,
          ),
          child: SingleChildScrollView(child: child),
        );
      },
    );
  }
}

class _SpotlightPainter extends CustomPainter {
  _SpotlightPainter({required this.target, required this.highlightColor});

  final Rect target;
  final Color highlightColor;

  @override
  void paint(Canvas canvas, Size size) {
    final outer = Path()..addRect(Offset.zero & size);
    final hole = Path()
      ..addRRect(
        RRect.fromRectAndRadius(target.inflate(10), const Radius.circular(24)),
      );
    final dim = Path.combine(PathOperation.difference, outer, hole);
    canvas.drawPath(dim, Paint()..color = Colors.black.withValues(alpha: 0.68));
    final highlight = RRect.fromRectAndRadius(
      target.inflate(10),
      const Radius.circular(24),
    );
    canvas.drawRRect(
      highlight,
      Paint()
        ..color = highlightColor.withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7,
    );
    canvas.drawRRect(
      highlight,
      Paint()
        ..color = highlightColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter oldDelegate) =>
      oldDelegate.target != target ||
      oldDelegate.highlightColor != highlightColor;
}
