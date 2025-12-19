import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'country_selector_page.dart'; // Navigate here on success

class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  // --- FIREBASE & CONTROLLERS ---
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  
  bool _agreedToTerms = false;
  bool _isLoading = false;
  final Color navyBlue = const Color(0xFF1F3B63);

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // --- SIGNUP LOGIC ---
  Future<void> _handleSignup() async {
    // 1. Validation
    if (!_agreedToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please agree to the terms first.")),
      );
      return;
    }

    if (_nameController.text.isEmpty ||
        _emailController.text.isEmpty ||
        _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please fill in all fields.")),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 2. Create User in Firebase
      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      // 3. Save the Display Name (Important!)
      if (userCredential.user != null) {
        await userCredential.user!.updateDisplayName(_nameController.text.trim());
      }

      if (!mounted) return;

      // 4. Success: Navigate
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const CountrySelectorPage()),
      );
    } on FirebaseAuthException catch (e) {
      String message = "Signup failed.";
      if (e.code == 'weak-password') {
        message = "The password provided is too weak.";
      } else if (e.code == 'email-already-in-use') {
        message = "The account already exists for that email.";
      } else if (e.code == 'invalid-email') {
        message = "The email is invalid.";
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: ${e.toString()}"), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- TERMS OF USE DIALOG LOGIC ---
  void _showTermsDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        bool isTagalog = false;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              title: Column(
                children: [
                  const Text(
                    "Terms & Privacy",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(50),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GestureDetector(
                          onTap: () => setDialogState(() => isTagalog = false),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 10),
                            decoration: BoxDecoration(
                              color: !isTagalog ? navyBlue : Colors.transparent,
                              borderRadius: BorderRadius.circular(50),
                            ),
                            child: Text(
                              "English",
                              style: TextStyle(
                                color: !isTagalog
                                    ? Colors.white
                                    : Colors.black54,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: () => setDialogState(() => isTagalog = true),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 10),
                            decoration: BoxDecoration(
                              color: isTagalog ? navyBlue : Colors.transparent,
                              borderRadius: BorderRadius.circular(50),
                            ),
                            child: Text(
                              "Tagalog",
                              style: TextStyle(
                                color: isTagalog
                                    ? Colors.white
                                    : Colors.black54,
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
                  child: isTagalog
                      ? _buildTagalogContent()
                      : _buildEnglishContent(),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    isTagalog ? "Naintindihan Ko" : "I Understand",
                    style: TextStyle(
                        color: navyBlue,
                        fontSize: 16,
                        fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // --- CONTENT HELPERS ---
  Widget _buildEnglishContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const [
        Text("Last Updated: December 2025\n",
            style: TextStyle(fontWeight: FontWeight.bold)),
        Text(
          "1. Introduction\n"
          "Seguri is a tool designed to detect potential scams. You can use it to automatically scan messages OR manually type/paste text for analysis.\n\n"
          
          "2. Permissions & Data Access\n"
          // [FIXED] Updated to match Notification Access Only architecture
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

  Widget _buildTagalogContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const [
        Text("Huling Update: December 2025\n",
            style: TextStyle(fontWeight: FontWeight.bold)),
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
          style: TextStyle(fontSize: 15, height: 1.5, color: Colors.black87),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    const backgroundColor = Colors.white;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: const BackButton(color: Colors.black),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.only(
                  left: 64.0, right: 64.0, top: 40.0, bottom: 32.0),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 72.0,
                ),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Create Account",
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        "By creating an account you're prioritizing your security.",
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.black54,
                          height: 1.4,
                        ),
                      ),

                      const SizedBox(height: 40),

                      // Name Field
                      _buildLabel("Name *"),
                      TextField(
                        controller: _nameController,
                        decoration: _inputDecoration()),
                      const SizedBox(height: 20),

                      // Email Field
                      _buildLabel("Email *"),
                      TextField(
                        controller: _emailController, // Added Controller
                        keyboardType: TextInputType.emailAddress,
                        decoration: _inputDecoration(),
                      ),
                      const SizedBox(height: 20),

                      // Password Field
                      _buildLabel("Password *"),
                      TextField(
                        controller: _passwordController, // Added Controller
                        obscureText: true,
                        decoration: _inputDecoration(),
                      ),

                      const SizedBox(height: 40),

                      // Sign Up Button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _handleSignup, // Connected Logic
                          style: ElevatedButton.styleFrom(
                            backgroundColor: navyBlue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text("Sign up",
                                  style: TextStyle(fontSize: 16)),
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Login Link
                      Center(
                        child: GestureDetector(
                          onTap: () {
                            Navigator.pop(context); // Go back to login
                          },
                          child: RichText(
                            text: const TextSpan(
                              style: TextStyle(
                                  color: Colors.black87, fontSize: 14),
                              children: [
                                TextSpan(text: "Already have an account? "),
                                TextSpan(
                                  text: "Login",
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const Spacer(),

                      const SizedBox(height: 24),

                      // Terms Checkbox
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 24,
                            height: 24,
                            child: Checkbox(
                              value: _agreedToTerms,
                              activeColor: navyBlue,
                              onChanged: (val) {
                                setState(() {
                                  _agreedToTerms = val ?? false;
                                });
                              },
                              side: const BorderSide(
                                  color: Colors.grey, width: 1),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(4)),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: RichText(
                              text: TextSpan(
                                style: const TextStyle(
                                    color: Colors.black87,
                                    fontSize: 12,
                                    height: 1.3),
                                children: [
                                  const TextSpan(
                                      text:
                                          "By creating an account, you agree to our "),
                                  TextSpan(
                                    text: "Terms & Privacy.",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: navyBlue,
                                      decoration: TextDecoration.underline,
                                    ),
                                    recognizer: TapGestureRecognizer()
                                      ..onTap = _showTermsDialog,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.black87,
          fontSize: 14,
          fontWeight: FontWeight.w400,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration() {
    return InputDecoration(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.black45),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.black45),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.black87, width: 1.5),
      ),
      filled: true,
      fillColor: Colors.white,
    );
  }
}