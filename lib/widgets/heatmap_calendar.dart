/// HeatmapCalendar Widget
/// Monthly grid view where each day is colored by posture score.
/// Green = good posture (>80%), amber = moderate (50–80%), red = poor (<50%).
/// Tapping a day shows a bottom sheet with that day's events.
library;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';
import '../models/posture_event.dart';

/// Monthly heatmap calendar showing posture score per day.
///
/// Parameters:
/// - [monthScores]: Map of date → score (0–100).
/// - [events]: Full event list for tap-day detail.
/// - [month]: The month to display (defaults to current month).
class HeatmapCalendar extends StatefulWidget {
  final Map<DateTime, int> monthScores;
  final List<PostureEvent> events;
  final DateTime? month;

  const HeatmapCalendar({
    super.key,
    required this.monthScores,
    required this.events,
    this.month,
  });

  @override
  State<HeatmapCalendar> createState() => _HeatmapCalendarState();
}

class _HeatmapCalendarState extends State<HeatmapCalendar> {
  DateTime? _selectedDay;

  Color _dayColor(int score) {
    if (score >= 80) return AppColors.accentGreen;
    if (score >= 50) return AppColors.accentAmber;
    return AppColors.accentRed;
  }

  void _onDayTap(DateTime day, int score) {
    setState(() => _selectedDay = day);
    final dayEvents = widget.events.where((e) =>
        e.timestamp.year == day.year &&
        e.timestamp.month == day.month &&
        e.timestamp.day == day.day).toList();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _DayDetailSheet(
        day: day,
        score: score,
        events: dayEvents,
        dayColor: _dayColor(score),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final displayMonth = widget.month ?? DateTime.now();
    final firstDay = DateTime(displayMonth.year, displayMonth.month, 1);
    final lastDay = DateTime(displayMonth.year, displayMonth.month + 1, 0);
    final startWeekday = firstDay.weekday % 7; // 0=Sun

    final monthLabel = DateFormat('MMMM yyyy').format(displayMonth);

    const weekdays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Month header
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: [
              Text(
                monthLabel,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppColors.textPrimary : AppColors.textPrimaryLight,
                ),
              ),
              const Spacer(),
              // Legend
              _ColorLegend(isDark: isDark),
            ],
          ),
        ),
        // Weekday headers
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: weekdays.map((d) => SizedBox(
            width: 36,
            child: Text(
              d,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.textMuted : AppColors.textSecondaryLight,
              ),
            ),
          )).toList(),
        ),
        const SizedBox(height: 8),
        // Calendar grid
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
          ),
          itemCount: startWeekday + lastDay.day,
          itemBuilder: (_, idx) {
            if (idx < startWeekday) return const SizedBox();
            final dayNum = idx - startWeekday + 1;
            final date = DateTime(displayMonth.year, displayMonth.month, dayNum);
            final score = widget.monthScores[
              DateTime(date.year, date.month, date.day)] ?? -1;
            final isToday = date.day == DateTime.now().day &&
                date.month == DateTime.now().month &&
                date.year == DateTime.now().year;
            final isSelected = _selectedDay?.day == dayNum;
            final isFuture = date.isAfter(DateTime.now());

            return GestureDetector(
              onTap: score >= 0 ? () => _onDayTap(date, score) : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                decoration: BoxDecoration(
                  color: isFuture
                      ? Colors.transparent
                      : score >= 0
                          ? _dayColor(score).withOpacity(0.25)
                          : (isDark
                              ? AppColors.darkCard
                              : AppColors.lightCard),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.primaryViolet
                        : isToday
                            ? AppColors.primaryPurple.withOpacity(0.5)
                            : Colors.transparent,
                    width: isSelected || isToday ? 1.5 : 0,
                  ),
                ),
                child: Center(
                  child: Text(
                    '$dayNum',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                      color: isFuture
                          ? (isDark ? AppColors.textMuted : Colors.grey.shade400)
                          : score >= 0
                              ? _dayColor(score)
                              : (isDark
                                  ? AppColors.textSecondary
                                  : AppColors.textSecondaryLight),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

/// Bottom sheet showing events for a selected calendar day.
class _DayDetailSheet extends StatelessWidget {
  final DateTime day;
  final int score;
  final List<PostureEvent> events;
  final Color dayColor;

  const _DayDetailSheet({
    required this.day,
    required this.score,
    required this.events,
    required this.dayColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dateLabel = DateFormat('EEEE, d MMMM').format(day);

    return DraggableScrollableSheet(
      initialChildSize: 0.5,
      maxChildSize: 0.85,
      minChildSize: 0.3,
      builder: (_, controller) => Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // Handle
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(top: 12),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        dateLabel,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: isDark ? AppColors.textPrimary : AppColors.textPrimaryLight,
                        ),
                      ),
                      Text(
                        '${events.length} bad posture events',
                        style: TextStyle(
                          fontSize: 13,
                          color: isDark ? AppColors.textSecondary : AppColors.textSecondaryLight,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: dayColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '$score% Good',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: dayColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            // Event list
            Expanded(
              child: events.isEmpty
                  ? Center(
                      child: Text(
                        'No bad posture events this day',
                        style: TextStyle(
                          color: isDark ? AppColors.textMuted : AppColors.textSecondaryLight,
                        ),
                      ),
                    )
                  : ListView.builder(
                      controller: controller,
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                      itemCount: events.length,
                      itemBuilder: (_, i) => _EventRow(event: events[i], isDark: isDark),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EventRow extends StatelessWidget {
  final PostureEvent event;
  final bool isDark;

  const _EventRow({required this.event, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.accentRed.withOpacity(0.2),
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          Text(
            event.timeLabel,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: isDark ? AppColors.textPrimary : AppColors.textPrimaryLight,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            '${_pitchDir(event.pitch)} ${event.pitch.abs().toStringAsFixed(1)}° · ${_rollDir(event.roll)} ${event.roll.abs().toStringAsFixed(1)}°',
            style: TextStyle(
              fontSize: 12,
              color: isDark ? AppColors.textSecondary : AppColors.textSecondaryLight,
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.accentRed.withOpacity(0.15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text(
              'BAD',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: AppColors.accentRed,
              ),
            ),
          ),
        ],
      ),
    );
  }
}


String _pitchDir(double v) {
  if (v > 0.5) return 'Forward';
  if (v < -0.5) return 'Backward';
  return 'Center';
}

String _rollDir(double v) {
  if (v > 0.5) return 'Right';
  if (v < -0.5) return 'Left';
  return 'Center';
}

/// Small color legend for the heatmap.
class _ColorLegend extends StatelessWidget {
  final bool isDark;
  const _ColorLegend({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _dot(AppColors.accentGreen),
        const SizedBox(width: 4),
        _label('Good', isDark),
        const SizedBox(width: 8),
        _dot(AppColors.accentAmber),
        const SizedBox(width: 4),
        _label('OK', isDark),
        const SizedBox(width: 8),
        _dot(AppColors.accentRed),
        const SizedBox(width: 4),
        _label('Bad', isDark),
      ],
    );
  }

  Widget _dot(Color c) => Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: c, shape: BoxShape.circle),
      );

  Widget _label(String t, bool isDark) => Text(
        t,
        style: TextStyle(
          fontSize: 10,
          color: isDark ? AppColors.textMuted : AppColors.textSecondaryLight,
        ),
      );
}
