/// Personalize Screen
/// Allows the user to set their name, age, and phone number.
/// Data is persisted in SharedPreferences permanently.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../models/user_profile.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/faq_accordion.dart';


/// Screen for user to set name, age, phone number.
/// Saves to SharedPreferences on form submit.
class PersonalizeScreen extends StatefulWidget {
  const PersonalizeScreen({super.key});

  @override
  State<PersonalizeScreen> createState() => _PersonalizeScreenState();
}

class _PersonalizeScreenState extends State<PersonalizeScreen> {
  late TextEditingController _nameCtrl;
  late TextEditingController _ageCtrl;
  late TextEditingController _phoneCtrl;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    final profile = context.read<AppProvider>().profile;
    _nameCtrl = TextEditingController(text: profile.name);
    _ageCtrl = TextEditingController(
        text: profile.age != null ? '${profile.age}' : '');
    _phoneCtrl = TextEditingController(text: profile.phone ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final provider = context.read<AppProvider>();
    await provider.saveProfile(UserProfile(
      name: _nameCtrl.text.trim(),
      age: _ageCtrl.text.trim().isNotEmpty
          ? int.tryParse(_ageCtrl.text.trim())
          : null,
      phone: _phoneCtrl.text.trim().isNotEmpty
          ? _phoneCtrl.text.trim()
          : null,
      photoPath: provider.profile.photoPath,
    ));

    if (mounted) {
      HapticFeedback.lightImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile saved!')),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        title: const Text('Personalize'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          TextButton(
            onPressed: _save,
            child: Text(
              'Save',
              style: TextStyle(
                color: AppColors.primaryViolet,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 8),
            _Field(
              label: 'Your name',
              hint: 'e.g. Arjun Singh',
              controller: _nameCtrl,
              isDark: isDark,
              validator: (v) => v == null || v.trim().isEmpty
                  ? 'Please enter your name'
                  : null,
              inputType: TextInputType.name,
              delay: 0,
            ),
            const SizedBox(height: 14),
            _Field(
              label: 'Age (optional)',
              hint: 'e.g. 22',
              controller: _ageCtrl,
              isDark: isDark,
              inputType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              delay: 100,
            ),
            const SizedBox(height: 14),
            _Field(
              label: 'Phone number (optional)',
              hint: 'e.g. +91 9876543210',
              controller: _phoneCtrl,
              isDark: isDark,
              inputType: TextInputType.phone,
              delay: 200,
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _save,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text('Save Profile',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ).animate().fadeIn(delay: 300.ms),
          ],
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final bool isDark;
  final String? Function(String?)? validator;
  final TextInputType? inputType;
  final List<TextInputFormatter>? inputFormatters;
  final int delay;

  const _Field({
    required this.label,
    required this.hint,
    required this.controller,
    required this.isDark,
    this.validator,
    this.inputType,
    this.inputFormatters,
    required this.delay,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: isDark ? AppColors.textSecondary : AppColors.textSecondaryLight,
            letterSpacing: 0.3,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          validator: validator,
          keyboardType: inputType,
          inputFormatters: inputFormatters,
          style: TextStyle(
            fontSize: 14,
            color: isDark ? AppColors.textPrimary : AppColors.textPrimaryLight,
          ),
          decoration: InputDecoration(
            hintText: hint,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
      ],
    ).animate().fadeIn(delay: delay.ms).slideY(begin: 0.1);
  }
}


/// Displays 10–12 Q&A accordion items covering all aspects of the app and cap.
class HelpFaqScreen extends StatelessWidget {
  const HelpFaqScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        title: const Text('Help & FAQ'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.primaryPurple.withOpacity(0.15),
                    AppColors.accentCyan.withOpacity(0.08),
                  ],
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: AppColors.primaryPurple.withOpacity(0.2)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.help_outline_rounded,
                      color: AppColors.primaryViolet, size: 20),
                  const SizedBox(width: 10),
                  Text(
                    '${helpFaqItems.length} questions & answers',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryViolet,
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(),
            const SizedBox(height: 16),
            const FaqAccordion(items: helpFaqItems, initiallyExpanded: true),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
