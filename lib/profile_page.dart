import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProfilePage extends StatefulWidget {
  final String countryCode;
  
  // Callback to tell Dashboard that language changed
  final Function(bool isTagalog) onLanguageChanged; 

  const ProfilePage({
    super.key, 
    required this.countryCode, 
    required this.onLanguageChanged
  });

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  // Using a High Contrast Blue for visibility
  final Color highContrastBlue = const Color(0xFF0D47A1);

  // State Variables
  late bool _isTagalog; 
  bool _notificationsEnabled = true;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    // Default to PH logic if country code matches
    _isTagalog = widget.countryCode == 'PH';
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        if (prefs.containsKey('isTagalog')) {
          _isTagalog = prefs.getBool('isTagalog')!;
          widget.onLanguageChanged(_isTagalog);
        }
        if (prefs.containsKey('notificationsEnabled')) {
          _notificationsEnabled = prefs.getBool('notificationsEnabled')!;
        }
        _isLoading = false;
      });
    }
  }

  Future<void> _saveLanguage(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isTagalog', value);
    widget.onLanguageChanged(value); 
  }

  Future<void> _saveNotifications(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notificationsEnabled', value);
  }

  // --- TERMS CONTENT ---
  Widget _buildEnglishContent() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Last Updated: December 2025\n", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        Text(
          "1. Introduction\n"
          "Seguri is a tool designed to detect potential scams. You can use it to automatically scan messages OR manually type/paste text for analysis.\n\n"
          
          "2. Permissions & Data Access\n"
          // [FIXED] Updated to match Notification Access Only architecture
          "• Automatic Scan: Requires 'Notification Access' to scan incoming messages from SMS, WhatsApp, and Messenger.\n\n"
          "• Real-Time Alerts: Requires permission to send notifications to warn you immediately if a threat is detected.\n\n"
          "• Manual Scan: No special permissions required. You can paste any text into the app to check if it is a scam.\n\n"
          
          "3. How We Process Data (AI & Privacy)\n"
          "• Local Processing: Analysis happens ON-DEVICE using local AI. Your messages are NOT uploaded to any external server.\n\n"
          
          "4. Internet Usage\n"
          "The app connects to the internet solely to verify your account and fetch the latest local scam definitions.\n\n"
          
          "5. Limitations\n"
          "No security tool is 100% perfect. We are not liable for any losses incurred from undetected scam messages.",
          style: TextStyle(fontSize: 16, height: 1.5, color: Colors.black),
        ),
      ],
    );
  }

  Widget _buildTagalogContent() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Huling Update: December 2025\n", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        Text(
          "1. Tungkol sa App\n"
          "Ang Seguri ay tumutulong malaman kung SCAM ang isang text. Pwede nitong basahin ang iyong mensahe, o pwede ka ring mag-type/paste ng mensahe para i-check ito.\n\n"
          
          "2. Pahintulot (Permissions)\n"
          // [FIXED] Updated to match Notification Access Only architecture
          "• Automatic: Kailangan namin ng 'Notification Access' para mabasa ang mensahe mula sa SMS at Chat Apps.\n\n"
          "• Real-Time Alerts: Kailangan ng permiso para makapagpadala ng babala (notifications) kapag may nakitang scam.\n\n"
          "• Manual: Kung ayaw mo magbigay ng permiso, pwede mong i-copy at paste na lang ang text sa loob ng app.\n\n"
          
          "3. Ang Iyong Privacy\n"
          "• Nasa Phone Lang: Ang pag-check sa mensahe o sa tinype mong text ay nangyayari lang sa loob ng iyong cellphone. Hindi namin ito kinukuha.\n\n"
          
          "4. Paggamit ng Internet\n"
          "Kailangan ng internet para ma-verify ang account at makuha ang listahan ng mga bagong klase ng scam.\n\n"
          
          "5. Paalala\n"
          "Kahit matalino ang app, hindi lahat ng scam ay nahuhuli nito. Huwag basta-basta magtitiwala. Mag-ingat palagi.",
          style: TextStyle(fontSize: 16, height: 1.5, color: Colors.black),
        ),
      ],
    );
  }

  void _showTermsDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        bool dialogIsTagalog = _isTagalog;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Column(
                children: [
                  Text(
                    dialogIsTagalog ? "Mga Tuntunin" : "Terms & Privacy", 
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 24)
                  ),
                  const SizedBox(height: 20),
                  // Larger Toggle for Dialog
                  Container(
                    height: 50,
                    decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(50)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildDialogTab("English", !dialogIsTagalog, () => setDialogState(() => dialogIsTagalog = false)),
                        _buildDialogTab("Tagalog", dialogIsTagalog, () => setDialogState(() => dialogIsTagalog = true)),
                      ],
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: dialogIsTagalog ? _buildTagalogContent() : _buildEnglishContent(),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: TextButton.styleFrom(padding: const EdgeInsets.all(16)),
                  child: Text(
                    dialogIsTagalog ? "Isara" : "Close", 
                    style: TextStyle(color: highContrastBlue, fontSize: 20, fontWeight: FontWeight.bold)
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildDialogTab(String title, bool isActive, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          color: isActive ? highContrastBlue : Colors.transparent,
          borderRadius: BorderRadius.circular(50),
        ),
        child: Text(title, style: TextStyle(color: isActive ? Colors.white : Colors.black87, fontWeight: FontWeight.bold, fontSize: 16)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5), // Off-white background for less glare
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 2,
        toolbarHeight: 80, // Taller AppBar for accessibility
        automaticallyImplyLeading: false,
        title: Text(
          _isTagalog ? "Mga Setting" : "Settings", 
          style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 28)
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.red, size: 32),
            tooltip: _isTagalog ? "Mag-logout" : "Logout",
            onPressed: () {
              Navigator.pop(context);
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator()) 
        : SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 10),
                Text(
                  _isTagalog ? "Pangkalahatan" : "General Preferences", 
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.grey[800])
                ),
                const SizedBox(height: 20),

                // 1. Language Toggle (Large Card)
                _buildAccessibleToggle(
                  icon: Icons.translate,
                  title: _isTagalog ? "Wika" : "Language",
                  subtitle: _isTagalog ? "Tagalog (Pilipino)" : "English (USA)",
                  value: _isTagalog,
                  onChanged: (val) {
                    setState(() => _isTagalog = val);
                    _saveLanguage(val);
                  },
                ),

                const SizedBox(height: 20),

                // 2. Notifications Toggle (Large Card)
                _buildAccessibleToggle(
                  icon: Icons.notifications_active,
                  title: _isTagalog ? "Mga Abiso" : "Notifications",
                  subtitle: _isTagalog 
                      ? (_notificationsEnabled ? "Naka-on" : "Naka-off")
                      : (_notificationsEnabled ? "Enabled" : "Disabled"),
                  value: _notificationsEnabled,
                  onChanged: (val) {
                    setState(() => _notificationsEnabled = val);
                    _saveNotifications(val);
                  },
                ),

                const SizedBox(height: 40),
                Text(
                  _isTagalog ? "Impormasyon" : "Information", 
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.grey[800])
                ),
                const SizedBox(height: 20),

                // 3. Terms Button (Large Card)
                _buildAccessibleButton(
                  icon: Icons.info_outline,
                  title: _isTagalog ? "Tuntunin at Kundisyon" : "Terms & Conditions",
                  onTap: _showTermsDialog,
                ),
              ],
            ),
          ),
    );
  }

  // --- ACCESSIBLE WIDGETS ---

  // Large Toggle Switch Tile
  Widget _buildAccessibleToggle({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required Function(bool) onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 8, offset: const Offset(0, 4))
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => onChanged(!value), // Make whole card clickable
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20), // Large padding
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.blue[50], shape: BoxShape.circle),
                  child: Icon(icon, size: 36, color: highContrastBlue), // Huge Icon
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Colors.black87)),
                      const SizedBox(height: 6),
                      Text(subtitle, style: TextStyle(fontSize: 16, color: Colors.grey[700], fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
                Transform.scale(
                  scale: 1.5, // Make the switch physically bigger
                  child: Switch(
                    value: value,
                    activeColor: highContrastBlue,
                    onChanged: onChanged,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Large Action Button Tile
  Widget _buildAccessibleButton({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 8, offset: const Offset(0, 4))
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.blue[50], shape: BoxShape.circle),
                  child: Icon(icon, size: 36, color: highContrastBlue),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Colors.black87)),
                ),
                Icon(Icons.arrow_forward_ios_rounded, size: 28, color: Colors.grey[400]),
              ],
            ),
          ),
        ),
      ),
    );
  }
}