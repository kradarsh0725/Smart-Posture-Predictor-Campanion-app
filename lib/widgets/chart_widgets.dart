/// Chart Widgets
/// Contains WeeklyBarChart (bad events per day for 7 days)
/// and SessionReplayChart (real-time pitch + roll line chart).
/// Both use fl_chart for rendering.
library;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';
import '../services/ble_service.dart';

// WEEKLY BAR CHART

/// Renders a bar chart of bad posture events for the past 7 days.
///
/// Parameters:
/// - [data]: List of 7 integers, oldest day first.
class WeeklyBarChart extends StatelessWidget {
  final List<int> data;

  const WeeklyBarChart({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final now = DateTime.now();
    final maxY = (data.isEmpty ? 1 : data.reduce((a, b) => a > b ? a : b) + 1).toDouble();

    final bars = data.asMap().entries.map((e) {
      final dayOffset = 6 - e.key;
      final day = now.subtract(Duration(days: dayOffset));
      final isToday = dayOffset == 0;
      return BarChartGroupData(
        x: e.key,
        barRods: [
          BarChartRodData(
            toY: e.value.toDouble(),
            width: 22,
            borderRadius: BorderRadius.circular(6),
            gradient: LinearGradient(
              colors: isToday
                  ? [AppColors.primaryPurple, AppColors.primaryViolet]
                  : [
                      AppColors.primaryPurple.withOpacity(0.5),
                      AppColors.primaryViolet.withOpacity(0.6),
                    ],
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
            ),
          ),
        ],
      );
    }).toList();

    return SizedBox(
      height: 160,
      child: BarChart(
        BarChartData(
          maxY: maxY,
          minY: 0,
          barGroups: bars,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: maxY > 4 ? (maxY / 4).roundToDouble() : 1,
            getDrawingHorizontalLine: (_) => FlLine(
              color: (isDark ? Colors.white : Colors.black).withOpacity(0.05),
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            topTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (val, _) {
                  final idx = val.toInt();
                  if (idx < 0 || idx >= data.length) return const SizedBox();
                  final count = data[idx];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      count > 0 ? '$count' : '',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? AppColors.textSecondary
                            : AppColors.textSecondaryLight,
                      ),
                    ),
                  );
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (val, _) {
                  final idx = val.toInt();
                  if (idx < 0 || idx >= 7) return const SizedBox();
                  final dayOffset = 6 - idx;
                  final day = now.subtract(Duration(days: dayOffset));
                  final label = dayOffset == 0
                      ? 'Today'
                      : DateFormat('EEE').format(day);
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: dayOffset == 0
                            ? AppColors.primaryViolet
                            : (isDark
                                ? AppColors.textMuted
                                : AppColors.textSecondaryLight),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (group, _, rod, __) => BarTooltipItem(
                '${rod.toY.toInt()} events',
                const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// SESSION REPLAY CHART

/// Real-time line chart of pitch and roll over the current session.
/// 
/// Parameters:
/// - [readings]: List of [SensorReading] from the session.
/// - [maxPoints]: Maximum data points to display (sliding window).
class SessionReplayChart extends StatelessWidget {
  final List<SensorReading> readings;
  final int maxPoints;

  const SessionReplayChart({
    super.key,
    required this.readings,
    this.maxPoints = 60,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (readings.isEmpty) {
      return Center(
        child: Text(
          'No session data yet',
          style: TextStyle(
            fontSize: 13,
            color: isDark ? AppColors.textMuted : AppColors.textSecondaryLight,
          ),
        ),
      );
    }

    // Take last [maxPoints] readings
    final recent = readings.length > maxPoints
        ? readings.sublist(readings.length - maxPoints)
        : readings;

    final pitchSpots = recent.asMap().entries
        .map((e) => FlSpot(e.key.toDouble(), e.value.pitch))
        .toList();
    final rollSpots = recent.asMap().entries
        .map((e) => FlSpot(e.key.toDouble(), e.value.roll))
        .toList();

    double minY = -45, maxY = 45;
    for (final r in recent) {
      if (r.pitch < minY) minY = r.pitch - 5;
      if (r.roll < minY) minY = r.roll - 5;
      if (r.pitch > maxY) maxY = r.pitch + 5;
      if (r.roll > maxY) maxY = r.roll + 5;
    }

    return SizedBox(
      height: 180,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: (recent.length - 1).toDouble().clamp(1, double.infinity),
          minY: minY,
          maxY: maxY,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: 20,
            getDrawingHorizontalLine: (_) => FlLine(
              color: (isDark ? Colors.white : Colors.black).withOpacity(0.05),
              strokeWidth: 1,
              dashArray: [4, 4],
            ),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 32,
                interval: 20,
                getTitlesWidget: (val, _) => Text(
                  '${val.toInt()}°',
                  style: TextStyle(
                    fontSize: 10,
                    color: isDark ? AppColors.textMuted : AppColors.textSecondaryLight,
                  ),
                ),
              ),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            bottomTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
          ),
          // Threshold line at 20°
          extraLinesData: ExtraLinesData(
            horizontalLines: [
              HorizontalLine(
                y: 20,
                color: AppColors.accentRed.withOpacity(0.4),
                strokeWidth: 1,
                dashArray: [6, 4],
                label: HorizontalLineLabel(
                  show: true,
                  labelResolver: (_) => 'Threshold',
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.accentRed,
                  ),
                ),
              ),
            ],
          ),
          lineBarsData: [
            // Pitch line
            LineChartBarData(
              spots: pitchSpots,
              isCurved: true,
              curveSmoothness: 0.3,
              color: AppColors.primaryViolet,
              barWidth: 2,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  colors: [
                    AppColors.primaryViolet.withOpacity(0.15),
                    AppColors.primaryViolet.withOpacity(0.0),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
            // Roll line
            LineChartBarData(
              spots: rollSpots,
              isCurved: true,
              curveSmoothness: 0.3,
              color: AppColors.accentCyan,
              barWidth: 2,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  colors: [
                    AppColors.accentCyan.withOpacity(0.1),
                    AppColors.accentCyan.withOpacity(0.0),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ],
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (spots) => spots.map((s) {
                final label = s.barIndex == 0 ? 'Pitch' : 'Roll';
                return LineTooltipItem(
                  '$label: ${s.y.toStringAsFixed(1)}°',
                  const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        duration: const Duration(milliseconds: 250),
      ),
    );
  }
}


/// Legend row for Pitch/Roll colors.
class ChartLegend extends StatelessWidget {
  const ChartLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _LegendItem(color: AppColors.primaryViolet, label: 'Pitch', isDark: isDark),
        const SizedBox(width: 20),
        _LegendItem(color: AppColors.accentCyan, label: 'Roll', isDark: isDark),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final bool isDark;

  const _LegendItem({required this.color, required this.label, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 16, height: 3, decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(2),
        )),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(
          fontSize: 12,
          color: isDark ? AppColors.textSecondary : AppColors.textSecondaryLight,
        )),
      ],
    );
  }
}
