/// AppProvider
/// Central state management for PostureCap.
/// Combines BLE data, posture events, CSV files, UI state, and user profile.
/// Listens to BleService and updates all derived state reactively.
///
/// All posture events are saved to a JSON file on the phone's app-private
/// storage (via getApplicationDocumentsDirectory). The file is written every
/// time new events arrive — both from live BLE streaming and from a cap
/// download — so no data is ever lost when the app is closed.
///
/// The cap's CLEAR command only wipes the cap's own flash memory.
/// It does NOT touch the phone-side event history.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_app_badger/flutter_app_badger.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/posture_event.dart';
import '../models/user_profile.dart';
import '../services/ble_service.dart';
import '../services/notification_service.dart';


const String _kPrefName        = 'user_name';
const String _kPrefAge         = 'user_age';
const String _kPrefPhone       = 'user_phone';
const String _kPrefPhoto       = 'user_photo';
const String _kPrefDarkMode    = 'dark_mode';
const String _kPrefGroqKey   = 'groq_api_key';
const String _kPrefFirstLoad   = 'first_load_done';
const String _kPrefFirmwareVer = 'firmware_version';

/// Filename for the persisted posture-event JSON file.
/// Stored inside getApplicationDocumentsDirectory()/posturecap_data/
const String _kEventsFileName = 'posture_events.json';

/// Main application state provider.
/// Observed by all screens through Provider.of<AppProvider>(context).
class AppProvider extends ChangeNotifier {
  final BleService _ble;
  final NotificationService _notif;

  AppProvider({
    required BleService bleService,
    required NotificationService notificationService,
  })  : _ble = bleService,
        _notif = notificationService {
    _init();
  }

  bool _isDarkMode = true;
  bool get isDarkMode => _isDarkMode;

  UserProfile _profile = const UserProfile();
  UserProfile get profile => _profile;

  final List<PostureEvent> _events = [];
  List<PostureEvent> get events => List.unmodifiable(_events);

  /// Today's events only
  List<PostureEvent> get todayEvents {
    final today = DateTime.now();
    return _events.where((e) =>
        e.timestamp.year  == today.year &&
        e.timestamp.month == today.month &&
        e.timestamp.day   == today.day).toList();
  }

  /// Events grouped by date label for the log screen
  Map<String, List<PostureEvent>> get groupedEvents {
    final map = <String, List<PostureEvent>>{};
    for (final e in _events.reversed) {
      final key = e.dateLabel;
      map.putIfAbsent(key, () => []).add(e);
    }
    return map;
  }

  final List<SensorReading> _sessionReadings = [];
  List<SensorReading> get sessionReadings => List.unmodifiable(_sessionReadings);

  int get totalBadEvents => _events.length;
  int get todayBadEvents => todayEvents.length;

  /// Today's posture score as integer percent (0–100).
  int get todayScore {
    final eventsToday = todayBadEvents;
    if (eventsToday == 0) return 100;
    return (100 - eventsToday * 5).clamp(0, 100);
  }

  double get displayPitch {
    if (_ble.lastReading != null) return _ble.lastReading!.pitch;
    if (_events.isNotEmpty) return _events.last.pitch;
    return 0.0;
  }

  double get displayRoll {
    if (_ble.lastReading != null) return _ble.lastReading!.roll;
    if (_events.isNotEmpty) return _events.last.roll;
    return 0.0;
  }

  bool get isLiveGauge => _ble.lastReading != null;

  double _sessionTotalMinutes = 0;

  double get worstPitch {
    if (_events.isEmpty) return 0;
    return _events.map((e) => e.pitch.abs()).reduce((a, b) => a > b ? a : b);
  }

  double get worstRoll {
    if (_events.isEmpty) return 0;
    return _events.map((e) => e.roll.abs()).reduce((a, b) => a > b ? a : b);
  }

  double get avgBadMinutesPerDay {
    if (_events.isEmpty) return 0;
    final days = <String>{};
    for (final e in _events) {
      days.add(DateFormat('yyyy-MM-dd').format(e.timestamp));
    }
    return (todayBadEvents * 0.5) / days.length.clamp(1, 999);
  }

  int get totalWearDays {
    final days = <String>{};
    for (final e in _events) {
      days.add(DateFormat('yyyy-MM-dd').format(e.timestamp));
    }
    return days.length;
  }

  String get lastAlertLabel {
    if (_events.isEmpty) return 'Never';
    final last = _events.last.timestamp;
    final diff = DateTime.now().difference(last);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  int _streakDays = 0;
  int get streakDays => _streakDays;

  Map<DateTime, int> get monthlyScoreMap {
    final map = <DateTime, int>{};
    final now = DateTime.now();
    final eventsByDay = <String, int>{};
    for (final e in _events) {
      final key = DateFormat('yyyy-MM-dd').format(e.timestamp);
      eventsByDay[key] = (eventsByDay[key] ?? 0) + 1;
    }
    for (int d = 1; d <= now.day; d++) {
      final date = DateTime(now.year, now.month, d);
      final key  = DateFormat('yyyy-MM-dd').format(date);
      final evts = eventsByDay[key] ?? 0;
      map[date]  = (100 - evts * 5).clamp(0, 100);
    }
    return map;
  }

  List<int> get weeklyBadCounts {
    final result = <int>[];
    final now    = DateTime.now();
    for (int i = 6; i >= 0; i--) {
      final day   = now.subtract(Duration(days: i));
      final count = _events.where((e) =>
          e.timestamp.year  == day.year &&
          e.timestamp.month == day.month &&
          e.timestamp.day   == day.day).length;
      result.add(count);
    }
    return result;
  }

  List<FileSystemEntity> _csvFiles = [];
  List<FileSystemEntity> get csvFiles => List.unmodifiable(_csvFiles);

  bool _isDownloading     = false;
  bool get isDownloading  => _isDownloading;
  int  _downloadedLines   = 0;
  int  get downloadedLines => _downloadedLines;
  List<String> _lastRawLines = [];
  List<String> get lastRawLines => List.unmodifiable(_lastRawLines);
  int _lastParseFailCount = 0;
  int get lastParseFailCount => _lastParseFailCount;

  String? _storageRaw;
  String? get storageRaw => _storageRaw;

  int get storageUsedKb {
    if (_storageRaw == null) return 0;
    final parts = _storageRaw!.split('/');
    if (parts.length == 3) return (int.tryParse(parts[1]) ?? 0) ~/ 1024;
    return int.tryParse(parts[0]) ?? 0;
  }

  int get storageTotalKb {
    if (_storageRaw == null) return 4096;
    final parts = _storageRaw!.split('/');
    if (parts.length == 3) return (int.tryParse(parts[0]) ?? 0) ~/ 1024;
    return int.tryParse(parts.length > 1 ? parts[1] : '4096') ?? 4096;
  }

  int get storageFreeKb {
    if (_storageRaw == null) return 0;
    final parts = _storageRaw!.split('/');
    if (parts.length == 3) return (int.tryParse(parts[2]) ?? 0) ~/ 1024;
    return storageTotalKb - storageUsedKb;
  }

  String _groqApiKey = '';
  String get groqApiKey => _groqApiKey;

  bool _showOnboarding = false;
  bool get showOnboarding => _showOnboarding;

  String? _sessionSummary;
  String? get sessionSummary => _sessionSummary;

  Timer? _autoSyncTimer;

  bool _isAutoSyncing    = false;
  bool get isAutoSyncing => _isAutoSyncing;
  bool _autoSyncComplete = false;
  bool get autoSyncComplete => _autoSyncComplete;

  // PERSISTENCE — local JSON file

  /// Returns (and creates if needed) the File used to store all posture events.
  Future<File> _eventsFile() async {
    final dir     = await getApplicationDocumentsDirectory();
    final dataDir = Directory('${dir.path}/posturecap_data');
    if (!await dataDir.exists()) await dataDir.create(recursive: true);
    return File('${dataDir.path}/$_kEventsFileName');
  }

  /// Loads persisted events from the JSON file on device storage.
  /// Called once during [_init]. Silently handles missing / corrupt files.
  Future<void> _loadEvents() async {
    try {
      final file = await _eventsFile();
      if (!await file.exists()) {
        debugPrint('[AppProvider] No persisted events file yet — starting fresh.');
        return;
      }

      final raw  = await file.readAsString();
      final list = jsonDecode(raw) as List<dynamic>;

      int loaded = 0;
      for (final item in list) {
        final event = PostureEvent.fromJson(item as Map<String, dynamic>);
        if (event != null) {
          _events.add(event);
          loaded++;
        }
      }

      _events.sort((a, b) => a.timestamp.compareTo(b.timestamp));
      debugPrint('[AppProvider] Loaded $loaded persisted events from storage.');
      notifyListeners();
    } catch (e) {
      // Corrupt file or JSON error — don't crash the app, just start fresh
      debugPrint('[AppProvider] Failed to load persisted events: $e');
    }
  }

  /// Saves the complete event list to the JSON file on device storage.
  /// Called after every mutation to _events so data is never lost.
  Future<void> _saveEvents() async {
    try {
      final file     = await _eventsFile();
      final jsonList = _events.map((e) => e.toJson()).toList();
      await file.writeAsString(jsonEncode(jsonList));
      debugPrint('[AppProvider] Saved ${_events.length} events to storage.');
    } catch (e) {
      debugPrint('[AppProvider] Failed to save events: $e');
    }
  }

  // INIT

  Future<void> _init() async {
    await _loadPreferences();
    await _loadEvents();       // ← Restores all previous posture history
    await _loadCsvFiles();
    _listenToBle();
    await _notif.initialize();
  }

  Future<void> _loadPreferences() async {
    final prefs   = await SharedPreferences.getInstance();
    _isDarkMode   = prefs.getBool(_kPrefDarkMode) ?? false; // default: light mode for new users
    _groqApiKey = prefs.getString(_kPrefGroqKey) ?? '';
    _showOnboarding = !(prefs.getBool(_kPrefFirstLoad) ?? false);

    _profile = UserProfile(
      name:      prefs.getString(_kPrefName) ?? '',
      age:       prefs.getInt(_kPrefAge),
      phone:     prefs.getString(_kPrefPhone),
      photoPath: prefs.getString(_kPrefPhoto),
    );
    notifyListeners();
  }

  // BLE LISTENER

  void _listenToBle() {
    _ble.sensorStream.listen((reading) async {
      _sessionReadings.add(reading);
      if (reading.pitch.abs() > 20 || reading.roll.abs() > 20) {
        final event = PostureEvent(
          timestamp: reading.receivedAt,
          pitch:     reading.pitch,
          roll:      reading.roll,
        );
        _events.add(event);
        _computeStreak();
        _updateBadge();

        await _saveEvents();

        await _notif.showBadPostureNotification(
          pitch: reading.pitch, roll: reading.roll,
        );
        HapticFeedback.heavyImpact();
      }
      _sessionTotalMinutes = _ble.sessionStartTime != null
          ? DateTime.now().difference(_ble.sessionStartTime!).inMinutes.toDouble()
          : 0;
      notifyListeners();
    });

    BleConnectionState _prevBleState = BleConnectionState.disconnected;

    _ble.addListener(() {
      final currentState = _ble.state;

      if (currentState == BleConnectionState.ready &&
          _prevBleState != BleConnectionState.ready) {
        debugPrint('[AppProvider] BLE state → ready. Starting auto-sync.');
        _startAutoSync();
        _notif.requestPermission();
      }

      if (currentState == BleConnectionState.disconnected &&
          _prevBleState != BleConnectionState.disconnected) {
        debugPrint('[AppProvider] BLE disconnected. Stopping auto-sync.');
        _stopAutoSync();
        _generateSessionSummary();
      }

      _prevBleState = currentState;
      notifyListeners();
    });
  }

  // AUTO SYNC

  void _startAutoSync() {
    _autoSyncTimer?.cancel();
    Future.delayed(const Duration(seconds: 7), () {
      if (_ble.state == BleConnectionState.ready) {
        debugPrint('[AppProvider] Auto-sync: initial download starting...');
        _runAutoSync();
      }
    });
    _autoSyncTimer = Timer.periodic(const Duration(minutes: 30), (_) {
      if (_ble.state == BleConnectionState.ready) {
        _runAutoSync();
      }
    });
  }

  void _stopAutoSync() {
    _autoSyncTimer?.cancel();
    _autoSyncTimer = null;
  }

  // Auto-sync with banner — only called by timer, NOT by manual download button
  Future<void> _runAutoSync() async {
    _isAutoSyncing    = true;
    _autoSyncComplete = false;
    // No notifyListeners() here — avoids a screen flicker at sync start

    await downloadFromCap();

    _isAutoSyncing    = false;
    _autoSyncComplete = true;
    notifyListeners(); // show "Sync complete ✓" banner

    await Future.delayed(const Duration(seconds: 2));
    _autoSyncComplete = false;
    notifyListeners(); // hide banner
  }

  // DOWNLOAD FROM CAP

  Future<int> downloadFromCap() async {
    if (_isDownloading) {
      debugPrint('[AppProvider] Download skipped — already in progress');
      return -1;
    }
    if (!_ble.isConnected || _ble.state != BleConnectionState.ready) {
      debugPrint('[AppProvider] Download skipped — BLE not ready');
      return -1;
    }

    _isDownloading    = true;
    _downloadedLines  = 0;
    _lastRawLines     = [];
    _lastParseFailCount = 0;
    notifyListeners();

    final List<String>? lines = await _ble.downloadData(
      onLine: (line) {
        _downloadedLines++;
        _lastRawLines.add(line);
        notifyListeners();
      },
      onProgress: (count, complete) {
        _downloadedLines = count;
        notifyListeners();
      },
    );

    _isDownloading = false;

    if (lines == null) {
      debugPrint('[AppProvider] Download hard-failed — BLE write error');
      notifyListeners();
      return -1;
    }

    debugPrint('[AppProvider] ══ RAW LINES RECEIVED (${lines.length}) ══════════');
    for (int i = 0; i < lines.length; i++) {
      debugPrint('[AppProvider] LINE[$i]: "${lines[i]}"');
    }
    debugPrint('[AppProvider] ═══════════════════════════════════════════════════');

    int newCount = 0;
    for (final line in lines) {
      final event = PostureEvent.fromBleLine(line);
      if (event == null) {
        _lastParseFailCount++;
        continue;
      }

      // Duplicate guard: same pitch+roll within 2 minutes
      final exists = _events.any((e) =>
          e.pitch == event.pitch &&
          e.roll  == event.roll  &&
          e.timestamp.difference(event.timestamp).abs().inMinutes < 2);

      if (!exists) {
        _events.add(event);
        newCount++;
      }
    }

    _events.sort((a, b) => a.timestamp.compareTo(b.timestamp));

    if (newCount > 0) {
      debugPrint('[AppProvider] $newCount new event(s) added — saving to storage.');
      await _saveEvents();
    }

    _computeStreak();
    _updateBadge();
    notifyListeners();

    debugPrint('[AppProvider] Download complete — '
        '${lines.length} raw lines, $newCount new events, '
        '$_lastParseFailCount parse failures');

    // This ONLY clears the cap's internal flash memory.
    // The phone-side event list (already saved above) is NOT affected.
    if (lines.isNotEmpty) {
      debugPrint('[AppProvider] Auto-clearing cap flash after successful download…');
      await _ble.clearCapData();
      debugPrint('[AppProvider] Cap flash cleared. Phone history is safe.');
    }

    return lines.length;
  }

  // CSV EXPORT

  Future<String?> _saveCsvSnapshot() async {
    try {
      final dir    = await getApplicationDocumentsDirectory();
      final csvDir = Directory('${dir.path}/posturecap_exports');
      await csvDir.create(recursive: true);
      final ts   = DateFormat('yyyy-MM-dd_HH-mm').format(DateTime.now());
      final file = File('${csvDir.path}/posture_log_$ts.csv');
      await file.writeAsString(eventsToCsv(_events));
      await _loadCsvFiles();
      return file.path;
    } catch (e) {
      debugPrint('[AppProvider] CSV save error: $e');
      return null;
    }
  }

  Future<String?> exportCsv() async => _saveCsvSnapshot();

  Future<void> _loadCsvFiles() async {
    try {
      final dir    = await getApplicationDocumentsDirectory();
      final csvDir = Directory('${dir.path}/posturecap_exports');
      if (await csvDir.exists()) {
        final files = await csvDir
            .list()
            .where((f) => f.path.endsWith('.csv'))
            .toList();
        files.sort((a, b) => b.path.compareTo(a.path));
        _csvFiles = files;
      }
    } catch (_) {}
    notifyListeners();
  }

  Future<void> refreshCsvFiles() => _loadCsvFiles();

  // STORAGE

  Future<void> refreshStorage() async {
    final result = await _ble.queryStorage();
    if (result != null) {
      _storageRaw = result;
      notifyListeners();
    }
  }

  // CLEAR CAP DATA  (only wipes cap flash — phone history is safe)

  /// Sends the CLEAR command to the cap to wipe its flash memory.
  ///
  /// ⚠ This ONLY clears data on the cap device.
  /// App events, history, and exported CSV files are NOT affected.
  /// The in-app event list is intentionally preserved so the user
  /// keeps their full posture history on the phone.
  Future<void> clearCapData() async {
    await _ble.clearCapData();
    // NOTE: _events is NOT cleared — only the cap flash is wiped.
    notifyListeners();
  }

  // CLEAR APP HISTORY  (wipes phone-side event list — use with caution)

  /// Permanently deletes all posture events stored on the phone.
  ///
  /// This should only be called from an explicit user action
  /// (e.g. "Clear All History" button with a confirmation dialog).
  /// It has NO effect on the cap's flash memory.
  Future<void> clearAppHistory() async {
    _events.clear();
    _streakDays = 0;
    _sessionSummary = null;

    try {
      final file = await _eventsFile();
      if (await file.exists()) await file.delete();
    } catch (e) {
      debugPrint('[AppProvider] Could not delete events file: $e');
    }

    _updateBadge();
    _computeStreak();
    notifyListeners();
    debugPrint('[AppProvider] App event history cleared by user.');
  }

  // PROFILE & PREFERENCES

  Future<void> saveProfile(UserProfile profile) async {
    _profile = profile;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kPrefName, profile.name);
    if (profile.age != null)       await prefs.setInt(_kPrefAge, profile.age!);
    if (profile.phone != null)     await prefs.setString(_kPrefPhone, profile.phone!);
    if (profile.photoPath != null) await prefs.setString(_kPrefPhoto, profile.photoPath!);
    notifyListeners();
  }

  Future<void> toggleDarkMode() async {
    _isDarkMode = !_isDarkMode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kPrefDarkMode, _isDarkMode);
    notifyListeners();
  }

  Future<void> saveGroqKey(String key) async {
    _groqApiKey = key;
    final prefs   = await SharedPreferences.getInstance();
    await prefs.setString(_kPrefGroqKey, key);
    notifyListeners();
  }

  Future<void> dismissOnboarding() async {
    _showOnboarding = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kPrefFirstLoad, true);
    notifyListeners();
  }

  // STREAK & BADGE

  void _computeStreak() {
    int streak = 0;
    final now  = DateTime.now();
    for (int i = 0; i < 365; i++) {
      final day = now.subtract(Duration(days: i));
      final dayEvents = _events.where((e) =>
          e.timestamp.year  == day.year &&
          e.timestamp.month == day.month &&
          e.timestamp.day   == day.day).length;
      if (dayEvents <= 2) {
        streak++;
      } else {
        break;
      }
    }
    _streakDays = streak;
  }

  void _updateBadge() {
    try {
      FlutterAppBadger.updateBadgeCount(todayBadEvents);
    } catch (_) {}
  }

  // SMART SUMMARY

  void _generateSessionSummary() {
    if (_events.isEmpty) {
      _sessionSummary = null;
      return;
    }
    final today = todayEvents;
    if (today.isEmpty) {
      _sessionSummary = 'Great posture today! No bad posture events detected.';
      return;
    }

    final worstAngle = today.map((e) => e.pitch.abs()).reduce((a, b) => a > b ? a : b);
    final hours = today.map((e) => e.timestamp.hour).toList()..sort();
    final minH  = hours.first;
    final maxH  = hours.last;

    _sessionSummary =
        'You had ${today.length} bad posture event${today.length > 1 ? 's' : ''} today, '
        'mostly between $minH:00–$maxH:00. '
        'Your worst angle was +${worstAngle.toStringAsFixed(1)}°. '
        '${todayScore >= 80 ? 'Keep it up — great session!' : 'Try to stay more upright tomorrow.'}';
    notifyListeners();
  }

  @override
  void dispose() {
    _autoSyncTimer?.cancel();
    super.dispose();
  }
}
