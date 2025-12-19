import 'package:flutter/material.dart';
import '../utils/constants.dart';
import 'history_page.dart';
import 'news_page.dart';
import 'seguri_home_page.dart';
import 'profile_page.dart';
import 'tools_screen.dart';

class DashboardScreen extends StatefulWidget {
  final String selectedCountryCode;

  const DashboardScreen({super.key, required this.selectedCountryCode});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // Default to Index 2 (Seguri/Home)
  int _selectedIndex = 2; 
  late PageController _pageController;
  
  // 1. Dynamic State: This variable controls the logic for the whole app
  late String _currentCountryCode;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _selectedIndex);
    
    // Initialize with the value passed from the Welcome/Selector screen
    _currentCountryCode = widget.selectedCountryCode;
  }

  // 2. CALLBACK HANDLER: This runs when ProfilePage calls 'onLanguageChanged'
  void _handleLanguageChange(bool isTagalog) {
    setState(() {
      // Update the country code dynamically based on the toggle
      _currentCountryCode = isTagalog ? 'PH' : 'USA';
    });
    print("🔄 App Logic Updated: Country switched to $_currentCountryCode");
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
    _pageController.jumpToPage(index);
  }

  @override
  Widget build(BuildContext context) {
    // 3. REBUILD PAGES LIST inside build()
    // This ensures that when setState is called, these pages get the NEW _currentCountryCode
    final List<Widget> pages = [
       SeguriHistoryPage(countryCode: _currentCountryCode), // Index 0
      
      NewsPage(countryCode: _currentCountryCode), // Index 1 (Updates News content)
      
       SeguriHomePage(countryCode: _currentCountryCode,), // Index 2
      
      ToolsScreen(selectedCountryCode: _currentCountryCode), // Index 3 (Updates Tools logic)
      
      ProfilePage(
        countryCode: _currentCountryCode,
        onLanguageChanged: _handleLanguageChange, // Pass the callback here
      ), // Index 4
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      
      // 4. Use PageView to keep pages alive in background
      body: PageView(
        controller: _pageController,
        physics: const NeverScrollableScrollPhysics(), // Disable swipe to force using tabs
        children: pages,
        onPageChanged: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
      ),
      
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: _onItemTapped,
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: activeGreen, // Ensure this exists in your constants
          unselectedItemColor: Colors.grey,
          showUnselectedLabels: true,
          items:  [
            BottomNavigationBarItem(
              icon: Icon(Icons.description_outlined), 
              label: 'History'
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.newspaper_outlined), 
              label: 'News'
            ),
            BottomNavigationBarItem(
  icon: SizedBox(
    width: 32, // Control width
    height: 32, // Control height
    child: Image.asset(
      'assets/logo_seguri.png',
      fit: BoxFit.contain,
    ),
  ),
  label: 'Scan',
),
            BottomNavigationBarItem(
              icon: Icon(Icons.build_circle_outlined),
              activeIcon: Icon(Icons.build_circle), 
              label: 'Tools'
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline), 
              label: 'Profile'
            ),
          ],
        ),
      ),
    );
  }
}