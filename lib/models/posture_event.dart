/// PostureEvent Model
/// Represents a single bad posture detection event.
library;

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

class PostureEvent {
  final DateTime timestamp;
  final double pitch;
  final double roll;

  const PostureEvent({
    required this.timestamp,
    required this.pitch,
    required this.roll,
  });


  /// Converts this event to a JSON-serializable map.
  /// Uses millisecondsSinceEpoch for compact, lossless timestamp storage.
  Map<String, dynamic> toJson() => {
    'ts':    timestamp.millisecondsSinceEpoch,
    'pitch': pitch,
    'roll':  roll,
  };

  /// Creates a PostureEvent from a persisted JSON map.
  /// Returns null if the map is malformed so bad entries are skipped gracefully.
  static PostureEvent? fromJson(Map<String, dynamic> json) {
    try {
      return PostureEvent(
        timestamp: DateTime.fromMillisecondsSinceEpoch(json['ts'] as int),
        pitch:     (json['pitch'] as num).toDouble(),
        roll:      (json['roll']  as num).toDouble(),
      );
    } catch (e) {
      debugPrint('[PostureEvent] fromJson failed: $e  raw=$json');
      return null;
    }
  }


  /// Parses a PostureEvent from a raw BLE CSV line received during DOWNLOAD.
  ///
  /// Supported timestamp formats:
  ///   1. Unix epoch seconds   — "1775730000,pitch,roll"
  ///   2. ISO 8601             — "2025-01-15T14:32:07,pitch,roll"
  ///   3. Wall-clock HH:MM:SS  — "21:48:13,pitch,roll"  (real time from cap RTC)
  ///   4. Wall-clock HH:MM     — "21:48,pitch,roll"
  ///   5. Uptime with prefix   — "UP-00:04,pitch,roll"  (uptime, subtracted from now)
  ///
  /// NOTE: Bare HH:MM or HH:MM:SS is treated as REAL WALL-CLOCK TIME
  /// (i.e. today at that hour:minute:second), NOT as device uptime.
  /// If the parsed time is in the future, yesterday is assumed.
  ///
  /// Returns null only if the line is a header row or completely unparseable.
  static PostureEvent? fromBleLine(String line) {
    try {
      final trimmed = line.trim();
      if (trimmed.isEmpty) return null;

      // Skip header rows
      if (trimmed.toLowerCase().startsWith('timestamp') ||
          trimmed.toLowerCase().startsWith('time')) {
        debugPrint('[PostureEvent] Skipped header: "$trimmed"');
        return null;
      }

      final parts = trimmed.split(',');
      if (parts.length < 3) {
        debugPrint('[PostureEvent] Too few columns (${parts.length}): "$trimmed"');
        return null;
      }

      final rawTs = parts[0].trim();

      // Parse pitch and roll — handle both decimal formats
      double? pitch = double.tryParse(parts[1].trim());
      double? roll  = double.tryParse(parts[2].trim());

      if (pitch == null || roll == null) {
        debugPrint('[PostureEvent] Could not parse pitch/roll from: "$trimmed"');
        return null;
      }

      DateTime ts;

      final epoch = int.tryParse(rawTs);
      if (epoch != null && epoch > 1000000000) {
        ts = DateTime.fromMillisecondsSinceEpoch(epoch * 1000);
        debugPrint('[PostureEvent] Parsed epoch: $rawTs → $ts');
        return PostureEvent(timestamp: ts, pitch: pitch, roll: roll);
      }

      if (rawTs.contains('T') || RegExp(r'^\d{4}-').hasMatch(rawTs)) {
        try {
          ts = DateTime.parse(rawTs);
          debugPrint('[PostureEvent] Parsed ISO8601: $rawTs → $ts');
          return PostureEvent(timestamp: ts, pitch: pitch, roll: roll);
        } catch (_) {
          // Fall through
        }
      }

      if (rawTs.toUpperCase().startsWith('UP-')) {
        final uptimeStr   = rawTs.substring(3);
        final uptimeParts = uptimeStr.split(':');
        if (uptimeParts.length >= 2) {
          final h = int.tryParse(uptimeParts[0]) ?? 0;
          final m = int.tryParse(uptimeParts[1]) ?? 0;
          final s = uptimeParts.length >= 3
              ? (int.tryParse(uptimeParts[2]) ?? 0)
              : 0;
          ts = DateTime.now().subtract(Duration(hours: h, minutes: m, seconds: s));
          debugPrint('[PostureEvent] Parsed UP- uptime: $rawTs → $ts');
          return PostureEvent(timestamp: ts, pitch: pitch, roll: roll);
        }
      }

      final bareTimeParts = rawTs.split(':');
      if (bareTimeParts.length >= 2 &&
          int.tryParse(bareTimeParts[0]) != null &&
          int.tryParse(bareTimeParts[1]) != null) {
        final h = int.tryParse(bareTimeParts[0]) ?? 0;
        final m = int.tryParse(bareTimeParts[1]) ?? 0;
        final s = bareTimeParts.length >= 3
            ? (int.tryParse(bareTimeParts[2]) ?? 0)
            : 0;

        final now = DateTime.now();
        ts = DateTime(now.year, now.month, now.day, h, m, s);

        if (ts.isAfter(now)) {
          ts = ts.subtract(const Duration(days: 1));
        }

        debugPrint('[PostureEvent] Parsed bare HH:MM:SS as wall-clock: $rawTs → $ts');
        return PostureEvent(timestamp: ts, pitch: pitch, roll: roll);
      }

      debugPrint('[PostureEvent] ⚠ UNKNOWN FORMAT — skipped: "$rawTs" '
          '(full line: "$trimmed")');
      return null;
    } catch (e, stack) {
      debugPrint('[PostureEvent] Exception parsing "$line": $e\n$stack');
      return null;
    }
  }


  /// Converts this event to a CSV row string.
  String toCsvRow() {
    final iso = DateFormat("yyyy-MM-dd'T'HH:mm:ss").format(timestamp);
    return '$iso,${pitch.toStringAsFixed(1)},${roll.toStringAsFixed(1)}';
  }

  /// Human-readable time: "14:32:07 IST"
  String get timeLabel =>
      '${DateFormat('HH:mm:ss').format(timestamp)} IST';

  /// Date label: "TODAY", "YESTERDAY", or "15 JAN"
  String get dateLabel {
    final now       = DateTime.now();
    final eventDate = DateTime(timestamp.year, timestamp.month, timestamp.day);
    final today     = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    if (eventDate == today)     return 'TODAY';
    if (eventDate == yesterday) return 'YESTERDAY';
    return DateFormat('dd MMM').format(timestamp).toUpperCase();
  }

  double get maxAngle => pitch.abs() > roll.abs() ? pitch.abs() : roll.abs();

  @override
  String toString() => 'PostureEvent($timeLabel, pitch: $pitch°, roll: $roll°)';
}


const String csvHeader = 'timestamp,pitch_deg,roll_deg\n';

String eventsToCsv(List<PostureEvent> events) {
  final buf = StringBuffer(csvHeader);
  for (final e in events) {
    buf.writeln(e.toCsvRow());
  }
  return buf.toString();
}
