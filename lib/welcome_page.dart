import 'package:flutter/gestures.dart'; // Required for TapGestureRecognizer
import 'package:flutter/material.dart';

class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  // Custom navy blue from the design, moved to the State class
  final Color navyBlue = const Color(0xFF1F3B63);

  // --- ENGLISH CONTENT ---
  Widget _buildEnglishContent() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Last Updated: December 2025\n", style: TextStyle(fontWeight: FontWeight.bold)),
        Text(
          "1. Introduction\n"
          "Seguri is a tool designed to detect potential scams. You can use it to automatically scan messages OR manually type/paste text for analysis.\n\n"
          
          "2. Permissions & Data Access\n"
          // [FIXED] Removed "and SMS" to match your new code
          "• Automatic Scan: Requires 'Notification Access' to scan incoming messages from SMS, WhatsApp, and Messenger.\n\n"
          "• Real-Time Alerts: Requires permission to send notifications to warn you immediately if a threat is detected.\n\n"
          "• Manual Scan: No special permissions required. You can paste any text into the app to check if it is a scam.\n\n"
          
          "3. How We Process Data (AI & Privacy)\n"
          "• Local Processing: Whether you receive a message or paste text manually, the analysis happens ON-DEVICE using local AI. Your messages are NOT uploaded to any external server.\n\n"
          
          
          "4. Internet Usage\n"
          "The app connects to the internet solely to verify your account and fetch the latest local scam definitions.\n\n"
          
          "5. Limitations\n"
          "No security tool is 100% perfect. We are not liable for any losses incurred from undetected scam messages.",
          style: TextStyle(fontSize: 14, height: 1.5, color: Colors.black87),
        ),
      ],
    );
  }

  // --- TAGALOG CONTENT ---
  Widget _buildTagalogContent() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Huling Update: December 2025\n", style: TextStyle(fontWeight: FontWeight.bold)),
        Text(
          "1. Tungkol sa App\n"
          "Ang Seguri ay tumutulong malaman kung SCAM ang isang text. Pwede nitong basahin ang iyong mensahe, o pwede ka ring mag-type/paste ng message para i-check ito.\n\n"
          
          "2. Pahintulot (Permissions)\n"
          // [FIXED] Updated to reflect Notification Access only
          "• Automatic: Kailangan namin ng 'Notification Access' para mabasa ang mensahe mula sa SMS at Chat Apps.\n\n"
          "• Real-Time Alerts: Kailangan ng permiso para makapagpadala ng babala (notifications) kapag may nakitang scam.\n\n"
          "• Manual: Kung ayaw mo magbigay ng permiso, pwede mong i-copy at paste na lang ang text sa loob ng app.\n\n"
          
          "3. Ang Iyong Privacy\n"
          "• Nasa Phone Lang: Ang pag-check sa mensahe o sa tinype mong text ay nangyayari lang sa loob ng iyong cellphone. Hindi namin ito kinukuha.\n\n"
          
          
          "4. Paggamit ng Internet\n"
          "Kailangan ng internet para ma-verify ang account at makuha ang listahan ng mga bagong klase ng scam.\n\n"
          
          "5. Paalala\n"
          "Kahit matalino ang app, hindi lahat ng scam ay nahuhuli nito. Huwag basta-basta magtitiwala. Mag-ingat palagi.",
          style: TextStyle(fontSize: 15, height: 1.5, color: Colors.black87),
        ),
      ],
    );
  }

  // --- TERMS OF USE DIALOG LOGIC ---
  void _showTermsDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        // Use StatefulBuilder to manage state INSIDE the dialog (for the language toggle)
        bool isTagalog = false; 

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Column(
                children: [
                  const Text(
                    "Terms & Privacy",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
                  ),
                  const SizedBox(height: 16),
                  // LANGUAGE TOGGLE BUTTONS
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(50),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // English Button
                        GestureDetector(
                          onTap: () => setDialogState(() => isTagalog = false),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                            decoration: BoxDecoration(
                              color: !isTagalog ? navyBlue : Colors.transparent,
                              borderRadius: BorderRadius.circular(50),
                            ),
                            child: Text(
                              "English",
                              style: TextStyle(
                                color: !isTagalog ? Colors.white : Colors.black54,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        // Tagalog Button
                        GestureDetector(
                          onTap: () => setDialogState(() => isTagalog = true),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                            decoration: BoxDecoration(
                              color: isTagalog ? navyBlue : Colors.transparent,
                              borderRadius: BorderRadius.circular(50),
                            ),
                            child: Text(
                              "Tagalog",
                              style: TextStyle(
                                color: isTagalog ? Colors.white : Colors.black54,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  // SWITCH CONTENT BASED ON LANGUAGE
                  child: isTagalog ? _buildTagalogContent() : _buildEnglishContent(),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    isTagalog ? "Naintindihan Ko" : "I Understand", 
                    style: TextStyle(color: navyBlue, fontSize: 16, fontWeight: FontWeight.bold)
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // --- SMALL LABEL HELPER ---
  Widget _buildSmallLabel(String top, String bottom, {bool alignRight = false}) {
    return Column(
      crossAxisAlignment: alignRight ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(
          top,
          style: const TextStyle(
            color: Color(0xFF004AAD),
            fontWeight: FontWeight.bold,
            fontStyle: FontStyle.italic,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          bottom,
          textAlign: alignRight ? TextAlign.right : TextAlign.left,
          style: const TextStyle(
            color: Color(0xFF004AAD),
            fontSize: 12,
            height: 1.1,
          ),
        ),
      ],
    );
  }


  @override
  Widget build(BuildContext context) {
    // The main build method logic
    return Scaffold(
      body: Stack(
        children: [
          // 1. Background Image "WEL"
          Positioned(
            top: -50,
            left: 0,
            right: 0,
            child: Image.asset(
              'assets/wel.png',
              height: 400,
              fit: BoxFit.contain,
              alignment: Alignment.topCenter,
            ),
          ),

          // 2. Fingerprint Image (FIXED LOCATION)
          Positioned(
            bottom: 0, 
            left: 0,
            right: 0,
            child: Image.asset(
              'assets/fingerprint.png',
              width: double.infinity, 
              height: 500, 
              fit: BoxFit.contain,
              alignment: Alignment.bottomCenter, 
            ),
          ),

          // 3. Main Foreground Content
          SafeArea(
            child: Column(
              children: [
                const Spacer(flex: 2),

                // Top Row Labels
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _buildSmallLabel("08/09", "Fight\nCybercrimes"),

                      // Center SEGURI Logo (Text version)
                      Column(
                        children: [
                          Text(
                            "SEGURI",
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              color: const Color(0xFF004AAD),
                              decoration: TextDecoration.underline,
                              decorationColor: const Color(0xFF004AAD),
                              decorationThickness: 2,
                            ),
                          ),
                        ],
                      ),

                      _buildSmallLabel("FREE", "Protect\nthy self", alignRight: true),
                    ],
                  ),
                ),

                // Spacer pushes the white container to the bottom
                const Spacer(flex: 3), 

                // Buttons Container (White Background covers the fingerprint)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(40)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Google Button
                      OutlinedButton(
                        onPressed: () {},
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: const StadiumBorder(),
                          side: const BorderSide(color: Colors.grey, width: 0.5),
                          backgroundColor: Colors.white,
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text("G ", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.blue)),
                            SizedBox(width: 8),
                            Text(
                              "Continue with Google",
                              style: TextStyle(color: Colors.black, fontSize: 16),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Login Button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.pushNamed(context, '/login');
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: navyBlue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: const StadiumBorder(),
                          ),
                          child: const Text("Login", style: TextStyle(fontSize: 16)),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Sign Up Button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.pushNamed(context, '/signup');
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.grey[300],
                            foregroundColor: Colors.black87,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: const StadiumBorder(),
                            elevation: 0,
                          ),
                          child: const Text("Sign up", style: TextStyle(fontSize: 16)),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Footer Text (Terms of Use Link)
                      RichText(
                        textAlign: TextAlign.center,
                        text: TextSpan(
                          style: const TextStyle(color: Colors.black54, fontSize: 12),
                          children: [
                            const TextSpan(text: "By using Seguri you agree to the "),
                            TextSpan(
                              text: "Terms of use & Privacy Policy.",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: navyBlue, // Using the defined navyBlue here
                                decoration: TextDecoration.underline,
                              ),
                              // This makes the text clickable
                              recognizer: TapGestureRecognizer()
                                ..onTap = _showTermsDialog, 
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}