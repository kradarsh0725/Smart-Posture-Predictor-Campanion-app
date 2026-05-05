/// Settings Screen
/// Shows connection info, device configuration read-only values, about section,
/// and AI Analysis API key input. All values are display-only except the API key.
library;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../services/ble_service.dart';
import '../theme/app_theme.dart';

/// App Settings screen accessible from the side drawer.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final provider = context.watch<AppProvider>();
    final ble = context.watch<BleService>();

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        title: const Text('Settings'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        physics: const BouncingScrollPhysics(),
        children: [
          _SectionHeader(label: 'CONNECTION', isDark: isDark),
          _SettingsTile(
            label: 'User name',
            value: provider.profile.name.isNotEmpty
                ? provider.profile.name
                : 'Not set',
            icon: Icons.person_outline_rounded,
            isDark: isDark,
          ),
          _SettingsTile(
            label: 'Connected cap',
            value: ble.connectedDeviceName ?? 'Not connected',
            icon: Icons.bluetooth_rounded,
            isDark: isDark,
            valueColor: ble.isConnected ? AppColors.online : null,
          ),
          _SettingsTile(
            label: 'Time sync status',
            value: ble.lastTimeSyncAt != null
                ? 'Synced at ${DateFormat('HH:mm').format(ble.lastTimeSyncAt!)}'
                : 'Not synced',
            icon: Icons.access_time_rounded,
            isDark: isDark,
            valueColor:
                ble.lastTimeSyncAt != null ? AppColors.accentGreen : null,
          ),
          _SettingsTile(
            label: 'Total events loaded',
            value: '${provider.events.length}',
            icon: Icons.warning_amber_rounded,
            isDark: isDark,
          ),
          _SettingsTile(
            label: 'Wear time this session',
            value: ble.wearTimeDisplay,
            icon: Icons.timer_outlined,
            isDark: isDark,
          ),
          const SizedBox(height: 20),

          _SectionHeader(label: 'DEVICE CONFIGURATION', isDark: isDark),
          _SettingsTile(
            label: 'Bad posture threshold',
            value: '20° (read-only)',
            icon: Icons.tune_rounded,
            isDark: isDark,
            readOnly: true,
          ),
          _SettingsTile(
            label: 'Timezone',
            value: 'IST (UTC+5:30)',
            icon: Icons.schedule_rounded,
            isDark: isDark,
            readOnly: true,
          ),
          _SettingsTile(
            label: 'BLE mode',
            value: 'Peripheral / Server mode',
            icon: Icons.bluetooth_searching_rounded,
            isDark: isDark,
            readOnly: true,
          ),
          _SettingsTile(
            label: 'Sensors',
            value: 'MPU-6050 (I²C)',
            icon: Icons.sensors_rounded,
            isDark: isDark,
            readOnly: true,
          ),
          const SizedBox(height: 20),

          _SectionHeader(label: 'AI ANALYSIS', isDark: isDark),
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkCard : AppColors.lightCard,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.accentGreen.withOpacity(0.4),
                width: 0.8,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.accentGreen.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.auto_awesome_rounded,
                      color: AppColors.accentGreen, size: 16),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AI Posture Analysis',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? AppColors.textPrimary
                              : AppColors.textPrimaryLight,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Ready — no setup needed',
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
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.accentGreen.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    '● Active',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.accentGreen,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          _SectionHeader(label: 'ABOUT', isDark: isDark),
          _SettingsTile(
            label: 'App version',
            value: '1.0.0',
            icon: Icons.smartphone_rounded,
            isDark: isDark,
          ),
          _SettingsTile(
            label: 'Firmware version',
            value: 'v1.2.0',
            icon: Icons.memory_rounded,
            isDark: isDark,
          ),
          _SettingsTile(
            label: 'Hardware',
            value: 'XIAO ESP32-C3',
            icon: Icons.developer_board_rounded,
            isDark: isDark,
          ),
          const SizedBox(height: 20),

          _SectionHeader(label: 'DANGER ZONE', isDark: isDark),
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkCard : AppColors.lightCard,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.accentRed.withOpacity(0.35),
                width: 1,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: AppColors.accentRed.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.delete_forever_rounded,
                            color: AppColors.accentRed, size: 15),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Clear App History',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? AppColors.textPrimary
                              : AppColors.textPrimaryLight,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.accentRed.withOpacity(0.10),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${provider.totalBadEvents} events stored',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.accentRed,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Permanently deletes all posture events saved on this phone. '
                    'This does NOT affect the cap\'s memory. '
                    'This action cannot be undone.',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: isDark
                          ? AppColors.textSecondary
                          : AppColors.textSecondaryLight,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: provider.totalBadEvents == 0
                          ? null
                          : () => _confirmClearHistory(context, provider),
                      icon: const Icon(Icons.delete_sweep_rounded, size: 16),
                      label: Text(
                        provider.totalBadEvents == 0
                            ? 'No data to clear'
                            : 'Clear All App History',
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.accentRed,
                        side: BorderSide(
                          color: provider.totalBadEvents == 0
                              ? AppColors.accentRed.withOpacity(0.25)
                              : AppColors.accentRed.withOpacity(0.6),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),
        ].animate(interval: 30.ms).fadeIn(duration: 300.ms),
      ),
    );
  }

  Future<void> _confirmClearHistory(
      BuildContext context, AppProvider provider) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? AppColors.darkCard : AppColors.lightSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded,
                color: AppColors.accentRed, size: 22),
            SizedBox(width: 8),
            Text(
              'Clear All History?',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.accentRed,
              ),
            ),
          ],
        ),
        content: Text(
          'This will permanently delete all ${provider.totalBadEvents} posture events '
          'stored on this phone.\n\n'
          'Your cap\'s memory is NOT affected.\n\n'
          'This cannot be undone.',
          style: TextStyle(
            fontSize: 13,
            height: 1.6,
            color: isDark
                ? AppColors.textSecondary
                : AppColors.textSecondaryLight,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'Cancel',
              style: TextStyle(
                color: AppColors.primaryViolet,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accentRed,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            ),
            child: const Text(
              'Yes, Delete All',
              style: TextStyle(
                  fontWeight: FontWeight.w700, color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await provider.clearAppHistory();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('All app history cleared.'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.accentRed,
          ),
        );
      }
    }
  }
}


class _SectionHeader extends StatelessWidget {
  final String label;
  final bool isDark;

  const _SectionHeader({required this.label, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
          color: AppColors.primaryViolet,
        ),
      ),
    );
  }
}


class _SettingsTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool isDark;
  final bool readOnly;
  final Color? valueColor;

  const _SettingsTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.isDark,
    this.readOnly = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          Icon(icon,
              size: 18,
              color: isDark
                  ? AppColors.textSecondary
                  : AppColors.textSecondaryLight),
          const SizedBox(width: 12),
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
              fontWeight: FontWeight.w600,
              color: valueColor ??
                  (readOnly
                      ? (isDark
                          ? AppColors.textMuted
                          : AppColors.textSecondaryLight)
                      : (isDark
                          ? AppColors.textPrimary
                          : AppColors.textPrimaryLight)),
            ),
          ),
        ],
      ),
    );
  }
}
