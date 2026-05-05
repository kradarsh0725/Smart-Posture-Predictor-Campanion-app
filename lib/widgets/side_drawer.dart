/// Side Drawer Widget
/// Navigation drawer opened from the ≡ hamburger button on the Dashboard.
/// Shows user avatar, profile info, and all navigation menu items.
/// Includes dark mode toggle, version info, and Settings/Storage/Help links.
library;

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../theme/app_theme.dart';
import '../screens/settings_screen.dart';
import '../screens/storage_screen.dart';
import '../screens/personalize_screen.dart';
import '../screens/help_faq_screen.dart';

/// App-level side drawer component.
/// Opened via [DashboardShell]'s scaffold drawer.
class AppSideDrawer extends StatelessWidget {
  const AppSideDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final provider = context.watch<AppProvider>();
    final profile = provider.profile;
    final bg = isDark ? AppColors.darkSurface : AppColors.lightSurface;

    return Drawer(
      backgroundColor: bg,
      width: MediaQuery.of(context).size.width * 0.82,
      child: SafeArea(
        child: Column(
          children: [
            _AvatarSection(
              profile: profile,
              isDark: isDark,
              onPhotoChange: (path) => provider.saveProfile(
                profile.copyWith(photoPath: path),
              ),
            ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.1),
            const SizedBox(height: 8),
            Divider(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              height: 1,
              indent: 20,
              endIndent: 20,
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  _MenuItem(
                    icon: Icons.person_outline_rounded,
                    iconColor: AppColors.primaryViolet,
                    title: 'Personalize',
                    subtitle: 'Name, age, phone',
                    isDark: isDark,
                    delay: 100,
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const PersonalizeScreen()));
                    },
                  ),
                  _MenuItem(
                    icon: Icons.settings_outlined,
                    iconColor: AppColors.accentGreen,
                    title: 'Settings',
                    subtitle: 'Device, thresholds, sync',
                    isDark: isDark,
                    delay: 150,
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const SettingsScreen()));
                    },
                  ),
                  _MenuItem(
                    icon: Icons.storage_outlined,
                    iconColor: AppColors.accentAmber,
                    title: 'Storage',
                    subtitle: 'Cap memory usage',
                    isDark: isDark,
                    delay: 200,
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const StorageScreen()));
                    },
                  ),
                  _MenuItem(
                    icon: Icons.help_outline_rounded,
                    iconColor: AppColors.accentCyan,
                    title: 'Help & FAQ',
                    subtitle: '12 common questions',
                    isDark: isDark,
                    delay: 250,
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const HelpFaqScreen()));
                    },
                  ),
                  const SizedBox(height: 8),
                  Divider(
                    color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                    height: 1,
                  ),
                  const SizedBox(height: 8),
                  // Dark mode toggle
                  _DarkModeToggle(isDark: isDark).animate()
                      .fadeIn(delay: 300.ms),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Text(
                'PostureCap v1.0.0 · FW v1.2.0 · ESP32-C3',
                style: TextStyle(
                  fontSize: 11,
                  color: isDark ? AppColors.textMuted : AppColors.textSecondaryLight,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class _AvatarSection extends StatelessWidget {
  final dynamic profile;
  final bool isDark;
  final void Function(String) onPhotoChange;

  const _AvatarSection({
    required this.profile,
    required this.isDark,
    required this.onPhotoChange,
  });

  Future<void> _pickPhoto() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
      if (picked != null) {
        onPhotoChange(picked.path);
      }
    } catch (e) {
      debugPrint('[Drawer] Photo pick error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      child: Column(
        children: [
          GestureDetector(
            onTap: _pickPhoto,
            child: Stack(
              alignment: Alignment.bottomRight,
              children: [
                // Avatar circle
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppColors.brandGradient,
                    border: Border.all(
                      color: AppColors.primaryPurple.withOpacity(0.5),
                      width: 2.5,
                    ),
                    image: profile.photoPath != null
                        ? DecorationImage(
                            image: FileImage(File(profile.photoPath!)),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: profile.photoPath == null
                      ? Center(
                          child: Text(
                            profile.initials,
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        )
                      : null,
                ),
                // Edit badge
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkCard : AppColors.lightCard,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                      width: 1.5,
                    ),
                  ),
                  child: Icon(
                    Icons.camera_alt_rounded,
                    size: 12,
                    color: isDark ? AppColors.textSecondary : AppColors.textSecondaryLight,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            profile.name.isNotEmpty ? profile.name : 'PostureCap User',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: isDark ? AppColors.textPrimary : AppColors.textPrimaryLight,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Tap to change profile photo',
            style: TextStyle(
              fontSize: 12,
              color: isDark ? AppColors.textMuted : AppColors.textSecondaryLight,
            ),
          ),
        ],
      ),
    );
  }
}


class _MenuItem extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool isDark;
  final int delay;
  final VoidCallback onTap;

  const _MenuItem({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.isDark,
    required this.delay,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: isDark
              ? AppColors.darkCard
              : AppColors.lightCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
            width: 0.5,
          ),
        ),
        child: Row(
          children: [
            // Icon badge
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppColors.textPrimary : AppColors.textPrimaryLight,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? AppColors.textSecondary : AppColors.textSecondaryLight,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: isDark ? AppColors.textMuted : AppColors.textSecondaryLight,
              size: 20,
            ),
          ],
        ),
      ),
    ).animate().fadeIn(delay: delay.ms).slideX(begin: -0.1);
  }
}


class _DarkModeToggle extends StatelessWidget {
  final bool isDark;
  const _DarkModeToggle({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final provider = context.read<AppProvider>();

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.primaryPurple.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.brightness_4_rounded,
              color: AppColors.primaryViolet,
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dark mode',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppColors.textPrimary : AppColors.textPrimaryLight,
                  ),
                ),
                Text(
                  isDark ? 'Currently on' : 'Currently off',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? AppColors.textSecondary : AppColors.textSecondaryLight,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: isDark,
            onChanged: (_) => provider.toggleDarkMode(),
            activeColor: AppColors.primaryViolet,
            activeTrackColor: AppColors.primaryPurple.withOpacity(0.4),
            inactiveThumbColor: Colors.grey.shade400,
            inactiveTrackColor: Colors.grey.shade300,
          ),
        ],
      ),
    );
  }
}
