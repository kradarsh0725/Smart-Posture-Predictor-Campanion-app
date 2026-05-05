/// BLE Scanning Screen
/// Full-screen animated screen triggered by tapping "Scan to Connect".
/// Shows animated phone→cap connection graphic with dotted traveling line,
/// status pill updates, and auto-navigates to Dashboard on success.
library;

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../theme/app_theme.dart';
import '../services/ble_service.dart';
import 'dashboard_screen.dart';

/// Maps BleConnectionState to a human-readable status message.
String _stateLabel(BleConnectionState s) {
  switch (s) {
    case BleConnectionState.scanning:
      return 'Scanning for PostureCap...';
    case BleConnectionState.connecting:
      return 'Connecting...';
    case BleConnectionState.connected:
    case BleConnectionState.syncing:
      return 'Connected! Syncing time...';
    case BleConnectionState.ready:
      return 'Ready!';
    case BleConnectionState.failed:
      return 'Device not found.';
    default:
      return 'Initializing...';
  }
}

/// Animated BLE scanning and connection screen.
class BLEScanningScreen extends StatefulWidget {
  const BLEScanningScreen({super.key});

  @override
  State<BLEScanningScreen> createState() => _BLEScanningScreenState();
}

class _BLEScanningScreenState extends State<BLEScanningScreen>
    with TickerProviderStateMixin {
  // Dot traveling animation
  late AnimationController _dotCtrl;
  // Pulse ring
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  bool _navigated = false;

  @override
  void initState() {
    super.initState();

    _dotCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.6, end: 1.0)
        .animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));

    // Start BLE scan
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BleService>().startScan();
    });
  }

  @override
  void dispose() {
    _dotCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _navigateToDashboard() {
    if (_navigated) return;
    _navigated = true;
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, a1, a2) => const DashboardShell(),
          transitionsBuilder: (_, animation, __, child) {
            return FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.97, end: 1.0).animate(
                  CurvedAnimation(parent: animation, curve: Curves.easeOut),
                ),
                child: child,
              ),
            );
          },
          transitionDuration: const Duration(milliseconds: 500),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ble = context.watch<BleService>();
    final state = ble.state;

    // Auto navigate when ready
    if (state == BleConnectionState.ready && !_navigated) {
      _navigateToDashboard();
    }

    final isError = state == BleConnectionState.failed;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      body: Stack(
        children: [
          // Animated background particles
          CustomPaint(
            painter: _ParticlePainter(animation: _dotCtrl, isDark: isDark),
            size: MediaQuery.of(context).size,
          ),
          // Content
          SafeArea(
            child: Column(
              children: [
                // Back button
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkCard
                              : AppColors.lightCard,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDark
                                ? AppColors.darkBorder
                                : AppColors.lightBorder,
                          ),
                        ),
                        child: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 16,
                          color: isDark
                              ? AppColors.textPrimary
                              : AppColors.textPrimaryLight,
                        ),
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                // Brand label
                Text(
                  'POSTURECAP',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 3.0,
                    color: AppColors.primaryViolet,
                  ),
                ).animate().fadeIn(duration: 600.ms),
                const SizedBox(height: 48),
                // Main animation: phone ↔ cap
                SizedBox(
                  height: 140,
                  child: _ConnectionAnimation(
                    dotCtrl: _dotCtrl,
                    pulseAnim: _pulseAnim,
                    state: state,
                    isDark: isDark,
                  ),
                ),
                const SizedBox(height: 48),
                // Status title
                Text(
                  state == BleConnectionState.ready
                      ? 'Finding PostureCap...'
                      : 'Finding PostureCap...',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppColors.textPrimary : AppColors.textPrimaryLight,
                    letterSpacing: -0.3,
                  ),
                ).animate().fadeIn(delay: 200.ms),
                const SizedBox(height: 10),
                Text(
                  'Make sure cap BLE mode is active',
                  style: TextStyle(
                    fontSize: 14,
                    color: isDark ? AppColors.textSecondary : AppColors.textSecondaryLight,
                  ),
                ).animate().fadeIn(delay: 300.ms),
                const SizedBox(height: 32),
                // Status pill
                _StatusPill(state: state, isDark: isDark)
                    .animate()
                    .fadeIn(delay: 400.ms),
                const SizedBox(height: 16),
                // Auto time sync label
                Text(
                  'Auto time sync on successful connect',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? AppColors.textMuted : AppColors.textSecondaryLight,
                  ),
                ).animate().fadeIn(delay: 500.ms),
                // Retry button on failure
                if (isError) ...[
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () {
                      _navigated = false;
                      context.read<BleService>().startScan();
                    },
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Retry Scan'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryPurple,
                      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                  ).animate().fadeIn(delay: 200.ms).scale(begin: const Offset(0.9, 0.9)),
                ],
                const Spacer(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}


/// Animated graphic showing phone icon, traveling dots, and cap icon.
class _ConnectionAnimation extends StatelessWidget {
  final AnimationController dotCtrl;
  final Animation<double> pulseAnim;
  final BleConnectionState state;
  final bool isDark;

  const _ConnectionAnimation({
    required this.dotCtrl,
    required this.pulseAnim,
    required this.state,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final isConnected = state == BleConnectionState.connected ||
        state == BleConnectionState.syncing ||
        state == BleConnectionState.ready;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Phone icon with pulse
        AnimatedBuilder(
          animation: pulseAnim,
          builder: (_, __) => Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.primaryPurple
                    .withOpacity(isConnected ? 0.9 : 0.5),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryPurple
                      .withOpacity(pulseAnim.value * 0.3),
                  blurRadius: 20,
                  spreadRadius: 4,
                ),
              ],
              color: isDark
                  ? AppColors.darkCard
                  : AppColors.lightCard,
            ),
            child: Icon(
              Icons.smartphone_rounded,
              color: AppColors.primaryViolet,
              size: 30,
            ),
          ),
        ),
        const SizedBox(width: 16),
        // Traveling dots
        SizedBox(
          width: 100,
          child: AnimatedBuilder(
            animation: dotCtrl,
            builder: (_, __) => CustomPaint(
              painter: _TravelingDotsPainter(
                progress: dotCtrl.value,
                isDark: isDark,
                isActive: state == BleConnectionState.scanning ||
                    state == BleConnectionState.connecting,
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        // Cap icon
        AnimatedBuilder(
          animation: pulseAnim,
          builder: (_, __) => Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: isConnected
                    ? AppColors.accentGreen.withOpacity(0.9)
                    : AppColors.primaryPurple.withOpacity(0.3),
                width: 2,
              ),
              boxShadow: isConnected
                  ? [
                      BoxShadow(
                        color: AppColors.accentGreen
                            .withOpacity(pulseAnim.value * 0.4),
                        blurRadius: 20,
                        spreadRadius: 4,
                      )
                    ]
                  : null,
              color: isDark
                  ? AppColors.darkCard
                  : AppColors.lightCard,
            ),
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: _SmallCapIcon(),
            ),
          ),
        ),
      ],
    );
  }
}

/// Tiny cap icon for the scanning animation.
class _SmallCapIcon extends StatelessWidget {
  const _SmallCapIcon();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _SmallCapPainter());
  }
}

class _SmallCapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final paint = Paint()
      ..color = AppColors.primaryViolet
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(w * 0.05, h * 0.7)
      ..quadraticBezierTo(w * 0.5, h * 0.85, w * 0.95, h * 0.7)
      ..quadraticBezierTo(w * 0.9, h * 0.2, w * 0.5, h * 0.05)
      ..quadraticBezierTo(w * 0.1, h * 0.2, w * 0.05, h * 0.7)
      ..close();
    canvas.drawPath(path, paint);

    final brimPaint = Paint()
      ..color = AppColors.primaryViolet.withOpacity(0.6)
      ..style = PaintingStyle.fill;
    final brim = Path()
      ..moveTo(0, h * 0.7)
      ..quadraticBezierTo(w * 0.5, h * 0.9, w, h * 0.7)
      ..quadraticBezierTo(w * 0.5, h * 0.78, 0, h * 0.7)
      ..close();
    canvas.drawPath(brim, brimPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

/// Painter for traveling dots between phone and cap icons.
class _TravelingDotsPainter extends CustomPainter {
  final double progress;
  final bool isDark;
  final bool isActive;

  const _TravelingDotsPainter({
    required this.progress,
    required this.isDark,
    required this.isActive,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const numDots = 5;
    final centerY = size.height / 2;

    // Static dashed line
    final linePaint = Paint()
      ..color = AppColors.primaryPurple.withOpacity(0.2)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    const dashWidth = 6.0;
    const dashGap = 5.0;
    double x = 0;
    while (x < size.width) {
      canvas.drawLine(
        Offset(x, centerY),
        Offset(math.min(x + dashWidth, size.width), centerY),
        linePaint,
      );
      x += dashWidth + dashGap;
    }

    if (!isActive) return;

    // Traveling dots
    for (int i = 0; i < numDots; i++) {
      final t = (progress + i / numDots) % 1.0;
      final dotX = t * size.width;
      final opacity = (math.sin(t * math.pi)).clamp(0.2, 1.0);

      canvas.drawCircle(
        Offset(dotX, centerY),
        4,
        Paint()
          ..color = AppColors.primaryViolet.withOpacity(opacity)
          ..style = PaintingStyle.fill,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TravelingDotsPainter old) =>
      old.progress != progress || old.isActive != isActive;
}


/// Animated status capsule pill showing current BLE state.
class _StatusPill extends StatelessWidget {
  final BleConnectionState state;
  final bool isDark;

  const _StatusPill({required this.state, required this.isDark});

  @override
  Widget build(BuildContext context) {
    Color pillColor;
    Color textColor;

    switch (state) {
      case BleConnectionState.ready:
        pillColor = AppColors.accentGreen.withOpacity(0.15);
        textColor = AppColors.accentGreen;
        break;
      case BleConnectionState.failed:
        pillColor = AppColors.accentRed.withOpacity(0.15);
        textColor = AppColors.accentRed;
        break;
      default:
        pillColor = AppColors.primaryPurple.withOpacity(0.15);
        textColor = AppColors.primaryViolet;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      decoration: BoxDecoration(
        color: pillColor,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: textColor.withOpacity(0.3), width: 1),
      ),
      child: Text(
        _stateLabel(state),
        style: TextStyle(
          color: textColor,
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
    );
  }
}


/// Subtle floating particle background using CustomPainter.
class _ParticlePainter extends CustomPainter {
  final Animation<double> animation;
  final bool isDark;

  const _ParticlePainter({required this.animation, required this.isDark})
      : super(repaint: animation);

  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(42);
    final paint = Paint()
      ..style = PaintingStyle.fill;

    for (int i = 0; i < 40; i++) {
      final baseX = rng.nextDouble() * size.width;
      final baseY = rng.nextDouble() * size.height;
      final offset = math.sin((animation.value + i * 0.1) * math.pi * 2) * 6;
      final radius = 1.5 + rng.nextDouble() * 2;

      paint.color = AppColors.primaryPurple
          .withOpacity(isDark ? 0.15 : 0.1);
      canvas.drawCircle(Offset(baseX, baseY + offset), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ParticlePainter old) => true;
}
