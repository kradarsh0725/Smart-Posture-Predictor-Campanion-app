/// PostureCap — main.dart
/// App entry point. Initializes providers, sets up theme switching,
/// and wires the root Navigator.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'providers/app_provider.dart';
import 'services/ble_service.dart';
import 'services/notification_service.dart';
import 'theme/app_theme.dart';
import 'screens/landing_screen.dart';

/// The global navigator key used for notification-tap navigation.
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Force portrait mode
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Initialize notifications
  final notifService = NotificationService();
  await notifService.initialize();

  // Create BLE service
  final bleService = BleService();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<BleService>.value(value: bleService),
        ChangeNotifierProxyProvider<BleService, AppProvider>(
          create: (_) => AppProvider(
            bleService: bleService,
            notificationService: notifService,
          ),
          update: (_, ble, prev) => prev!,
        ),
      ],
      child: const PostureCapApp(),
    ),
  );
}

/// Root widget for PostureCap.
/// Watches [AppProvider.isDarkMode] to apply the correct theme.
class PostureCapApp extends StatelessWidget {
  const PostureCapApp({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = context.select<AppProvider, bool>((p) => p.isDarkMode);

    return MaterialApp(
      title: 'PostureCap',
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(),
      darkTheme: AppTheme.darkTheme(),
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      home: const LandingScreen(),
    );
  }
}
