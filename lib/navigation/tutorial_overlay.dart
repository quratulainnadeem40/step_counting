import 'package:flutter/material.dart';
import 'package:step_counting/theme/app_colors.dart';

class TutorialOverlay extends StatefulWidget {
  const TutorialOverlay({
    super.key,
    required this.stepCounterKey,
    required this.dailyGoalKey,
    required this.waterKey,
    required this.reportsKey,
    required this.settingsKey,
    required this.onCompleted,
  });

  final GlobalKey stepCounterKey;
  final GlobalKey dailyGoalKey;
  final GlobalKey waterKey;
  final GlobalKey reportsKey;
  final GlobalKey settingsKey;
  final Future<void> Function() onCompleted;

  @override
  State<TutorialOverlay> createState() => _TutorialOverlayState();
}

class _TutorialOverlayState extends State<TutorialOverlay> {
  int _step = 0;
  Rect _target = Rect.zero;

  static const _titles = [
    'Home Step Counter',
    'Daily Goals and Water',
    'Reports',
    'Settings',
  ];

  static const _messages = [
    'Track your daily steps automatically and monitor your walking progress.',
    'Set your daily walking goal and monitor your water intake.',
    'Explore your daily, weekly and monthly activity reports.',
    'Manage your personal information, goals, notifications and preferences.',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateTarget());
  }

  void _updateTarget() {
    final keys = switch (_step) {
      0 => [widget.stepCounterKey],
      1 => [widget.dailyGoalKey, widget.waterKey],
      2 => [widget.reportsKey],
      _ => [widget.settingsKey],
    };
    Rect? rect;
    for (final key in keys) {
      final context = key.currentContext;
      final renderObject = context?.findRenderObject();
      if (renderObject is! RenderBox ||
          !renderObject.hasSize ||
          renderObject.size.isEmpty) {
        continue;
      }
      final item = renderObject.localToGlobal(Offset.zero) & renderObject.size;
      rect = rect == null ? item : rect.expandToInclude(item);
    }
    if (!mounted) return;
    setState(() => _target = rect ?? Rect.zero);
  }

  void _setStep(int step) {
    setState(() => _step = step);
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateTarget());
  }

  Future<void> _complete() async {
    await widget.onCompleted();
  }

  @override
  Widget build(BuildContext context) {
    final target = _target == Rect.zero
        ? Rect.fromCenter(
            center: Offset(
              MediaQuery.sizeOf(context).width / 2,
              MediaQuery.sizeOf(context).height * .45,
            ),
            width: 180,
            height: 180,
          )
        : _target;
    return Material(
      color: Colors.transparent,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _SpotlightPainter(target: target)),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 92,
            child: SafeArea(
              top: false,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: Container(
                  key: ValueKey(_step),
                  constraints: const BoxConstraints(maxWidth: 480),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.cardOf(context),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.18),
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
                          Expanded(
                            child: Text(
                              _titles[_step],
                              style: TextStyle(
                                color: AppColors.textOf(context),
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: _complete,
                            tooltip: 'Close tutorial',
                            icon: const Icon(Icons.close_rounded),
                            color: AppColors.secondaryTextOf(context),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _messages[_step],
                        style: TextStyle(
                          color: AppColors.secondaryTextOf(context),
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          TextButton(
                            onPressed: _complete,
                            child: const Text('Skip'),
                          ),
                          const Spacer(),
                          if (_step > 0)
                            TextButton(
                              onPressed: () => _setStep(_step - 1),
                              child: const Text('Back'),
                            ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: _step == 3
                                ? _complete
                                : () => _setStep(_step + 1),
                            child: Text(_step == 3 ? 'Get Started' : 'Next'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpotlightPainter extends CustomPainter {
  _SpotlightPainter({required this.target});

  final Rect target;

  @override
  void paint(Canvas canvas, Size size) {
    final outer = Path()..addRect(Offset.zero & size);
    final hole = Path()
      ..addRRect(
        RRect.fromRectAndRadius(target.inflate(10), const Radius.circular(24)),
      );
    final dim = Path.combine(PathOperation.difference, outer, hole);
    canvas.drawPath(dim, Paint()..color = Colors.black.withValues(alpha: 0.68));
    canvas.drawRRect(
      RRect.fromRectAndRadius(target.inflate(10), const Radius.circular(24)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = AppColors.accent,
    );
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter oldDelegate) =>
      oldDelegate.target != target;
}
