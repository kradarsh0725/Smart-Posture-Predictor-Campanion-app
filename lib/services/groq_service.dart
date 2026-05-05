/// AI Analysis Service — Groq Provider
/// Primary:  Groq LLaMA 3.3 70B (fastest inference, reliable)
library;

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;


const String _kGroqEndpoint = 'https://api.groq.com/openai/v1/chat/completions';
const String _kGroqModel = 'llama-3.3-70b-versatile';
const String _kBuiltInGroqKey = 'YOUR_API_KEY_HERE';

/// Valid pain locations that the holographic body painter can render.
const List<String> validPainLocations = [
  'head',
  'eyes',
  'neck',
  'shoulders',
  'upper_spine',
  'lower_spine',
  'hips',
];

/// Valid bend directions for animation.
const List<String> validBendDirections = [
  'forward',
  'backward',
  'left',
  'right',
];

class HealthImpact {
  final String impact;
  final String severity; // "low" | "medium" | "high"
  final String detail;
  final String timeframe;
  final String precaution;
  final String painLocation;
  final String bendDirection;
  final int bendIntensity;

  const HealthImpact({
    required this.impact,
    required this.severity,
    required this.detail,
    required this.timeframe,
    required this.precaution,
    required this.painLocation,
    required this.bendDirection,
    required this.bendIntensity,
  });

  factory HealthImpact.fromJson(Map<String, dynamic> json) {
    String rawLocation = (json['pain_location'] as String? ?? 'neck').toLowerCase().trim();
    if (!validPainLocations.contains(rawLocation)) rawLocation = 'neck';

    String rawDirection = (json['bend_direction'] as String? ?? 'forward').toLowerCase().trim();
    if (!validBendDirections.contains(rawDirection)) rawDirection = 'forward';

    int rawIntensity = 50;
    final intensityVal = json['bend_intensity'];
    if (intensityVal is int) {
      rawIntensity = intensityVal.clamp(1, 100);
    } else if (intensityVal is String) {
      rawIntensity = (int.tryParse(intensityVal) ?? 50).clamp(1, 100);
    }

    return HealthImpact(
      impact: json['impact'] as String? ?? '',
      severity: (json['severity'] as String? ?? 'low').toLowerCase(),
      detail: json['detail'] as String? ?? '',
      timeframe: json['timeframe'] as String? ?? '',
      precaution: json['precaution'] as String? ?? '',
      painLocation: rawLocation,
      bendDirection: rawDirection,
      bendIntensity: rawIntensity,
    );
  }
}

class AnalysisConclusion {
  final String overallRisk;   // "high" | "medium" | "low"
  final String summary;
  final String keyTakeaway;
  final String nextSteps;

  const AnalysisConclusion({
    required this.overallRisk,
    required this.summary,
    required this.keyTakeaway,
    required this.nextSteps,
  });

  factory AnalysisConclusion.fromJson(Map<String, dynamic> json) {
    return AnalysisConclusion(
      overallRisk: (json['overall_risk'] as String? ?? 'medium').toLowerCase(),
      summary: json['summary'] as String? ?? '',
      keyTakeaway: json['key_takeaway'] as String? ?? '',
      nextSteps: json['next_steps'] as String? ?? '',
    );
  }
}

class AnalysisResult {
  final List<HealthImpact> impacts;
  final AnalysisConclusion conclusion;

  const AnalysisResult({
    required this.impacts,
    required this.conclusion,
  });
}

class GroqService {
  final String apiKey;

  const GroqService({required this.apiKey});

  Future<AnalysisResult> analyzePosture({
    required int badEventsToday,
    required double avgBadMinutesPerDay,
    required double worstPitch,
    required double worstRoll,
    required int totalWearDays,
    required String userName,
    required int userAge,
  }) async {
    final displayName = userName.isNotEmpty ? userName : 'User';
    final riskScore = _calculateRiskScore(
      badEventsToday: badEventsToday,
      avgBadMinutesPerDay: avgBadMinutesPerDay,
      worstPitch: worstPitch,
      worstRoll: worstRoll,
    );
    final cardCount = _determineCardCount(riskScore);
    final prompt = _buildCompactPrompt(
      displayName: displayName,
      userAge: userAge,
      badEventsToday: badEventsToday,
      avgBadMinutesPerDay: avgBadMinutesPerDay,
      worstPitch: worstPitch,
      worstRoll: worstRoll,
      totalWearDays: totalWearDays,
      cardCount: cardCount,
    );

    try {
      debugPrint('[Analysis] Calling Groq API...');
      return await _callGroq(prompt);
    } catch (e) {
      debugPrint('[Analysis] Groq failed: $e');
      throw GroqException('Groq API failed: $e');
    }
  }

  Future<AnalysisResult> _callGroq(Map<String, String> prompt) async {
    final key = apiKey.isNotEmpty ? apiKey : _kBuiltInGroqKey;
    final body = jsonEncode({
      'model': _kGroqModel,
      'messages': [
        {'role': 'system', 'content': prompt['system']},
        {'role': 'user', 'content': prompt['user']},
      ],
      'temperature': 0.6,
      'response_format': {'type': 'json_object'},
      'max_tokens': 3000,
    });

    final response = await http.post(
      Uri.parse(_kGroqEndpoint),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $key',
      },
      body: body,
    ).timeout(const Duration(seconds: 30));

    debugPrint('[Groq] Status: ${response.statusCode}');

    if (response.statusCode != 200) {
      final errBody = jsonDecode(response.body);
      final msg = errBody['error']?['message'] ?? 'Unknown Groq error';
      throw GroqException('Groq error (${response.statusCode}): $msg');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = decoded['choices'] as List<dynamic>?;
    if (choices == null || choices.isEmpty) {
      throw GroqException('No choices in Groq response');
    }

    final content = choices[0]['message']['content'] as String;
    return _parseResponse(content);
  }

  AnalysisResult _parseResponse(String rawContent) {
    final cleaned = rawContent
        .replaceAll('```json', '')
        .replaceAll('```', '')
        .trim();
    final jsonObj = jsonDecode(cleaned);

    if (jsonObj is List) {
      final impacts = jsonObj
          .map((e) => HealthImpact.fromJson(e as Map<String, dynamic>))
          .toList();
      return AnalysisResult(
        impacts: impacts,
        conclusion: const AnalysisConclusion(
          overallRisk: 'medium',
          summary: 'Analysis complete. Review the identified risks above and take corrective action.',
          keyTakeaway: 'Consistent small corrections prevent long-term damage.',
          nextSteps: 'Set posture reminders every 30 minutes and practice the recommended exercises daily.',
        ),
      );
    }

    final jsonMap = jsonObj as Map<String, dynamic>;
    final impactsArr = jsonMap['impacts'] as List<dynamic>? ?? [];
    final conclusionMap = jsonMap['conclusion'] as Map<String, dynamic>? ?? {};

    return AnalysisResult(
      impacts: impactsArr
          .map((e) => HealthImpact.fromJson(e as Map<String, dynamic>))
          .toList(),
      conclusion: AnalysisConclusion.fromJson(conclusionMap),
    );
  }

  Map<String, String> _buildCompactPrompt({
    required String displayName,
    required int userAge,
    required int badEventsToday,
    required double avgBadMinutesPerDay,
    required double worstPitch,
    required double worstRoll,
    required int totalWearDays,
    required int cardCount,
  }) {
    const systemMessage =
        'You are a posture health expert. Analyze data considering age. '
        'Return ONLY raw valid JSON, no markdown/explanation. It must match the requested JSON schema.';

    final userMessage = '''Analyze posture for $displayName (age $userAge).

Data: events=$badEventsToday, avg_bad_min=${avgBadMinutesPerDay.toStringAsFixed(1)}, pitch=${worstPitch.toStringAsFixed(1)}°, roll=${worstRoll.toStringAsFixed(1)}°, days=$totalWearDays

Return exactly this JSON format:
{
  "impacts": [...$cardCount items...],
  "conclusion": {...}
}

Each impact item format: {"impact":"<short risk name, max 3 words>","severity":"high|medium|low","pain_location":"<one of: head,eyes,neck,shoulders,upper_spine,lower_spine,hips>","bend_direction":"<forward|backward|left|right>","bend_intensity":<1-100>,"timeframe":"<e.g. 6 months, 1 year, 2 years>","detail":"<2-3 sentences: mention exact ${worstPitch.toStringAsFixed(1)}° pitch or ${worstRoll.toStringAsFixed(1)}° roll, progression, age $userAge relevance. Use name $displayName>","precaution":"<1-2 actionable sentences with specific fix>"}

Conclusion format: {"overall_risk":"high|medium|low","summary":"<2 sentences for $displayName, age $userAge>","key_takeaway":"<1 key message>","next_steps":"<2 sentences, specific routines>"}

Rules: each impact must have DIFFERENT pain_location. Reference exact angles. No duplicate body parts.''';

    return {'system': systemMessage, 'user': userMessage};
  }

  double _calculateRiskScore({
    required int badEventsToday,
    required double avgBadMinutesPerDay,
    required double worstPitch,
    required double worstRoll,
  }) {
    double score = 0;
    score += (badEventsToday.clamp(0, 50) / 50) * 25;
    score += (avgBadMinutesPerDay.clamp(0, 120) / 120) * 25;
    score += (worstPitch.abs().clamp(0, 90) / 90) * 30;
    score += (worstRoll.abs().clamp(0, 45) / 45) * 20;
    return score.clamp(0, 100);
  }

  int _determineCardCount(double riskScore) {
    if (riskScore >= 75) return 7;
    if (riskScore >= 60) return 6;
    if (riskScore >= 40) return 5;
    if (riskScore >= 20) return 4;
    return 3;
  }
}

class GroqException implements Exception {
  final String message;
  const GroqException(this.message);

  @override
  String toString() => 'GroqException: $message';
}
