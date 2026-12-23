import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:step_counting/theme/app_colors.dart';

class StepTrackLogoMark extends StatelessWidget {
  const StepTrackLogoMark({
    super.key,
    required this.size,
    this.compact = false,
  });

  final double size;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final dark = AppColors.isDark(context);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _StepTrackLogoPainter(
          compact: compact,
          ringColor: AppColors.primaryOf(context),
          footprintColor: dark
              ? AppColors.softMint
              : AppColors.secondary,
        ),
      ),
    );
  }
}

class _StepTrackLogoPainter extends CustomPainter {
  _StepTrackLogoPainter({
    required this.compact,
    required this.ringColor,
    required this.footprintColor,
  });

  final bool compact;
  final Color ringColor;
  final Color footprintColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide * .42;
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.shortestSide * .09
      ..strokeCap = StrokeCap.round
      ..color = ringColor;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 1.55,
      false,
      ringPaint,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      math.pi * .72,
      math.pi * .45,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.shortestSide * .09
        ..strokeCap = StrokeCap.round
        ..color = AppColors.accent,
    );

    final footprintPaint = Paint()..color = footprintColor;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(
          center.dx - size.width * .04,
          center.dy + size.height * .08,
        ),
        width: size.width * .16,
        height: size.height * .28,
      ),
      footprintPaint,
    );
    for (var i = 0; i < 3; i++) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(
            center.dx + size.width * (.06 + i * .055),
            center.dy - size.height * (.05 + i * .035),
          ),
          width: size.width * .09,
          height: size.height * .11,
        ),
        footprintPaint,
      );
    }

    if (!compact) {
      final textPainter = TextPainter(
        text: TextSpan(
          text: 'S',
          style: TextStyle(
            color: ringColor,
            fontSize: size.shortestSide * .34,
            fontWeight: FontWeight.w900,
            height: 1,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      textPainter.paint(
        canvas,
        Offset(
          center.dx - textPainter.width / 2,
          center.dy - textPainter.height / 2,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StepTrackLogoPainter oldDelegate) =>
      oldDelegate.compact != compact;
}
