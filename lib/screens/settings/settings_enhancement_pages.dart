import 'package:flutter/material.dart';
import 'package:step_counting/l10n/app_strings.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:share_plus/share_plus.dart';
import 'package:step_counting/screens/settings/settings_detail_screens.dart';
import 'package:step_counting/services/notification_service.dart';
import 'package:step_counting/services/settings_store.dart';
import 'package:step_counting/theme/app_colors.dart';

class SoundHapticPage extends StatefulWidget {
  const SoundHapticPage({super.key, required this.initial});

  final SettingsSnapshot initial;

  @override
  State<SoundHapticPage> createState() => _SoundHapticPageState();
}

class _SoundHapticPageState extends State<SoundHapticPage> {
  late SettingsSnapshot _value;

  @override
  void initState() {
    super.initState();
    _value = widget.initial;
  }

  Future<void> _save(SettingsSnapshot value) async {
    await SettingsStore.instance.update(value);
    setState(() => _value = value);
  }

  @override
  Widget build(BuildContext context) {
    return SettingsPageScaffold(
      title: 'Sound & Haptic',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SwitchListTile(
            tileColor: AppColors.cardOf(context),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: LocalizedText('Interface Sounds'),
            subtitle: LocalizedText('Play a subtle sound for supported actions'),
            value: _value.soundEnabled,
            activeTrackColor: AppColors.accent,
            onChanged: (enabled) async {
              await _save(_value.copyWith(soundEnabled: enabled));
              if (enabled) {
                await SystemSound.play(SystemSoundType.click);
              }
            },
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            tileColor: AppColors.cardOf(context),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: LocalizedText('Haptic Feedback'),
            subtitle: LocalizedText('Use device vibration for key actions'),
            value: _value.hapticEnabled,
            activeTrackColor: AppColors.accent,
            onChanged: (enabled) async {
              await _save(_value.copyWith(hapticEnabled: enabled));
              if (enabled) {
                await HapticFeedback.selectionClick();
              }
            },
          ),
        ],
      ),
    );
  }
}

class ReminderSchedulePage extends StatefulWidget {
  const ReminderSchedulePage({super.key, required this.initial});

  final SettingsSnapshot initial;

  @override
  State<ReminderSchedulePage> createState() => _ReminderSchedulePageState();
}

class _ReminderSchedulePageState extends State<ReminderSchedulePage> {
  late SettingsSnapshot _value;

  @override
  void initState() {
    super.initState();
    _value = widget.initial;
  }

  Future<void> _save(SettingsSnapshot value) async {
    final previous = _value;
    await SettingsStore.instance.update(value);
    try {
      final applied = await NotificationService.instance.apply(value);
      if (!applied) {
        await SettingsStore.instance.update(previous);
        if (mounted) {
          setState(() => _value = previous);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: LocalizedText('Notification permission is required.'),
            ),
          );
        }
        return;
      }
      if (mounted) setState(() => _value = value);
    } on Exception catch (error) {
      await SettingsStore.instance.update(previous);
      if (mounted) {
        setState(() => _value = previous);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: LocalizedText(
              'Notification settings could not be applied: $error',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SettingsPageScaffold(
      title: 'Custom Reminder Schedule',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          LocalizedText('Reminder days',
            style: TextStyle(
              color: AppColors.textOf(context),
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'Every day', label: LocalizedText('Every day')),
              ButtonSegment(value: 'Weekdays', label: LocalizedText('Weekdays')),
              ButtonSegment(value: 'Custom', label: LocalizedText('Custom')),
            ],
            selected: {_value.customReminderSchedule},
            onSelectionChanged: (selected) async {
              final schedule = selected.first;
              final days = schedule == 'Weekdays'
                  ? [1, 2, 3, 4, 5]
                  : schedule == 'Every day'
                  ? [1, 2, 3, 4, 5, 6, 7]
                  : _value.reminderDays;
              await _save(
                _value.copyWith(
                  customReminderSchedule: schedule,
                  reminderDays: days,
                ),
              );
            },
          ),
          const SizedBox(height: 22),
          if (_value.customReminderSchedule == 'Custom')
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List.generate(7, (index) {
                final day = index + 1;
                final selected = _value.reminderDays.contains(day);
                return FilterChip(
                  label: LocalizedText(_weekday(day)),
                  selected: selected,
                  selectedColor: AppColors.secondaryOf(context),
                  checkmarkColor: AppColors.primaryOf(context),
                  onSelected: (enabled) async {
                    final days = List<int>.from(_value.reminderDays);
                    if (enabled) {
                      days.add(day);
                    } else {
                      if (days.length == 1) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: LocalizedText(
                              'Keep at least one reminder day selected.',
                            ),
                          ),
                        );
                        return;
                      }
                      days.remove(day);
                    }
                    await _save(_value.copyWith(reminderDays: days));
                  },
                );
              }),
            ),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.secondaryOf(context),
              borderRadius: BorderRadius.circular(16),
            ),
            child: LocalizedText('Selected days are used by enabled walking, summary, motivation and water reminders.',
              style: TextStyle(color: AppColors.textOf(context), height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

class PrivacyControlsPage extends StatelessWidget {
  const PrivacyControlsPage({super.key, required this.initial});

  final SettingsSnapshot initial;

  @override
  Widget build(BuildContext context) {
    return SettingsPageScaffold(
      title: 'Privacy Controls',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.cardOf(context),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LocalizedText(
                  'Local-Only Storage',
                  style: TextStyle(
                    color: AppColors.textOf(context),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                LocalizedText(
                  'StepTrack always keeps activity and profile data on this device.',
                  style: TextStyle(
                    color: AppColors.secondaryTextOf(context),
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.secondaryOf(context),
              borderRadius: BorderRadius.circular(18),
            ),
            child: LocalizedText('StepTrack currently stores activity, profile and preferences locally. No advertising or analytics SDK is included.',
              style: TextStyle(color: AppColors.textOf(context), height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

class AppLockPage extends StatefulWidget {
  const AppLockPage({super.key, required this.initial});

  final SettingsSnapshot initial;

  @override
  State<AppLockPage> createState() => _AppLockPageState();
}

class _AppLockPageState extends State<AppLockPage> {
  final _auth = LocalAuthentication();
  late SettingsSnapshot _value;
  String? _error;

  @override
  void initState() {
    super.initState();
    _value = widget.initial;
  }

  Future<void> _setEnabled(bool enabled) async {
    if (enabled) {
      final supported = await _auth.isDeviceSupported();
      if (!supported) {
        setState(
          () => _error =
              'No device lock or biometric authentication is available.',
        );
        return;
      }
      final authenticated = await _auth.authenticate(
        localizedReason: 'Confirm device authentication for StepTrack',
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
      if (!authenticated) return;
    }
    final updated = _value.copyWith(appLockEnabled: enabled);
    await SettingsStore.instance.update(updated);
    setState(() {
      _value = updated;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SettingsPageScaffold(
      title: 'Optional App Lock',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SwitchListTile(
            tileColor: AppColors.cardOf(context),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: LocalizedText('Require Device Authentication'),
            subtitle: LocalizedText('Use Android biometric or device credential when opening the app',
            ),
            value: _value.appLockEnabled,
            activeTrackColor: AppColors.accent,
            onChanged: _setEnabled,
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            LocalizedText(_error!, style: const TextStyle(color: Colors.redAccent)),
          ],
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.secondaryOf(context),
              borderRadius: BorderRadius.circular(18),
            ),
            child: LocalizedText('App lock is optional and uses Android device authentication. StepTrack does not store your biometric data.',
              style: TextStyle(color: AppColors.textOf(context), height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

class WidgetCustomizationPage extends StatefulWidget {
  const WidgetCustomizationPage({super.key, required this.initial});

  final SettingsSnapshot initial;

  @override
  State<WidgetCustomizationPage> createState() =>
      _WidgetCustomizationPageState();
}

class _WidgetCustomizationPageState extends State<WidgetCustomizationPage> {
  late SettingsSnapshot _value;

  @override
  void initState() {
    super.initState();
    _value = widget.initial;
  }

  Future<void> _save(SettingsSnapshot value) async {
    await SettingsStore.instance.update(value);
    setState(() => _value = value);
  }

  @override
  Widget build(BuildContext context) {
    return SettingsPageScaffold(
      title: 'Widget Customization',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          LocalizedText('Widget size',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'Small', label: LocalizedText('Small')),
              ButtonSegment(value: 'Medium', label: LocalizedText('Medium')),
            ],
            selected: {_value.widgetSize},
            onSelectionChanged: (selected) =>
                _save(_value.copyWith(widgetSize: selected.first)),
          ),
          const SizedBox(height: 22),
          LocalizedText('Primary metric',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'Steps', label: LocalizedText('Steps')),
              ButtonSegment(value: 'Water', label: LocalizedText('Water')),
            ],
            selected: {_value.widgetMetric},
            onSelectionChanged: (selected) =>
                _save(_value.copyWith(widgetMetric: selected.first)),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.secondaryOf(context),
              borderRadius: BorderRadius.circular(18),
            ),
            child: LocalizedText('The selected preview preference is saved. Android native widgets must still be added from the Home Screen widget menu.',
              style: TextStyle(color: AppColors.textOf(context), height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

class AccessibilitySettingsPage extends StatefulWidget {
  const AccessibilitySettingsPage({super.key, required this.initial});

  final SettingsSnapshot initial;

  @override
  State<AccessibilitySettingsPage> createState() =>
      _AccessibilitySettingsPageState();
}

class _AccessibilitySettingsPageState extends State<AccessibilitySettingsPage> {
  late SettingsSnapshot _value;

  @override
  void initState() {
    super.initState();
    _value = widget.initial;
  }

  Future<void> _save(SettingsSnapshot value) async {
    await SettingsStore.instance.update(value);
    setState(() => _value = value);
  }

  @override
  Widget build(BuildContext context) {
    return SettingsPageScaffold(
      title: 'Accessibility',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          LocalizedText('Text size',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          SegmentedButton<double>(
            segments: const [
              ButtonSegment(
                value: .85,
                label: LocalizedText(
                  'Small',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  softWrap: false,
                ),
              ),
              ButtonSegment(
                value: 1,
                label: LocalizedText(
                  'Default',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  softWrap: false,
                ),
              ),
              ButtonSegment(
                value: 1.15,
                label: LocalizedText(
                  'Large',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  softWrap: false,
                ),
              ),
              ButtonSegment(
                value: 1.3,
                label: LocalizedText(
                  'XL',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  softWrap: false,
                ),
              ),
            ],
            selected: {_value.accessibilityTextScale},
            showSelectedIcon: false,
            onSelectionChanged: (selected) =>
                _save(_value.copyWith(accessibilityTextScale: selected.first)),
          ),
          const SizedBox(height: 20),
          SwitchListTile(
            tileColor: AppColors.cardOf(context),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: LocalizedText('High Contrast'),
            value: _value.highContrast,
            activeTrackColor: AppColors.accent,
            onChanged: (enabled) =>
                _save(_value.copyWith(highContrast: enabled)),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            tileColor: AppColors.cardOf(context),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: LocalizedText('Reduce Motion'),
            value: _value.reduceMotion,
            activeTrackColor: AppColors.accent,
            onChanged: (enabled) =>
                _save(_value.copyWith(reduceMotion: enabled)),
          ),
        ],
      ),
    );
  }
}

class FeedbackSupportPage extends StatelessWidget {
  const FeedbackSupportPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SettingsPageScaffold(
      title: 'Feedback & Support',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.cardOf(context),
              borderRadius: BorderRadius.circular(18),
            ),
            child: LocalizedText('Share feedback through Android. StepTrack does not send feedback automatically.',
              style: TextStyle(
                color: AppColors.secondaryTextOf(context),
                height: 1.45,
              ),
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: () => SharePlus.instance.share(
              ShareParams(
                text: 'StepTrack feedback: Please describe your issue or suggestion.',
              ),
            ),
            icon: const Icon(Icons.feedback_outlined),
            label: LocalizedText('Share Feedback'),
          ),
        ],
      ),
    );
  }
}

String _weekday(int day) =>
    const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][day - 1];
