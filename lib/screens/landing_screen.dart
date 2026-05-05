/// Landing Screen
/// First screen on launch. Handles new-user personalization redirect,
/// animated hero section, "Scan to Connect" + "Continue with App" CTAs,
/// smart features list, and FAQ accordion.
library;

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/faq_accordion.dart';
import 'ble_scanning_screen.dart';
import 'personalize_screen.dart';
import 'dashboard_screen.dart'; // provides DashboardShell
import '../widgets/side_drawer.dart';


class _Feature {
  final String title;
  final String subtitle;
  final Color color;
  final IconData icon;
  const _Feature({
    required this.title,
    required this.subtitle,
    required this.color,
    required this.icon,
  });
}

const List<_Feature> _features = [
  _Feature(
    title: 'IST Real-Time Logs',
    subtitle: 'Every bad posture event stamped with accurate wall-clock time from the cap RTC.',
    color: AppColors.primaryViolet,
    icon: Icons.access_time_rounded,
  ),
  _Feature(
    title: 'AI Health Prediction',
    subtitle: 'Groq AI reads your full history to surface physiotherapy-grade health insights.',
    color: AppColors.accentGreen,
    icon: Icons.psychology_rounded,
  ),
  _Feature(
    title: 'Zero-Loss BLE Transfer',
    subtitle: 'ACK protocol ensures no log line is ever dropped during download.',
    color: AppColors.accentCyan,
    icon: Icons.bluetooth_connected_rounded,
  ),
  _Feature(
    title: 'Streak & Score Tracking',
    subtitle: 'Build lasting habits with daily posture scores, streaks, and a heatmap calendar.',
    color: AppColors.accentAmber,
    icon: Icons.local_fire_department_rounded,
  ),
];


class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key});

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen>
    with TickerProviderStateMixin {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  late AnimationController _floatCtrl;
  late Animation<double>   _floatAnim;
  late AnimationController _glowCtrl;
  late Animation<double>   _glowAnim;
  late AnimationController _ringCtrl;
  late Animation<double>   _ringAnim;

  @override
  void initState() {
    super.initState();

    _floatCtrl = AnimationController(
      vsync: this, duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
    _floatAnim = Tween<double>(begin: -10, end: 10).animate(
      CurvedAnimation(parent: _floatCtrl, curve: Curves.easeInOut),
    );

    _glowCtrl = AnimationController(
      vsync: this, duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _glowAnim = Tween<double>(begin: 0.3, end: 0.85).animate(
      CurvedAnimation(parent: _glowCtrl, curve: Curves.easeInOut),
    );

    _ringCtrl = AnimationController(
      vsync: this, duration: const Duration(seconds: 4),
    )..repeat();
    _ringAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _ringCtrl, curve: Curves.linear),
    );

    // New user → redirect to personalize after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<AppProvider>();
      if (provider.showOnboarding && provider.profile.name.isEmpty) {
        _showNewUserWelcome();
      }
    });
  }

  @override
  void dispose() {
    _floatCtrl.dispose();
    _glowCtrl.dispose();
    _ringCtrl.dispose();
    super.dispose();
  }


  Future<void> _showNewUserWelcome() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkCard : AppColors.lightSurface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: AppColors.primaryPurple.withOpacity(0.3),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryPurple.withOpacity(0.15),
                blurRadius: 40,
                spreadRadius: 4,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon
              Container(
                width: 64, height: 64,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primaryPurple, AppColors.accentCyan],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryPurple.withOpacity(0.4),
                      blurRadius: 20,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const Icon(Icons.waving_hand_rounded,
                    color: Colors.white, size: 30),
              ),
              const SizedBox(height: 20),
              Text(
                'Welcome to PostureCap!',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: isDark ? AppColors.textPrimary : AppColors.textPrimaryLight,
                  letterSpacing: -0.4,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                'Before you begin, let\'s personalize your experience so PostureCap knows who it\'s looking after.',
                style: TextStyle(
                  fontSize: 14,
                  height: 1.55,
                  color: isDark ? AppColors.textSecondary : AppColors.textSecondaryLight,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              // Personalize button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const PersonalizeScreen(),
                      ),
                    ).then((_) {
                      // Mark onboarding done after they return
                      context.read<AppProvider>().dismissOnboarding();
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Set Up My Profile  →',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              // Skip
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  context.read<AppProvider>().dismissOnboarding();
                },
                child: const Text(
                  'Skip for now',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),
      ).animate().scale(
            begin: const Offset(0.85, 0.85),
            end: const Offset(1.0, 1.0),
            duration: 350.ms,
            curve: Curves.easeOutBack,
          ),
    );
  }


  void _onScanTap() {
    HapticFeedback.lightImpact();
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (_, a1, a2) => const BLEScanningScreen(),
        transitionsBuilder: (_, animation, __, child) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.05),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
            child: child,
          ),
        ),
        transitionDuration: const Duration(milliseconds: 380),
      ),
    );
  }

  void _onContinueTap() {
    HapticFeedback.selectionClick();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, a1, a2) => const DashboardShell(),
        transitionsBuilder: (_, animation, __, child) => FadeTransition(
          opacity: animation,
          child: child,
        ),
        transitionDuration: const Duration(milliseconds: 380),
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    final isDark   = Theme.of(context).brightness == Brightness.dark;
    final bg       = isDark ? AppColors.darkBackground : const Color(0xFFF5F4FF);
    final surface  = isDark ? AppColors.darkSurface    : AppColors.lightSurface;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: bg,
      drawer: const AppSideDrawer(),
      body: Stack(
        children: [
          // Ambient background blobs
          _AmbientBackground(isDark: isDark),
          // Grid lines
          CustomPaint(
            painter: _GridPainter(isDark: isDark),
            size: MediaQuery.of(context).size,
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Brand mark
                      Row(
                        children: [
                          Container(
                            width: 8, height: 8,
                            decoration: BoxDecoration(
                              color: AppColors.primaryViolet,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'PostureCap',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: isDark
                                  ? AppColors.textPrimary
                                  : AppColors.textPrimaryLight,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ],
                      ).animate().fadeIn(duration: 500.ms).slideX(begin: -0.15),
                      // Drawer menu icon
                      GestureDetector(
                        onTap: () => _scaffoldKey.currentState?.openDrawer(),
                        child: Container(
                          width: 40, height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.primaryPurple.withOpacity(0.10),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.primaryPurple.withOpacity(0.18),
                            ),
                          ),
                          child: Icon(
                            Icons.menu_rounded,
                            color: isDark
                                ? AppColors.primaryViolet
                                : AppColors.primaryPurple,
                            size: 20,
                          ),
                        ),
                      ).animate().fadeIn(delay: 200.ms),
                    ],
                  ),
                ),

                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 28),

                          _HeroBlock(
                            floatAnim: _floatAnim,
                            glowAnim:  _glowAnim,
                            ringAnim:  _ringAnim,
                            isDark:    isDark,
                          ).animate().fadeIn(delay: 250.ms, duration: 700.ms),

                          const SizedBox(height: 8),

                          Center(
                            child: Text(
                              'Smart posture monitoring',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: isDark
                                    ? AppColors.textMuted
                                    : const Color(0xFF9090AA),
                                letterSpacing: 0.3,
                              ),
                            ),
                          ).animate().fadeIn(delay: 620.ms),

                          const SizedBox(height: 24),

                          _ScanButton(onTap: _onScanTap, isDark: isDark)
                              .animate()
                              .fadeIn(delay: 450.ms, duration: 600.ms)
                              .slideY(begin: 0.2),

                          const SizedBox(height: 12),

                          _ContinueButton(onTap: _onContinueTap, isDark: isDark)
                              .animate()
                              .fadeIn(delay: 550.ms, duration: 600.ms),

                          const SizedBox(height: 40),

                          _SectionLabel(
                            text: 'WHY POSTURECAP',
                            isDark: isDark,
                          ).animate().fadeIn(delay: 650.ms),
                          const SizedBox(height: 14),

                          ..._features.asMap().entries.map((e) =>
                            _FeatureCard(
                              feature: e.value,
                              isDark:  isDark,
                              surface: surface,
                            )
                            .animate()
                            .fadeIn(delay: (700 + e.key * 80).ms)
                            .slideX(begin: -0.1),
                          ),

                          const SizedBox(height: 36),

                          _StatsStrip(isDark: isDark)
                              .animate()
                              .fadeIn(delay: 1000.ms),

                          const SizedBox(height: 36),

                          _SectionLabel(
                            text: 'COMMON QUESTIONS',
                            isDark: isDark,
                          ).animate().fadeIn(delay: 1050.ms),
                          const SizedBox(height: 12),
                          const FaqAccordion(items: landingFaqItems)
                              .animate()
                              .fadeIn(delay: 1100.ms),

                          const SizedBox(height: 48),
                        ],
                      ),
                    ),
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


class _AmbientBackground extends StatelessWidget {
  final bool isDark;
  const _AmbientBackground({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Stack(
      children: [
        // Top-right blob
        Positioned(
          top: -80, right: -60,
          child: Container(
            width: 260, height: 260,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppColors.primaryPurple.withOpacity(isDark ? 0.18 : 0.10),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        // Bottom-left blob
        Positioned(
          bottom: size.height * 0.25, left: -80,
          child: Container(
            width: 200, height: 200,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppColors.accentCyan.withOpacity(isDark ? 0.10 : 0.07),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}


class _HeroBlock extends StatelessWidget {
  final Animation<double> floatAnim;
  final Animation<double> glowAnim;
  final Animation<double> ringAnim;
  final bool isDark;

  const _HeroBlock({
    required this.floatAnim,
    required this.glowAnim,
    required this.ringAnim,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        children: [
          SizedBox(
            height: 220,
            width: 220,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Rotating dashed ring
                AnimatedBuilder(
                  animation: ringAnim,
                  builder: (_, __) => Transform.rotate(
                    angle: ringAnim.value * 2 * math.pi,
                    child: SizedBox(
                      width: 200, height: 200,
                      child: CustomPaint(
                        painter: _DashedRingPainter(isDark: isDark),
                      ),
                    ),
                  ),
                ),
                // Glow
                AnimatedBuilder(
                  animation: glowAnim,
                  builder: (_, __) => Container(
                    width: 160, height: 160,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryPurple
                              .withOpacity(glowAnim.value * 0.45),
                          blurRadius: 70,
                          spreadRadius: 12,
                        ),
                        BoxShadow(
                          color: AppColors.accentCyan
                              .withOpacity(glowAnim.value * 0.15),
                          blurRadius: 50,
                          spreadRadius: 4,
                        ),
                      ],
                    ),
                  ),
                ),
                // Inner soft circle
                Container(
                  width: 150, height: 150,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.primaryPurple.withOpacity(isDark ? 0.18 : 0.10),
                        AppColors.primaryPurple.withOpacity(0.0),
                      ],
                    ),
                    border: Border.all(
                      color: AppColors.primaryPurple.withOpacity(0.2),
                      width: 1,
                    ),
                  ),
                ),
                // Floating cap
                AnimatedBuilder(
                  animation: floatAnim,
                  builder: (_, __) => Transform.translate(
                    offset: Offset(0, floatAnim.value),
                    child: const _CapIllustration(),
                  ),
                ),
                // Orbit dots
                AnimatedBuilder(
                  animation: ringAnim,
                  builder: (_, __) => SizedBox(
                    width: 200, height: 200,
                    child: CustomPaint(
                      painter: _OrbitDotsPainter(
                        progress: ringAnim.value,
                        isDark: isDark,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          // App name with gradient
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [AppColors.primaryViolet, AppColors.accentCyan],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ).createShader(bounds),
            child: const Text(
              'PostureCap',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w900,
                color: Colors.white, // overridden by shader
                letterSpacing: -1.0,
              ),
            ),
          ),
        ],
      ),
    );
  }
  
}


class _ScanButton extends StatefulWidget {
  final VoidCallback onTap;
  final bool isDark;
  const _ScanButton({required this.onTap, required this.isDark});

  @override
  State<_ScanButton> createState() => _ScanButtonState();
}

class _ScanButtonState extends State<_ScanButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;
  late Animation<double> _glow;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 120));
    _scale = Tween<double>(begin: 1.0, end: 0.94)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
    _glow = Tween<double>(begin: 0.5, end: 0.9)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _ctrl.forward(),
      onTapUp:   (_) async {
        await _ctrl.reverse();
        widget.onTap();
      },
      onTapCancel: () => _ctrl.reverse(),
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, child) => Transform.scale(
          scale: _scale.value,
          child: child,
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 17),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF6B4CC4), Color(0xFF9B7BEE), Color(0xFF4FC3F7)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryPurple.withOpacity(0.45),
                blurRadius: 24,
                offset: const Offset(0, 8),
                spreadRadius: -2,
              ),
              BoxShadow(
                color: AppColors.accentCyan.withOpacity(0.15),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.bluetooth_searching_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 13),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Scan to Connect',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      letterSpacing: -0.2,
                    ),
                  ),
                  Text(
                    'Find your PostureCap via Bluetooth',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 13),
              const Icon(
                Icons.arrow_forward_rounded,
                color: Colors.white70,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }
}


class _ContinueButton extends StatefulWidget {
  final VoidCallback onTap;
  final bool isDark;
  const _ContinueButton({required this.onTap, required this.isDark});

  @override
  State<_ContinueButton> createState() => _ContinueButtonState();
}

class _ContinueButtonState extends State<_ContinueButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;
  bool _hovered = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 120));
    _scale = Tween<double>(begin: 1.0, end: 0.96)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final borderColor = AppColors.primaryPurple.withOpacity(
      widget.isDark ? 0.35 : 0.25,
    );

    return GestureDetector(
      onTapDown: (_) {
        _ctrl.forward();
        setState(() => _hovered = true);
      },
      onTapUp: (_) async {
        await _ctrl.reverse();
        setState(() => _hovered = false);
        widget.onTap();
      },
      onTapCancel: () {
        _ctrl.reverse();
        setState(() => _hovered = false);
      },
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, child) => Transform.scale(scale: _scale.value, child: child),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 15),
          decoration: BoxDecoration(
            color: _hovered
                ? AppColors.primaryPurple.withOpacity(0.06)
                : (widget.isDark
                    ? AppColors.darkCard.withOpacity(0.7)
                    : Colors.white.withOpacity(0.8)),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: borderColor, width: 1.2),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primaryViolet.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.primaryViolet.withOpacity(0.18),
                  ),
                ),
                child: Icon(
                  Icons.dashboard_outlined,
                  color: AppColors.primaryViolet,
                  size: 18,
                ),
              ),
              const SizedBox(width: 13),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Continue with App',
                    style: TextStyle(
                      color: widget.isDark
                          ? AppColors.textPrimary
                          : AppColors.textPrimaryLight,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      letterSpacing: -0.2,
                    ),
                  ),
                  Text(
                    'View history & insights without cap',
                    style: TextStyle(
                      color: widget.isDark
                          ? AppColors.textMuted
                          : const Color(0xFF9090AA),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 13),
              Icon(
                Icons.arrow_forward_ios_rounded,
                color: AppColors.primaryViolet.withOpacity(0.6),
                size: 14,
              ),
              const SizedBox(width: 16),
            ],
          ),
        ),
      ),
    );
  }
}


class _SectionLabel extends StatelessWidget {
  final String text;
  final bool isDark;
  const _SectionLabel({required this.text, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 3, height: 14,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.primaryViolet, AppColors.accentCyan],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          text,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.4,
            color: isDark ? AppColors.textSecondary : const Color(0xFF8888AA),
          ),
        ),
      ],
    );
  }
}


class _FeatureCard extends StatelessWidget {
  final _Feature feature;
  final bool isDark;
  final Color surface;

  const _FeatureCard({
    required this.feature,
    required this.isDark,
    required this.surface,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.darkCard
            : Colors.white.withOpacity(0.85),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: feature.color.withOpacity(isDark ? 0.18 : 0.12),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: feature.color.withOpacity(isDark ? 0.05 : 0.06),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: feature.color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: feature.color.withOpacity(0.18),
                width: 1,
              ),
            ),
            child: Icon(feature.icon, color: feature.color, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  feature.title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isDark
                        ? AppColors.textPrimary
                        : AppColors.textPrimaryLight,
                    letterSpacing: -0.1,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  feature.subtitle,
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.45,
                    color: isDark
                        ? AppColors.textSecondary
                        : AppColors.textSecondaryLight,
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


class _StatsStrip extends StatelessWidget {
  final bool isDark;
  const _StatsStrip({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 6),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.primaryPurple.withOpacity(0.08)
            : AppColors.primaryPurple.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primaryPurple.withOpacity(0.12),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          _StatItem(value: '20°',    label: 'Bad posture\nthreshold', isDark: isDark),
          _Divider(),
          _StatItem(value: 'BLE',    label: 'Wireless\nconnection',   isDark: isDark),
          _Divider(),
          _StatItem(value: 'IST',    label: 'Real-time\nstamping',    isDark: isDark),
          _Divider(),
          _StatItem(value: 'AI',     label: 'Health\ninsights',       isDark: isDark),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String value;
  final String label;
  final bool isDark;
  const _StatItem({required this.value, required this.label, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          ShaderMask(
            shaderCallback: (b) => const LinearGradient(
              colors: [AppColors.primaryViolet, AppColors.accentCyan],
            ).createShader(b),
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                letterSpacing: -0.5,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10,
              height: 1.35,
              color: isDark ? AppColors.textMuted : const Color(0xFF9090AA),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1, height: 36,
      color: AppColors.primaryPurple.withOpacity(0.15),
    );
  }
}


class _CapIllustration extends StatelessWidget {
  const _CapIllustration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 110,
      height: 110,
      child: CustomPaint(painter: _CapPainter()),
    );
  }
}

class _CapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Shadow
    final shadowPaint = Paint()
      ..color = const Color(0xFF7C5CBF).withOpacity(0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.82), width: w * 0.75, height: h * 0.12),
      shadowPaint,
    );

    // Brim
    final brimPaint = Paint()
      ..shader = LinearGradient(
        colors: [const Color(0xFF9B7BEE), const Color(0xFF6B4CC4)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, h * 0.6, w, h * 0.3))
      ..style = PaintingStyle.fill;
    final brimPath = Path()
      ..moveTo(w * 0.05, h * 0.70)
      ..quadraticBezierTo(w * 0.5, h * 0.84, w * 0.95, h * 0.70)
      ..quadraticBezierTo(w * 0.95, h * 0.77, w * 0.5, h * 0.88)
      ..quadraticBezierTo(w * 0.05, h * 0.77, w * 0.05, h * 0.70);
    canvas.drawPath(brimPath, brimPaint);

    // Cap dome
    final capPaint = Paint()
      ..shader = LinearGradient(
        colors: [const Color(0xFFBEAEFF), const Color(0xFF7C5CBF)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(w * 0.1, h * 0.08, w * 0.8, h * 0.65))
      ..style = PaintingStyle.fill;
    final capPath = Path()
      ..moveTo(w * 0.12, h * 0.66)
      ..quadraticBezierTo(w * 0.12, h * 0.18, w * 0.5, h * 0.06)
      ..quadraticBezierTo(w * 0.88, h * 0.18, w * 0.88, h * 0.66)
      ..close();
    canvas.drawPath(capPath, capPaint);

    // Sweatband stripe
    final stripePaint = Paint()
      ..color = const Color(0xFF6B4CC4).withOpacity(0.6)
      ..style = PaintingStyle.fill;
    canvas.drawRect(
      Rect.fromLTWH(w * 0.12, h * 0.60, w * 0.76, h * 0.06),
      stripePaint,
    );

    // Button on top
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.08), w * 0.045,
      Paint()..color = const Color(0xFFEAEAFF),
    );

    // Sensor LED dot
    final ledPaint = Paint()
      ..color = const Color(0xFF4FC3F7)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    canvas.drawCircle(Offset(w * 0.5, h * 0.42), w * 0.055, ledPaint);
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.42), w * 0.03,
      Paint()..color = Colors.white,
    );

    // Shine
    final shinePaint = Paint()
      ..color = Colors.white.withOpacity(0.22)
      ..style = PaintingStyle.fill;
    final shinePath = Path()
      ..moveTo(w * 0.28, h * 0.16)
      ..quadraticBezierTo(w * 0.34, h * 0.10, w * 0.50, h * 0.08)
      ..quadraticBezierTo(w * 0.56, h * 0.20, w * 0.38, h * 0.28)
      ..close();
    canvas.drawPath(shinePath, shinePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}


class _DashedRingPainter extends CustomPainter {
  final bool isDark;
  const _DashedRingPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;
    final paint  = Paint()
      ..color  = AppColors.primaryPurple.withOpacity(isDark ? 0.25 : 0.18)
      ..strokeWidth = 1.2
      ..style  = PaintingStyle.stroke;

    const dashCount = 24;
    const gapFrac   = 0.4;
    for (int i = 0; i < dashCount; i++) {
      final startAngle = (i / dashCount) * 2 * math.pi;
      final sweepAngle = (1 - gapFrac) / dashCount * 2 * math.pi;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle, sweepAngle, false, paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRingPainter old) => old.isDark != isDark;
}


class _OrbitDotsPainter extends CustomPainter {
  final double progress;
  final bool isDark;
  const _OrbitDotsPainter({required this.progress, required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;

    final dots = [
      (color: AppColors.accentCyan,   offset: 0.0),
      (color: AppColors.accentGreen,  offset: 0.33),
      (color: AppColors.accentAmber,  offset: 0.66),
    ];

    for (final dot in dots) {
      final angle = (progress + dot.offset) * 2 * math.pi;
      final pos   = center + Offset(math.cos(angle), math.sin(angle)) * radius;
      canvas.drawCircle(
        pos, 4,
        Paint()
          ..color = dot.color.withOpacity(0.85)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
      canvas.drawCircle(pos, 2.5, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant _OrbitDotsPainter old) =>
      old.progress != progress;
}


class _GridPainter extends CustomPainter {
  final bool isDark;
  const _GridPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.primaryPurple.withOpacity(isDark ? 0.035 : 0.05)
      ..strokeWidth = 0.5
      ..style = PaintingStyle.stroke;

    const step = 44.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }

    final dotPaint = Paint()
      ..color = AppColors.primaryPurple.withOpacity(isDark ? 0.10 : 0.08)
      ..style = PaintingStyle.fill;
    for (double x = 0; x < size.width; x += step) {
      for (double y = 0; y < size.height; y += step) {
        canvas.drawCircle(Offset(x, y), 1.2, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter old) => old.isDark != isDark;
}
