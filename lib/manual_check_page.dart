import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Needed for Clipboard
import 'services/offline_spam_scanner.dart';

class ManualCheckPage extends StatefulWidget {
  final String countryCode;

  const ManualCheckPage({super.key, required this.countryCode});

  @override
  State<ManualCheckPage> createState() => _ManualCheckPageState();
}

class _ManualCheckPageState extends State<ManualCheckPage> {
  final TextEditingController _controller = TextEditingController();
  final OfflineSpamScanner _aiScanner = OfflineSpamScanner();

  bool _isScanning = false;
  Map<String, dynamic>? _result;

  @override
  void initState() {
    super.initState();
    _aiScanner.init();
  }

  @override
  void dispose() {
    _aiScanner.close();
    _controller.dispose();
    super.dispose();
  }

  // --- FEATURE: ONE-TAP PASTE ---
  // Saves seniors from the difficult "long press" gesture
  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null && data!.text!.isNotEmpty) {
      setState(() {
        _controller.text = data.text!;
        // Optional: Auto-scan immediately after pasting for less clicks?
        // _analyzeText(); 
      });
      // Accessibility feedback
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.countryCode == 'PH' ? "Na-paste na ang mensahe" : "Message pasted",
            style: const TextStyle(fontSize: 16),
          ),
          duration: const Duration(seconds: 1),
        ),
      );
    }
  }

  void _analyzeText() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    // Dismiss keyboard so they can see the result clearly
    FocusScope.of(context).unfocus();

    setState(() {
      _isScanning = true;
      _result = null;
    });

    // Minimal artificial delay for "processing" feel, helps users trust the system worked
    await Future.delayed(const Duration(milliseconds: 500));

    final scanResult = await _aiScanner.scanMessage(text, widget.countryCode);

    if (mounted) {
      // Haptic feedback helps confirm the action finished
      HapticFeedback.mediumImpact(); 
      setState(() {
        _isScanning = false;
        _result = scanResult;
      });
    }
  }

  void _clearText() {
    setState(() {
      _controller.clear();
      _result = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isPH = widget.countryCode == 'PH';

    return Scaffold(
      backgroundColor: Colors.grey.shade50, // Slightly off-white for easier reading
      appBar: AppBar(
        title: Text(
          isPH ? "Suriin ang Mensahe" : "Check Message",
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 24, color: Colors.black),
        ),
        backgroundColor: Colors.white,
        elevation: 2,
        iconTheme: const IconThemeData(color: Colors.black, size: 28),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. INSTRUCTION LABEL (High Contrast)
            Text(
              isPH 
                ? "Ilagay ang text message dito:" 
                : "Paste the text message below:",
              style: TextStyle(
                fontSize: 18, 
                fontWeight: FontWeight.bold, 
                color: Colors.grey.shade800
              ),
            ),
            const SizedBox(height: 12),

            // 2. BIG INPUT FIELD
            Stack(
              alignment: Alignment.topRight,
              children: [
                TextField(
                  controller: _controller,
                  maxLines: 8, // Taller area
                  style: const TextStyle(fontSize: 18, height: 1.5, color: Colors.black87), // Larger text for reading
                  decoration: InputDecoration(
                    hintText: isPH 
                        ? "Pindutin ang PASTE button para ilagay ang mensahe..." 
                        : "Tap the PASTE button to insert message...",
                    hintStyle: TextStyle(fontSize: 16, color: Colors.grey.shade500),
                    filled: true,
                    fillColor: Colors.white,
                    // High visibility border
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.black26, width: 2),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.blue.shade800, width: 3),
                    ),
                    contentPadding: const EdgeInsets.all(20),
                  ),
                ),
                // Clear button if text exists
                if (_controller.text.isNotEmpty)
                  IconButton(
                    icon:  Icon(Icons.cancel_rounded, size: 32, color: Colors.grey),
                    onPressed: _clearText,
                    tooltip: "Clear text",
                  ),
              ],
            ),
            
            const SizedBox(height: 16),

            // 3. ACCESSIBILITY BUTTONS ROW
            Row(
              children: [
                // PASTE BUTTON (The Life Saver)
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _pasteFromClipboard,
                    icon: const Icon(Icons.paste_rounded, size: 28),
                    label: Text(
                      isPH ? "I-PASTE" : "PASTE",
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey.shade200,
                      foregroundColor: Colors.black87,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: Colors.black12, width: 2)
                      )
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 32),

            // 4. ACTION BUTTON (Massive & Blue)
            ElevatedButton(
              onPressed: _isScanning ? null : _analyzeText,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade800,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 20),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 4, // Shadow for depth perception
              ),
              child: _isScanning
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(
                          width: 24, height: 24, 
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3)
                        ),
                        const SizedBox(width: 16),
                        Text(
                          isPH ? "Nagsusuri..." : "Scanning...",
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                      ],
                    )
                  : Text(
                      isPH ? "🔍 SURIIN NGAYON" : "🔍 CHECK NOW",
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 1),
                    ),
            ),

            const SizedBox(height: 32),

            // 5. RESULT CARD
            if (_result != null) _buildResultCard(isPH),
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard(bool isPH) {
    bool isSafe = _result!['isSafe'];
    Color cardColor = isSafe ? Colors.green.shade50 : Colors.red.shade50;
    Color borderColor = isSafe ? Colors.green.shade700 : Colors.red.shade700;
    Color iconColor = isSafe ? Colors.green.shade700 : Colors.red.shade700;
    IconData icon = isSafe ? Icons.gpp_good_rounded: Icons.gpp_bad_rounded;

    return Semantics(
      liveRegion: true, // Announces updates to screen readers
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor, width: 3), // Thick border for visibility
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 4))
          ]
        ),
        child: Column(
          children: [
            Row(
              children: [
                Icon(icon, size: 60, color: iconColor),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _result!['title'].toString().toUpperCase(),
                        style: TextStyle(
                          fontSize: 22, 
                          fontWeight: FontWeight.w900, 
                          color: borderColor
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isSafe 
                          ? (isPH ? "Ligtas itong basahin." : "This looks safe.")
                          : (isPH ? "Huwag i-click ang link!" : "Do not click links!"),
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
                      )
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 30, thickness: 2),
            // Explanation Text
            Text(
              _result!['explanation'],
              style: const TextStyle(fontSize: 18, height: 1.4, color: Colors.black87),
              textAlign: TextAlign.left,
            ),
          ],
        ),
      ),
    );
  }
}