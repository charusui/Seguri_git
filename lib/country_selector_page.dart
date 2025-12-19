import 'package:flutter/material.dart';
import 'dashboard_screen.dart';

class CountrySelectorPage extends StatefulWidget {
  const CountrySelectorPage({super.key});

  @override
  State<CountrySelectorPage> createState() => _CountrySelectorPageState();
}

class _CountrySelectorPageState extends State<CountrySelectorPage> {
  // Default selection is USA
  String _selectedCountry = 'USA';

  final List<Map<String, String>> _countries = [
    {'code': 'USA', 'name': 'United States', 'flag': '🇺🇸'},
    {'code': 'PH', 'name': 'Philippines', 'flag': '🇵🇭'},
  ];

  @override
  Widget build(BuildContext context) {
    const navyBlue = Color(0xFF1F3B63);

    return Scaffold(
      backgroundColor: navyBlue, // Background is blue for the top part
      body: SafeArea(
        bottom: false, // Let the white container go all the way down
        child: Column(
          children: [
            // --- TOP HEADER SECTION (Blue) ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
              child: Column(
                children: [
                  // Row with Back Button and Title
                  Row(
                    children: [
                      // Back Button (White Circle with Arrow)
                      Container(
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.arrow_back, color: navyBlue),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ),
                      const SizedBox(width: 20),
                      // Title
                      const Text(
                        "Select Country",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 64),
                  // Search Bar
                  TextField(
                    decoration: InputDecoration(
                      hintText: "Find your Country",
                      hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
                      prefixIcon: Icon(Icons.search, color: Colors.grey[600]),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(vertical: 14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30), // Pill shape
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 48),
                ],
              ),
            ),

            // --- BOTTOM WHITE SECTION ---
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(30),
                    topRight: Radius.circular(30),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Countries",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // List of Countries
                      Expanded(
                        child: ListView.separated(
                          itemCount: _countries.length,
                          separatorBuilder: (context, index) => const SizedBox(height: 16),
                          itemBuilder: (context, index) {
                            final country = _countries[index];
                            final isSelected = _selectedCountry == country['code'];

                            return GestureDetector(
                              onTap: () {
                                setState(() {
                                  _selectedCountry = country['code']!;
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  border: Border.all(
                                    color: isSelected ? navyBlue : Colors.grey.shade300,
                                    width: isSelected ? 2 : 1,
                                  ),
                                  borderRadius: BorderRadius.circular(30), // Rounded capsule
                                ),
                                child: Row(
                                  children: [
                                    // Flag
                                    Text(
                                      country['flag']!,
                                      style: const TextStyle(fontSize: 24),
                                    ),
                                    const SizedBox(width: 16),
                                    // Country Name
                                    Text(
                                      country['name']!,
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    const Spacer(),
                                    // Radio Indicator
                                    Container(
                                      height: 24,
                                      width: 24,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: isSelected ? navyBlue : Colors.grey.shade400,
                                          width: 2,
                                        ),
                                      ),
                                      child: isSelected
                                          ? Center(
                                              child: Container(
                                                height: 12,
                                                width: 12,
                                                decoration: const BoxDecoration(
                                                  color: navyBlue,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                            )
                                          : null,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),

                      // Next Button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () {
Navigator.pushReplacement(
    context, 
    MaterialPageRoute(
      builder: (context) => DashboardScreen(
        selectedCountryCode: _selectedCountry, // <--- PASS IT HERE
      ),
    ),
  );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: navyBlue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                            elevation: 0,
                          ),
                          child: const Text(
                            "Next",
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20), // Bottom padding for safe area
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}