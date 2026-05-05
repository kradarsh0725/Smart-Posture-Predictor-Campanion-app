/// AI Insights Screen
/// Sends posture statistics to the analysis API and displays
/// expandable health impact cards with severity badges, timeframe
/// predictions, and risk percentages.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../services/groq_service.dart';
import '../theme/app_theme.dart';
import '../widgets/holographic_body_painter.dart';

/// AI Posture Analysis screen.
class AiInsightsScreen extends StatefulWidget {
  const AiInsightsScreen({super.key});

  @override
  State<AiInsightsScreen> createState() => _AiInsightsScreenState();
}

class _AiInsightsScreenState extends State<AiInsightsScreen> {
  List<HealthImpact> _impacts = [];
  AnalysisConclusion? _conclusion;
  bool _loading = false;
  String? _error;
  bool _hasAnalyzed = false;
  Future<void> _analyze() async {
    final provider = context.read<AppProvider>();

    setState(() {
      _loading = true;
      _error = null;
    });
    HapticFeedback.mediumImpact();

    try {
      final service = GroqService(apiKey: provider.groqApiKey);
      final result = await service.analyzePosture(
        badEventsToday: provider.todayBadEvents,
        avgBadMinutesPerDay: provider.avgBadMinutesPerDay,
        worstPitch: provider.worstPitch,
        worstRoll: provider.worstRoll,
        totalWearDays: provider.totalWearDays,
        userName: provider.profile.name,
        userAge: provider.profile.age ?? 25,
      );
      setState(() {
        _impacts = result.impacts;
        _conclusion = result.conclusion;
        _hasAnalyzed = true;
      });
      HapticFeedback.lightImpact();
    } on GroqException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = 'Unexpected error: $e');
    } finally {
      setState(() => _loading = false);
    }
  }

  Color _severityColor(String severity) {
    switch (severity.toLowerCase()) {
      case 'high':
        return AppColors.accentRed;
      case 'medium':
        return AppColors.accentAmber;
      default:
        return AppColors.accentGreen;
    }
  }

  String _severityLabel(String severity) {
    switch (severity.toLowerCase()) {
      case 'high':
        return 'High Risk';
      case 'medium':
        return 'Medium Risk';
      default:
        return 'Low Risk';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final provider = context.watch<AppProvider>();

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Posture Health Analysis',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: isDark
                            ? AppColors.textPrimary
                            : AppColors.textPrimaryLight,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.accentAmber.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.auto_awesome_rounded,
                              color: AppColors.accentAmber, size: 12),
                          SizedBox(width: 4),
                          Text(
                            'Smart Analysis',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.accentAmber,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${provider.totalBadEvents} bad events · ${provider.totalWearDays} days of data',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark
                        ? AppColors.textSecondary
                        : AppColors.textSecondaryLight,
                  ),
                ),
              ],
            ).animate().fadeIn(duration: 400.ms),
          ),

          const SizedBox(height: 12),

          Expanded(
            child: _loading
                ? _LoadingView(isDark: isDark)
                : _error != null
                    ? _ErrorView(
                        error: _error!, isDark: isDark, onRetry: _analyze)
                    : !_hasAnalyzed
                        ? _AnalyzePromptView(
                            isDark: isDark,
                            provider: provider,
                            onAnalyze: _analyze,
                          )
                        : _ResultsView(
                            impacts: _impacts,
                            conclusion: _conclusion,
                            isDark: isDark,
                            onRegenerate: _analyze,
                            severityColor: _severityColor,
                            severityLabel: _severityLabel,
                            userName: context.read<AppProvider>().profile.name,
                          ),
          ),
        ],
      ),
    );
  }
}


class _LoadingView extends StatelessWidget {
  final bool isDark;
  const _LoadingView({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.accentAmber.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: CircularProgressIndicator(
                color: AppColors.accentAmber,
                strokeWidth: 2.5,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Analyzing your posture data...',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: isDark ? AppColors.textPrimary : AppColors.textPrimaryLight,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Calculating health risks and timeframes',
            style: TextStyle(
              fontSize: 13,
              color: isDark
                  ? AppColors.textSecondary
                  : AppColors.textSecondaryLight,
            ),
          ),
        ],
      ).animate().fadeIn(),
    );
  }
}


class _ErrorView extends StatelessWidget {
  final String error;
  final bool isDark;
  final VoidCallback onRetry;

  const _ErrorView(
      {required this.error, required this.isDark, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded,
                color: AppColors.accentRed, size: 48),
            const SizedBox(height: 16),
            Text(
              error,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: isDark
                    ? AppColors.textSecondary
                    : AppColors.textSecondaryLight,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }
}


class _AnalyzePromptView extends StatelessWidget {
  final bool isDark;
  final AppProvider provider;
  final VoidCallback onAnalyze;

  const _AnalyzePromptView({
    required this.isDark,
    required this.provider,
    required this.onAnalyze,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          const SizedBox(height: 16),

          // Info banner
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: AppColors.accentAmber.withOpacity(0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.accentAmber.withOpacity(0.25),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline_rounded,
                    color: AppColors.accentAmber, size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Your posture data will be analyzed to show health risks, predicted timeframes, and personalised precautions.',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark
                          ? AppColors.textSecondary
                          : AppColors.textSecondaryLight,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(delay: 100.ms),

          // Summary card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkCard : AppColors.lightCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.accentAmber.withOpacity(0.3),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Data to be Analyzed',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.accentAmber,
                  ),
                ),
                const SizedBox(height: 12),
                _DataRow(
                  label: 'Total bad events',
                  value: '${provider.totalBadEvents}',
                  isDark: isDark,
                ),
                _DataRow(
                  label: 'Bad events today',
                  value: '${provider.todayBadEvents}',
                  isDark: isDark,
                ),
                _DataRow(
                  label: 'Avg bad mins/day',
                  value:
                      '${provider.avgBadMinutesPerDay.toStringAsFixed(1)} min',
                  isDark: isDark,
                ),
                _DataRow(
                  label: 'Worst forward tilt',
                  value: '${provider.worstPitch.toStringAsFixed(1)}°',
                  isDark: isDark,
                ),
                _DataRow(
                  label: 'Worst side tilt',
                  value: '${provider.worstRoll.toStringAsFixed(1)}°',
                  isDark: isDark,
                ),
                _DataRow(
                  label: 'Total wear days',
                  value: '${provider.totalWearDays} days',
                  isDark: isDark,
                ),
              ],
            ),
          ).animate().fadeIn(delay: 200.ms),

          const SizedBox(height: 24),

          // Analyze button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onAnalyze,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accentAmber,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 4,
                shadowColor: AppColors.accentAmber.withOpacity(0.4),
              ),
              icon: const Icon(Icons.health_and_safety_rounded, size: 20),
              label: const Text(
                'Analyze My Posture',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ).animate().fadeIn(delay: 300.ms).scale(begin: const Offset(0.95, 0.95)),

          const SizedBox(height: 10),
          Text(
            'Analysis includes risk levels, predicted timeframes & precautions',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: isDark ? AppColors.textMuted : AppColors.textSecondaryLight,
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

class _DataRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isDark;

  const _DataRow(
      {required this.label, required this.value, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: isDark
                  ? AppColors.textSecondary
                  : AppColors.textSecondaryLight,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: isDark
                  ? AppColors.textPrimary
                  : AppColors.textPrimaryLight,
            ),
          ),
        ],
      ),
    );
  }
}


class _ResultsView extends StatefulWidget {
  final List<HealthImpact> impacts;
  final AnalysisConclusion? conclusion;
  final bool isDark;
  final VoidCallback onRegenerate;
  final Color Function(String) severityColor;
  final String Function(String) severityLabel;
  final String userName;

  const _ResultsView({
    required this.impacts,
    this.conclusion,
    required this.isDark,
    required this.onRegenerate,
    required this.severityColor,
    required this.severityLabel,
    required this.userName,
  });

  @override
  State<_ResultsView> createState() => _ResultsViewState();
}

class _ResultsViewState extends State<_ResultsView> {
  final PageController _pageCtrl = PageController();
  int _currentPage = 0;

  /// Total pages = impact cards + 1 conclusion card
  int get _totalPages => widget.impacts.length + 1;
  bool get _isOnConclusion => _currentPage >= widget.impacts.length;

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              Text(
                '${_currentPage + 1} of $_totalPages',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: widget.isDark
                      ? AppColors.textSecondary
                      : AppColors.textSecondaryLight,
                ),
              ),
              const SizedBox(width: 10),
              // Dots for impact cards
              ...List.generate(widget.impacts.length, (i) {
                final isActive = i == _currentPage;
                final color = widget.severityColor(widget.impacts[i].severity);
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.only(right: 6),
                  width: isActive ? 20 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: isActive ? color : color.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
              // Dot for conclusion card
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.only(right: 6),
                width: _isOnConclusion ? 20 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: _isOnConclusion
                      ? AppColors.primaryViolet
                      : AppColors.primaryViolet.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const Spacer(),
              // Severity badge or "Complete" badge
              if (_isOnConclusion)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primaryViolet.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    '✓ Complete',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryViolet,
                    ),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: widget
                        .severityColor(widget.impacts[_currentPage].severity)
                        .withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    widget.severityLabel(
                        widget.impacts[_currentPage].severity),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: widget.severityColor(
                          widget.impacts[_currentPage].severity),
                    ),
                  ),
                ),
            ],
          ),
        ).animate().fadeIn(),

        const SizedBox(height: 8),

        Expanded(
          child: PageView.builder(
            controller: _pageCtrl,
            itemCount: _totalPages,
            onPageChanged: (i) => setState(() => _currentPage = i),
            physics: const BouncingScrollPhysics(),
            itemBuilder: (context, index) {
              // Last page = conclusion card
              if (index >= widget.impacts.length) {
                return _ConclusionPage(
                  conclusion: widget.conclusion,
                  isDark: widget.isDark,
                  userName: widget.userName,
                  totalCards: widget.impacts.length,
                  onRegenerate: widget.onRegenerate,
                );
              }
              return _AnimatedImpactPage(
                impact: widget.impacts[index],
                isDark: widget.isDark,
                isActive: index == _currentPage,
                severityColor: widget.severityColor,
              );
            },
          ),
        ),

        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
          child: Row(
            children: [
              Icon(
                  _isOnConclusion
                      ? Icons.check_circle_outline_rounded
                      : Icons.swipe_rounded,
                  size: 14,
                  color: widget.isDark
                      ? AppColors.textMuted
                      : AppColors.textSecondaryLight),
              const SizedBox(width: 6),
              Text(
                _isOnConclusion
                    ? 'Analysis complete'
                    : 'Swipe to see more risks',
                style: TextStyle(
                  fontSize: 11,
                  color: widget.isDark
                      ? AppColors.textMuted
                      : AppColors.textSecondaryLight,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: widget.onRegenerate,
                icon: const Icon(Icons.refresh_rounded, size: 14),
                label: const Text('Regenerate',
                    style:
                        TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primaryViolet,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}


class _AnimatedImpactPage extends StatefulWidget {
  final HealthImpact impact;
  final bool isDark;
  final bool isActive;
  final Color Function(String) severityColor;

  const _AnimatedImpactPage({
    required this.impact,
    required this.isDark,
    required this.isActive,
    required this.severityColor,
  });

  @override
  State<_AnimatedImpactPage> createState() => _AnimatedImpactPageState();
}

class _AnimatedImpactPageState extends State<_AnimatedImpactPage> {
  bool _showContent = false;
  bool _animationStarted = false;

  @override
  void didUpdateWidget(_AnimatedImpactPage old) {
    super.didUpdateWidget(old);
    // When this page becomes active, start animation
    if (widget.isActive && !old.isActive) {
      setState(() {
        _showContent = false;
        _animationStarted = false;
      });
      Future.microtask(() {
        if (mounted) setState(() => _animationStarted = true);
      });
    }
  }

  @override
  void initState() {
    super.initState();
    if (widget.isActive) {
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted) setState(() => _animationStarted = true);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.severityColor(widget.impact.severity);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          Expanded(
            flex: 5,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Body wireframe
                HolographicBodyWidget(
                  painLocation: widget.impact.painLocation,
                  bendDirection: widget.impact.bendDirection,
                  bendIntensity: widget.impact.bendIntensity,
                  severity: widget.impact.severity,
                  animate: _animationStarted,
                  onAnimationComplete: () {
                    if (mounted) setState(() => _showContent = true);
                  },
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 56,
                  child: Container(
                    decoration: const BoxDecoration(
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(16),
                        topRight: Radius.circular(16),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xCC000000),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  left: 16,
                  right: 16,
                  child: Center(
                    child: Text(
                      widget.impact.impact,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.3,
                        shadows: [
                          Shadow(
                            offset: Offset(0, 1),
                            blurRadius: 6,
                            color: Color(0xCC000000),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (_showContent)
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    height: 52,
                    child: Container(
                      decoration: const BoxDecoration(
                        borderRadius: BorderRadius.only(
                          bottomLeft: Radius.circular(16),
                          bottomRight: Radius.circular(16),
                        ),
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            Color(0xBB000000),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                if (_showContent)
                  Positioned(
                    bottom: 10,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: color.withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.schedule_rounded,
                              size: 11, color: color),
                          const SizedBox(width: 4),
                          Text(
                            widget.impact.timeframe,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: color,
                            ),
                          ),
                        ],
                      ),
                    ).animate().fadeIn(duration: 600.ms).slideY(begin: 0.3),
                  ),
              ],
            ),
          ),

          if (_showContent)
            Expanded(
              flex: 4,
              child: AnimatedOpacity(
                opacity: _showContent ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 400),
                child: Container(
                  margin: const EdgeInsets.only(top: 8, bottom: 4),
                  decoration: BoxDecoration(
                    color: widget.isDark
                        ? AppColors.darkCard
                        : AppColors.lightCard,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: color.withValues(alpha: 0.25),
                    ),
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(14),
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Detail
                        Text(
                          widget.impact.detail,
                          style: TextStyle(
                            fontSize: 13,
                            color: widget.isDark
                                ? AppColors.textSecondary
                                : AppColors.textSecondaryLight,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 10),
                        // Precaution
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.accentGreen.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppColors.accentGreen.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.health_and_safety_rounded,
                                  color: AppColors.accentGreen, size: 16),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'What to do now',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.accentGreen,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      widget.impact.precaution,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: widget.isDark
                                            ? AppColors.textSecondary
                                            : AppColors.textSecondaryLight,
                                        height: 1.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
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


class _ConclusionPage extends StatelessWidget {
  final AnalysisConclusion? conclusion;
  final bool isDark;
  final String userName;
  final int totalCards;
  final VoidCallback onRegenerate;

  const _ConclusionPage({
    required this.conclusion,
    required this.isDark,
    required this.userName,
    required this.totalCards,
    required this.onRegenerate,
  });

  Color _riskColor(String risk) {
    switch (risk.toLowerCase()) {
      case 'high':
        return AppColors.accentRed;
      case 'medium':
        return AppColors.accentAmber;
      default:
        return AppColors.accentGreen;
    }
  }

  String _riskEmoji(String risk) {
    switch (risk.toLowerCase()) {
      case 'high':
        return '⚠️';
      case 'medium':
        return '⚡';
      default:
        return '✅';
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = conclusion;
    final displayName = userName.isNotEmpty ? userName : 'User';
    final riskColor = c != null ? _riskColor(c.overallRisk) : AppColors.primaryViolet;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            const SizedBox(height: 8),

            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    AppColors.primaryViolet.withValues(alpha: 0.2),
                    riskColor.withValues(alpha: 0.15),
                  ],
                ),
                border: Border.all(
                  color: AppColors.primaryViolet.withValues(alpha: 0.4),
                  width: 2,
                ),
              ),
              child: const Icon(
                Icons.check_rounded,
                size: 36,
                color: AppColors.primaryViolet,
              ),
            ),
            const SizedBox(height: 12),

            // Title
            Text(
              'Analysis Complete',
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
            Text(
              '$totalCards health risks analyzed for $displayName',
              style: TextStyle(
                fontSize: 12,
                color: isDark
                    ? AppColors.textSecondary
                    : AppColors.textSecondaryLight,
              ),
            ),
            const SizedBox(height: 16),

            if (c != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: riskColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: riskColor.withValues(alpha: 0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_riskEmoji(c.overallRisk), style: const TextStyle(fontSize: 16)),
                    const SizedBox(width: 8),
                    Text(
                      'Overall Risk: ${c.overallRisk[0].toUpperCase()}${c.overallRisk.substring(1)}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: riskColor,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 16),

            if (c != null) ...[
              _conclusionSection(
                icon: Icons.summarize_rounded,
                iconColor: AppColors.primaryViolet,
                title: 'Summary',
                content: c.summary,
                bgColor: AppColors.primaryViolet,
              ),
              const SizedBox(height: 10),

              _conclusionSection(
                icon: Icons.lightbulb_rounded,
                iconColor: AppColors.accentAmber,
                title: 'Key Takeaway',
                content: c.keyTakeaway,
                bgColor: AppColors.accentAmber,
              ),
              const SizedBox(height: 10),

              _conclusionSection(
                icon: Icons.trending_up_rounded,
                iconColor: AppColors.accentGreen,
                title: 'Next Steps',
                content: c.nextSteps,
                bgColor: AppColors.accentGreen,
              ),
            ],
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _conclusionSection({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String content,
    required Color bgColor,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: bgColor.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: iconColor),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: iconColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: TextStyle(
              fontSize: 13,
              color: isDark
                  ? AppColors.textSecondary
                  : AppColors.textSecondaryLight,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
