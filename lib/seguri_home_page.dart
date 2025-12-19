import 'dart:async';
import 'dart:developer';
import 'dart:math' hide log;

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_background_service/flutter_background_service.dart'; // Added dependency
import 'package:notification_listener_service/notification_listener_service.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
// REMOVED: import 'package:another_telephony/telephony.dart'; 

import 'services/background_service.dart'; 
import 'models/scan_log.dart';

List<ScanLog> globalScanHistory = [];

class SeguriHomePage extends StatefulWidget {
  final String countryCode;

  const SeguriHomePage({super.key, required this.countryCode});

  @override
  State<SeguriHomePage> createState() => _SeguriHomePageState();
}

class _SeguriHomePageState extends State<SeguriHomePage> {
  // [REMOVED] OfflineSpamScanner _aiScanner; (Background service handles this now)
  final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();
  
  final Color navyBlue = const Color(0xFF1F3B63);
  final Color activeGreen = Colors.green;

  bool isMonitoring = false;
  
  // [REMOVED] StreamSubscription _subscription; (Duplicate listener removed)
  
  // [NEW] Subscription for background service updates
  StreamSubscription? _backgroundServiceSubscription;
  
  String get _smartCountryCode {
    if (widget.countryCode.isEmpty) return 'US';
    return widget.countryCode;
  }

  bool get isPH => _smartCountryCode == 'PH';

  @override
  void initState() {
    super.initState();
    // [REMOVED] _aiScanner.init(); 
    _initLocalAlerts();
    _syncCountryToStorage();
    _loadHistoryFromStorage();
    
    _checkInitialStatus();

    // [NEW] START LISTENING TO BACKGROUND SERVICE UPDATES
    _listenToBackgroundUpdates();
  }

  // [NEW] Listener Method: This waits for the Background Service to say "New Message!"
  void _listenToBackgroundUpdates() {
    _backgroundServiceSubscription = FlutterBackgroundService().on('refresh_history').listen((event) {
      log("UI: Received refresh signal from background service. Reloading data...");
      _loadHistoryFromStorage();
    });
  }

  Future<void> _checkInitialStatus() async {
    final service = FlutterBackgroundService();
    final bool isServiceRunning = await service.isRunning();
    
    // [CHANGE: Removed SMS check]
    final bool listenerGranted = await NotificationListenerService.isPermissionGranted();

    if (mounted) {
      setState(() {
        // Monitoring is active if service is running AND we have listener access
        isMonitoring = isServiceRunning && listenerGranted;
      });
    }

    if (isMonitoring) {
      _checkNotificationListenerAccess();
    }
  }

  @override
  void didUpdateWidget(covariant SeguriHomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.countryCode != widget.countryCode) {
      _syncCountryToStorage();
      setState(() {});
    }
  }

  // --- STORAGE HELPERS ---
  Future<void> _syncCountryToStorage() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('selected_country', _smartCountryCode);
  }

  Future<void> _loadHistoryFromStorage() async {
    final prefs = await SharedPreferences.getInstance();
    // [IMPORTANT] Reload ensures we see changes made by background service
    await prefs.reload(); 
    List<String> savedStrings = prefs.getStringList('seguri_history_logs') ?? [];
    
    if (mounted) {
      setState(() {
        globalScanHistory = savedStrings.map((str) => ScanLog.fromJson(str)).toList();
      });
    }
  }

  Future<void> _saveHistoryToStorage() async {
    final prefs = await SharedPreferences.getInstance();
    List<String> jsonLogs = globalScanHistory.map((log) => log.toJson()).toList();
    await prefs.setStringList('seguri_history_logs', jsonLogs);
  }

  @override
  void dispose() {
    // [REMOVED] _subscription?.cancel();
    _backgroundServiceSubscription?.cancel(); // [NEW] Cleanup
    // [REMOVED] _aiScanner.close();
    super.dispose();
  }

  // --- INITIALIZATION ---
  Future<void> _initLocalAlerts() async {
    const androidSettings = AndroidInitializationSettings('@mipmap/launcher_icon');
    const initSettings = InitializationSettings(android: androidSettings);
    await _notificationsPlugin.initialize(initSettings);

    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'seguri_danger_channel',
      'Seguri Security Alerts',
      description: 'High priority alerts for detected scam messages',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    );

    await _notificationsPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  Future<void> _checkNotificationListenerAccess() async {
    // Just check permission status. DO NOT start the listener here.
    // The background service handles the listening.
    await NotificationListenerService.isPermissionGranted();
  }
  
  // [CHANGE: Removed _startSmsListener()]

  // --- CORE ACTIVATION FLOW ---
  Future<void> _initProtection() async {
    // 1. Check Notification Posting Permission (Android 13+)
    PermissionStatus postNotifStatus = await Permission.notification.status;
    if (!postNotifStatus.isGranted) {
      postNotifStatus = await Permission.notification.request();
    }
    
    bool notificationSendingDenied = !postNotifStatus.isGranted;

    // [CHANGE: Removed SMS permission request logic here]

    if (notificationSendingDenied) {
      if (mounted) {
        await _showPermissionDialog(
          notificationSendingDenied: notificationSendingDenied,
          isPermanentlyDenied: postNotifStatus.isPermanentlyDenied
        );
      }
      return; 
    }
    
    // 2. Check Notification Listener Permission (Special Access)
    final bool listenerAccessGranted = await NotificationListenerService.isPermissionGranted();
    
    if (!listenerAccessGranted) {
      if (mounted) {
        await _showPermissionDialog(
          notificationSendingDenied: false,
          listenerAccessDenied: true, // Only this is needed now
          isPermanentlyDenied: false,
        );
      }
      // Return here, because user needs to go to settings first. 
      // They can click "Activate" again after enabling it.
      return;
    }
    
    // 3. Start Service
    await initializeService(); 
    final service = FlutterBackgroundService();
    await service.startService();

    // [REMOVED] _startNotificationListening(); <-- This caused the double logging

    if (mounted) setState(() => isMonitoring = true);
  }

  Future<void> _stopProtection() async {
    final service = FlutterBackgroundService();
    var isRunning = await service.isRunning();
    if (isRunning) {
      service.invoke("stopService");
    }
    // _subscription?.cancel();
    if (mounted) setState(() => isMonitoring = false);
  }

  Future<void> _showPermissionDialog({
    required bool notificationSendingDenied,
    required bool isPermanentlyDenied,
    bool listenerAccessDenied = false,
  }) async {
    final bool needsAppOpenSettings = isPermanentlyDenied;
    final bool needsListenerSettings = listenerAccessDenied;

    return showDialog(
      context: context,
      barrierDismissible: true, 
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          isPH ? "Bakit Kailangan ng Access" : "Why Protection Needs Access",
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 24),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isPH 
                ? "May mga kulang na pahintulot. Piliin kung alin ang iyong ibibigay:"
                : "Some access is missing. Please review what is needed:",
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18, height: 1.3, color: Colors.black),
            ),
            const SizedBox(height: 16),
            
            if (notificationSendingDenied) ...[
              _buildPermissionCard(
                // [UPDATED] Prominent Disclosure: Explicitly ask for Real-Time Alerts
                title: isPH 
                    ? "Pahintulot para sa Real-Time Alerts?" 
                    : "Allow Notifications for Real-Time Alerts?",
                status: isPH ? "KAILANGAN" : "REQUIRED",
                statusColor: Colors.red,
                // [UPDATED] Prominent Disclosure: Explanation of security necessity
                description: isPH 
                  ? "Kailangan ito ng Seguri para mabigyan ka agad ng babala kapag may na-detect na scam habang sarado ang app. Kung wala ito, hindi ka namin maa-alerto sa mga delikadong links."
                  : "Seguri needs notification access to warn you instantly if a scam message is detected while the app is closed. Without this, we cannot alert you to dangerous links in real-time.",
                isMandatory: true,
              ),
              const SizedBox(height: 16),
            ],
            
            // [CHANGE: Removed SMS Permission Card]

            if (listenerAccessDenied) ...[
              _buildPermissionCard(
                title: isPH ? "2. Background & Chat Guard" : "2. Background & Chat Guard",
                status: isPH ? "MANDATORY" : "MANDATORY", // Upgraded to Mandatory since it's the only way now
                statusColor: Colors.red, // Upgraded to Red
                description: isPH
                  ? "KAILANGAN ito para mabasa ang incoming messages (SMS, Messenger, WhatsApp) habang sarado ang app. Kung hindi it ibibigay Ang Manual Check at Tools lang ang gagana."
                  : "REQUIRED to read incoming messages (SMS, Messenger, WhatsApp) while the app is closed. If denied you can still use other tools such as Manual Scanner and Tools.",
                isMandatory: true,
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
            },
            child: Text(
              isPH ? "Huwag Muna" : "Not Now",
              style: const TextStyle(color: Colors.grey, fontSize: 18),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context); 
              if (needsListenerSettings) {
                NotificationListenerService.requestPermission();
              } else if (needsAppOpenSettings) {
                openAppSettings();
              } else {
                _initProtection(); 
              }
            },
            child: Text(
              needsListenerSettings || needsAppOpenSettings
                ? (isPH ? "Buksan ang Settings" : "Open Settings")
                : (isPH ? "Subukan Ulit" : "Try Again"),
              style: TextStyle(
                color: Colors.blue.shade900, 
                fontWeight: FontWeight.bold,
                fontSize: 18
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionCard({
    required String title,
    required String status,
    required Color statusColor,
    required String description,
    required bool isMandatory,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Colors.black),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: statusColor, width: 1.0),
            ),
            child: Text(
              status,
              style: TextStyle(color: statusColor, fontWeight: FontWeight.w900, fontSize: 15),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          description,
          style: const TextStyle(fontSize: 16, height: 1.4, color: Colors.black87),
        ),
      ],
    );
  }

  // [REMOVED] _startNotificationListening() and _processScanRequest() 
  // to prevent double logging. The background service does it all now.

  // --- UI BUILDER (RESPONSIVE) ---
  @override
  Widget build(BuildContext context) {
    // 1. Get Screen Dimensions
    final Size screenSize = MediaQuery.of(context).size;
    final double sw = screenSize.width;
    final double sh = screenSize.height;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter, end: Alignment.bottomCenter,
                    colors: [Colors.white, Colors.blue.withOpacity(0.05)],
                    stops: const [0.6, 1.0],
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: sw * 0.06),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: sh * 0.02),
                  
                  // Header Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(children: [
                        SizedBox(width: sw * 0.11, height: sw * 0.11, child: Image.asset('assets/logo_seguri.png')),
                        SizedBox(width: sw * 0.02),
                        Text("Seguri", style: TextStyle(fontSize: sw * 0.065, fontWeight: FontWeight.bold)),
                      ]),
                    ],
                  ),
                  
                  SizedBox(height: sh * 0.03),
                  
                  Text(
                    isPH ? "Kamusta," : "Welcome,", 
                    style: TextStyle(fontSize: sw * 0.06, fontWeight: FontWeight.w500) 
                  ),
                  Text(
                    "User!", 
                    style: TextStyle(fontSize: sw * 0.075, fontWeight: FontWeight.bold) 
                  ),
                  
                  SizedBox(height: sh * 0.03),

                  // Main Status Card
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(sw * 0.04),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.grey.shade200),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 15, offset: const Offset(0, 5))],
                    ),
                    child: isMonitoring 
                      ? _buildActiveContent(sw, sh) 
                      : _buildInactiveContent(sw, sh),
                  ),
                  
                  SizedBox(height: sh * 0.025),
                  
                  Expanded(
                    child: isMonitoring ? _buildLiveLogs(sw) : _buildFingerprintGraphic(sw),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInactiveContent(double sw, double sh) {
    return Column(
      children: [
        Text(
          isPH ? "Magsimula Na!" : "Let’s Start Now!", 
          style: TextStyle(fontSize: sw * 0.045, fontWeight: FontWeight.bold) 
        ),
        SizedBox(height: sh * 0.01),
        Text(
          isPH 
            ? "I-activate ang Seguri para mag-scan ng messages kahit sarado ang app (SMS, Messenger, atbp)."
            : "Activate Seguri to scan SMS & Chat apps 24/7, even when this app is closed.",
          textAlign: TextAlign.center, 
          style: TextStyle(color: Colors.grey, fontSize: sw * 0.035, height: 1.4) 
        ),
        SizedBox(height: sh * 0.02),
        SizedBox(
          width: double.infinity, 
          height: sh * 0.055, 
          child: ElevatedButton(
            onPressed: _initProtection, 
            style: ElevatedButton.styleFrom(backgroundColor: navyBlue, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30))),
            child: Text(
              isPH ? "I-activate ang Proteksyon" : "Activate Protection", 
              style: TextStyle(color: Colors.white, fontSize: sw * 0.04)
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActiveContent(double sw, double sh) {
    return Column(
      children: [
        CircleAvatar(
          radius: sw * 0.06, 
          backgroundColor: activeGreen, 
          child: Icon(Icons.radar, color: Colors.white, size: sw * 0.075)
        ),
        SizedBox(height: sh * 0.015),
        Text(
          isPH ? "Aktibo ang Scanning" : "Scanning Active", 
          style: TextStyle(fontSize: sw * 0.045, fontWeight: FontWeight.bold)
        ),
        SizedBox(height: sh * 0.005),
        Text(
          isPH 
           ? "Nakikinig kami sa mga parating na notipikasyon..."
           : "We are listening for incoming notifications...", 
          textAlign: TextAlign.center, 
          style: TextStyle(color: Colors.grey, fontSize: sw * 0.035)
        ),
        SizedBox(height: sh * 0.02),
        SizedBox(
          width: sw * 0.5, 
          height: sh * 0.05, 
          child: ElevatedButton(
            onPressed: _stopProtection, 
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade400, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30))),
            child: Text(
              isPH ? "Itigil ang Scanning" : "Stop Scanning", 
              style: TextStyle(color: Colors.white, fontSize: sw * 0.035)
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLiveLogs(double sw) {
    final int displayCount = min(globalScanHistory.length, 3);
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              isPH ? "Kamakailang Aktibidad" : "Recent Activity", 
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: sw * 0.04)
            ),
            TextButton(
              onPressed: () {
                  setState(() => globalScanHistory.clear());
                  _saveHistoryToStorage();
              }, 
              child: Text(isPH ? "Burahin" : "Clear", style: TextStyle(fontSize: sw * 0.035))
            ),
          ],
        ),
        
        Expanded(
          child: globalScanHistory.isEmpty 
            ? Center(
                child: Text(
                  isPH ? "Wala pang mensahe" : "No messages detected yet", 
                  style: TextStyle(color: Colors.grey.shade400, fontSize: sw * 0.035)
                )
              )
            : ListView.separated(
                itemCount: displayCount,
                separatorBuilder: (_, __) => SizedBox(height: sw * 0.025),
                itemBuilder: (context, index) {
                  final log = globalScanHistory[index];
                  return Container(
                    padding: EdgeInsets.all(sw * 0.03),
                    decoration: BoxDecoration(
                      color: log.isSafe ? Colors.green.shade50 : Colors.red.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: log.isSafe ? Colors.green.shade200 : Colors.red.shade200),
                    ),
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        log.isSafe ? Icons.check_circle_outline : Icons.block,
                        color: log.isSafe ? Colors.green : Colors.red,
                        size: sw * 0.06,
                      ),
                      title: Text(log.sender, style: TextStyle(fontWeight: FontWeight.bold, fontSize: sw * 0.035)),
                      subtitle: Text(
                        log.message, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: sw * 0.03),
                      ),
                      trailing: Text(
                        "${log.timestamp.hour}:${log.timestamp.minute.toString().padLeft(2, '0')}",
                        style: TextStyle(fontSize: sw * 0.025, color: Colors.grey),
                      ),
                    ),
                  );
                },
              ),
        ),
      ],
    );
  }
  
  Widget _buildFingerprintGraphic(double sw) {
    return Center(
      child: Opacity(
        opacity: 0.3, 
        child: Icon(Icons.fingerprint, size: sw * 0.4, color: Colors.grey) 
      )
    );
  }
}