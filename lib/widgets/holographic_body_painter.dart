/// Anatomy Body Animation Widget
/// Uses real anatomical skeleton images with coded animations:
/// 1. Full body skeleton appears with a scan line sweep
/// 2. Zooms into the affected body part (neck, spine, head, etc.)
/// 3. Shows the detailed anatomy image with red glow overlay
/// 4. Timeframe text fades in
/// 5. Content card slides up
///
/// All animations (scan, zoom, glow, transitions) are coded in Flutter.
/// Images are static assets generated and bundled with the app.
library;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';


const Map<String, String> _detailAssets = {
  'head': 'assets/anatomy/skeleton_head.png',
  'eyes': 'assets/anatomy/skeleton_eyes.png',
  'neck': 'assets/anatomy/skeleton_neck.png',
  'shoulders': 'assets/anatomy/skeleton_shoulders.png',
  'upper_spine': 'assets/anatomy/skeleton_upper_spine.png',
  'lower_spine': 'assets/anatomy/skeleton_lower_spine.png',
  'hips': 'assets/anatomy/skeleton_hips.png',
};

const String _fullBodyAsset = 'assets/anatomy/skeleton_full_body.png';


class HolographicBodyWidget extends StatefulWidget {
  final String painLocation;
  final String bendDirection;
  final int bendIntensity;
  final String severity;
  final bool animate;
  final VoidCallback? onAnimationComplete;

  const HolographicBodyWidget({
    super.key,
    required this.painLocation,
    required this.bendDirection,
    this.bendIntensity = 50,
    this.severity = 'medium',
    this.animate = false,
    this.onAnimationComplete,
  });

  @override
  State<HolographicBodyWidget> createState() => _HolographicBodyWidgetState();
}

class _HolographicBodyWidgetState extends State<HolographicBodyWidget>
    with TickerProviderStateMixin {
  // Phase 1: Scan line sweeps over full body (0→1)
  late AnimationController _scanCtrl;
  late Animation<double> _scanAnim;

  // Phase 2: Zoom from full body to detail (0→1)
  late AnimationController _zoomCtrl;
  late Animation<double> _zoomAnim;
  late Animation<double> _fadeOutFullBody;
  late Animation<double> _fadeInDetail;

  // Phase 3: Pulsing glow on the detail image (loops)
  late AnimationController _glowCtrl;
  late Animation<double> _glowAnim;

  bool _scanDone = false;
  bool _zoomDone = false;

  @override
  void initState() {
    super.initState();

    // Phase 1: Scan (1.5s)
    _scanCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _scanAnim = CurvedAnimation(parent: _scanCtrl, curve: Curves.linear);
    _scanCtrl.addStatusListener((s) {
      if (s == AnimationStatus.completed) {
        setState(() => _scanDone = true);
        _zoomCtrl.forward();
      }
    });

    // Phase 2: Zoom transition (1s)
    _zoomCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _zoomAnim = CurvedAnimation(parent: _zoomCtrl, curve: Curves.easeInOutCubic);
    _fadeOutFullBody = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _zoomCtrl,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
      ),
    );
    _fadeInDetail = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _zoomCtrl,
        curve: const Interval(0.3, 1.0, curve: Curves.easeIn),
      ),
    );
    _zoomCtrl.addStatusListener((s) {
      if (s == AnimationStatus.completed) {
        setState(() => _zoomDone = true);
        _glowCtrl.repeat(reverse: true);
        widget.onAnimationComplete?.call();
      }
    });

    // Phase 3: Glow pulse (loops)
    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _glowAnim = Tween<double>(begin: 0.3, end: 0.8).animate(
      CurvedAnimation(parent: _glowCtrl, curve: Curves.easeInOut),
    );

    if (widget.animate) {
      _scanCtrl.forward();
    }
  }

  @override
  void didUpdateWidget(HolographicBodyWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.animate && !oldWidget.animate) {
      _reset();
      _scanCtrl.forward();
    } else if (!widget.animate && oldWidget.animate) {
      _reset();
    }

    if (widget.painLocation != oldWidget.painLocation) {
      _reset();
      if (widget.animate) _scanCtrl.forward();
    }
  }

  void _reset() {
    _scanDone = false;
    _zoomDone = false;
    _scanCtrl.reset();
    _zoomCtrl.reset();
    _glowCtrl.stop();
    _glowCtrl.reset();
  }

  @override
  void dispose() {
    _scanCtrl.dispose();
    _zoomCtrl.dispose();
    _glowCtrl.dispose();
    super.dispose();
  }

  /// Get the zoom alignment offset for each pain location
  Alignment _zoomAlignment() {
    switch (widget.painLocation) {
      case 'head':
      case 'eyes':
        return const Alignment(0, -0.8); // top
      case 'neck':
        return const Alignment(0, -0.5);
      case 'shoulders':
        return const Alignment(0, -0.3);
      case 'upper_spine':
        return const Alignment(0, 0.0);
      case 'lower_spine':
        return const Alignment(0, 0.3);
      case 'hips':
        return const Alignment(0, 0.5);
      default:
        return Alignment.center;
    }
  }

  Color _severityGlowColor() {
    switch (widget.severity.toLowerCase()) {
      case 'high':
        return AppColors.accentRed;
      case 'medium':
        return AppColors.accentAmber;
      default:
        return AppColors.accentGreen;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final detailAsset = _detailAssets[widget.painLocation] ?? _detailAssets['neck']!;
    final glowColor = _severityGlowColor();

    return AnimatedBuilder(
      animation: Listenable.merge([_scanAnim, _zoomAnim, _glowAnim]),
      builder: (context, child) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Container(
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF0A0A1A)
                  : const Color(0xFF1A1A2E),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (!_zoomDone)
                  Opacity(
                    opacity: _scanDone ? _fadeOutFullBody.value : 1.0,
                    child: Transform.scale(
                      scale: 1.0 + (_scanDone ? _zoomAnim.value * 1.5 : 0),
                      alignment: _zoomAlignment(),
                      child: Image.asset(
                        _fullBodyAsset,
                        fit: BoxFit.contain,
                        color: Colors.white.withValues(alpha: 0.85),
                        colorBlendMode: BlendMode.modulate,
                      ),
                    ),
                  ),

                if (!_scanDone)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: CustomPaint(
                      painter: _ScanLinePainter(
                        progress: _scanAnim.value,
                        color: isDark
                            ? AppColors.accentCyan
                            : AppColors.primaryViolet,
                      ),
                    ),
                  ),

                if (_scanDone)
                  Opacity(
                    opacity: _fadeInDetail.value,
                    child: Transform.scale(
                      scale: 0.5 + _zoomAnim.value * 0.5,
                      child: Image.asset(
                        detailAsset,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),

                if (_zoomDone)
                  Center(
                    child: Container(
                      width: 180,
                      height: 180,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            glowColor.withValues(alpha: _glowAnim.value * 0.4),
                            glowColor.withValues(alpha: _glowAnim.value * 0.1),
                            Colors.transparent,
                          ],
                          stops: const [0.0, 0.5, 1.0],
                        ),
                      ),
                    ),
                  ),

                CustomPaint(
                  painter: _GridOverlayPainter(isDark: isDark),
                ),

                ..._buildCornerMarkers(isDark),

                if (!_scanDone)
                  Positioned(
                    bottom: 16,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.accentCyan.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 12,
                              height: 12,
                              child: CircularProgressIndicator(
                                strokeWidth: 1.5,
                                value: _scanAnim.value,
                                color: AppColors.accentCyan,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'SCANNING POSTURE DATA... ${(_scanAnim.value * 100).toInt()}%',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: AppColors.accentCyan.withValues(alpha: 0.9),
                                letterSpacing: 1.0,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                if (_scanDone && !_zoomDone)
                  Positioned(
                    bottom: 16,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: glowColor.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Text(
                          'ANALYZING ${widget.painLocation.toUpperCase().replaceAll('_', ' ')}...',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: glowColor.withValues(alpha: 0.9),
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  List<Widget> _buildCornerMarkers(bool isDark) {
    final color = (isDark ? AppColors.accentCyan : AppColors.primaryViolet)
        .withValues(alpha: 0.4);
    const size = 16.0;
    const thickness = 1.5;
    const margin = 8.0;

    Widget marker(Alignment align) {
      return Positioned(
        top: align.y < 0 ? margin : null,
        bottom: align.y > 0 ? margin : null,
        left: align.x < 0 ? margin : null,
        right: align.x > 0 ? margin : null,
        child: SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _CornerPainter(color: color, thickness: thickness, align: align),
          ),
        ),
      );
    }

    return [
      marker(Alignment.topLeft),
      marker(Alignment.topRight),
      marker(Alignment.bottomLeft),
      marker(Alignment.bottomRight),
    ];
  }
}


class _ScanLinePainter extends CustomPainter {
  final double progress;
  final Color color;

  _ScanLinePainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final scanY = progress * size.height;
    final lineWidth = size.width;

    // Main bright scan line
    canvas.drawLine(
      Offset(0, scanY),
      Offset(lineWidth, scanY),
      Paint()
        ..color = color.withValues(alpha: 0.8)
        ..strokeWidth = 2.0,
    );

    // Glow above the scan line
    final glowPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.transparent,
          color.withValues(alpha: 0.05),
          color.withValues(alpha: 0.15),
          color.withValues(alpha: 0.05),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, scanY - 40, lineWidth, 80));
    canvas.drawRect(Rect.fromLTWH(0, scanY - 40, lineWidth, 80), glowPaint);

    // Scanned area tint (above the line)
    if (scanY > 0) {
      canvas.drawRect(
        Rect.fromLTWH(0, 0, lineWidth, scanY),
        Paint()..color = color.withValues(alpha: 0.03),
      );
    }
  }

  @override
  bool shouldRepaint(_ScanLinePainter old) => old.progress != progress;
}


class _GridOverlayPainter extends CustomPainter {
  final bool isDark;

  _GridOverlayPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = (isDark ? Colors.white : Colors.white).withValues(alpha: 0.04)
      ..strokeWidth = 0.5;

    const spacing = 30.0;
    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GridOverlayPainter old) => false;
}


class _CornerPainter extends CustomPainter {
  final Color color;
  final double thickness;
  final Alignment align;

  _CornerPainter({
    required this.color,
    required this.thickness,
    required this.align,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = thickness
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path();
    if (align == Alignment.topLeft) {
      path.moveTo(0, size.height * 0.6);
      path.lineTo(0, 0);
      path.lineTo(size.width * 0.6, 0);
    } else if (align == Alignment.topRight) {
      path.moveTo(size.width * 0.4, 0);
      path.lineTo(size.width, 0);
      path.lineTo(size.width, size.height * 0.6);
    } else if (align == Alignment.bottomLeft) {
      path.moveTo(0, size.height * 0.4);
      path.lineTo(0, size.height);
      path.lineTo(size.width * 0.6, size.height);
    } else {
      path.moveTo(size.width * 0.4, size.height);
      path.lineTo(size.width, size.height);
      path.lineTo(size.width, size.height * 0.4);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_CornerPainter old) => false;
}
