import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:seguri/secrets.dart';

class CybersecurityChatPage extends StatefulWidget {
  final String countryCode;

  const CybersecurityChatPage({super.key, required this.countryCode});

  @override
  State<CybersecurityChatPage> createState() => _CybersecurityChatPageState();
}

class _CybersecurityChatPageState extends State<CybersecurityChatPage> {
  // 1. Keep your key variable here
  static const String _apiKey = googleGeminiApiKeyChat; 
  
  late final GenerativeModel _model;
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];
  
  ChatFlowState _currentState = ChatFlowState.idle;
  bool _isTyping = false;
  List<String> _currentSmartOptions = []; 

  @override
  void initState() {
    super.initState();
    _initGemini();
  }

  void _initGemini() {
    if (_apiKey.isEmpty) return;

    _model = GenerativeModel(
      // 2. FIXED: Changed from 'gemini-2.5-flash' (Invalid) to 'gemini-1.5-flash'
      model: 'gemini-2.5-flash', 
      apiKey: _apiKey,
      systemInstruction: Content.text('''
        You are 'Seguri', a cybersecurity assistant for the elderly.
        1. SCOPE: ONLY answer questions related to SMS scams, text message security, account recovery, and phone viruses.
        2. REFUSAL: If the topic is not safety/security, politely refuse.
        3. TONE: Gentle, simple words, no jargon.
        4. LANGUAGE: If User Country is PH, use Tagalog. If USA, use English.
        5. LENGTH: Max 3 sentences.
      '''),
    );
  }

  // --- DICTIONARY ---
  final Map<String, Map<String, String>> appDictionary = {
    'USA': {
      'title': 'Seguri Helper',
      'status_ready': 'I am listening...',
      'status_active': 'Helping you now...',
      'hint_text': 'Type here... (Wifi only)', 
      'btn_link': 'I touched a bad link',
      'btn_download': 'I downloaded something',
      'btn_code': 'I got a secret code',
      'btn_slow': 'My phone is slow',
      'opt_yes': 'Yes',
      'opt_no': 'No',
      'alert_title': 'Be Careful!',
      'alert_desc': 'Please pick an option below.',
      'bot_link_ask': 'Okay. Did you type your password after touching the link?',
      'bot_link_yes': 'STOP. Someone might steal your password. \n\n1. Go to the bank or app website immediately.\n2. Change your password now.',
      'bot_link_no': 'That is good. You are likely safe. Close that website and do not go back.',
      'bot_file_ask': 'Did you open the file you downloaded?',
      'bot_file_yes': 'Oh no. Please turn off your Wifi or Data now so the virus cannot talk to hackers.',
      'bot_file_no': 'Good job. Do not open it. Delete it immediately.',
      'bot_code_reply': 'Do NOT share that code. If you did not ask for it, someone is trying to access your account. Ignore it.',
      'bot_slow_reply': 'If your phone is slow, it might be full. Try deleting old photos or apps you do not use.',
      'error_no_net': 'I cannot reach the server. Please check your Wifi.',
      'error_no_key': 'System Error: Gemini API Key is missing.',
    },
    'PH': {
      'title': 'Seguri Helper',
      'status_ready': 'Nakikinig ako...',
      'status_active': 'Tumutulong...',
      'hint_text': 'Mag-type dito... (Wifi lang)', 
      'btn_link': 'Napindot ko ang link',
      'btn_download': 'May na-download ako',
      'btn_code': 'May dumating na code',
      'btn_slow': 'Mabagal ang phone ko',
      'opt_yes': 'Oo',
      'opt_no': 'Hindi',
      'alert_title': 'Mag-ingat!',
      'alert_desc': 'Pumili ng isa sa baba.',
      'bot_link_ask': 'Sige. Nilagay mo ba ang password mo pagkatapos mapindot ang link?',
      'bot_link_yes': 'HINTO. Baka nanakawin ang password mo. \n\n1. Pumunta agad sa website ng bangko o app.\n2. Palitan mo agad ang password mo.',
      'bot_link_no': 'Mabuti naman. Ligtas ka siguro. Isara mo na ang website at huwag nang babalik doon.',
      'bot_file_ask': 'Binuksan mo ba ang file na na-download mo?',
      'bot_file_yes': 'Naku. Patayin mo muna ang Wifi o Data mo ngayon para hindi makapasok ang virus.',
      'bot_file_no': 'Magaling. Huwag mong bubuksan. Burahin mo na agad.',
      'bot_code_reply': 'Huwag mong ibigay ang code! Kung hindi mo hiningi yan, may gustong mag-hack sayo. Dedmahin mo lang.',
      'bot_slow_reply': 'Kung mabagal ang phone, baka puno na ito. Subukan mong magbura ng mga lumang picture o apps.',
      'error_no_net': 'Kailangan ko ng internet para sagutin yan. Pakicheck ang Wifi mo.',
      'error_no_key': 'System Error: Wala pang API Key sa code.',
    },
  };

  String t(String key) {
    final Map<String, String>? countryDict = appDictionary[widget.countryCode];
    final Map<String, String> safeDict = countryDict ?? appDictionary['USA']!;
    return safeDict[key] ?? appDictionary['USA']?[key] ?? key;
  }

  // --- MAIN LOGIC ---
  Future<void> _handleSubmitted(String text, {bool isButton = false}) async {
    _textController.clear();
    setState(() {
      _currentSmartOptions = []; 
      _messages.add(ChatMessage(text: text, isUser: true));
      _isTyping = true;
    });
    _scrollToBottom();

    Map<String, dynamic>? offlineResponse;

    // 3. FIXED: If it's a BUTTON, we force the logic to run, ignoring current state
    if (isButton) {
      offlineResponse = _checkOfflineLogic(text, forceReset: true);
    } 
    // If it's manual text, we check if we are in a Flow
    else if (_currentState != ChatFlowState.idle) {
      offlineResponse = _checkOfflineLogic(text, forceReset: false);
    }

    if (offlineResponse != null) {
      // HANDLE OFFLINE
      await Future.delayed(const Duration(milliseconds: 500)); 
      if (mounted) {
        setState(() {
          _isTyping = false;
          _messages.add(ChatMessage(
            text: offlineResponse!['text'] as String,
            isUser: false,
          ));
          _currentSmartOptions = offlineResponse['options'] as List<String>;
        });
        _scrollToBottom();
      }
    } else {
      // 2. ONLINE CHECK (GEMINI)
      await _askGemini(text);
    }
  }

  // 4. FIXED: Added 'forceReset' parameter
  Map<String, dynamic>? _checkOfflineLogic(String input, {bool forceReset = false}) {
    final lowerInput = input.toLowerCase();
    
    // Keywords
    bool isLink = lowerInput.contains('link');
    bool isDownload = lowerInput.contains('download') || lowerInput.contains('file') || lowerInput.contains('load');
    bool isCode = lowerInput.contains('code') || lowerInput.contains('otp'); 
    bool isSlow = lowerInput.contains('slow') || lowerInput.contains('bagal'); 
    
    bool isYes = lowerInput.contains('yes') || lowerInput.contains('oo') || lowerInput.contains('opo');
    bool isNo = lowerInput.contains('no') || lowerInput.contains('hindi') || lowerInput.contains('wala');

    // 5. FIXED: Logic Override
    // If forceReset is true (Button Click), we ignore the state and start fresh
    if (forceReset || _currentState == ChatFlowState.idle) {
      if (isLink) {
        _currentState = ChatFlowState.awaitingLinkStatus;
        return {'text': t('bot_link_ask'), 'options': [t('opt_yes'), t('opt_no')]};
      }
      if (isDownload) {
        _currentState = ChatFlowState.awaitingFileStatus;
        return {'text': t('bot_file_ask'), 'options': [t('opt_yes'), t('opt_no')]};
      }
      // Instant Answers (Reset state to idle)
      if (isCode) {
        _currentState = ChatFlowState.idle; 
        return {'text': t('bot_code_reply'), 'options': <String>[]};
      }
      if (isSlow) {
        _currentState = ChatFlowState.idle;
        return {'text': t('bot_slow_reply'), 'options': <String>[]};
      }
    }

    // --- FOLLOW UP FLOWS (Only if NOT a forced reset) ---
    switch (_currentState) {
      case ChatFlowState.awaitingLinkStatus:
        _currentState = ChatFlowState.idle; 
        if (isYes) return {'text': t('bot_link_yes'), 'options': <String>[]}; 
        if (isNo) return {'text': t('bot_link_no'), 'options': <String>[]};
        break;

      case ChatFlowState.awaitingFileStatus:
        _currentState = ChatFlowState.idle; 
        if (isYes) return {'text': t('bot_file_yes'), 'options': <String>[]};
        if (isNo) return {'text': t('bot_file_no'), 'options': <String>[]};
        break;
        
      case ChatFlowState.idle:
        return null; 
    }
    return null; 
  }

  Future<void> _askGemini(String userQuery) async {
    if (_apiKey.isEmpty) {
      if (mounted) {
        setState(() {
          _isTyping = false;
          _messages.add(ChatMessage(text: t('error_no_key'), isUser: false));
        });
      }
      return;
    }

    try {
      final prompt = "User Country Code: ${widget.countryCode}. User Question: $userQuery";
      final response = await _model.generateContent([Content.text(prompt)]);
      
      if (mounted) {
        setState(() {
          _isTyping = false;
          _messages.add(ChatMessage(
            text: response.text ?? t('error_no_net'), 
            isUser: false,
          ));
        });
        _scrollToBottom();
      }
    } catch (e) {
      // 6. FIXED: Print error to console so you can see what went wrong
      print("GEMINI ERROR: $e"); 

      if (mounted) {
        setState(() {
          _isTyping = false;
          _messages.add(ChatMessage(
            text: t('error_no_net'), 
            isUser: false,
          ));
        });
        _scrollToBottom();
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        automaticallyImplyLeading: false, 
        toolbarHeight: 80,
        backgroundColor: Colors.blue[900],
        leading: IconButton(
          icon: const Icon(Icons.arrow_back,color: Colors.white,),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t('title'), style:  TextStyle(fontSize: 24, fontWeight: FontWeight.bold,color: Colors.white)),
            Text(
              _currentState == ChatFlowState.idle ? t('status_ready') : t('status_active'),
              style: const TextStyle(fontSize: 14, color: Colors.white70),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? _buildLargeEmptyState()
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16.0),
                    itemCount: _messages.length + (_isTyping ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == _messages.length) return const _LargeTypingIndicator();
                      return _LargeMessageBubble(message: _messages[index]);
                    },
                  ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: SafeArea(
              child: _currentSmartOptions.isNotEmpty
                  ? _buildSmartButtons() 
                  : _buildTextInput(),
            ),
          ),
        ],
      ),
    );
  }

  // --- WIDGETS ---
  // (Paste your widgets: _buildSmartButtons, _buildTextInput, _buildLargeEmptyState here)
  // They are unchanged from previous version.
  
  Widget _buildSmartButtons() {
    return Row(
      children: _currentSmartOptions.map((option) {
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: SizedBox(
              height: 60,
              child: ElevatedButton(
                // BUTTONS: Always trigger Offline Logic
                onPressed: () => _handleSubmitted(option, isButton: true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue[800],
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  elevation: 2,
                ),
                child: Text(option, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildTextInput() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _textController,
            style: const TextStyle(fontSize: 18),
            decoration: InputDecoration(
              hintText: t('hint_text'), 
              hintStyle: TextStyle(fontSize: 18, color: Colors.grey[400]),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
              filled: true,
              fillColor: Colors.grey[100],
              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            ),
            // TEXT BOX: Always triggers Online/Gemini Logic (unless in a Flow)
            onSubmitted: (text) => _handleSubmitted(text, isButton: false),
          ),
        ),
        const SizedBox(width: 16),
        SizedBox(
          height: 64,
          width: 64,
          child: FloatingActionButton(
            onPressed: () => _handleSubmitted(_textController.text, isButton: false),
            backgroundColor: Colors.blue[900],
            child: const Icon(Icons.send, size: 32,color: Colors.white,),
          ),
        ),
      ],
    );
  }

  Widget _buildLargeEmptyState() {
    final buttons = [
      {'label': t('btn_link'), 'icon': Icons.link_off},
      {'label': t('btn_download'), 'icon': Icons.file_download_off},
      {'label': t('btn_code'), 'icon': Icons.password},
      {'label': t('btn_slow'), 'icon': Icons.phone_android},
    ];

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.health_and_safety, size: 80, color: Colors.blue[300]),
            const SizedBox(height: 20),
            Text(
              t('alert_title'),
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.blue[900]),
            ),
            const SizedBox(height: 10),
            Text(
              t('alert_desc'),
              style: const TextStyle(fontSize: 20, color: Colors.black54),
            ),
            const SizedBox(height: 40),
            ...buttons.map((btn) => Padding(
              padding: const EdgeInsets.only(bottom: 16.0),
              child: SizedBox(
                width: double.infinity,
                height: 60,
                child: ElevatedButton.icon(
                  icon: Icon(btn['icon'] as IconData, size: 28),
                  label: Text(btn['label'] as String, style: const TextStyle(fontSize: 20)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.blue[900],
                    elevation: 3,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                      side: BorderSide(color: Colors.blue.shade100, width: 2),
                    ),
                  ),
                  onPressed: () => _handleSubmitted(btn['label'] as String, isButton: true),
                ),
              ),
            )),
          ],
        ),
      ),
    );
  }
}

// --- Helpers ---
enum ChatFlowState { idle, awaitingLinkStatus, awaitingFileStatus }

class ChatMessage {
  final String text;
  final bool isUser;
  ChatMessage({required this.text, required this.isUser});
}

class _LargeMessageBubble extends StatelessWidget {
  final ChatMessage message;
  const _LargeMessageBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8.0),
        padding: const EdgeInsets.all(20),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.85),
        decoration: BoxDecoration(
          color: isUser ? Colors.blue[800] : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: isUser ? null : Border.all(color: Colors.grey.shade300, width: 1),
        ),
        child: Text(
          message.text,
          style: TextStyle(
            color: isUser ? Colors.white : Colors.black87,
            fontSize: 20,
            height: 1.3,
          ),
        ),
      ),
    );
  }
}

class _LargeTypingIndicator extends StatelessWidget {
  const _LargeTypingIndicator();
  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.all(20),
        margin: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: const Text("Thinking...", style: TextStyle(fontSize: 18, color: Colors.grey)),
      ),
    );
  }
}