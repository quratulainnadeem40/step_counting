import 'dart:io';

import 'package:flutter/material.dart';
import 'package:step_counting/l10n/app_strings.dart';
import 'package:step_counting/screens/settings/settings_detail_screens.dart';
import 'package:step_counting/screens/settings/settings_enhancement_pages.dart';
import 'package:step_counting/services/settings_store.dart';
import 'package:step_counting/theme/app_colors.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _store = SettingsStore.instance;
  @override
  void initState() {
    super.initState();
    _store.load();
    _store.notifier.addListener(_onChanged);
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _store.notifier.removeListener(_onChanged);
    super.dispose();
  }

  void _open(Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final value = _store.value;
    return Scaffold(
      backgroundColor: AppColors.backgroundOf(context),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              sliver: SliverToBoxAdapter(child: _SettingsHeader(value: value)),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  _SettingsSection(
                    title: 'Personal Information',
                    tiles: [
                      _SettingsTile(
                        icon: Icons.person_outline_rounded,
                        title: 'Personal Information',
                        subtitle: 'Profile, birthday, height and weight',
                        onTap: () => _open(ProfileDetailsPage(initial: value)),
                      ),
                    ],
                  ),
                  _SettingsSection(
                    title: 'Activity Goals',
                    tiles: [
                      _SettingsTile(
                        icon: Icons.flag_outlined,
                        title: 'Daily Step Goal',
                        subtitle: '${_number(value.dailyGoal)} steps',
                        onTap: () => _open(GoalSettingsPage(initial: value)),
                      ),
                    ],
                  ),
                  _SettingsSection(
                    title: 'Step Tracking',
                    tiles: [
                      _SettingsTile(
                        icon: Icons.directions_walk_rounded,
                        title: 'Tracking Settings',
                        subtitle: 'Permission, sensor and troubleshooting',
                        onTap: () => _open(const TrackingSettingsPage()),
                      ),
                    ],
                  ),
                  _SettingsSection(
                    title: 'Measurement Preferences',
                    tiles: [
                      _SettingsTile(
                        icon: Icons.straighten_rounded,
                        title: 'Units',
                        subtitle: 'Distance, weight, height and water',
                        onTap: () =>
                            _open(MeasurementPreferencesPage(initial: value)),
                      ),
                    ],
                  ),
                  _SettingsSection(
                    title: 'Notifications',
                    tiles: [
                      _SettingsTile(
                        icon: Icons.notifications_none_rounded,
                        title: 'Reminder Preferences',
                        subtitle: 'Walking, goal, summary and water',
                        onTap: () =>
                            _open(NotificationSettingsPage(initial: value)),
                      ),
                      _SettingsTile(
                        icon: Icons.schedule_rounded,
                        title: 'Custom Reminder Schedule',
                        subtitle: value.customReminderSchedule,
                        onTap: () =>
                            _open(ReminderSchedulePage(initial: value)),
                      ),
                    ],
                  ),
                  _SettingsSection(
                    title: 'Water Preferences',
                    tiles: [
                      _SettingsTile(
                        icon: Icons.water_drop_outlined,
                        title: 'Water Tracking',
                        subtitle:
                            '${_waterLabel(value.waterGoal, value.waterUnit)} daily goal',
                        onTap: () =>
                            _open(WaterPreferencesPage(initial: value)),
                      ),
                    ],
                  ),
                  _SettingsSection(
                    title: 'Widgets',
                    tiles: [
                      _SettingsTile(
                        icon: Icons.widgets_outlined,
                        title: 'Home Screen Widgets',
                        subtitle: 'Preview and Android widget instructions',
                        onTap: () => _open(WidgetSettingsPage(initial: value)),
                      ),
                      _SettingsTile(
                        icon: Icons.tune_rounded,
                        title: 'Widget Customization',
                        subtitle: '${value.widgetSize} · ${value.widgetMetric}',
                        onTap: () =>
                            _open(WidgetCustomizationPage(initial: value)),
                      ),
                    ],
                  ),
                  _SettingsSection(
                    title: 'Appearance',
                    tiles: [
                      _SettingsTile(
                        icon: Icons.palette_outlined,
                        title: 'Theme',
                        subtitle: _themeLabel(value.themeMode),
                        onTap: () =>
                            _open(AppearanceSettingsPage(initial: value)),
                      ),
                      _SettingsTile(
                        icon: Icons.volume_up_outlined,
                        title: 'Sound & Haptic',
                        subtitle: 'Interface sounds and vibration',
                        onTap: () => _open(SoundHapticPage(initial: value)),
                      ),
                      _SettingsTile(
                        icon: Icons.accessibility_new_rounded,
                        title: 'Accessibility',
                        subtitle: 'Text size, contrast and motion',
                        onTap: () =>
                            _open(AccessibilitySettingsPage(initial: value)),
                      ),
                    ],
                  ),
                  _SettingsSection(
                    title: 'Language',
                    tiles: [
                      _SettingsTile(
                        icon: Icons.language_rounded,
                        title: 'Application Language',
                        subtitle: value.localeCode == 'ur' ? 'Urdu' : 'English',
                        onTap: () =>
                            _open(LanguageSettingsPage(initial: value)),
                      ),
                    ],
                  ),
                  _SettingsSection(
                    title: 'Data & Storage',
                    tiles: [
                      _SettingsTile(
                        icon: Icons.storage_rounded,
                        title: 'Manage App Data',
                        subtitle: 'Backup, restore, export and reset',
                        onTap: () => _open(const DataManagementPage()),
                      ),
                    ],
                  ),
                  _SettingsSection(
                    title: 'Privacy & Permissions',
                    tiles: [
                      _SettingsTile(
                        icon: Icons.shield_outlined,
                        title: 'Privacy & Permissions',
                        subtitle: 'Local storage and Android permissions',
                        onTap: () => _open(const PrivacyPermissionsPage()),
                      ),
                      _SettingsTile(
                        icon: Icons.lock_outline_rounded,
                        title: 'Optional App Lock',
                        subtitle: value.appLockEnabled
                            ? 'Device authentication enabled'
                            : 'Device authentication off',
                        onTap: () => _open(AppLockPage(initial: value)),
                      ),
                      _SettingsTile(
                        icon: Icons.privacy_tip_outlined,
                        title: 'Privacy Controls',
                        subtitle: 'Local-only storage always enabled',
                        onTap: () => _open(PrivacyControlsPage(initial: value)),
                      ),
                    ],
                  ),
                  _SettingsSection(
                    title: 'Help & Support',
                    tiles: [
                      _SettingsTile(
                        icon: Icons.help_outline_rounded,
                        title: 'FAQs and Troubleshooting',
                        subtitle: 'Learn how StepTrack works',
                        onTap: () => _open(const HelpSupportPage()),
                      ),
                      _SettingsTile(
                        icon: Icons.feedback_outlined,
                        title: 'Feedback & Support',
                        subtitle: 'Share feedback through Android',
                        onTap: () => _open(const FeedbackSupportPage()),
                      ),
                    ],
                  ),
                  _SettingsSection(
                    title: 'About StepTrack',
                    tiles: [
                      _SettingsTile(
                        icon: Icons.info_outline_rounded,
                        title: 'About StepTrack',
                        subtitle: 'Version, app and privacy information',
                        onTap: () => _open(const AboutStepTrackPage()),
                      ),
                    ],
                  ),
                  _SettingsSection(
                    title: 'Rate & Share App',
                    tiles: [
                      _SettingsTile(
                        icon: Icons.star_outline_rounded,
                        title: 'Rate & Share',
                        subtitle: 'Open Android Play Store or share',
                        onTap: () => _open(const RateSharePage()),
                      ),
                    ],
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _themeLabel(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'Light Mode';
      case ThemeMode.dark:
        return 'Dark Mode';
      case ThemeMode.system:
        return 'System Default';
    }
  }
}

class _SettingsHeader extends StatelessWidget {
  const _SettingsHeader({required this.value});
  final SettingsSnapshot value;
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LocalizedText(
                'Settings',
                style: TextStyle(
                  color: AppColors.textOf(context),
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 5),
              LocalizedText(
                'Manage your app and preferences',
                style: TextStyle(
                  color: AppColors.secondaryTextOf(context),
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
        CircleAvatar(
          radius: 26,
          backgroundColor: AppColors.secondaryOf(context),
          backgroundImage: value.profilePicturePath.isEmpty
              ? null
              : FileImage(File(value.profilePicturePath)),
          child: value.profilePicturePath.isEmpty
              ? Icon(
                  Icons.person_outline_rounded,
                  color: AppColors.primaryOf(context),
                )
              : null,
        ),
      ],
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({required this.title, required this.tiles});
  final String title;
  final List<Widget> tiles;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: LocalizedText(
              title,
              style: TextStyle(
                color: AppColors.secondaryTextOf(context),
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
              ),
            ),
          ),
          Container(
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
              children: [
                for (var index = 0; index < tiles.length; index++) ...[
                  tiles[index],
                  if (index != tiles.length - 1)
                    Padding(
                      padding: const EdgeInsets.only(left: 74, right: 16),
                      child: Divider(
                        height: 1,
                        thickness: 1,
                        color: AppColors.primaryOf(context)
                            .withValues(alpha: 0.06),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.secondaryOf(context),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.primaryOf(context), size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LocalizedText(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.textOf(context),
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  LocalizedText(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.secondaryTextOf(context),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: AppColors.secondaryTextOf(context),
            ),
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
String _waterLabel(int milliliters, WaterUnit unit) {
  if (unit == WaterUnit.fluidOunces) {
    return '${(milliliters / 29.5735).toStringAsFixed(1)} fl oz';
  }
  return '$milliliters ml';
}
