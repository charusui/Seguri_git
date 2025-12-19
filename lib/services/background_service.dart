import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:notification_listener_service/notification_event.dart';
import 'package:notification_listener_service/notification_listener_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'offline_spam_scanner.dart';
// [NEW] Required to save logs
import '../models/scan_log.dart';

// GLOBAL Plugin Reference
final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();
StreamSubscription<ServiceNotificationEvent>? _subscription;

Future<void> initializeService() async {
  final service = FlutterBackgroundService();

  const AndroidNotificationChannel foregroundChannel = AndroidNotificationChannel(
    'seguri_foreground_v2',
    'Seguri Protection Active',
    description: 'Keeps Seguri running in the background',
    importance: Importance.low,
  );

  const AndroidNotificationChannel alertChannel = AndroidNotificationChannel(
    'seguri_danger_channel_v2',
    'Seguri Security Alerts',
    description: 'High priority alerts for detected scams',
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
  );

  await _localNotifications
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(foregroundChannel);

  await _localNotifications
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(alertChannel);

  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onStart,
      autoStart: false,
      isForegroundMode: true,
      notificationChannelId: 'seguri_foreground_v2',
      initialNotificationTitle: 'Seguri is Active', 
      initialNotificationContent: 'You are safe. Monitoring chat apps...', 
      foregroundServiceNotificationId: 888,
    ),
    iosConfiguration: IosConfiguration(
      autoStart: false,
      onForeground: onStart,
    ),
  );
}

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();

  // Initialize Notifications
  const AndroidInitializationSettings initSettings =
      AndroidInitializationSettings('@mipmap/launcher_icon');
  await _localNotifications.initialize(const InitializationSettings(android: initSettings));

  await NotificationListenerService.isPermissionGranted();

  final OfflineSpamScanner scanner = OfflineSpamScanner();
  try {
    await scanner.init();
    print("Seguri_Debug: AI Scanner loaded successfully");
  } catch (e) {
    print("Seguri_Debug: CRITICAL Scanner Error: $e");
  }

  _subscription = NotificationListenerService.notificationsStream.listen((event) async {
    try {
      final String packageName = event.packageName ?? '';
      final String title = event.title ?? 'Unknown Sender';
      final String content = event.content ?? '';

      // Skip scanning our own notifications to prevent loops
      if (packageName == 'com.example.seguri') return;

      // [CHANGE: Removed the SMS/Messaging exclusion block here so we can scan SMS notifications]

      final String lowerContent = content.toLowerCase();
      // Basic noise filter (skip 'running', 'doing work', or very short texts)
      if (lowerContent.contains('doing work') || 
          lowerContent.contains('running') || 
          content.isEmpty || content.length < 5) return;

      print("Seguri_Debug: Message detected from $packageName");

      final prefs = await SharedPreferences.getInstance();
      // [FIX] Force reload to get fresh data from UI
      await prefs.reload(); 
      final String country = prefs.getString('selected_country') ?? 'US';

      try {
        final result = await scanner.scanMessage(content, country);
        
        // --- [FIXED] SAVE LOGIC MOVED OUTSIDE THE IF-CHECK ---
        // This ensures BOTH Safe and Unsafe messages are saved to history.
        
        try {
          final newLog = ScanLog(
            sender: title.isNotEmpty ? title : "Unknown App",
            message: content,
            isSafe: result['isSafe'], // Use actual result (true or false)
            type: result['title'] ?? (result['isSafe'] ? 'Safe Message' : 'Suspicious'),
            explanation: result['explanation'] ?? 'Detected by Seguri AI',
            timestamp: DateTime.now(),
          );

          // Load existing logs
          List<String> savedLogs = prefs.getStringList('seguri_history_logs') ?? [];
          
          // Add new log to the TOP of the list
          savedLogs.insert(0, newLog.toJson());
          
          // Limit history to 100 items to prevent storage bloat
          if (savedLogs.length > 100) {
            savedLogs = savedLogs.sublist(0, 100);
          }
          
          // Save back to disk
          await prefs.setStringList('seguri_history_logs', savedLogs);
          print("Seguri_Debug: Message saved to history (Safe: ${result['isSafe']})");

          // Tell UI to update immediately
          service.invoke('refresh_history'); 

        } catch (logError) {
          print("Seguri_Debug: Failed to save log: $logError");
        }
        // -----------------------------------------------------

        // ONLY Show Alert if it is UNSAFE
        if (!result['isSafe']) {
           print("Seguri_Debug: THREAT DETECTED. Sending Alert...");
           await _showChatAlert(title);
        }

      } catch (scanError) {
        print("Seguri_Debug: Scan failed: $scanError");
      }

    } catch (e) {
      print("Seguri_Debug: Listener loop error: $e");
    }
  });

  if (service is AndroidServiceInstance) {
    service.on('setAsForeground').listen((event) {
      service.setAsForegroundService();
    });
    service.on('setAsBackground').listen((event) {
      service.setAsBackgroundService();
    });
  }

  service.on('stopService').listen((event) async {
    await _subscription?.cancel();
    service.stopSelf();
  });

  // Persistent Notification (Gentle Tone)
  try {
    await _localNotifications.show(
      888,
      'Seguri is Guarding You',
      'You are safe. Monitoring running...',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'seguri_foreground_v2',
          'Seguri Protection Active',
          icon: '@mipmap/launcher_icon',
          color: Color(0xFF2E7D32), // Green for Safety
          ongoing: true,
        ),
      ),
    );
  } catch (e) {
    print("Seguri_Debug: Notification Error: $e");
  }
}

Future<void> _showChatAlert(String sender) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    
    // [CRITICAL FIX] Force the background process to re-read the disk
    // This ensures it sees the change you just made in the UI Profile Page
    await prefs.reload(); 

    final bool areNotificationsEnabled = prefs.getBool('notificationsEnabled') ?? true;

    if (!areNotificationsEnabled) {
      print("Seguri_Debug: Alert suppressed because user disabled notifications.");
      return; // STOP HERE
    }

    final androidDetails = AndroidNotificationDetails(
      'seguri_danger_channel_v2',
      'Seguri Security Alerts',
      importance: Importance.max,
      priority: Priority.high,
      color: const Color(0xFFE53935), // Red Warning Color for Clarity
      
      icon: '@mipmap/launcher_icon', 
      largeIcon: const DrawableResourceAndroidBitmap('@mipmap/launcher_icon'), 
      
      styleInformation: BigTextStyleInformation(
        'We spotted a suspicious message from $sender. Do not reply.',
        contentTitle: 'Seguri Alert: Threat Detected',
        summaryText: 'Risk Found',
      ),
    );

    await _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch.remainder(100000),
      'Seguri Alert: Threat Detected', // Title
      'We spotted a suspicious message from $sender. Do not reply.', // Body
      NotificationDetails(android: androidDetails),
    );

  } catch (e) {
    print("Seguri_Debug: Alert Failed: $e");
  }
}