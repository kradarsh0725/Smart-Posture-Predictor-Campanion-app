/// Posture Log Screen
/// Shows all downloaded posture events grouped by date.
/// Provides Download from Cap, Export CSV, and Clear Cap Data actions.
/// Implements the ACK-based download protocol with live progress indicator.
library;

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../providers/app_provider.dart';
import '../services/ble_service.dart';
import '../theme/app_theme.dart';

/// Full posture log screen with download, export, and clear actions.
class PostureLogScreen extends StatefulWidget {
  const PostureLogScreen({super.key});

  @override
  State<PostureLogScreen> createState() => _PostureLogScreenState();
}

class _PostureLogScreenState extends State<PostureLogScreen> {

  /// Triggers cap download and shows an accurate result snackbar.
  ///
  /// After a successful download the cap's flash is auto-cleared
  /// (handled inside AppProvider.downloadFromCap) so re-pressing
  /// the button will not re-download the same records.
  ///
  /// Cases:
  ///   result == -1  → BLE write failed (command never reached cap)
  ///   result ==  0  → Command reached cap, cap replied EOF with 0 lines
  ///   result >   0  → N new lines downloaded (cap flash auto-cleared)
  Future<void> _onDownload(BuildContext context) async {
    final provider = context.read<AppProvider>();

    final ble = context.read<BleService>();
    if (ble.state != BleConnectionState.ready) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cap not ready. Wait for "Ready!" state.'),
          backgroundColor: AppColors.accentAmber,
        ),
      );
      return;
    }

    HapticFeedback.mediumImpact();
    final int result = await provider.downloadFromCap();
    if (!mounted) return;

    String msg;
    Color  color;

    if (result == -1) {
      msg   = '✗ Command failed — cap did not receive DOWNLOAD. Check BLE connection.';
      color = AppColors.accentRed;
    } else if (result == 0) {
      // Cap had no data (already cleared or nothing recorded yet)
      msg   = '✓ Download complete — no events stored on cap';
      color = AppColors.accentGreen;
    } else {
      // Data downloaded successfully; cap flash was auto-cleared afterward
      msg   = '✓ Downloaded $result line${result == 1 ? '' : 's'} — cap storage cleared';
      color = AppColors.accentGreen;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: color),
    );
  }

  Future<void> _onExport(BuildContext context) async {
    HapticFeedback.mediumImpact();
    final provider = context.read<AppProvider>();
    if (provider.events.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No data to export')),
      );
      return;
    }
    final path = await provider.exportCsv();
    if (path != null && mounted) {
      await Share.shareXFiles([XFile(path)], text: 'PostureCap posture log');
    }
  }

  Future<void> _onClear(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Clear Cap Storage?'),
        content: const Text(
          'This will permanently erase all posture logs stored in the cap\'s '
          'flash memory.\n\n'
          '✓ Your app history and event list will be PRESERVED.\n'
          '✓ Exported CSV files on this phone will NOT be deleted.\n\n'
          'Only the raw data on the cap device will be wiped.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accentRed,
            ),
            child: const Text('Clear Cap'),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      HapticFeedback.heavyImpact();
      await context.read<AppProvider>().clearCapData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cap storage cleared — app history preserved'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark    = Theme.of(context).brightness == Brightness.dark;
    final provider  = context.watch<AppProvider>();
    final grouped   = provider.groupedEvents;

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Row(
              children: [
                Text(
                  'Posture Log',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: isDark ? AppColors.textPrimary : AppColors.textPrimaryLight,
                    letterSpacing: -0.5,
                  ),
                ),
                const Spacer(),
                if (provider.events.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.primaryPurple.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${provider.events.length} events',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryViolet,
                      ),
                    ),
                  ),
              ],
            ).animate().fadeIn(duration: 400.ms),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _ActionBtn(
                        label: 'Download\nfrom Cap',
                        icon: Icons.download_rounded,
                        isDark: isDark,
                        isLoading: provider.isDownloading,
                        onTap: () => _onDownload(context),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ActionBtn(
                        label: 'Export\nCSV',
                        icon: Icons.share_rounded,
                        isDark: isDark,
                        onTap: () => _onExport(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Download progress indicator
                if (provider.isDownloading)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.primaryPurple.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: AppColors.primaryPurple.withOpacity(0.3)),
                    ),
                    child: Row(
                      children: [
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primaryViolet,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Receiving... ${provider.downloadedLines} lines',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.primaryViolet,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ).animate().fadeIn(),
                const SizedBox(height: 10),
                // Danger Zone
                _DangerButton(
                  label: 'Clear cap data',
                  isDark: isDark,
                  onTap: () => _onClear(context),
                ),
              ],
            ).animate().fadeIn(delay: 100.ms),
          ),

          Expanded(
            child: provider.events.isEmpty
                ? _EmptyState(isDark: isDark)
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                    physics: const BouncingScrollPhysics(),
                    itemCount: grouped.length,
                    itemBuilder: (_, i) {
                      final key    = grouped.keys.elementAt(i);
                      final events = grouped[key]!;
                      return _EventGroup(
                        dateLabel: key,
                        events:    events,
                        isDark:    isDark,
                        index:     i,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}


class _ActionBtn extends StatelessWidget {
  final String    label;
  final IconData  icon;
  final bool      isDark;
  final VoidCallback? onTap;
  final bool      isLoading;

  const _ActionBtn({
    required this.label,
    required this.icon,
    required this.isDark,
    this.onTap,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : AppColors.lightCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
            width: 0.5,
          ),
        ),
        child: Column(
          children: [
            isLoading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: AppColors.primaryViolet,
                    ),
                  )
                : Icon(icon,
                    color: isDark ? AppColors.textPrimary : AppColors.textPrimaryLight,
                    size: 22),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: isDark ? AppColors.textPrimary : AppColors.textPrimaryLight,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class _DangerButton extends StatelessWidget {
  final String       label;
  final bool         isDark;
  final VoidCallback onTap;

  const _DangerButton({
    required this.label,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.accentRed.withOpacity(0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppColors.accentRed.withOpacity(0.4),
            width: 0.5,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.accentRed,
          ),
        ),
      ),
    );
  }
}


class _EventGroup extends StatelessWidget {
  final String     dateLabel;
  final List       events;
  final bool       isDark;
  final int        index;

  const _EventGroup({
    required this.dateLabel,
    required this.events,
    required this.isDark,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Text(
                '$dateLabel — ${events.length} EVENTS',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppColors.textMuted : AppColors.textSecondaryLight,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        ),
        ...events.asMap().entries.map((entry) => _EventRow(
              event: entry.value,
              isDark: isDark,
              delay: index * 80 + entry.key * 40,
            )),
      ],
    );
  }
}

class _EventRow extends StatelessWidget {
  final dynamic event;
  final bool    isDark;
  final int     delay;

  const _EventRow({required this.event, required this.isDark, required this.delay});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.accentRed.withOpacity(0.15),
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                event.timeLabel,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppColors.textPrimary : AppColors.textPrimaryLight,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${_pitchDir(event.pitch)} ${event.pitch.abs().toStringAsFixed(1)}° · '
                '${_rollDir(event.roll)} ${event.roll.abs().toStringAsFixed(1)}°',
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? AppColors.textSecondary : AppColors.textSecondaryLight,
                ),
              ),
            ],
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.accentRed.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: AppColors.accentRed.withOpacity(0.3),
                width: 0.5,
              ),
            ),
            child: const Text(
              'BAD',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: AppColors.accentRed,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: delay.ms).slideX(begin: 0.1);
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


class _EmptyState extends StatelessWidget {
  final bool isDark;
  const _EmptyState({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkCard : AppColors.lightCard,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.check_circle_outline_rounded,
              size: 36,
              color: isDark ? AppColors.textMuted : AppColors.textSecondaryLight,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'No posture events logged yet',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: isDark ? AppColors.textSecondary : AppColors.textSecondaryLight,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Tap "Download from Cap" to fetch your data',
            style: TextStyle(
              fontSize: 13,
              color: isDark ? AppColors.textMuted : AppColors.textSecondaryLight,
            ),
          ),
        ],
      ).animate().fadeIn(delay: 200.ms).scale(begin: const Offset(0.9, 0.9)),
    );
  }
}
