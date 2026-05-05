/// LiveGaugeBar Widget
/// Horizontal linear gauge bar for real-time pitch and roll display.
/// Color shifts to red when angle exceeds the bad posture threshold (20°).
/// Displays numeric angle value at end of bar. Updates smoothly via animation.
library;

import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Threshold angle in degrees for bad posture coloring.
const double _kBadPostureThreshold = 20.0;
/// Maximum display angle (bars are capped at this value visually).
const double _kMaxDisplayAngle = 45.0;

/// A single horizontal gauge bar for one axis (pitch or roll).
///
/// Parameters:
/// - [label]: Fallback axis name if [axisType] is not set.
/// - [value]: Current angle in degrees (signed, positive or negative).
/// - [color]: Bar color when below threshold.
/// - [axisType]: 'pitch' or 'roll' — enables friendly direction labels
///   (Forward/Backward for pitch, Right/Left for roll).
class LiveGaugeBar extends StatefulWidget {
  final String label;
  final double value;
  final Color color;
  final String? axisType; // 'pitch' | 'roll' | null

  const LiveGaugeBar({
    super.key,
    required this.label,
    required this.value,
    this.color = AppColors.accentCyan,
    this.axisType,
  });

  @override
  State<LiveGaugeBar> createState() => _LiveGaugeBarState();
}

class _LiveGaugeBarState extends State<LiveGaugeBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _valueAnim;
  double _prevValue = 0;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _valueAnim = Tween<double>(begin: 0, end: widget.value).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOut),
    );
    _ctrl.forward();
  }

  @override
  void didUpdateWidget(LiveGaugeBar old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) {
      _prevValue = _valueAnim.value;
      _valueAnim = Tween<double>(
        begin: _prevValue,
        end: widget.value,
      ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: _valueAnim,
      builder: (_, __) {
        final currentVal = _valueAnim.value;
        final absVal = currentVal.abs();
        final isBad = absVal >= _kBadPostureThreshold;
        final barColor = isBad ? AppColors.accentRed : widget.color;
        final ratio = (absVal / _kMaxDisplayAngle).clamp(0.0, 1.0);
        final sign = currentVal >= 0 ? '+' : '';

        // Compute friendly direction label
        String displayLabel = widget.label;
        if (widget.axisType == 'pitch') {
          if (currentVal > 0.5) {
            displayLabel = 'Forward';
          } else if (currentVal < -0.5) {
            displayLabel = 'Backward';
          } else {
            displayLabel = 'Fwd/Bwd';
          }
        } else if (widget.axisType == 'roll') {
          if (currentVal > 0.5) {
            displayLabel = 'Right';
          } else if (currentVal < -0.5) {
            displayLabel = 'Left';
          } else {
            displayLabel = 'Left/Right';
          }
        }

        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(
            children: [
              // Label
              SizedBox(
                width: 72,
                child: Text(
                  displayLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppColors.textSecondary : AppColors.textSecondaryLight,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Bar
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    height: 10,
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.darkBorder
                          : AppColors.lightBorder,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: FractionallySizedBox(
                      widthFactor: ratio,
                      alignment: Alignment.centerLeft,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          gradient: LinearGradient(
                            colors: isBad
                                ? [
                                    AppColors.accentAmber,
                                    AppColors.accentRed,
                                  ]
                                : [
                                    barColor.withOpacity(0.7),
                                    barColor,
                                  ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: barColor.withOpacity(0.4),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Value label
              SizedBox(
                width: 56,
                child: Text(
                  '$sign${currentVal.toStringAsFixed(1)}°',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isBad
                        ? AppColors.accentRed
                        : (isDark
                            ? AppColors.textPrimary
                            : AppColors.textPrimaryLight),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}