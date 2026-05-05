/// FaqAccordion Widget
/// Renders a list of expandable FAQ question/answer cards.
/// Used on the Landing screen and the Help & FAQ drawer page.
library;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_theme.dart';

/// A single FAQ entry model.
class FaqItem {
  final String question;
  final String answer;
  const FaqItem({required this.question, required this.answer});
}

/// Renders a column of animated accordion FAQ cards.
/// Each card expands/collapses on tap with smooth animation.
///
/// Parameters:
/// - [items]: List of [FaqItem] to display.
/// - [initiallyExpanded]: If true, the first item starts open.
class FaqAccordion extends StatefulWidget {
  final List<FaqItem> items;
  final bool initiallyExpanded;

  const FaqAccordion({
    super.key,
    required this.items,
    this.initiallyExpanded = false,
  });

  @override
  State<FaqAccordion> createState() => _FaqAccordionState();
}

class _FaqAccordionState extends State<FaqAccordion> {
  int? _openIndex;

  @override
  void initState() {
    super.initState();
    if (widget.initiallyExpanded && widget.items.isNotEmpty) {
      _openIndex = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: List.generate(widget.items.length, (i) {
        final item = widget.items[i];
        final isOpen = _openIndex == i;
        return _FaqCard(
          item: item,
          isOpen: isOpen,
          isDark: isDark,
          onTap: () => setState(() => _openIndex = isOpen ? null : i),
        ).animate().fadeIn(delay: (80 * i).ms).slideY(begin: 0.1, curve: Curves.easeOut);
      }),
    );
  }
}

/// Individual FAQ card with animated expansion.
class _FaqCard extends StatelessWidget {
  final FaqItem item;
  final bool isOpen;
  final bool isDark;
  final VoidCallback onTap;

  const _FaqCard({
    required this.item,
    required this.isOpen,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isDark ? AppColors.darkCard : AppColors.lightCard;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isOpen ? AppColors.primaryPurple.withOpacity(0.6) : border,
            width: 0.5,
          ),
        ),
        child: Column(
          children: [
            // Question row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      item.question,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: isDark ? AppColors.textPrimary : AppColors.textPrimaryLight,
                      ),
                    ),
                  ),
                  AnimatedRotation(
                    turns: isOpen ? 0.125 : 0, // 45° rotation = × icon style
                    duration: const Duration(milliseconds: 250),
                    child: Icon(
                      Icons.add_rounded,
                      size: 20,
                      color: isOpen ? AppColors.primaryViolet : AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            // Answer
            AnimatedCrossFade(
              firstChild: const SizedBox.shrink(),
              secondChild: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                child: Text(
                  item.answer,
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark ? AppColors.textSecondary : AppColors.textSecondaryLight,
                    height: 1.6,
                  ),
                ),
              ),
              crossFadeState: isOpen
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              duration: const Duration(milliseconds: 300),
              sizeCurve: Curves.easeInOut,
            ),
          ],
        ),
      ),
    );
  }
}


/// The 4 FAQ items shown on the Landing screen.
const List<FaqItem> landingFaqItems = [
  FaqItem(
    question: 'How do I connect the cap?',
    answer:
        'Make sure your PostureCap is powered on with BLE mode active (check the LED). '
        'Tap "Scan to Connect" on the landing screen. The app will automatically '
        'find your cap and connect within seconds.',
  ),
  FaqItem(
    question: 'What does the vibration mean?',
    answer:
        'The cap vibrates when your head tilts more than 20° from the neutral position '
        '(pitch or roll). This is your real-time reminder to correct your posture. '
        'A single buzz = one bad posture detection event.',
  ),
  FaqItem(
    question: 'How do I export my data?',
    answer:
        'Go to the Log tab → tap "Export CSV". Your posture history is saved as a '
        'CSV file in your phone\'s Documents folder. You can also find all saved '
        'files in the Storage screen via the side drawer.',
  ),
  FaqItem(
    question: 'What does AI Prediction do?',
    answer:
        'The AI Analysis screen sends your posture statistics to Gemini AI, '
        'which acts as a physiotherapist. It analyzes your data and returns '
        '5–7 health impact cards with severity ratings, detailed explanations, '
        'and personalized precautions.',
  ),
];

/// Extended 12-item FAQ for the Help & FAQ drawer page.
const List<FaqItem> helpFaqItems = [
  ...landingFaqItems,
  FaqItem(
    question: 'How accurate is the posture detection?',
    answer:
        'The MPU-6050 sensor measures pitch and roll with ±0.1° accuracy. '
        'Detection triggers when either angle exceeds 20°. For best accuracy, '
        'position the cap firmly on your head before putting it on.',
  ),
  FaqItem(
    question: 'How long does the cap battery last?',
    answer:
        'Battery life depends on vibration frequency and BLE activity. '
        'On average, the XIAO ESP32-C3 runs approximately 6–8 hours on a '
        'standard LiPo battery. Charge via USB-C.',
  ),
  FaqItem(
    question: 'What is the ACK download protocol?',
    answer:
        'When you download data, the app sends "DOWNLOAD" to the cap. '
        'The cap sends one line, waits for an "ACK", then sends the next line. '
        'This ensures zero data loss even on weak BLE connections.',
  ),
  FaqItem(
    question: 'Can I use the app without a cap?',
    answer:
        'Yes! You can view previously downloaded data, run AI analysis, and '
        'browse posture history even when the cap is offline. BLE features '
        'like live gauges require an active connection.',
  ),
  FaqItem(
    question: 'How does the Streak Counter work?',
    answer:
        'The streak counts consecutive days where your posture score was '
        'above 80%. Miss a day or score below 80% and the streak resets. '
        'Wear the cap regularly to build long streaks!',
  ),
  FaqItem(
    question: 'Is my data stored in the cloud?',
    answer:
        'No. All data stays on your device and the cap\'s flash memory. '
        'AI analysis sends anonymized statistics to Google\'s Gemini API '
        'but no raw posture data or personal identifiers are transmitted.',
  ),
  FaqItem(
    question: 'How do I clear the cap\'s memory?',
    answer:
        'Open the Log tab → tap "Clear Cap Data" → confirm the dialog. '
        'This sends a CLEAR command to erase all flash logs on the cap. '
        'Your previously exported CSV files on the phone are unaffected.',
  ),
  FaqItem(
    question: 'What does "Wear Time" measure?',
    answer:
        'Wear time is computed app-side from the moment the first BLE packet '
        'is received until you disconnect. It resets each session. '
        'No firmware changes are needed for this feature.',
  ),
];
