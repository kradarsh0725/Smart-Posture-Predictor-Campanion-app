/// Notification Service
/// Manages local push notifications for PostureCap bad posture events.
/// Uses flutter_local_notifications for background and foreground alerts.
/// Notification tap opens the Dashboard screen.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/painting.dart';

/// Notification IDs
const int _kBadPostureNotifId = 1001;
const int _kSummaryNotifId = 1002;

/// Manages creation, permission request, and delivery of local notifications.
class NotificationService {
  static final NotificationService _instance = NotificationService._();
  factory NotificationService() => _instance;
  NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  /// Initializes the notification plugin.
  /// Must be called once at app startup before any notification is shown.
  Future<void> initialize() async {
    if (_initialized) return;

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    _initialized = true;
    debugPrint('[Notifications] Initialized');
  }

  /// Requests notification permission from the OS.
  /// Should be called on first BLE connection.
  Future<void> requestPermission() async {
    try {
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      await _plugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    } catch (e) {
      debugPrint('[Notifications] Permission error: $e');
    }
  }

  /// Shows a bad posture detection notification.
  /// [pitch] and [roll] values are included in the expanded notification body.
  Future<void> showBadPostureNotification({
    required double pitch,
    required double roll,
  }) async {
    if (!_initialized) await initialize();

    const androidDetails = AndroidNotificationDetails(
      'posturecap_bad_posture',
      'Bad Posture Alerts',
      channelDescription: 'Notifies when bad posture is detected',
      importance: Importance.high,
      priority: Priority.high,
      ticker: 'PostureCap Alert',
      styleInformation: BigTextStyleInformation(
        'Pitch: ${0}° | Roll: ${0}°\nTry to sit up straight and look forward.',
        contentTitle: 'PostureCap: Bad posture detected',
        summaryText: 'Check your position',
      ),
      color: Color(0xFF7C5CBF),
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _plugin.show(
      id: _kBadPostureNotifId,
      title: 'PostureCap: Bad posture detected',
      body: 'Pitch: ${pitch.toStringAsFixed(1)}° | Roll: ${roll.toStringAsFixed(1)}° — check your position.',
      notificationDetails: details,
      payload: 'dashboard',
    );
  }

  /// Shows a daily summary notification.
  /// [badEvents] is today's event count. [score] is today's posture score %.
  Future<void> showDailySummaryNotification({
    required int badEvents,
    required int score,
  }) async {
    if (!_initialized) await initialize();

    const androidDetails = AndroidNotificationDetails(
      'posturecap_summary',
      'Daily Summary',
      channelDescription: 'End-of-day posture summary',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      color: Color(0xFF7C5CBF),
    );

    const iosDetails = DarwinNotificationDetails();
    const details = NotificationDetails(android: androidDetails, iOS: iosDetails);

    await _plugin.show(
      id:_kSummaryNotifId,
      title: 'PostureCap Daily Summary',
      body: 'You scored $score% good posture today with $badEvents bad events.',
      notificationDetails: details,
      payload: 'dashboard',
    );
  }

  /// Cancels all active notifications.
  Future<void> cancelAll() => _plugin.cancelAll();

  /// Handles a notification tap — routes to Dashboard.
  void _onNotificationTap(NotificationResponse response) {
    debugPrint('[Notifications] Tapped: payload=${response.payload}');
    // Navigation is handled at app level via NavigationService
  }
}
