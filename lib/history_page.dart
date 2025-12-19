import 'dart:async'; // [NEW] Required for StreamSubscription
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart'; // [NEW] To listen to live updates
import 'package:shared_preferences/shared_preferences.dart'; 
import 'seguri_home_page.dart'; // Access globalScanHistory list
import 'models/scan_log.dart'; // Access the shared ScanLog model

class SeguriHistoryPage extends StatefulWidget {
  final String countryCode;

  const SeguriHistoryPage({
    super.key,
    required this.countryCode, 
  });

  @override
  State<SeguriHistoryPage> createState() => _SeguriHistoryPageState();
}

class _SeguriHistoryPageState extends State<SeguriHistoryPage> {
  
  bool get isPH => widget.countryCode == 'PH';
  
  // [NEW] Subscription to handle live updates
  StreamSubscription? _backgroundSubscription;

  @override
  void initState() {
    super.initState();
    // 1. Initial Load to ensure data is fresh when page opens
    _refreshData();

    // 2. Start Listening for Live Updates
    _listenToLiveUpdates();
  }

  @override
  void dispose() {
    // [NEW] Clean up the listener when page closes
    _backgroundSubscription?.cancel();
    super.dispose();
  }

  // [NEW] The Listener Logic
  void _listenToLiveUpdates() {
    _backgroundSubscription = FlutterBackgroundService().on('refresh_history').listen((event) {
      print("History Page: Received live update signal.");
      _refreshData();
    });
  }

  // [NEW] Helper to reload from disk
  Future<void> _refreshData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload(); // Critical: Force read from disk
    List<String> savedStrings = prefs.getStringList('seguri_history_logs') ?? [];
    
    if (mounted) {
      setState(() {
        // Update the global list which drives the UI
        globalScanHistory.clear();
        globalScanHistory.addAll(savedStrings.map((str) => ScanLog.fromJson(str)).toList());
      });
    }
  }

  // [UPDATED] Delete now removes from Global List AND Storage
  Future<void> _deleteLog(int index) async {
    setState(() {
      globalScanHistory.removeAt(index);
    });

    // Update Storage to reflect deletion
    final prefs = await SharedPreferences.getInstance();
    List<String> jsonLogs = globalScanHistory.map((log) => log.toJson()).toList();
    await prefs.setStringList('seguri_history_logs', jsonLogs);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(isPH ? "Nabura na ang mensahe" : "Message deleted from history")),
    );
  }

  // [UPDATED] Clear All now wipes Storage too
  Future<void> _confirmClearAll() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          isPH ? "Burahin Lahat?" : "Clear All History?", 
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)
        ),
        content: Text(
          isPH 
            ? "Buburahin nito ang lahat ng naka-save na mensahe."
            : "This will delete every message saved in your history list.", 
          style: const TextStyle(fontSize: 18)
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(isPH ? "Kanselahin" : "Cancel", style: const TextStyle(fontSize: 18)),
          ),
          TextButton(
            onPressed: () async {
              setState(() {
                globalScanHistory.clear();
              });
              
              // Clear Storage
              final prefs = await SharedPreferences.getInstance();
              await prefs.remove('seguri_history_logs');

              if (context.mounted) Navigator.pop(context);
            },
            child: Text(
              isPH ? "Burahin Lahat" : "Delete All", 
              style: const TextStyle(color: Colors.red, fontSize: 18, fontWeight: FontWeight.bold)
            ),
          )
        ],
      ),
    );
  }

  void _showDetails(ScanLog log) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Icon(
                    log.isSafe ? Icons.check_circle : Icons.warning_rounded,
                    color: log.isSafe ? Colors.green : Colors.red,
                    size: 60,
                  ),
                ),
                const SizedBox(height: 16),
                
                Center(
                  child: Text(
                    log.type.toUpperCase(),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 24, 
                      fontWeight: FontWeight.bold,
                      color: log.isSafe ? Colors.green.shade800 : Colors.red.shade800
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                Text(
                  isPH ? "Bakit ito na-flag?" : "Why was this flagged?",
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black54),
                ),
                const SizedBox(height: 8),
                
                Text(
                  log.explanation, 
                  style: const TextStyle(fontSize: 18, height: 1.4, color: Colors.black87),
                ),
                
                const Divider(height: 32, thickness: 1),

                Text(
                  isPH ? "Orihinal na Mensahe:" : "Original Message:",
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black54),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300)
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // [FIX 1: WRAPPING FOR DIALOG]
                      // Using Row with Expanded ensures long sender names wrap instead of overflowing
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start, // Align text to top
                        children: [
                          Expanded(
                            child: Text(
                              isPH ? "Mula kay: ${log.sender}" : "From: ${log.sender}",
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            "${log.timestamp.month}/${log.timestamp.day}  ${log.timestamp.hour}:${log.timestamp.minute.toString().padLeft(2, '0')}",
                            style: const TextStyle(fontSize: 14, color: Colors.black54),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        log.message,
                        style: const TextStyle(fontSize: 16, fontStyle: FontStyle.italic),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),
                
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.shade800,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
                    ),
                    child: Text(
                      isPH ? "Isara" : "Close", 
                      style: const TextStyle(color: Colors.white, fontSize: 18)
                    ),
                  ),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text(
          isPH ? "Kasaysayan" : "Full History", 
          style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 24)
        ),
        centerTitle: false,
        actions: [
          if (globalScanHistory.isNotEmpty)
            IconButton(
              onPressed: _confirmClearAll,
              icon: const Icon(Icons.delete_forever, color: Colors.red, size: 32),
              tooltip: isPH ? "Burahin Lahat" : "Clear All History",
            )
        ],
      ),
      body: globalScanHistory.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.history_toggle_off, size: 80, color: Colors.grey.shade300),
                  const SizedBox(height: 16),
                  Text(
                    isPH ? "Wala pang laman." : "No history yet.", 
                    style: const TextStyle(fontSize: 20, color: Colors.grey)
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: globalScanHistory.length,
              itemBuilder: (context, index) {
                return _buildHistoryCard(index);
              },
            ),
    );
  }

  Widget _buildHistoryCard(int index) {
    final log = globalScanHistory[index];
    final bool isSafe = log.isSafe;

    return GestureDetector(
      onTap: () => _showDetails(log),
      child: Container(
        margin: const EdgeInsets.only(bottom: 20),
        decoration: BoxDecoration(
          color: isSafe ? Colors.green.shade50 : Colors.red.shade50,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSafe ? Colors.green.shade200 : Colors.red.shade200,
            width: 2
          ),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 4)),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    isSafe ? Icons.check_circle : Icons.warning_rounded,
                    color: isSafe ? Colors.green.shade700 : Colors.red.shade700,
                    size: 32,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      log.type, 
                      style: TextStyle(
                        fontWeight: FontWeight.bold, 
                        fontSize: 20, 
                        color: isSafe ? Colors.green.shade900 : Colors.red.shade900
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.grey),
                    onPressed: () => _deleteLog(index),
                  )
                ],
              ),
              
              const SizedBox(height: 12),
              
              // [FIX 2: WRAPPING FOR HISTORY CARD]
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start, // Ensures alignment at top
                children: [
                  // Using Expanded forces text to wrap if it runs out of space
                  Expanded(
                    child: Text(
                      isPH ? "Mula kay: ${log.sender}" : "From: ${log.sender}",
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 8), // Small gap between name and time
                  Text(
                    "${log.timestamp.month}/${log.timestamp.day}  ${log.timestamp.hour}:${log.timestamp.minute.toString().padLeft(2, '0')}",
                    style: const TextStyle(fontSize: 14, color: Colors.black54),
                  ),
                ],
              ),

              const Divider(height: 24, thickness: 1),

              Text(
                log.message,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 16, color: Colors.black87, height: 1.4),
              ),

              const SizedBox(height: 12),
              
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    isPH ? "Pindutin para ipaliwanag >" : "Tap to explain >", 
                    style: TextStyle(
                      color: Colors.blue.shade800, 
                      fontWeight: FontWeight.bold,
                      fontSize: 16
                    )
                  ),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }
}