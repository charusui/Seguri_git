import 'package:flutter/material.dart';
import 'first_aid_page.dart';
import 'manual_check_page.dart';
import 'chat_page.dart';

// [CHANGE 1] Changed from StatelessWidget to StatefulWidget
class ToolsScreen extends StatefulWidget {
  final String selectedCountryCode;

  const ToolsScreen({
    super.key,
    required this.selectedCountryCode,
  });

  @override
  State<ToolsScreen> createState() => _ToolsScreenState();
}

class _ToolsScreenState extends State<ToolsScreen> {
  
  // [CHANGE 2] Helper to get current language status
  // We use 'widget.selectedCountryCode' to access the variable passed from Dashboard
  bool get isPH => widget.selectedCountryCode == 'PH';

  // [CHANGE 3] Force Rebuild when parent passes new data
  // This is the "Magic Fix" that makes it behave like Home Page
  @override
  void didUpdateWidget(covariant ToolsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedCountryCode != widget.selectedCountryCode) {
      setState(() {
        // This forces the build method to run again with new language
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          // [CHANGE 4] Use the 'isPH' getter
          isPH ? "Mga Safety Tool" : "Safety Tools",
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: false,
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        children: [
          // 1. EMERGENCY BUTTON
          _buildBigActionCard(
            context,
            title: isPH ? "Tulong! May Napindot Ako!" : "Help! I Clicked a Link!",
            subtitle: isPH 
                ? "Pindutin ito agad kung sa tingin mo na-scam ka." 
                : "Touch here immediately if you think you were scammed.",
            icon: Icons.medical_services_outlined,
            color: Colors.red.shade600,
            bgColor: Colors.red.shade50,
            isEmergency: true,
            onTap: () {
              Navigator.push(
                context, 
                MaterialPageRoute(builder: (c) => FirstAidPage(countryCode: widget.selectedCountryCode))
              );
            },
          ),

          const SizedBox(height: 20),

          // 2. MANUAL CHECK
          _buildBigActionCard(
            context,
            title: isPH ? "I-check ang Mensahe" : "Check a Text Message",
            subtitle: isPH 
                ? "I-paste ang text dito para malaman kung ligtas ito." 
                : "Copy & paste a text here to see if it is safe.",
            icon: Icons.search_rounded,
            color: Colors.blue.shade700,
            bgColor: Colors.blue.shade50,
            onTap: () {
              Navigator.push(
                context, 
                MaterialPageRoute(builder: (c) => ManualCheckPage(countryCode: widget.selectedCountryCode))
              );
            },
          ),

          const SizedBox(height: 20),

          // 3. ASK AI
          _buildBigActionCard(
            context,
            title: isPH ? "Magtanong" : "Ask a Question",
            subtitle: isPH 
                ? "Mag-chat kay Seguri para matuto tungkol sa scams." 
                : "Chat with Seguri to learn more about scams.",
            icon: Icons.chat_bubble_outline_rounded,
            color: Colors.purple.shade700,
            bgColor: Colors.purple.shade50,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (c) => CybersecurityChatPage(
                    countryCode: widget.selectedCountryCode,
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 40),

          Center(
            child: Text(
              isPH ? "Abangan ang iba pang tools..." : "More tools coming soon...",
              style: TextStyle(color: Colors.grey.shade400),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBigActionCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required Color bgColor,
    bool isEmergency = false,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(20),
          border: isEmergency
              ? Border.all(color: color, width: 2)
              : Border.all(color: Colors.transparent),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.1),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color, size: 32),
                ),
                if (isEmergency)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      "EMERGENCY",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 16,
                color: Colors.black54,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}