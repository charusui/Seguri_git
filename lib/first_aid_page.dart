import 'package:flutter/material.dart';

class FirstAidPage extends StatefulWidget {
  final String countryCode;

  const FirstAidPage({super.key, required this.countryCode});

  @override
  State<FirstAidPage> createState() => _FirstAidPageState();
}

class _FirstAidPageState extends State<FirstAidPage> {
  final Set<int> _completedSteps = {};

  // --- DICTIONARY ---
  final Map<String, Map<String, String>> appDictionary = {
    'USA': {
      'title': 'Emergency Guide',
      'banner_title': "Stay Calm. You got this.",
      'banner_desc': 'Follow these steps slowly. Tap a step when you are done.',
      'progress_label': 'Steps Completed: ',
      
      // Step 1: Close Website (Updated)
      's1_title': '1. Close the Website',
      's1_desc': 'Close the browser tab immediately. If you can\'t find the "X", close the whole browser app and try again later.',
      
      's2_title': '2. Turn Off Internet',
      's2_desc': 'Go to Settings. Turn on "Airplane Mode" to stop the hacker.',
      
      's3_title': '3. Clean the Browser',
      's3_desc': 'It is okay if you are offline. \n\niPhone: Settings > Safari > "Clear History".\n\nAndroid: Chrome > 3 dots > History > Clear Data.',
      
      // Step 4: Conditional Download
      's4_title': '4. Check for Downloads',
      's4_desc': 'Check your "My Files" app. IF you see a new file you don\'t know, delete it immediately.',
      
      's5_title': '5. Change Passwords',
      's5_desc': 'Use a DIFFERENT device (like a friend\'s phone) to change your Email and Facebook passwords.',
      
      // Step 6: Universal Alerts
      's6_title': '6. Check for Alerts',
      's6_desc': 'Look at your texts and emails. Do you see "New Login" alerts or OTP codes you didn\'t ask for?',
      
      // Step 7: Android vs iPhone
      's7_title': '7. Check for Viruses',
      's7_desc': 'Android: Open Play Store > Tap Profile > Play Protect > Scan.\n\niPhone: You are likely safe. Just check your home screen: did a new app appear? Delete it.',
      
      's8_title': '8. Ignore Calls',
      's8_desc': 'If strange numbers call you now, DO NOT ANSWER. It is the scammer.',

      // Success Dialog
      'dialog_title': 'You are Safe Now',
      'dialog_desc': 'Good job following the steps. You can relax now.\n\nRemember: Never click links from people you do not know.',
      'dialog_btn': 'Okay, I feel better',
    },
    'PH': {
      'title': 'Gabay sa Emergency',
      'banner_title': 'Kalma lang. Kaya mo \'to.',
      'banner_desc': 'Sundin ang mga steps nang dahan-dahan. Pindutin ang step kapag tapos ka na.',
      'progress_label': 'Natapos na Steps: ',
      
      's1_title': '1. Isara ang Website',
      's1_desc': 'Isara agad ang browser tab. Kung hindi makita ang "X", isara ang buong browser app at subukin nalang ulit mamaya.',
      
      's2_title': '2. Patayin ang Internet',
      's2_desc': 'Pumunta sa Settings. I-on ang "Airplane Mode" para maputol ang connection.',
      
      's3_title': '3. Linisin ang Browser',
      's3_desc': 'Okay lang na walang internet. \n\niPhone: Settings > Safari > "Clear History".\n\nAndroid: Chrome > 3 tuldok > History > Clear Data.',
      
      's4_title': '4. Tignan ang Downloads',
      's4_desc': 'Pumunta sa "My Files". KUNG may makita kang file na hindi mo alam, burahin ito agad.',
      
      's5_title': '5. Palitan ang Password',
      's5_desc': 'Gumamit ng IBANG cellphone para palitan ang password sa Facebook at Email.',
      
      's6_title': '6. Tignan ang Alerts',
      's6_desc': 'Tignan ang texts o email. May "New Login" alert ba o OTP code na dumating?',
      
      's7_title': '7. Mag-Scan ng Virus',
      's7_desc': 'Android: Play Store > Profile > Play Protect > Scan.\n\niPhone: Ligtas ka kadalasan. Tignan mo lang ang screen mo: may bagong app ba na lumitaw? Burahin mo.',
      
      's8_title': '8. Huwag Sumagot',
      's8_desc': 'Kapag may tumawag na hindi kilala, HUWAG sagutin. Scammer yan.',

      'dialog_title': 'Ligtas Ka Na',
      'dialog_desc': 'Magaling! Pwede ka nang mag-relax.\n\nTandaan: Huwag na huwag pipindot ng link kung hindi mo kilala ang nag-send.',
      'dialog_btn': 'Okay, maayos na pakiramdam ko',
    },
  };

  String t(String key) {
    final Map<String, String>? countryDict = appDictionary[widget.countryCode];
    final Map<String, String> safeDict = countryDict ?? appDictionary['USA']!;
    return safeDict[key] ?? appDictionary['USA']?[key] ?? key;
  }

  List<Map<String, dynamic>> getSteps() {
    return [
      { "title": t('s1_title'), "desc": t('s1_desc'), "icon": Icons.web_asset_off_rounded },
      { "title": t('s2_title'), "desc": t('s2_desc'), "icon": Icons.airplanemode_active_rounded },
      { "title": t('s3_title'), "desc": t('s3_desc'), "icon": Icons.delete_sweep_rounded },
      { "title": t('s4_title'), "desc": t('s4_desc'), "icon": Icons.folder_delete_rounded },
      { "title": t('s5_title'), "desc": t('s5_desc'), "icon": Icons.lock_reset_rounded },
      { "title": t('s6_title'), "desc": t('s6_desc'), "icon": Icons.manage_search_rounded },
      { "title": t('s7_title'), "desc": t('s7_desc'), "icon": Icons.security_rounded },
      { "title": t('s8_title'), "desc": t('s8_desc'), "icon": Icons.call_end_rounded },
    ];
  }

  void _checkCompletion(int totalSteps) {
    if (_completedSteps.length == totalSteps) {
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) _showSuccessDialog();
      });
    }
  }

  void _showSuccessDialog() {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: "Success",
      transitionDuration: const Duration(milliseconds: 400),
      pageBuilder: (ctx, anim1, anim2) => Container(),
      transitionBuilder: (ctx, anim1, anim2, child) {
        return ScaleTransition(
          scale: CurvedAnimation(parent: anim1, curve: Curves.easeOutBack),
          child: AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
            backgroundColor: Colors.white,
            elevation: 10,
            title: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.verified_rounded, size: 70, color: Colors.green),
                ),
                const SizedBox(height: 20),
                Text(
                  t('dialog_title'),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 26, color: Colors.green.shade800),
                ),
              ],
            ),
            content: Text(
              t('dialog_desc'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, color: Colors.black87, height: 1.4),
            ),
            actionsAlignment: MainAxisAlignment.center,
            actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            actions: [
              SizedBox(
                width: double.infinity,
                height: 60, 
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    elevation: 5,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                    textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  child: Text(t('dialog_btn')),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentSteps = getSteps();
    final isAllDone = _completedSteps.length == currentSteps.length;

    return Scaffold(
      backgroundColor: Colors.grey.shade100, 
      appBar: AppBar(
        title: Text(t('title'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.blueGrey.shade900,
        elevation: 0,
        centerTitle: true,
      ),
      body: Column(
        children: [
          // --- REASSURING BANNER ---
          Container(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
            decoration: BoxDecoration(
              color: isAllDone ? Colors.green.shade50 : Colors.orange.shade50, 
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(40),
                bottomRight: Radius.circular(40),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.shade200,
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                )
              ],
            ),
            width: double.infinity,
            child: Column(
              children: [
                Icon(
                  isAllDone ? Icons.check_circle_rounded : Icons.spa_rounded, 
                  size: 60, 
                  color: isAllDone ? Colors.green.shade600 : Colors.orange.shade400
                ),
                const SizedBox(height: 16),
                Text(
                  t('banner_title'), 
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: isAllDone ? Colors.green.shade800 : Colors.orange.shade800,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  t('banner_desc'),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, color: Colors.blueGrey.shade700, height: 1.3),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(20)
                  ),
                  child: Text(
                    "${t('progress_label')}${_completedSteps.length} / ${currentSteps.length}",
                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blueGrey.shade700),
                  ),
                )
              ],
            ),
          ),
          // --- STEPS LIST ---
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(24),
              itemCount: currentSteps.length,
              separatorBuilder: (context, index) => const SizedBox(height: 20),
              itemBuilder: (context, index) {
                final step = currentSteps[index];
                final isDone = _completedSteps.contains(index);

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      if (isDone) {
                        _completedSteps.remove(index);
                      } else {
                        _completedSteps.add(index);
                        _checkCompletion(currentSteps.length);
                      }
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    padding: const EdgeInsets.all(24), 
                    decoration: BoxDecoration(
                      color: isDone ? Colors.green.shade50 : Colors.white,
                      borderRadius: BorderRadius.circular(30), 
                      border: Border.all(
                        color: isDone ? Colors.green.shade300 : Colors.white,
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.shade200,
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        )
                      ],
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center, 
                      children: [
                        // Big Number/Check Circle
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            color: isDone ? Colors.green : Colors.blueGrey.shade50,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: isDone 
                              ? const Icon(Icons.check_rounded, color: Colors.white, size: 30)
                              : Text(
                                  "${index + 1}",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 22,
                                    color: Colors.blueGrey.shade600,
                                  ),
                                ),
                          ),
                        ),
                        const SizedBox(width: 20),
                        // Text Content
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                step['title'],
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: isDone ? Colors.green.shade800 : Colors.blueGrey.shade900,
                                  decoration: isDone ? TextDecoration.lineThrough : null,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                step['desc'],
                                style: TextStyle(
                                  fontSize: 18, 
                                  color: Colors.blueGrey.shade600,
                                  height: 1.4,
                                  decoration: isDone ? TextDecoration.lineThrough : null,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}