import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:step_counting/l10n/app_strings.dart';
import 'package:image_picker/image_picker.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:step_counting/services/activity_repository.dart';
import 'package:step_counting/services/measurement_formatters.dart';
import 'package:step_counting/services/notification_service.dart';
import 'package:step_counting/services/preferences_service.dart';
import 'package:step_counting/services/report_data_service.dart';
import 'package:step_counting/services/report_export_service.dart';
import 'package:step_counting/services/settings_store.dart';
import 'package:step_counting/services/step_tracking_service.dart';
import 'package:step_counting/theme/app_colors.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

class SettingsPageScaffold extends StatelessWidget {
  const SettingsPageScaffold({
    super.key,
    required this.title,
    required this.child,
  });
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundOf(context),
      appBar: AppBar(
        title: LocalizedText(title),
        backgroundColor: AppColors.backgroundOf(context),
        foregroundColor: AppColors.textOf(context),
      ),
      body: child,
    );
  }
}

class ProfileDetailsPage extends StatefulWidget {
  const ProfileDetailsPage({super.key, required this.initial});
  final SettingsSnapshot initial;
  @override
  State<ProfileDetailsPage> createState() => _ProfileDetailsPageState();
}

class _ProfileDetailsPageState extends State<ProfileDetailsPage> {
  late final TextEditingController _firstName;
  late final TextEditingController _lastName;
  late SettingsSnapshot _value;
  String? _error;
  @override
  void initState() {
    super.initState();
    _value = widget.initial;
    _firstName = TextEditingController(text: _value.firstName);
    _lastName = TextEditingController(text: _value.lastName);
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    super.dispose();
  }

  Future<void> _pickPicture() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 82,
    );
    if (picked != null) {
      setState(() => _value = _value.copyWith(profilePicturePath: picked.path));
    }
  }

  Future<void> _save() async {
    final firstName = _firstName.text.trim();
    if (firstName.isEmpty) {
      setState(() => _error = 'First name is required.');
      return;
    }
    await SettingsStore.instance.update(
      _value.copyWith(firstName: firstName, lastName: _lastName.text.trim()),
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return SettingsPageScaffold(
      title: 'Personal Information',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: InkWell(
              onTap: _pickPicture,
              borderRadius: BorderRadius.circular(54),
              child: CircleAvatar(
                radius: 54,
                backgroundColor: AppColors.secondaryOf(context),
                backgroundImage: _value.profilePicturePath.isEmpty
                    ? null
                    : FileImage(File(_value.profilePicturePath)),
                child: _value.profilePicturePath.isEmpty
                    ? Icon(
                        Icons.person_rounded,
                        size: 54,
                        color: AppColors.primaryOf(context),
                      )
                    : null,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: LocalizedText(
              'Tap to choose profile picture',
              style: TextStyle(
                color: AppColors.secondaryTextOf(context),
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(height: 24),
          _TextField(label: 'First Name', controller: _firstName),
          const SizedBox(height: 14),
          _TextField(label: 'Last Name (optional)', controller: _lastName),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: _value.gender.isEmpty ? null : _value.gender,
            decoration: _inputDecoration(context, 'Gender'),
            items: const [
              DropdownMenuItem(value: 'Male', child: LocalizedText('Male')),
              DropdownMenuItem(value: 'Female', child: LocalizedText('Female')),
              DropdownMenuItem(
                value: 'Prefer Not to Say',
                child: LocalizedText('Prefer Not to Say'),
              ),
            ],
            onChanged: (value) {
              if (value != null) {
                setState(() => _value = _value.copyWith(gender: value));
              }
            },
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _pickBirthday,
            icon: const Icon(Icons.calendar_month_rounded),
            label: LocalizedText('Birthday: ${_dateLabel(_value.birthday)}'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              foregroundColor: AppColors.primaryOf(context),
            ),
          ),
          const SizedBox(height: 10),
          _InfoTile(label: 'Age', value: '${_value.age} years'),
          const SizedBox(height: 14),
          _MeasurementSlider(
            label: 'Height',
            value: _value.heightUnit == HeightUnit.centimeters
                ? _value.heightCm
                : _value.heightCm / 2.54,
            min: _value.heightUnit == HeightUnit.centimeters ? 120 : 47.2,
            max: _value.heightUnit == HeightUnit.centimeters ? 220 : 86.6,
            unit: _value.heightUnit == HeightUnit.centimeters ? 'cm' : 'in',
            valueLabel: _value.heightUnit == HeightUnit.centimeters
                ? null
                : MeasurementFormatters.heightFeetInches(_value.heightCm),
            onChanged: (value) => setState(
              () => _value = _value.copyWith(
                heightCm: _value.heightUnit == HeightUnit.centimeters
                    ? value
                    : value * 2.54,
              ),
            ),
          ),
          const SizedBox(height: 14),
          _MeasurementSlider(
            label: 'Weight',
            value: _value.weightUnit == WeightUnit.kilograms
                ? _value.weightKg
                : _value.weightKg * 2.20462,
            min: _value.weightUnit == WeightUnit.kilograms ? 35 : 77,
            max: _value.weightUnit == WeightUnit.kilograms ? 180 : 397,
            unit: _value.weightUnit == WeightUnit.kilograms ? 'kg' : 'lb',
            onChanged: (value) => setState(
              () => _value = _value.copyWith(
                weightKg: _value.weightUnit == WeightUnit.kilograms
                    ? value
                    : value / 2.20462,
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            LocalizedText(_error!, style: const TextStyle(color: Colors.redAccent)),
          ],
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _save,
            child: LocalizedText('Save Profile'),
          ),
        ],
      ),
    );
  }

  Future<void> _pickBirthday() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _value.birthday,
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _value = _value.copyWith(birthday: picked));
    }
  }
}

class GoalSettingsPage extends StatefulWidget {
  const GoalSettingsPage({super.key, required this.initial});
  final SettingsSnapshot initial;
  @override
  State<GoalSettingsPage> createState() => _GoalSettingsPageState();
}

class _GoalSettingsPageState extends State<GoalSettingsPage> {
  late int _goal;
  @override
  void initState() {
    super.initState();
    _goal = widget.initial.dailyGoal;
  }

  Future<void> _save(int goal) async {
    await SettingsStore.instance.update(
      SettingsStore.instance.value.copyWith(dailyGoal: goal),
    );
    if (mounted) Navigator.pop(context);
  }

  Future<void> _custom() async {
    final controller = TextEditingController();
    final result = await showDialog<int>(
      context: context,
      builder: (_) => AlertDialog(
        title: LocalizedText('Custom Step Goal'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(suffixText: 'steps'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: LocalizedText('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(context, int.tryParse(controller.text.trim())),
            child: LocalizedText('Save'),
          ),
        ],
      ),
    );
    if (result == null) return;
    if (result < 1000 || result > 50000) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: LocalizedText(
              'Enter a step goal between 1,000 and 50,000.',
            ),
          ),
        );
      }
      return;
    }
    await _save(result);
  }

  @override
  Widget build(BuildContext context) {
    return SettingsPageScaffold(
      title: 'Activity Goals',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _SettingsCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LocalizedText(
                  'Current Daily Step Goal',
                  style: TextStyle(color: AppColors.secondaryTextOf(context)),
                ),
                const SizedBox(height: 6),
                LocalizedText(
                  '${_number(_goal)} steps',
                  style: TextStyle(
                    color: AppColors.textOf(context),
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          ...[3000, 5000, 8000, 10000].map(
            (goal) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _ChoiceTile(
                title: '${_number(goal)} Steps',
                selected: _goal == goal,
                onTap: () => _save(goal),
              ),
            ),
          ),
          _ChoiceTile(
            title: 'Custom Step Goal',
            icon: Icons.tune_rounded,
            selected: ![3000, 5000, 8000, 10000].contains(_goal),
            onTap: _custom,
          ),
        ],
      ),
    );
  }
}

class TrackingSettingsPage extends StatefulWidget {
  const TrackingSettingsPage({super.key});
  @override
  State<TrackingSettingsPage> createState() => _TrackingSettingsPageState();
}

class _TrackingSettingsPageState extends State<TrackingSettingsPage>
    with WidgetsBindingObserver {
  PermissionStatus _activity = PermissionStatus.denied;
  PermissionStatus _notification = PermissionStatus.denied;
  bool? _sensorAvailable;
  bool? _batteryUnrestricted;
  String? _sensorError;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _load();
    }
  }

  Future<void> _load() async {
    final activity = await Permission.activityRecognition.status;
    final notification = await Permission.notification.status;
    final batteryUnrestricted =
        await StepTrackingService.isIgnoringBatteryOptimizations();
    bool? sensorAvailable;
    String? sensorError;
    try {
      sensorAvailable = await StepTrackingService.hasStepCounter();
    } on Exception catch (error) {
      sensorError = 'Sensor availability could not be checked: $error';
    }
    if (mounted) {
      setState(() {
        _activity = activity;
        _notification = notification;
        _batteryUnrestricted = batteryUnrestricted;
        _sensorAvailable = sensorAvailable;
        _sensorError = sensorError;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SettingsPageScaffold(
      title: 'Step Tracking',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _SettingsCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _StatusRow(
                  label: 'Physical Activity Permission',
                  granted: _activity.isGranted,
                ),
                const SizedBox(height: 12),
                _StatusRow(
                  label: 'Notification Permission',
                  granted: _notification.isGranted,
                ),
                const SizedBox(height: 12),
                _StatusRow(
                  label: 'Background Battery Unrestricted',
                  granted: _batteryUnrestricted ?? false,
                ),
                const SizedBox(height: 16),
                LocalizedText(
                  'StepTrack reads the Android step sensor only while the app is active or supported by the system. Allowing unrestricted background battery keeps tracking alive when the app is closed.',
                  style: TextStyle(
                    color: AppColors.secondaryTextOf(context),
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: openAppSettings,
                  child: LocalizedText('Open Android App Settings'),
                ),
                if (_batteryUnrestricted == false) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed:
                          StepTrackingService.openBatteryOptimizationSettings,
                      child: LocalizedText('Allow Background Battery'),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          _SettingsCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LocalizedText(
                  'Sensor Availability',
                  style: TextStyle(
                    color: AppColors.textOf(context),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                if (_sensorError != null)
                  LocalizedText(
                    _sensorError!,
                    style: TextStyle(color: Colors.redAccent, height: 1.45),
                  )
                else if (_sensorAvailable == null)
                  LocalizedText(
                    'Checking sensor availability...',
                    style: TextStyle(
                      color: AppColors.secondaryTextOf(context),
                      height: 1.45,
                    ),
                  )
                else
                  _StatusRow(
                    label: _sensorAvailable!
                        ? 'Compatible step counter available'
                        : 'Compatible step counter unavailable',
                    granted: _sensorAvailable!,
                  ),
                const SizedBox(height: 8),
                LocalizedText(
                  'If no sensor event is received, the Home screen displays a retry and troubleshooting state.',
                  style: TextStyle(
                    color: AppColors.secondaryTextOf(context),
                    height: 1.45,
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

class MeasurementPreferencesPage extends StatefulWidget {
  const MeasurementPreferencesPage({super.key, required this.initial});
  final SettingsSnapshot initial;
  @override
  State<MeasurementPreferencesPage> createState() =>
      _MeasurementPreferencesPageState();
}

class _MeasurementPreferencesPageState
    extends State<MeasurementPreferencesPage> {
  late SettingsSnapshot _value;

  @override
  void initState() {
    super.initState();
    _value = widget.initial;
    SettingsStore.instance.notifier.addListener(_onChanged);
  }

  void _onChanged() {
    if (mounted) setState(() => _value = SettingsStore.instance.value);
  }

  @override
  void dispose() {
    SettingsStore.instance.notifier.removeListener(_onChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SettingsPageScaffold(
      title: 'Measurement Preferences',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _UnitSection(
            title: 'Distance',
            options: const ['Kilometers', 'Miles'],
            selected: _value.distanceUnit == DistanceUnit.kilometers
                ? 'Kilometers'
                : 'Miles',
            onSelected: (value) => SettingsStore.instance.update(
              SettingsStore.instance.value.copyWith(
                distanceUnit: value == 'Kilometers'
                    ? DistanceUnit.kilometers
                    : DistanceUnit.miles,
              ),
            ),
          ),
          const SizedBox(height: 14),
          _UnitSection(
            title: 'Weight',
            options: const ['Kilograms', 'Pounds'],
            selected: _value.weightUnit == WeightUnit.kilograms
                ? 'Kilograms'
                : 'Pounds',
            onSelected: (value) => SettingsStore.instance.update(
              SettingsStore.instance.value.copyWith(
                weightUnit: value == 'Kilograms'
                    ? WeightUnit.kilograms
                    : WeightUnit.pounds,
              ),
            ),
          ),
          const SizedBox(height: 14),
          _UnitSection(
            title: 'Height',
            options: const ['Centimeters', 'Feet & Inches'],
            selected: _value.heightUnit == HeightUnit.centimeters
                ? 'Centimeters'
                : 'Feet & Inches',
            onSelected: (value) => SettingsStore.instance.update(
              SettingsStore.instance.value.copyWith(
                heightUnit: value == 'Centimeters'
                    ? HeightUnit.centimeters
                    : HeightUnit.feetInches,
              ),
            ),
          ),
          const SizedBox(height: 14),
          _UnitSection(
            title: 'Water',
            options: const ['Milliliters', 'Fluid Ounces'],
            selected: _value.waterUnit == WaterUnit.milliliters
                ? 'Milliliters'
                : 'Fluid Ounces',
            onSelected: (value) => SettingsStore.instance.update(
              SettingsStore.instance.value.copyWith(
                waterUnit: value == 'Milliliters'
                    ? WaterUnit.milliliters
                    : WaterUnit.fluidOunces,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class NotificationSettingsPage extends StatefulWidget {
  const NotificationSettingsPage({super.key, required this.initial});
  final SettingsSnapshot initial;
  @override
  State<NotificationSettingsPage> createState() =>
      _NotificationSettingsPageState();
}

class _NotificationSettingsPageState extends State<NotificationSettingsPage> {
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

  Future<void> _toggle(bool enabled, SettingsSnapshot value) async {
    if (enabled && !await NotificationService.instance.requestPermission()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: LocalizedText('Notification permission is required.'),
          ),
        );
      }
      return;
    }
    await _save(value);
  }

  @override
  Widget build(BuildContext context) {
    return SettingsPageScaffold(
      title: 'Notifications',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _SwitchTile(
            title: 'Daily Walking Reminder',
            value: _value.dailyReminder,
            onChanged: (enabled) =>
                _toggle(enabled, _value.copyWith(dailyReminder: enabled)),
            time: _value.dailyReminderTime,
            onTime: (time) => _save(_value.copyWith(dailyReminderTime: time)),
          ),
          _SwitchTile(
            title: 'Goal Completion Notification',
            value: _value.goalNotification,
            onChanged: (enabled) =>
                _toggle(enabled, _value.copyWith(goalNotification: enabled)),
          ),
          _SwitchTile(
            title: 'Daily Activity Summary',
            value: _value.dailySummary,
            onChanged: (enabled) =>
                _toggle(enabled, _value.copyWith(dailySummary: enabled)),
            time: _value.summaryTime,
            onTime: (time) => _save(_value.copyWith(summaryTime: time)),
          ),
          _SwitchTile(
            title: 'Water Reminder',
            value: _value.waterReminder,
            onChanged: (enabled) =>
                _toggle(enabled, _value.copyWith(waterReminder: enabled)),
            time: _value.waterReminderTime,
            onTime: (time) => _save(_value.copyWith(waterReminderTime: time)),
          ),
          _SwitchTile(
            title: 'Walking Motivation Reminder',
            value: _value.motivationReminder,
            onChanged: (enabled) =>
                _toggle(enabled, _value.copyWith(motivationReminder: enabled)),
            time: _value.motivationTime,
            onTime: (time) => _save(_value.copyWith(motivationTime: time)),
          ),
        ],
      ),
    );
  }
}

class WaterPreferencesPage extends StatefulWidget {
  const WaterPreferencesPage({super.key, required this.initial});
  final SettingsSnapshot initial;
  @override
  State<WaterPreferencesPage> createState() => _WaterPreferencesPageState();
}

class _WaterPreferencesPageState extends State<WaterPreferencesPage> {
  late SettingsSnapshot _value;
  late double _sliderValue;
  @override
  void initState() {
    super.initState();
    _value = widget.initial;
    _sliderValue = _value.waterGoal.toDouble();
  }

  Future<void> _save(SettingsSnapshot value) async {
    await SettingsStore.instance.update(value);
    setState(() => _value = value);
  }

  Future<void> _saveAndApply(SettingsSnapshot value) async {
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

  Future<void> _reset() async {
    final confirmed = await showConfirm(
      context,
      title: 'Reset Today\'s Water?',
      description: 'This removes only today\'s saved water entries. Activity history is kept.',
      confirm: 'Reset Water',
    );
    if (confirmed) {
      await PreferencesService().resetTodayWater();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: LocalizedText('Today\'s water log was reset.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SettingsPageScaffold(
      title: 'Water Preferences',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _SettingsCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LocalizedText(
                  'Daily Water Goal',
                  style: TextStyle(
                    color: AppColors.textOf(context),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Slider(
                  value: _sliderValue,
                  min: 500,
                  max: 5000,
                  divisions: 45,
                  activeColor: AppColors.primaryOf(context),
                  onChanged: (value) => setState(() => _sliderValue = value),
                  onChangeEnd: (value) async {
                    final goal = value.round();
                    await _save(_value.copyWith(waterGoal: goal));
                    if (mounted) {
                      setState(() => _sliderValue = goal.toDouble());
                    }
                  },
                ),
                LocalizedText(
                  _waterLabel(_value.waterGoal, _value.waterUnit),
                  style: TextStyle(
                    color: AppColors.primaryOf(context),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _UnitSection(
            title: 'Water Unit',
            options: const ['Milliliters', 'Fluid Ounces'],
            selected: _value.waterUnit == WaterUnit.milliliters
                ? 'Milliliters'
                : 'Fluid Ounces',
            onSelected: (value) => _save(
              _value.copyWith(
                waterUnit: value == 'Milliliters'
                    ? WaterUnit.milliliters
                    : WaterUnit.fluidOunces,
              ),
            ),
          ),
          const SizedBox(height: 14),
          _SettingsCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LocalizedText(
                  'Reminder Interval',
                  style: TextStyle(
                    color: AppColors.textOf(context),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 60, label: LocalizedText('1 hr')),
                    ButtonSegment(value: 120, label: LocalizedText('2 hr')),
                    ButtonSegment(value: 180, label: LocalizedText('3 hr')),
                  ],
                  selected: {_value.waterReminderInterval},
                  onSelectionChanged: (selected) => _saveAndApply(
                    _value.copyWith(waterReminderInterval: selected.first),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SwitchListTile(
            tileColor: AppColors.cardOf(context),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: LocalizedText('Water Reminder'),
            value: _value.waterReminder,
            activeTrackColor: AppColors.accent,
            onChanged: (enabled) async {
              final messenger = ScaffoldMessenger.of(context);
              if (enabled &&
                  !await NotificationService.instance.requestPermission()) {
                if (!mounted) return;
                messenger.showSnackBar(
                  const SnackBar(
                    content: LocalizedText(
                      'Notification permission is required.',
                    ),
                  ),
                );
                return;
              }
              await _saveAndApply(_value.copyWith(waterReminder: enabled));
            },
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _reset,
            icon: const Icon(Icons.restart_alt_rounded),
            label: LocalizedText('Reset Today\'s Water Log'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.redAccent,
              minimumSize: const Size.fromHeight(52),
            ),
          ),
        ],
      ),
    );
  }
}

class WidgetSettingsPage extends StatelessWidget {
  const WidgetSettingsPage({super.key, required this.initial});
  final SettingsSnapshot initial;
  @override
  Widget build(BuildContext context) {
    return SettingsPageScaffold(
      title: 'Home Screen Widgets',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const _InfoBanner(
            text: 'Android widgets are added from the Home Screen widget menu. In-app previews cannot automatically add a native widget.',
          ),
          const SizedBox(height: 18),
          _WidgetPreview(
            title: 'Small Steps Widget',
            icon: Icons.directions_walk_rounded,
            value: '${_number(initial.dailyGoal)} goal',
          ),
          const SizedBox(height: 12),
          _WidgetPreview(
            title: 'Medium Steps Widget',
            icon: Icons.donut_large_rounded,
            value: 'Today\'s progress',
          ),
          const SizedBox(height: 12),
          _WidgetPreview(
            title: 'Water Tracker Widget',
            icon: Icons.water_drop_rounded,
            value: '${_waterLabel(initial.waterGoal, initial.waterUnit)} goal',
          ),
          SizedBox(height: 18),
          _SettingsCard(
            child: LocalizedText(
              'To add: long press an empty area on your Android Home Screen, choose Widgets, find StepTrack, then drag your preferred widget.',
              style: TextStyle(
                color: AppColors.secondaryTextOf(context),
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AppearanceSettingsPage extends StatefulWidget {
  const AppearanceSettingsPage({super.key, required this.initial});
  final SettingsSnapshot initial;
  @override
  State<AppearanceSettingsPage> createState() => _AppearanceSettingsPageState();
}

class _AppearanceSettingsPageState extends State<AppearanceSettingsPage> {
  late SettingsSnapshot _value;

  @override
  void initState() {
    super.initState();
    _value = widget.initial;
    SettingsStore.instance.notifier.addListener(_onChanged);
  }

  void _onChanged() {
    if (mounted) setState(() => _value = SettingsStore.instance.value);
  }

  @override
  void dispose() {
    SettingsStore.instance.notifier.removeListener(_onChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SettingsPageScaffold(
      title: 'Appearance',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _ThemeChoice(
            title: 'Light Mode',
            icon: Icons.light_mode_rounded,
            selected: _value.themeMode == ThemeMode.light,
            onTap: () => SettingsStore.instance.update(
              SettingsStore.instance.value.copyWith(themeMode: ThemeMode.light),
            ),
          ),
          const SizedBox(height: 10),
          _ThemeChoice(
            title: 'Dark Mode',
            icon: Icons.dark_mode_rounded,
            selected: _value.themeMode == ThemeMode.dark,
            onTap: () => SettingsStore.instance.update(
              SettingsStore.instance.value.copyWith(themeMode: ThemeMode.dark),
            ),
          ),
          const SizedBox(height: 10),
          _ThemeChoice(
            title: 'System Default',
            icon: Icons.phone_android_rounded,
            selected: _value.themeMode == ThemeMode.system,
            onTap: () => SettingsStore.instance.update(
              SettingsStore.instance.value.copyWith(
                themeMode: ThemeMode.system,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class LanguageSettingsPage extends StatefulWidget {
  const LanguageSettingsPage({super.key, required this.initial});
  final SettingsSnapshot initial;
  @override
  State<LanguageSettingsPage> createState() => _LanguageSettingsPageState();
}

class _LanguageSettingsPageState extends State<LanguageSettingsPage> {
  late SettingsSnapshot _value;

  @override
  void initState() {
    super.initState();
    _value = widget.initial;
    SettingsStore.instance.notifier.addListener(_onChanged);
  }

  void _onChanged() {
    if (mounted) setState(() => _value = SettingsStore.instance.value);
  }

  @override
  void dispose() {
    SettingsStore.instance.notifier.removeListener(_onChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SettingsPageScaffold(
      title: 'Language',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _ChoiceTile(
            title: 'English',
            selected: _value.localeCode == 'en',
            onTap: () => SettingsStore.instance.update(
              SettingsStore.instance.value.copyWith(localeCode: 'en'),
            ),
          ),
          const SizedBox(height: 10),
          _ChoiceTile(
            title: 'Urdu',
            selected: _value.localeCode == 'ur',
            onTap: () => SettingsStore.instance.update(
              SettingsStore.instance.value.copyWith(localeCode: 'ur'),
            ),
          ),
          const SizedBox(height: 18),
          const _InfoBanner(
            text: 'English and Urdu are currently implemented. Other languages will appear when their translations are available.',
          ),
        ],
      ),
    );
  }
}

class DataManagementPage extends StatefulWidget {
  const DataManagementPage({super.key});
  @override
  State<DataManagementPage> createState() => _DataManagementPageState();
}

class _DataManagementPageState extends State<DataManagementPage> {
  int _recordCount = 0;
  bool _working = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final records = await ActivityRepository().getRecords();
    if (mounted) setState(() => _recordCount = records.length);
  }

  Future<void> _backup() async {
    setState(() => _working = true);
    try {
      final json = await SettingsStore.instance.backupJson();
      final directory = await getTemporaryDirectory();
      final file = File(
        '${directory.path}/steptrack_backup_${DateTime.now().millisecondsSinceEpoch}.json',
      );
      await file.writeAsString(json);
      await SharePlus.instance.share(
        ShareParams(files: [XFile(file.path)], text: 'StepTrack local backup'),
      );
    } on Exception catch (error) {
      _showError(error);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _restore() async {
    final confirmed = await showConfirm(
      context,
      title: 'Restore Backup?',
      description: 'The selected backup will replace current preferences and activity data after validation.',
      confirm: 'Restore',
    );
    if (!confirmed) return;
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    final path = picked.isEmpty ? null : picked.single.path;
    if (path == null) return;
    setState(() => _working = true);
    try {
      final json = await File(path).readAsString();
      final decoded = jsonDecode(json);
      if (decoded is! Map || decoded['version'] != 1) {
        throw const FormatException('This is not a valid StepTrack backup.');
      }
      await SettingsStore.instance.restoreJson(json);
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: LocalizedText('Backup restored successfully.'),
          ),
        );
      }
    } on Exception catch (error) {
      _showError(error);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _clearHistory() async {
    final confirmed = await showConfirm(
      context,
      title: 'Clear Activity History?',
      description: 'All saved daily activity records will be deleted. Profile and preferences remain.',
      confirm: 'Clear History',
    );
    if (!confirmed) return;
    await ActivityRepository().clear();
    await _load();
  }

  Future<void> _exportHistory() async {
    setState(() => _working = true);
    try {
      final records = await ActivityRepository().getRecords();
      if (records.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: LocalizedText('No activity history to export.'),
            ),
          );
        }
        return;
      }
      records.sort((a, b) => a.date.compareTo(b.date));
      final range = ReportRange(
        start: records.first.date,
        end: records.last.date,
      );
      final summary = ReportDataService().summarize(
        records,
        range,
        SettingsStore.instance.value.heightCm,
        weightKg: SettingsStore.instance.value.weightKg,
      );
      await ReportExportService().exportAndShare(
        summary,
        'StepTrack Activity History',
        SettingsStore.instance.value.distanceUnit,
      );
    } on Exception catch (error) {
      _showError(error);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _resetAll() async {
    final confirmed = await showConfirm(
      context,
      title: 'Reset Application Data?',
      description: 'This deletes profile, goals, preferences, water records and activity history. This cannot be undone.',
      confirm: 'Reset Everything',
    );
    if (!confirmed) return;
    setState(() => _working = true);
    try {
      await SettingsStore.instance.resetApplicationData();
      await ActivityRepository().clear();
      await PreferencesService().resetTodayWater();
      await NotificationService.instance.cancelAll();
      await _load();
    } on Exception catch (error) {
      _showError(error);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  void _showError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: LocalizedText('Data operation failed: $error')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SettingsPageScaffold(
      title: 'Data & Storage',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _SettingsCard(
            child: LocalizedText(
              'Stored activity records: $_recordCount',
              style: TextStyle(
                color: AppColors.textOf(context),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 14),
          _ActionTile(
            icon: Icons.backup_rounded,
            title: 'Backup Activity Data',
            subtitle: 'Export a local JSON backup',
            onTap: _working ? null : _backup,
          ),
          _ActionTile(
            icon: Icons.restore_rounded,
            title: 'Restore Backup',
            subtitle: 'Validate and import a backup',
            onTap: _working ? null : _restore,
          ),
          _ActionTile(
            icon: Icons.picture_as_pdf_rounded,
            title: 'Export Activity History',
            subtitle: 'Use Reports to create a PDF',
            onTap: _working ? null : _exportHistory,
          ),
          _ActionTile(
            icon: Icons.delete_outline_rounded,
            title: 'Clear Activity History',
            subtitle: 'Delete saved historical records',
            onTap: _clearHistory,
            destructive: true,
          ),
          _ActionTile(
            icon: Icons.restart_alt_rounded,
            title: 'Reset Application Data',
            subtitle: 'Delete all local app data',
            onTap: _resetAll,
            destructive: true,
          ),
        ],
      ),
    );
  }
}

class PrivacyPermissionsPage extends StatelessWidget {
  const PrivacyPermissionsPage({super.key});
  @override
  Widget build(BuildContext context) {
    return SettingsPageScaffold(
      title: 'Privacy & Permissions',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _SettingsCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LocalizedText(
                  'Data stays on this device',
                  style: TextStyle(
                    color: AppColors.textOf(context),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                LocalizedText(
                  'StepTrack stores profile preferences, daily activity and water records locally. Activity permission is required to read the Android step sensor. You can delete data from Data & Storage.',
                  style: TextStyle(
                    color: AppColors.secondaryTextOf(context),
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: openAppSettings,
                  child: LocalizedText('Manage Android Permissions'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _ActionTile(
            icon: Icons.policy_rounded,
            title: 'Privacy Policy',
            subtitle: 'How local app data is handled',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const PrivacyPolicyPage(),
              ),
            ),
          ),
          _ActionTile(
            icon: Icons.storage_rounded,
            title: 'Data Storage Information',
            subtitle: 'Preferences and activity are stored locally',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const DataStorageInformationPage(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PrivacyPolicyPage extends StatefulWidget {
  const PrivacyPolicyPage({super.key});

  @override
  State<PrivacyPolicyPage> createState() => _PrivacyPolicyPageState();
}

class _PrivacyPolicyPageState extends State<PrivacyPolicyPage> {
  WebViewController? _controller;

  @override
  void initState() {
    super.initState();
    if (WebViewPlatform.instance != null) {
      _controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(Colors.transparent)
        ..loadFlutterAsset('assets/privacy_policy.html');
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return SettingsPageScaffold(
      title: 'Privacy Policy',
      child: controller != null
          ? WebViewWidget(controller: controller)
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _SettingsCard(
                  child: LocalizedText(
                    'StepTrack stores profile details, daily step totals, and preferences locally on your device. No cloud account or remote tracking is required.',
                    style: TextStyle(
                      color: AppColors.secondaryTextOf(context),
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class DataStorageInformationPage extends StatelessWidget {
  const DataStorageInformationPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SettingsPageScaffold(
      title: 'Data Storage Information',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _SettingsCard(
            child: LocalizedText(
              'StepTrack uses Android local storage for profile information, preferences, activity records and water entries. No cloud account is required.',
              style: TextStyle(
                color: AppColors.secondaryTextOf(context),
                height: 1.45,
              ),
            ),
          ),
          const SizedBox(height: 14),
          _SettingsCard(
            child: LocalizedText(
              'Clear Activity History removes saved daily activity records. Reset Application Data removes profile, goals, preferences, water entries and activity history.',
              style: TextStyle(
                color: AppColors.secondaryTextOf(context),
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class HelpSupportPage extends StatelessWidget {
  const HelpSupportPage({super.key});
  @override
  Widget build(BuildContext context) {
    final questions = [
      (
        'How does step tracking work?',
        'StepTrack reads the Android step sensor and saves verified daily totals.',
      ),
      (
        'Why is permission required?',
        'Physical activity permission allows Android to provide sensor data.',
      ),
      (
        'How do I add widgets?',
        'Long press your Android Home Screen, choose Widgets, then select StepTrack.',
      ),
      (
        'What if the sensor is unavailable?',
        'Check Android permission, sensor support and restart the app.',
      ),
    ];
    return SettingsPageScaffold(
      title: 'Help & Support',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: questions
            .map(
              (item) => ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: LocalizedText(
                  item.$1,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                childrenPadding: const EdgeInsets.only(bottom: 14),
                children: [
                  LocalizedText(
                    item.$2,
                    style: TextStyle(
                      color: AppColors.secondaryTextOf(context),
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            )
            .toList(),
      ),
    );
  }
}

class AboutStepTrackPage extends StatelessWidget {
  const AboutStepTrackPage({super.key});
  @override
  Widget build(BuildContext context) {
    return SettingsPageScaffold(
      title: 'About StepTrack',
      child: FutureBuilder<PackageInfo>(
        future: PackageInfo.fromPlatform(),
        builder: (context, snapshot) {
          final version = snapshot.data?.version ?? '1.0.0';
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Center(
                child: CircleAvatar(
                  radius: 48,
                  backgroundColor: AppColors.primaryOf(context),
                  child: Icon(
                    Icons.directions_walk_rounded,
                    color: Colors.white,
                    size: 48,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: LocalizedText(
                  'StepTrack',
                  style: TextStyle(
                    color: AppColors.textOf(context),
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Center(
                child: LocalizedText(
                  'Version $version',
                  style: TextStyle(color: AppColors.secondaryTextOf(context)),
                ),
              ),
              SizedBox(height: 28),
              _SettingsCard(
                child: LocalizedText(
                  'StepTrack is a local-first walking and activity companion. The app does not display advertisements or subscriptions.',
                  style: TextStyle(
                    color: AppColors.secondaryTextOf(context),
                    height: 1.45,
                  ),
                ),
              ),
              SizedBox(height: 14),
              _SettingsCard(
                child: LocalizedText(
                  'Developer information: StepTrack application. Terms and conditions are provided with the app release.',
                  style: TextStyle(
                    color: AppColors.secondaryTextOf(context),
                    height: 1.45,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class RateSharePage extends StatelessWidget {
  const RateSharePage({super.key});
  @override
  Widget build(BuildContext context) {
    return SettingsPageScaffold(
      title: 'Rate & Share',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _ActionTile(
            icon: Icons.star_outline_rounded,
            title: 'Rate StepTrack',
            subtitle: 'Open the Android Play Store listing',
            onTap: () => launchUrl(
              Uri.parse('market://details?id=com.innovexa.example'),
              mode: LaunchMode.externalApplication,
            ),
          ),
          _ActionTile(
            icon: Icons.share_rounded,
            title: 'Share StepTrack',
            subtitle: 'Share the app through Android',
            onTap: () => SharePlus.instance.share(
              ShareParams(
                text: AppStrings.translate(
                  context,
                  'Try StepTrack - Every Step Counts',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TextField extends StatelessWidget {
  const _TextField({required this.label, required this.controller});
  final String label;
  final TextEditingController controller;
  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      decoration: _inputDecoration(context, label),
    );
  }
}

InputDecoration _inputDecoration(BuildContext context, String label) =>
    InputDecoration(
      labelText: label,
      filled: true,
      fillColor: AppColors.cardOf(context),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
    );

class _MeasurementSlider extends StatelessWidget {
  const _MeasurementSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.unit,
    required this.onChanged,
    this.valueLabel,
  });
  final String label;
  final double value;
  final double min;
  final double max;
  final String unit;
  final ValueChanged<double> onChanged;
  final String? valueLabel;
  @override
  Widget build(BuildContext context) {
    return _SettingsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              LocalizedText(
                label,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              LocalizedText(
                valueLabel ?? '${value.toStringAsFixed(1)} $unit',
                style: TextStyle(
                  color: AppColors.primaryOf(context),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          Slider(
            value: value,
            min: min,
            max: max,
            activeColor: AppColors.primaryOf(context),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.secondaryOf(context),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          LocalizedText(label),
          LocalizedText(
            value,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(20),
      ),
      child: child,
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.title,
    required this.selected,
    required this.onTap,
    this.icon = Icons.directions_walk_rounded,
  });
  final String title;
  final bool selected;
  final VoidCallback onTap;
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.secondaryOf(context)
              : AppColors.cardOf(context),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected
                ? AppColors.primaryOf(context)
                : AppColors.secondaryOf(context),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primaryOf(context)),
            const SizedBox(width: 14),
            Expanded(
              child: LocalizedText(
                title,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            if (selected)
              Icon(
                Icons.check_circle_rounded,
                color: AppColors.primaryOf(context),
              ),
          ],
        ),
      ),
    );
  }
}

class _UnitSection extends StatelessWidget {
  const _UnitSection({
    required this.title,
    required this.options,
    required this.selected,
    required this.onSelected,
  });
  final String title;
  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelected;
  @override
  Widget build(BuildContext context) {
    return _SettingsCard(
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
          const SizedBox(height: 12),
          SegmentedButton<String>(
            segments: options
                .map(
                  (option) =>
                      ButtonSegment(value: option, label: LocalizedText(option)),
                )
                .toList(),
            selected: {selected},
            onSelectionChanged: (value) => onSelected(value.first),
          ),
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({required this.label, required this.granted});
  final String label;
  final bool granted;
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          granted ? Icons.check_circle_rounded : Icons.error_outline_rounded,
          color: granted ? AppColors.accent : Colors.redAccent,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: LocalizedText(
            label,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        LocalizedText(
          granted ? 'Granted' : 'Denied',
          style: TextStyle(
            color: granted ? AppColors.primaryOf(context) : Colors.redAccent,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.title,
    required this.value,
    required this.onChanged,
    this.time,
    this.onTime,
  });
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;
  final TimeOfDay? time;
  final ValueChanged<TimeOfDay>? onTime;
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          SwitchListTile(
            title: LocalizedText(
              title,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            value: value,
            activeTrackColor: AppColors.accent,
            onChanged: onChanged,
          ),
          if (time != null && onTime != null)
            TextButton(
              onPressed: () async {
                final selected = await showTimePicker(
                  context: context,
                  initialTime: time!,
                );
                if (selected != null) onTime!(selected);
              },
              child: LocalizedText('Reminder time: ${time!.format(context)}'),
            ),
        ],
      ),
    );
  }
}

class _ThemeChoice extends StatelessWidget {
  const _ThemeChoice({
    required this.title,
    required this.icon,
    required this.selected,
    required this.onTap,
  });
  final String title;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.secondaryOf(context)
              : AppColors.cardOf(context),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected
                ? AppColors.primaryOf(context)
                : AppColors.secondaryOf(context),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primaryOf(context)),
            const SizedBox(width: 14),
            Expanded(
              child: LocalizedText(
                title,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            if (selected)
              Icon(
                Icons.check_circle_rounded,
                color: AppColors.primaryOf(context),
              ),
          ],
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
    this.destructive = false,
  });
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool destructive;
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(18),
        child: ListTile(
          onTap: onTap,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          leading: Icon(
            icon,
            color: destructive
                ? Colors.redAccent
                : AppColors.primaryOf(context),
          ),
          title: LocalizedText(
            title,
            style: TextStyle(
              color: destructive ? Colors.redAccent : AppColors.textOf(context),
              fontWeight: FontWeight.w700,
            ),
          ),
          subtitle: subtitle == null
              ? null
              : LocalizedText(
                  subtitle!,
                  style: TextStyle(color: AppColors.secondaryTextOf(context)),
                ),
          trailing: Icon(
            Icons.chevron_right_rounded,
            color: AppColors.secondaryTextOf(context),
          ),
        ),
      ),
    );
  }
}

class _WidgetPreview extends StatelessWidget {
  const _WidgetPreview({
    required this.title,
    required this.icon,
    required this.value,
  });
  final String title;
  final IconData icon;
  final String value;
  @override
  Widget build(BuildContext context) {
    return _SettingsCard(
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
                LocalizedText(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                LocalizedText(
                  value,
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

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.secondaryOf(context),
        borderRadius: BorderRadius.circular(16),
      ),
      child: LocalizedText(
        text,
        style: TextStyle(color: AppColors.textOf(context), height: 1.45),
      ),
    );
  }
}

Future<bool> showConfirm(
  BuildContext context, {
  required String title,
  required String description,
  required String confirm,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      title: LocalizedText(title),
      content: LocalizedText(description),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: LocalizedText('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
          onPressed: () => Navigator.pop(context, true),
          child: LocalizedText(confirm),
        ),
      ],
    ),
  );
  return result ?? false;
}

String _dateLabel(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';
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
