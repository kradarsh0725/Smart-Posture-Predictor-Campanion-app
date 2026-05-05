/// PostureCapWidget
/// Animated cap illustration for the dashboard, replacing the score arc.
/// Shows a floating cap with color and glow based on today's posture status.
///
/// Usage in your dashboard screen — swap PostureScoreArc(...) for:
///
///   PostureCapWidget(
///     badEventsToday: provider.todayBadEvents,
///     isConnected: ble.state == BleConnectionState.ready,
///   )
library;

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Animated cap status widget for the dashboard.
///
/// Parameters:
/// - [badEventsToday]: Number of bad posture events today (0 = 100% good).
/// - [isConnected]:    Whether the cap is currently connected.
/// - [size]:           Widget width. Height is proportional. Defaults to 200.
class PostureCapWidget extends StatefulWidget {
  final int  badEventsToday;
  final bool isConnected;
  final double size;

  const PostureCapWidget({
    super.key,
    required this.badEventsToday,
    required this.isConnected,
    this.size = 200,
  });

  @override
  State<PostureCapWidget> createState() => _PostureCapWidgetState();
}

class _PostureCapWidgetState extends State<PostureCapWidget>
    with TickerProviderStateMixin {
  // Float (up-down bobbing)
  late AnimationController _floatCtrl;
  late Animation<double>   _floatAnim;

  // Pulse glow
  late AnimationController _glowCtrl;
  late Animation<double>   _glowAnim;

  // Tilt (bad posture shake)
  late AnimationController _tiltCtrl;
  late Animation<double>   _tiltAnim;

  @override
  void initState() {
    super.initState();

    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);
    _floatAnim = Tween<double>(begin: -6, end: 6).animate(
      CurvedAnimation(parent: _floatCtrl, curve: Curves.easeInOut),
    );

    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _glowAnim = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _glowCtrl, curve: Curves.easeInOut),
    );

    _tiltCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _tiltAnim = Tween<double>(begin: 0, end: 0).animate(_tiltCtrl);

    _updateTilt();
  }

  @override
  void didUpdateWidget(PostureCapWidget old) {
    super.didUpdateWidget(old);
    // Re-evaluate tilt whenever bad-event count OR connection state changes.
    if (old.badEventsToday != widget.badEventsToday ||
        old.isConnected != widget.isConnected) {
      _updateTilt();
    }
  }

  void _updateTilt() {
    // When disconnected → animate back to upright centre (0°).
    // When connected → scale 0.45° per event, clamped at 18° max (reached at 40 events).
    final tiltDeg = widget.isConnected
        ? (widget.badEventsToday * 0.45).clamp(0.0, 18.0)
        : 0.0;
    _tiltAnim = Tween<double>(
      begin: _tiltAnim.value,
      end:   tiltDeg * math.pi / 180,
    ).animate(CurvedAnimation(parent: _tiltCtrl, curve: Curves.elasticOut));
    _tiltCtrl
      ..reset()
      ..forward();
  }

  @override
  void dispose() {
    _floatCtrl.dispose();
    _glowCtrl.dispose();
    _tiltCtrl.dispose();
    super.dispose();
  }

  Color get _statusColor {
    if (!widget.isConnected)        return AppColors.textMuted;
    if (widget.badEventsToday == 0) return AppColors.accentGreen;
    if (widget.badEventsToday < 5)  return AppColors.accentAmber;
    return AppColors.accentRed;
  }

  String get _statusLabel {
    if (!widget.isConnected)        return 'Cap Offline';
    if (widget.badEventsToday == 0) return 'Perfect posture today!';
    if (widget.badEventsToday == 1) return '1 bad event today';
    return '${widget.badEventsToday} bad events today';
  }

  String get _scoreLabel {
    if (!widget.isConnected) return '--';
    final score = (100 - widget.badEventsToday * 5).clamp(0, 100);
    return '$score%';
  }

  @override
  Widget build(BuildContext context) {
    final isDark  = Theme.of(context).brightness == Brightness.dark;
    final color   = _statusColor;

    return AnimatedBuilder(
      animation: Listenable.merge([_floatCtrl, _glowCtrl, _tiltCtrl]),
      builder: (_, __) {
        return SizedBox(
          width:  widget.size,
          height: widget.size * 1.0,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Transform.translate(
                offset: Offset(0, _floatAnim.value),
                child: Transform.rotate(
                  angle: _tiltAnim.value,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Glow behind cap
                      Container(
                        width:  widget.size * 0.60,
                        height: widget.size * 0.60,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: color.withOpacity(0.25 * _glowAnim.value),
                              blurRadius: widget.size * 0.35,
                              spreadRadius: widget.size * 0.05,
                            ),
                          ],
                        ),
                      ),
                      // Cap drawing
                      CustomPaint(
                        size: Size(widget.size * 0.75, widget.size * 0.48),
                        painter: _CapPainter(
                          color:  color,
                          isDark: isDark,
                          glow:   _glowAnim.value,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              SizedBox(height: widget.size * 0.06),

              Text(
                _scoreLabel,
                style: TextStyle(
                  fontSize:   widget.size * 0.17,
                  fontWeight: FontWeight.w800,
                  color:      isDark ? AppColors.textPrimary : AppColors.textPrimaryLight,
                  letterSpacing: -1,
                  height: 1.0,
                ),
              ),

              SizedBox(height: widget.size * 0.025),

              Text(
                _statusLabel,
                style: TextStyle(
                  fontSize:   widget.size * 0.07,
                  fontWeight: FontWeight.w500,
                  color:      color,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        );
      },
    );
  }
}


class _CapPainter extends CustomPainter {
  final Color color;
  final bool  isDark;
  final double glow;

  const _CapPainter({
    required this.color,
    required this.isDark,
    required this.glow,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final capBodyColor = isDark
        ? Color.lerp(const Color(0xFF2A2040), color, 0.25)!
        : Color.lerp(const Color(0xFFE8E4F8), color, 0.20)!;
    final brimColor = isDark
        ? Color.lerp(const Color(0xFF1E1830), color, 0.15)!
        : Color.lerp(const Color(0xFFD8D0F0), color, 0.15)!;

    final brimPaint = Paint()
      ..color = brimColor
      ..style = PaintingStyle.fill;

    final brimRect = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.72),
      width:  w,
      height: h * 0.22,
    );
    canvas.drawOval(brimRect, brimPaint);

    // Brim highlight
    final brimHighlight = Paint()
      ..color = color.withOpacity(0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawOval(brimRect, brimHighlight);

    final domePath = Path()
      ..moveTo(w * 0.18, h * 0.72)   // left of brim
      ..quadraticBezierTo(
          w * 0.10, h * 0.30,         // left curve control
          w * 0.38, h * 0.08)         // top-left
      ..lineTo(w * 0.62, h * 0.08)    // top edge
      ..quadraticBezierTo(
          w * 0.90, h * 0.30,         // right curve control
          w * 0.82, h * 0.72)         // right of brim
      ..close();

    final domePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end:   Alignment.bottomCenter,
        colors: [
          Color.lerp(capBodyColor, color, 0.30)!,
          capBodyColor,
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h))
      ..style = PaintingStyle.fill;
    canvas.drawPath(domePath, domePaint);

    // Dome border
    final domeBorder = Paint()
      ..color = color.withOpacity(0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawPath(domePath, domeBorder);

    final btnPaint = Paint()
      ..color = color.withOpacity(0.9)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(w * 0.5, h * 0.09), w * 0.038, btnPaint);

    final visorPath = Path()
      ..moveTo(w * 0.20, h * 0.68)
      ..quadraticBezierTo(w * 0.16, h * 0.55, w * 0.26, h * 0.48)
      ..lineTo(w * 0.74, h * 0.48)
      ..quadraticBezierTo(w * 0.84, h * 0.55, w * 0.80, h * 0.68)
      ..close();

    final visorPaint = Paint()
      ..color = color.withOpacity(0.22)
      ..style = PaintingStyle.fill;
    canvas.drawPath(visorPath, visorPaint);

    final ledPaint = Paint()
      ..color = color
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4 * glow)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(w * 0.62, h * 0.56), w * 0.028, ledPaint);
    // Bright core
    canvas.drawCircle(
      Offset(w * 0.62, h * 0.56),
      w * 0.016,
      Paint()..color = Colors.white.withOpacity(0.9),
    );
  }

  @override
  bool shouldRepaint(covariant _CapPainter old) =>
      old.color != color || old.glow != glow;
}
