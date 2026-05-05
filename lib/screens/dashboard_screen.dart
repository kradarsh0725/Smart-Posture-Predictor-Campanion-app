/// Dashboard Screen
/// Main screen of PostureCap. Shows posture score arc, streak, stat cards,
/// live sensor gauges, posture report summary, weekly bar chart, heatmap,
/// smart summary, and quick action buttons.
/// Also hosts the bottom tab navigation shell (Dashboard / Log / Insights).
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../services/ble_service.dart';
import '../theme/app_theme.dart';
import '../widgets/posture_score_arc.dart';
import '../widgets/posture_cap_widget.dart';
import '../widgets/live_gauge_bar.dart';
import '../widgets/chart_widgets.dart';
import '../widgets/heatmap_calendar.dart';
import '../widgets/side_drawer.dart';
import '../screens/ble_scanning_screen.dart';
import '../screens/ai_insights_screen.dart';
import '../screens/posture_log_screen.dart';


/// Root scaffold that hosts the bottom navigation bar + side drawer.
/// Switches between Dashboard, Log, and Insights tabs.
class DashboardShell extends StatefulWidget {
  const DashboardShell({super.key});

  @override
  State<DashboardShell> createState() => _DashboardShellState();
}

class _DashboardShellState extends State<DashboardShell> {
  int _tab = 0;
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  bool _onboardingShown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<AppProvider>();
      if (provider.showOnboarding && !_onboardingShown) {
        _onboardingShown = true;
        _showOnboarding();
      }
    });
  }

  void _showOnboarding() {
    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.7),
      builder: (_) => _OnboardingOverlay(
        onDismiss: () {
          Navigator.pop(context);
          context.read<AppProvider>().dismissOnboarding();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final tabs = [
      DashboardScreen(
        scaffoldKey: _scaffoldKey,
        onTabChange: (i) => setState(() => _tab = i),
      ),
      const PostureLogScreen(),
      const AiInsightsScreen(),
    ];

    return Scaffold(
      key: _scaffoldKey,
      drawer: const AppSideDrawer(),
      body: IndexedStack(index: _tab, children: tabs),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
          border: Border(
            top: BorderSide(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              width: 0.5,
            ),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _tab,
          onTap: (i) {
            HapticFeedback.selectionClick();
            setState(() => _tab = i);
          },
          elevation: 0,
          backgroundColor: Colors.transparent,
          selectedItemColor: AppColors.primaryViolet,
          unselectedItemColor:
              isDark ? AppColors.textMuted : AppColors.textSecondaryLight,
          selectedLabelStyle: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
          unselectedLabelStyle: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w400,
          ),
          items: [
            BottomNavigationBarItem(
              icon: _NavIcon(
                icon: Icons.dashboard_rounded,
                isSelected: _tab == 0,
              ),
              label: 'Dashboard',
            ),
            BottomNavigationBarItem(
              icon: _NavIcon(
                icon: Icons.format_list_bulleted_rounded,
                isSelected: _tab == 1,
              ),
              label: 'Log',
            ),
            BottomNavigationBarItem(
              icon: _NavIcon(
                icon: Icons.auto_awesome_rounded,
                isSelected: _tab == 2,
              ),
              label: 'Insights',
            ),
          ],
        ),
      ),
    );
  }
}

class _NavIcon extends StatelessWidget {
  final IconData icon;
  final bool isSelected;
  final int? badgeCount;

  const _NavIcon({required this.icon, required this.isSelected, this.badgeCount});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primaryPurple.withOpacity(0.15)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon,
              size: 22,
              color: isSelected
                  ? AppColors.primaryViolet
                  : AppColors.textMuted),
        ),
        if (badgeCount != null && badgeCount! > 0)
          Positioned(
            top: 0,
            right: 0,
            child: Container(
              width: 16,
              height: 16,
              decoration: const BoxDecoration(
                color: AppColors.accentRed,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  badgeCount! > 9 ? '9+' : '$badgeCount',
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}


/// The primary dashboard view.
class DashboardScreen extends StatelessWidget {
  final GlobalKey<ScaffoldState> scaffoldKey;
  final void Function(int) onTabChange;

  const DashboardScreen({
    super.key,
    required this.scaffoldKey,
    required this.onTabChange,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final provider = context.watch<AppProvider>();
    final ble = context.watch<BleService>();

    return SafeArea(
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 16, 0),
              child: Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PostureCap',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: isDark
                              ? AppColors.textPrimary
                              : AppColors.textPrimaryLight,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      _StatusChip(isOnline: ble.isConnected),
                    ],
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      scaffoldKey.currentState?.openDrawer();
                    },
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkCard : AppColors.lightCard,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: isDark
                              ? AppColors.darkBorder
                              : AppColors.lightBorder,
                          width: 0.5,
                        ),
                      ),
                      child: Icon(
                        Icons.menu_rounded,
                        color: isDark
                            ? AppColors.textPrimary
                            : AppColors.textPrimaryLight,
                        size: 22,
                      ),
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 400.ms),
          ),
          if (provider.isAutoSyncing || provider.autoSyncComplete)
            SliverToBoxAdapter(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 400),
                width: double.infinity,
                color: provider.isAutoSyncing
                    ? AppColors.primaryPurple.withOpacity(0.15)
                    : AppColors.accentGreen.withOpacity(0.15),
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
                child: Row(
                  children: [
                    if (provider.isAutoSyncing)
                      const SizedBox(
                        width: 14, height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primaryViolet,
                        ),
                      )
                    else
                      const Icon(Icons.check_circle_outline_rounded,
                          size: 16, color: AppColors.accentGreen),
                    const SizedBox(width: 10),
                    Text(
                      provider.isAutoSyncing
                          ? 'Syncing from Cap, please wait...'
                          : 'Sync complete ✓',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: provider.isAutoSyncing
                            ? AppColors.primaryViolet
                            : AppColors.accentGreen,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          SliverToBoxAdapter(child: const SizedBox(height: 20)),

          SliverToBoxAdapter(
            child: Center(
              child: PostureCapWidget(
                badEventsToday: provider.todayBadEvents,
                isConnected: ble.isConnected,
                size: 220,
              ),
            ).animate().fadeIn(delay: 100.ms).scale(
              begin: const Offset(0.85, 0.85),
              curve: Curves.easeOutBack,
            ),
          ),

          if (!ble.isConnected)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 4),
                child: Center(
                  child: _ScanIconButton(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const BLEScanningScreen()),
                    ),
                    isDark: isDark,
                  ),
                ).animate().fadeIn(delay: 150.ms).slideY(begin: 0.2),
              ),
            ),

          SliverToBoxAdapter(child: const SizedBox(height: 16)),

          if (provider.streakDays > 0)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _StreakCard(days: provider.streakDays, isDark: isDark)
                    .animate()
                    .fadeIn(delay: 200.ms)
                    .slideY(begin: 0.2),
              ),
            ),

          SliverToBoxAdapter(child: const SizedBox(height: 16)),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _StatCardGrid(provider: provider, isDark: isDark)
                  .animate()
                  .fadeIn(delay: 300.ms),
            ),
          ),

          SliverToBoxAdapter(child: const SizedBox(height: 16)),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _LiveGaugesCard(ble: ble, isDark: isDark)
                  .animate()
                  .fadeIn(delay: 400.ms),
            ),
          ),

          SliverToBoxAdapter(child: const SizedBox(height: 16)),

          if (provider.sessionSummary != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _SummaryCard(
                  summary: provider.sessionSummary!,
                  isDark: isDark,
                ).animate().fadeIn(delay: 450.ms),
              ),
            ),

          if (provider.sessionSummary != null)
            SliverToBoxAdapter(child: const SizedBox(height: 16)),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _PostureReportCard(
                provider: provider,
                isDark: isDark,
                onMoreDetails: () => onTabChange(2),
              ).animate().fadeIn(delay: 500.ms),
            ),
          ),

          SliverToBoxAdapter(child: const SizedBox(height: 16)),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _SectionCard(
                title: 'Bad events — past 7 days',
                isDark: isDark,
                child: WeeklyBarChart(data: provider.weeklyBadCounts),
              ).animate().fadeIn(delay: 550.ms),
            ),
          ),

          SliverToBoxAdapter(child: const SizedBox(height: 16)),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _SectionCard(
                title: 'Monthly Posture Heatmap',
                isDark: isDark,
                child: HeatmapCalendar(
                  monthScores: provider.monthlyScoreMap,
                  events: provider.events,
                ),
              ).animate().fadeIn(delay: 600.ms),
            ),
          ),

          SliverToBoxAdapter(child: const SizedBox(height: 16)),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _DeviceCard(ble: ble, isDark: isDark)
                  .animate()
                  .fadeIn(delay: 650.ms),
            ),
          ),

          SliverToBoxAdapter(child: const SizedBox(height: 16)),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _QuickActions(
                ble: ble,
                provider: provider,
                isDark: isDark,
                onLogTap: () => onTabChange(1),
                onInsightsTap: () => onTabChange(2),
                context: context,
              ).animate().fadeIn(delay: 700.ms),
            ),
          ),

          SliverToBoxAdapter(child: const SizedBox(height: 32)),
        ],
      ),
    );
  }
}


class _PostureReportCard extends StatelessWidget {
  final AppProvider provider;
  final bool isDark;
  final VoidCallback onMoreDetails;

  const _PostureReportCard({
    required this.provider,
    required this.isDark,
    required this.onMoreDetails,
  });

  /// Generates a concise 3-4 line posture summary from current stats.
  List<_ReportLine> _buildSummaryLines() {
    final lines = <_ReportLine>[];
    final today = provider.todayBadEvents;
    final avg = provider.avgBadMinutesPerDay;
    final score = provider.todayScore;
    final pitch = provider.worstPitch;
    final roll = provider.worstRoll;

    // Line 1 — today's events severity
    if (today == 0) {
      lines.add(_ReportLine(
        icon: Icons.check_circle_rounded,
        color: AppColors.accentGreen,
        text: 'No bad posture events today — excellent form! Keep it up.',
      ));
    } else if (today <= 5) {
      lines.add(_ReportLine(
        icon: Icons.info_rounded,
        color: AppColors.accentAmber,
        text:
            '$today bad posture event${today == 1 ? '' : 's'} today. Mild strain on your neck and upper back — manageable with correction.',
      ));
    } else if (today <= 15) {
      lines.add(_ReportLine(
        icon: Icons.warning_rounded,
        color: AppColors.accentAmber,
        text:
            '$today bad posture events today. Your cervical spine is under recurring strain — breaks and stretching are needed.',
      ));
    } else {
      lines.add(_ReportLine(
        icon: Icons.warning_amber_rounded,
        color: AppColors.accentRed,
        text:
            '$today bad posture events detected today. Significant spinal load — high risk of neck and shoulder discomfort if not corrected.',
      ));
    }

    // Line 2 — average daily minutes + angle context
    if (avg > 0 || pitch > 0 || roll > 0) {
      if (avg >= 30) {
        lines.add(_ReportLine(
          icon: Icons.timelapse_rounded,
          color: AppColors.accentRed,
          text:
              'Averaging ${avg.toStringAsFixed(0)} mins/day of poor posture with a peak forward tilt of ${pitch.toStringAsFixed(1)}° — chronic stress on cervical discs is building.',
        ));
      } else if (avg > 0) {
        lines.add(_ReportLine(
          icon: Icons.timelapse_rounded,
          color: AppColors.accentAmber,
          text:
              'About ${avg.toStringAsFixed(0)} mins/day in poor posture on average. Worst forward tilt: ${pitch.toStringAsFixed(1)}°, side tilt: ${roll.toStringAsFixed(1)}°.',
        ));
      } else {
        lines.add(_ReportLine(
          icon: Icons.straighten_rounded,
          color: AppColors.accentAmber,
          text:
              'Peak tilt recorded: ${pitch.toStringAsFixed(1)}° forward and ${roll.toStringAsFixed(1)}° sideways — both exceed the 20° safe threshold.',
        ));
      }
    }

    // Line 3 — score interpretation
    if (score < 50) {
      lines.add(_ReportLine(
        icon: Icons.trending_down_rounded,
        color: AppColors.accentRed,
        text:
            'Posture score: $score% — below the healthy range. Continued poor posture at this level can lead to pain within weeks.',
      ));
    } else if (score < 80) {
      lines.add(_ReportLine(
        icon: Icons.trending_flat_rounded,
        color: AppColors.accentAmber,
        text:
            'Posture score: $score% — moderate. Small consistent improvements can prevent long-term musculoskeletal issues.',
      ));
    } else {
      lines.add(_ReportLine(
        icon: Icons.trending_up_rounded,
        color: AppColors.accentGreen,
        text:
            'Posture score: $score% — great! Maintaining this reduces your risk of cervical and back problems significantly.',
      ));
    }

    // Line 4 — call to action based on total events
    if (provider.totalBadEvents > 10) {
      lines.add(_ReportLine(
        icon: Icons.auto_awesome_rounded,
        color: AppColors.primaryViolet,
        text:
            'With ${provider.totalBadEvents} total events tracked over ${provider.totalWearDays} day${provider.totalWearDays == 1 ? '' : 's'}, a full AI health analysis can reveal your long-term risk trajectory.',
      ));
    }

    return lines;
  }

  Color _overallColor() {
    final score = provider.todayScore;
    if (score >= 80) return AppColors.accentGreen;
    if (score >= 50) return AppColors.accentAmber;
    return AppColors.accentRed;
  }

  @override
  Widget build(BuildContext context) {
    final lines = _buildSummaryLines();
    final overallColor = _overallColor();

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: overallColor.withOpacity(0.3),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: overallColor.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: overallColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(Icons.assignment_rounded,
                      color: overallColor, size: 16),
                ),
                const SizedBox(width: 10),
                Text(
                  'Posture Report',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isDark
                        ? AppColors.textPrimary
                        : AppColors.textPrimaryLight,
                  ),
                ),
                const Spacer(),
                Text(
                  'Today',
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark
                        ? AppColors.textMuted
                        : AppColors.textSecondaryLight,
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Divider(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              height: 1,
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: Column(
              children: lines
                  .map((line) => _ReportLineWidget(line: line, isDark: isDark))
                  .toList(),
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Divider(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              height: 1,
            ),
          ),

          GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              onMoreDetails();
            },
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.auto_awesome_rounded,
                      color: AppColors.primaryViolet, size: 14),
                  const SizedBox(width: 6),
                  Text(
                    'View Full AI Analysis',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryViolet,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.arrow_forward_rounded,
                      color: AppColors.primaryViolet, size: 14),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportLine {
  final IconData icon;
  final Color color;
  final String text;
  const _ReportLine({required this.icon, required this.color, required this.text});
}

class _ReportLineWidget extends StatelessWidget {
  final _ReportLine line;
  final bool isDark;

  const _ReportLineWidget({required this.line, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 1),
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: line.color.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(line.icon, size: 11, color: line.color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              line.text,
              style: TextStyle(
                fontSize: 12.5,
                color: isDark
                    ? AppColors.textSecondary
                    : AppColors.textSecondaryLight,
                height: 1.55,
              ),
            ),
          ),
        ],
      ),
    );
  }
}


class _StatusChip extends StatefulWidget {
  final bool isOnline;
  const _StatusChip({required this.isOnline});

  @override
  State<_StatusChip> createState() => _StatusChipState();
}

class _StatusChipState extends State<_StatusChip>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.5, end: 1.0).animate(_pulseCtrl);
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.isOnline ? AppColors.online : AppColors.offline;
    final label = widget.isOnline ? 'Cap Online' : 'Cap Offline';

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _pulseAnim,
          builder: (_, __) => Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.isOnline
                  ? color.withOpacity(_pulseAnim.value)
                  : color,
              boxShadow: widget.isOnline
                  ? [
                      BoxShadow(
                        color: color.withOpacity(0.5 * _pulseAnim.value),
                        blurRadius: 6,
                        spreadRadius: 2,
                      )
                    ]
                  : null,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}


class _ScanIconButton extends StatelessWidget {
  final VoidCallback onTap;
  final bool isDark;

  const _ScanIconButton({required this.onTap, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.primaryPurple, AppColors.primaryViolet],
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryPurple.withOpacity(0.4),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.bluetooth_searching_rounded,
                color: Colors.white, size: 16),
            SizedBox(width: 6),
            Text(
              'Scan To connect',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class _StreakCard extends StatelessWidget {
  final int days;
  final bool isDark;

  const _StreakCard({required this.days, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        gradient: AppColors.streakGradient,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFF6B35).withOpacity(0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          const Text('🔥', style: TextStyle(fontSize: 28)),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$days Day Streak',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -0.3,
                ),
              ),
              const Text(
                '80%+ good posture every day',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}


class _StatCardGrid extends StatelessWidget {
  final AppProvider provider;
  final bool isDark;

  const _StatCardGrid({required this.provider, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _StatCard(
                  label: 'Total Bad Events',
                  value: '${provider.totalBadEvents}',
                  icon: Icons.warning_amber_rounded,
                  iconColor: AppColors.accentRed,
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatCard(
                  label: "Today's Bad Events",
                  value: '${provider.todayBadEvents}',
                  icon: Icons.today_rounded,
                  iconColor: AppColors.accentAmber,
                  isDark: isDark,
                  highlight: provider.todayBadEvents > 0,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 10),

        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _StatCard(
                  label: 'Last Alert',
                  value: provider.lastAlertLabel,
                  icon: Icons.notifications_outlined,
                  iconColor: AppColors.accentCyan,
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ScoreArcCard(
                  score: provider.todayScore,
                  isDark: isDark,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ScoreArcCard extends StatelessWidget {
  final int score;
  final bool isDark;

  const _ScoreArcCard({required this.score, required this.isDark});

  Color get _scoreColor {
    if (score >= 80) return AppColors.accentGreen;
    if (score >= 50) return AppColors.accentAmber;
    return AppColors.accentRed;
  }

  String get _scoreLabel {
    if (score >= 80) return 'Great!';
    if (score >= 50) return 'OK';
    return 'Poor';
  }

  @override
  Widget build(BuildContext context) {
    final color = _scoreColor;

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withOpacity(0.35),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  _scoreLabel,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: color,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
              Icon(Icons.track_changes_rounded, size: 14, color: color),
            ],
          ),
          const SizedBox(height: 6),
          PostureScoreArc(
            score: score,
            size: 130,
          ),
          Text(
            'Posture score',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: isDark ? AppColors.textMuted : AppColors.textSecondaryLight,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color iconColor;
  final bool isDark;
  final bool highlight;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.iconColor,
    required this.isDark,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: highlight
              ? iconColor.withOpacity(0.4)
              : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
          width: highlight ? 1.0 : 0.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.15),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, color: iconColor, size: 16),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: isDark
                      ? AppColors.textPrimary
                      : AppColors.textPrimaryLight,
                  letterSpacing: -0.5,
                ),
              ),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: isDark
                      ? AppColors.textSecondary
                      : AppColors.textSecondaryLight,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}


class _LiveGaugesCard extends StatelessWidget {
  final BleService ble;
  final bool isDark;

  const _LiveGaugesCard({required this.ble, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final pitch = provider.displayPitch;
    final roll = provider.displayRoll;
    final isLive = provider.isLiveGauge;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          width: 0.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Head Position',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? AppColors.textSecondary
                      : AppColors.textSecondaryLight,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: isLive
                      ? AppColors.accentGreen.withOpacity(0.15)
                      : AppColors.textMuted.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  isLive ? '● LIVE' : 'LAST EVENT',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: isLive ? AppColors.accentGreen : AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LiveGaugeBar(
            label: 'Forward',
            value: pitch,
            color: AppColors.primaryViolet,
            axisType: 'pitch',
          ),
          LiveGaugeBar(
            label: 'Right',
            value: roll,
            color: AppColors.accentGreen,
            axisType: 'roll',
          ),
          if (!ble.isConnected)
            Text(
              'Showing last recorded event — connect cap for updated data',
              style: TextStyle(
                fontSize: 11,
                color: isDark ? AppColors.textMuted : AppColors.textSecondaryLight,
              ),
            ),
        ],
      ),
    );
  }
}


class _SummaryCard extends StatelessWidget {
  final String summary;
  final bool isDark;

  const _SummaryCard({required this.summary, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primaryPurple.withOpacity(0.3),
          width: 0.5,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.primaryPurple.withOpacity(0.15),
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(
              Icons.summarize_rounded,
              color: AppColors.primaryViolet,
              size: 16,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Smart Summary',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryViolet,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  summary,
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark
                        ? AppColors.textPrimary
                        : AppColors.textPrimaryLight,
                    height: 1.5,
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


class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;
  final bool isDark;

  const _SectionCard({
    required this.title,
    required this.child,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          width: 0.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: isDark
                  ? AppColors.textSecondary
                  : AppColors.textSecondaryLight,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}


class _DeviceCard extends StatelessWidget {
  final BleService ble;
  final bool isDark;

  const _DeviceCard({required this.ble, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.primaryPurple.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.primaryPurple.withOpacity(0.2),
              ),
            ),
            child: const Padding(
              padding: EdgeInsets.all(12),
              child: _SmallCapWidget(),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ble.connectedDeviceName ?? 'PostureCap',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: isDark
                        ? AppColors.textPrimary
                        : AppColors.textPrimaryLight,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  ble.isConnected
                      ? 'XIAO ESP32-C3 · MPU-6050'
                      : 'Not connected',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark
                        ? AppColors.textSecondary
                        : AppColors.textSecondaryLight,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: ble.isConnected ? AppColors.online : AppColors.offline,
              boxShadow: ble.isConnected
                  ? [
                      BoxShadow(
                        color: AppColors.online.withOpacity(0.5),
                        blurRadius: 6,
                        spreadRadius: 2,
                      )
                    ]
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _SmallCapWidget extends StatelessWidget {
  const _SmallCapWidget();
  @override
  Widget build(BuildContext context) => CustomPaint(painter: _MiniCapPainter());
}

class _MiniCapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.primaryViolet
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(size.width * 0.05, size.height * 0.7)
      ..quadraticBezierTo(size.width * 0.5, size.height * 0.85,
          size.width * 0.95, size.height * 0.7)
      ..quadraticBezierTo(size.width * 0.9, size.height * 0.2,
          size.width * 0.5, size.height * 0.08)
      ..quadraticBezierTo(size.width * 0.1, size.height * 0.2,
          size.width * 0.05, size.height * 0.7)
      ..close();
    canvas.drawPath(path, paint);
    paint.color = AppColors.primaryPurple.withOpacity(0.7);
    final brim = Path()
      ..moveTo(0, size.height * 0.7)
      ..quadraticBezierTo(
          size.width * 0.5, size.height * 0.9, size.width, size.height * 0.7)
      ..quadraticBezierTo(
          size.width * 0.5, size.height * 0.8, 0, size.height * 0.7)
      ..close();
    canvas.drawPath(brim, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}


class _QuickActions extends StatelessWidget {
  final BleService ble;
  final AppProvider provider;
  final bool isDark;
  final VoidCallback onLogTap;
  final VoidCallback onInsightsTap;
  final BuildContext context;

  const _QuickActions({
    required this.ble,
    required this.provider,
    required this.isDark,
    required this.onLogTap,
    required this.onInsightsTap,
    required this.context,
  });

  @override
  Widget build(BuildContext outerContext) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _ActionButton(
                icon: Icons.sync_rounded,
                label: 'Sync Time',
                color: AppColors.accentCyan,
                isDark: isDark,
                onTap: ble.isConnected
                    ? () {
                        HapticFeedback.mediumImpact();
                        ble.syncTime();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Time synced!')),
                        );
                      }
                    : null,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ActionButton(
                icon: Icons.bluetooth_disabled_rounded,
                label: 'Disconnect',
                color: AppColors.accentRed,
                isDark: isDark,
                onTap: ble.isConnected
                    ? () async {
                        HapticFeedback.heavyImpact();
                        await ble.disconnect();
                      }
                    : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _ActionButton(
                icon: Icons.format_list_bulleted_rounded,
                label: 'Posture Log',
                color: AppColors.primaryViolet,
                isDark: isDark,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onLogTap();
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ActionButton(
                icon: Icons.auto_awesome_rounded,
                label: 'AI Analysis',
                color: AppColors.accentAmber,
                isDark: isDark,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onInsightsTap();
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool isDark;
  final VoidCallback? onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.isDark,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDisabled = onTap == null;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: isDisabled ? 0.4 : 1.0,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: color.withOpacity(0.3),
              width: 0.5,
            ),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


class _OnboardingOverlay extends StatefulWidget {
  final VoidCallback onDismiss;
  const _OnboardingOverlay({required this.onDismiss});

  @override
  State<_OnboardingOverlay> createState() => _OnboardingOverlayState();
}

class _OnboardingOverlayState extends State<_OnboardingOverlay> {
  int _step = 0;

  static const _steps = [
    _Step(
      title: 'Posture Score',
      desc: 'The arc shows today\'s good posture percentage. Green = great job!',
      icon: Icons.track_changes_rounded,
    ),
    _Step(
      title: 'Live Gauges',
      desc: 'Real-time forward/backward and side tilt from your cap. Red = bad posture detected.',
      icon: Icons.sensors_rounded,
    ),
    _Step(
      title: 'Posture Log',
      desc: 'Tap Log to download and review all stored bad posture events from your cap.',
      icon: Icons.format_list_bulleted_rounded,
    ),
    _Step(
      title: 'AI Analysis',
      desc: 'Insights tab gives you a detailed health analysis based on your posture patterns.',
      icon: Icons.auto_awesome_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final step = _steps[_step];
    final isLast = _step == _steps.length - 1;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.darkCard,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: AppColors.primaryPurple.withOpacity(0.4),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryPurple.withOpacity(0.2),
              blurRadius: 40,
              spreadRadius: 8,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _steps.length,
                (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: i == _step ? 20 : 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: i == _step
                        ? AppColors.primaryViolet
                        : AppColors.textMuted,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.primaryPurple.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child:
                  Icon(step.icon, color: AppColors.primaryViolet, size: 28),
            ).animate(key: ValueKey(_step)).scale(
              begin: const Offset(0.7, 0.7),
              curve: Curves.easeOutBack,
            ),
            const SizedBox(height: 16),
            Text(
              step.title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ).animate(key: ValueKey('t$_step')).fadeIn(),
            const SizedBox(height: 8),
            Text(
              step.desc,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ).animate(key: ValueKey('d$_step')).fadeIn(delay: 100.ms),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                if (isLast) {
                  widget.onDismiss();
                } else {
                  setState(() => _step++);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryPurple,
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(isLast ? 'Get Started' : 'Next'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Step {
  final String title;
  final String desc;
  final IconData icon;
  const _Step({required this.title, required this.desc, required this.icon});
}
