/// PostureScoreArc Widget
/// Animated 270° arc progress bar showing today's good posture score %.
/// Color transitions green→amber→red based on score thresholds.
/// Animates from 0 to value on first render using a tween animation.
library;

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Displays an arc-style posture score gauge.
///
/// Parameters:
/// - [score]: Integer percentage from 0–100.
/// - [size]: Widget size (diameter). Defaults to 180.
class PostureScoreArc extends StatefulWidget {
  final int score;
  final double size;

  const PostureScoreArc({
    super.key,
    required this.score,
    this.size = 200,
  });

  @override
  State<PostureScoreArc> createState() => _PostureScoreArcState();
}

class _PostureScoreArcState extends State<PostureScoreArc>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scoreAnim;
  late Animation<double> _opacityAnim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _scoreAnim = Tween<double>(begin: 0, end: widget.score / 100.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic),
    );
    _opacityAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.0, 0.4, curve: Curves.easeIn),
      ),
    );

    _ctrl.forward();
  }

  @override
  void didUpdateWidget(PostureScoreArc old) {
    super.didUpdateWidget(old);
    if (old.score != widget.score) {
      _scoreAnim = Tween<double>(
        begin: _scoreAnim.value,
        end: widget.score / 100.0,
      ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
      _ctrl
        ..reset()
        ..forward();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Color _scoreColor(double ratio) {
    if (ratio >= 0.8) return AppColors.accentGreen;
    if (ratio >= 0.5) return AppColors.accentAmber;
    return AppColors.accentRed;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        final ratio = _scoreAnim.value;
        final color = _scoreColor(ratio);
        final displayScore = (ratio * 100).round();

        return SizedBox(
          width: widget.size,
          height: widget.size * 0.85,
          child: CustomPaint(
            painter: _ArcPainter(
              ratio: ratio,
              color: color,
              isDark: isDark,
            ),
            child: Center(
              child: Opacity(
                opacity: _opacityAnim.value,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$displayScore%',
                      style: TextStyle(
                        fontSize: widget.size * 0.18,
                        fontWeight: FontWeight.w800,
                        color: isDark ? AppColors.textPrimary : AppColors.textPrimaryLight,
                        letterSpacing: -1.0,
                        height: 1.0,
                      ),
                    ),
                    Text(
                      'Good posture today',
                      style: TextStyle(
                        fontSize: widget.size * 0.065,
                        color: isDark ? AppColors.textSecondary : AppColors.textSecondaryLight,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Paints the 270° arc gauge with track and progress.
class _ArcPainter extends CustomPainter {
  final double ratio;
  final Color color;
  final bool isDark;

  const _ArcPainter({
    required this.ratio,
    required this.color,
    required this.isDark,
  });

  static const double _sweepAngle = 270.0 * math.pi / 180;
  static const double _startAngle = 135.0 * math.pi / 180;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.58);
    final radius = size.width * 0.42;
    final strokeWidth = size.width * 0.055;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Track (background arc)
    final trackPaint = Paint()
      ..color = (isDark ? Colors.white : Colors.black).withOpacity(0.07)
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, _startAngle, _sweepAngle, false, trackPaint);

    if (ratio <= 0) return;

    // Progress arc with gradient
    final progressSweep = _sweepAngle * ratio;
    final gradShader = SweepGradient(
      startAngle: _startAngle,
      endAngle: _startAngle + progressSweep,
      colors: [color.withOpacity(0.6), color],
      stops: const [0.0, 1.0],
    ).createShader(rect);

    final progressPaint = Paint()
      ..shader = gradShader
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, _startAngle, progressSweep, false, progressPaint);

    // Tip glow dot
    final endAngle = _startAngle + progressSweep;
    final dotX = center.dx + radius * math.cos(endAngle);
    final dotY = center.dy + radius * math.sin(endAngle);

    canvas.drawCircle(
      Offset(dotX, dotY),
      strokeWidth * 0.5,
      Paint()
        ..color = color
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawCircle(
      Offset(dotX, dotY),
      strokeWidth * 0.35,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _ArcPainter old) =>
      old.ratio != ratio || old.color != color;
}
