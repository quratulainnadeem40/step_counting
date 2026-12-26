import 'package:flutter/material.dart';
import 'package:step_counting/l10n/app_strings.dart';
import 'package:step_counting/services/report_data_service.dart';
import 'package:step_counting/theme/app_colors.dart';

class AchievementDetailSheet extends StatelessWidget {
  const AchievementDetailSheet({super.key, required this.summary});
  final ReportSummary summary;
  @override
  Widget build(BuildContext context) {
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
            LocalizedText('Achievement details',
              style: TextStyle(
                color: AppColors.textOf(context),
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 18),
            _AchievementDetail(
              icon: Icons.local_fire_department_rounded,
              title: 'Current active streak',
              value: '${summary.currentStreak} days',
              description: 'Consecutive completed goal days ending today.',
            ),
            _AchievementDetail(
              icon: Icons.auto_awesome_rounded,
              title: 'Longest active streak',
              value: '${summary.longestStreak} days',
              description: 'Your longest consecutive goal streak.',
            ),
            _AchievementDetail(
              icon: Icons.flag_rounded,
              title: 'Total goals completed',
              value: '${summary.totalGoals}',
              description: 'Verified completed daily records.',
            ),
          ],
        ),
      ),
    );
  }
}

class _AchievementDetail extends StatelessWidget {
  const _AchievementDetail({
    required this.icon,
    required this.title,
    required this.value,
    required this.description,
  });
  final IconData icon;
  final String title;
  final String value;
  final String description;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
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
                LocalizedText(
                  title,
                  style: TextStyle(
                    color: AppColors.textOf(context),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                LocalizedText(
                  value,
                  style: TextStyle(
                    color: AppColors.primaryOf(context),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                LocalizedText(
                  description,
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
}
