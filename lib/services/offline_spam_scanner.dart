import 'dart:io';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

class OfflineSpamScanner {
  Interpreter? _interpreter;
  List<String> _vocab = [];
  Map<String, int> _vocabMap = {};
  bool _isReady = false;

  // Assets
  static const String _vocabAssetPath = 'assets/tflite/vocab.txt';
  static const String _modelAssetPath = 'assets/tflite/model.tflite';

  // MUST MATCH Colab SEQ_LENGTH exactly
  static const int SEQ_LENGTH = 50;

  // 1. SAFE WHITELIST (Family/Friends)
  static const List<String> _safeFilipinoPhrases = [
    'pauwi na', 'papunta na', 'otw na', 'dito na me', 'dito na ako',
    'kumain ka na', 'kain na', 'ingat', 'ingat ka',
    'nasaan ka', 'asan ka', 'wer u na', 'uwi na',
    'opo', 'po', 'salamat', 'gege', 'sige',
    'bukas na lang', 'mamaya na', 'wait lang',
    'love you', 'miss you', 'musta', 'kamusta',
    'god bless', 'happy birthday', 'congrats'
  ];

  // 2. SYSTEM & DEVICE WHITELIST
  static const List<String> _safeSystemPhrases = [
    'battery', 'low battery', 'batteria', 'full battery',
    'charging', 'charged', 'plugged', 'unplugged', 'power source',
    'power saving', 'usage', 'data usage', 'mobile data', 'limit reached',
    'usb', 'connected', 'disconnected', 'wifi','until full', 'bluetooth', 'hotspot',
    'screen time', 'do not disturb', 'alarm', 'timer', 'stopwatch',
    'software update', 'update installed', 'permission', 'access granted'
  ];

  Future<File> _getModelFile() async {
    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}/model.tflite');

    // Always overwrite to ensure we use the latest asset version
    try {
      final byteData = await rootBundle.load(_modelAssetPath);
      await file.writeAsBytes(byteData.buffer.asUint8List(
        byteData.offsetInBytes,
        byteData.lengthInBytes,
      ));
    } catch (e) {
      print("Error copying model file: $e");
    }
    return file;
  }

  Future<void> init() async {
    if (_isReady) return;

    try {
      // 1. Load Vocab
      final vocabString = await rootBundle.loadString(_vocabAssetPath);
      
      // CRITICAL FIX: .trim() prevents "hello\r" mismatch issues
      _vocab = vocabString.split('\n').map((w) => w.trim()).toList();
      
      // Build fast lookup map
      _vocabMap = {};
      for (int i = 0; i < _vocab.length; i++) {
        _vocabMap[_vocab[i]] = i;
      }
      print("✅ Vocab Loaded: ${_vocab.length} tokens");

      // 2. Load Model
      final modelFile = await _getModelFile();
      final options = InterpreterOptions();
      _interpreter = await Interpreter.fromFile(modelFile, options: options);
      _interpreter!.allocateTensors();
      
      _isReady = true;
      print("✅ AI Model Loaded Successfully");

    } catch (e) {
      print("❌ AI Load Error: $e");
      _isReady = false;
      _interpreter = null;
    }
  }

  bool _hasWord(String text, String keyword) {
    final regex = RegExp(r'\b' + RegExp.escape(keyword) + r'\b', caseSensitive: false);
    return regex.hasMatch(text);
  }

  // --- PREPROCESSING (Matches Python Logic 1:1) ---
  List<int> _preprocessForModel(String rawText) {
    // 0. Normalize (Normalization Form KC) simulation
    String processed = rawText;
    
    // Replace smart quotes and dashes
    processed = processed.replaceAll('’', "'").replaceAll('‘', "'");
    processed = processed.replaceAll('“', '"').replaceAll('”', '"');
    processed = processed.replaceAll('—', '-').replaceAll('–', '-');
    
    // Remove zero-width spaces (invisible chars)
    processed = processed.replaceAll(RegExp(r'[\u200B-\u200F\uFEFF]'), '');
    
    // Replace non-breaking space with normal space
    processed = processed.replaceAll('\u00A0', ' ');

    // 1. Lowercase
    processed = processed.toLowerCase();

    // 2. Entity Masking (Must match Python Regex)
    processed = processed.replaceAll(RegExp(r'https?://\S+|www\.\S+'), ' token_url ');
    processed = processed.replaceAll(RegExp(r'\S+@\S+'), ' token_email ');
    processed = processed.replaceAll(RegExp(r'\b(09|\+639)\d{9}\b'), ' token_phone ');
    processed = processed.replaceAll(RegExp(r'[$₱]'), ' token_money ');

    // 3. Punctuation -> SPACE
    const String punctuationChars = r'!"#$%&()*+,-./:;<=>?@[\]^_`{|}~' + "'"; 
    final punctuationRegex = RegExp('[' + RegExp.escape(punctuationChars) + ']');
    processed = processed.replaceAll(punctuationRegex, ' ');

    // 4. Collapse Whitespace & Trim
    processed = processed.replaceAll(RegExp(r'\s+'), ' ').trim();

    // 5. Tokenization (Map string -> int)
    List<String> words = processed.split(' ');
    List<int> tokens = [];

    for (String w in words) {
      if (w.isEmpty) continue;
      int idx = _vocabMap[w] ?? 1; 
      tokens.add(idx);
    }

    // 6. Pad or Truncate to SEQ_LENGTH (50)
    if (tokens.length > SEQ_LENGTH) {
      tokens = tokens.sublist(0, SEQ_LENGTH);
    } else {
      while (tokens.length < SEQ_LENGTH) {
        tokens.add(0); // 0 is Padding
      }
    }

    return tokens;
  }

  Future<Map<String, dynamic>> scanMessage(String text, String countryCode) async {
    String lower = text.toLowerCase().trim();
    bool isPH = countryCode == 'PH';

    // --- A. LINK DETECTION ---
    final linkRegex = RegExp(r'[a-zA-Z0-9-]+\.[a-zA-Z0-9-]+\.[a-zA-Z0-9-]+|[a-zA-Z0-9-]+\.[a-z]{2,5}\/[a-zA-Z0-9-]+');
    bool hasLink = lower.contains('http') || lower.contains('www') || lower.contains('.com') || lower.contains('.net') || linkRegex.hasMatch(lower);

    // --- B. WHITELISTS (Early Exit) ---
    for (final phrase in _safeFilipinoPhrases) {
      if (_hasWord(lower, phrase) && !hasLink) {
        return {
          "isSafe": true, "score": 0.0, 
          "title": isPH ? "Ligtas / Safe" : "Likely Safe",
          "explanation": isPH ? "Mensahe mula sa pamilya o kaibigan." : "Message from family or friends."
        };
      }
    }
    for (final phrase in _safeSystemPhrases) {
      if (lower.contains(phrase) && !lower.contains('bit.ly') && !lower.contains('tinyurl')) {
        return {
          "isSafe": true, "score": 0.0, 
          "title": "System Notification",
          "explanation": isPH ? "Karaniwang notipikasyon." : "Standard system notification."
        };
      }
    }

    if (!_isReady) await init();

    // --- C. RUN AI MODEL ---
    double aiScore = 0.0;
    if (_isReady && _interpreter != null && _vocab.isNotEmpty) {
      try {
        List<int> inputIds = _preprocessForModel(text);
        var input = [inputIds];
        var output = List.generate(1, (_) => List.filled(1, 0.0));
        
        _interpreter!.run(input, output);
        aiScore = output[0][0];
        
      } catch (e) {
        print("⚠️ AI Execution Failed: $e");
        aiScore = 0.0;
      }
    }

    // --- D. EXTENDED HEURISTICS (Hybrid Scoring) ---
    double ruleBonus = 0.0;
    List<String> flags = [];

    // 1. Short links
    if (lower.contains('bit.ly') || lower.contains('tinyurl') || lower.contains('is.gd')) {
      ruleBonus += 0.5;
      flags.add(isPH ? "Nakatagong Link" : "Hidden Link");
    }

    // 2. Urgency
    List<String> urgentWords = isPH 
        ? ['urgent', 'agaran', 'bilisan', 'ngayon na', 'huli na', 'warning', 'babala', 'act now', 'expire', 'limited']
        : ['urgent', 'immediately', 'act now', 'expire', 'warning', 'limited time'];

    if (urgentWords.any((w) => _hasWord(lower, w))) {
      ruleBonus += 0.3;
      flags.add(isPH ? "Nagmamadali" : "Pressure to act fast");
    }

    // 3. Money/Prize
    List<String> moneyWords = isPH
        ? ['won', 'winner', 'nanalo', 'premyo', 'cash', 'pera', 'giveaway', 'claim', 'libreng', 'reward', 'bonus']
        : ['won', 'winner', 'lucky', 'prize', 'claim', 'giveaway', 'cash', 'reward', 'bonus'];

    if (moneyWords.any((w) => _hasWord(lower, w))) {
      ruleBonus += 0.3;
      flags.add(isPH ? "Nangangako ng Pera/Premyo" : "Promises Money/Prize");
    }

    // 4. Security/Login Threats
    List<String> threatWords = isPH
        ? ['restrict', 'suspend', 'verify', 'kumpirmahin', 'block', 'naka-hold', 'deactivated', 'bank', 'bdo', 'bpi', 'unionbank', 'security', 'otp', 'login', 'log-in', 'sign-in', 'password', 'access', 'unusual', 'detected', 'protect', 'wallet', 'e-wallet', 'gcash', 'maya', 'coins.ph', 'crypto', 'account', 'limit', 'lock', 'unlock', 'restore', 'profile', 'update', 'sync', 'notice', 'notification', 'validate']
        : ['restrict', 'suspend', 'verify', 'lock', 'compromised', 'bank', 'security', 'otp', 'login', 'password', 'access', 'unusual', 'detected', 'protect', 'wallet', 'hold', 'limit', 'restore', 'unlock', 'action', 'profile', 'update', 'sync', 'validate', 'confirm'];

    if (threatWords.any((w) => _hasWord(lower, w))) {
      if (hasLink) {
        ruleBonus += 0.5;
        flags.add(isPH ? "Pekeng Security Alert" : "Fake Security Alert");
      } else {
        ruleBonus += 0.2;
        flags.add(isPH ? "Babala sa Account" : "Security Warning");
      }
    }
    
    // --- E. FINAL VERDICT (Empathy-First Text) ---
    double finalScore = aiScore + ruleBonus;
    if (finalScore > 1.0) finalScore = 1.0;

    String reasonList = flags.join("\n• ");

    if (finalScore > 0.60) {
      // HIGH RISK
      return {
        "isSafe": false, "score": finalScore,
        // Empathy Title: "Threat Detected" (Accurate)
        "title": isPH ? "May Nakitang Banta" : "Threat Detected",
        // Empathy Explanation: "We spotted..."
        "explanation": isPH 
            ? "Huwag mag-alala. May nakita kaming masamang mensahe. Huwag mag-reply.\n\nDahilan:\n• $reasonList"
            : "Don't worry, we spotted a bad message. Do not reply.\n\nReason:\n• $reasonList"
      };
    } else if (finalScore > 0.35) {
      // SUSPICIOUS
      return {
        "isSafe": false, "score": finalScore,
        "title": isPH ? "Kahina-hinala" : "Suspicious",
        "explanation": isPH
            ? "Maging maingat. May nakita kaming kakaiba:\n• $reasonList"
            : "Be careful. We spotted something strange:\n• $reasonList"
      };
    } else {
      // SAFE
      return {
        "isSafe": true, "score": finalScore,
        "title": isPH ? "Ligtas ito" : "Looks safe",
        "explanation": isPH ? "Walang nakitang masamang pattern." : "No obvious scam patterns found."
      };
    }
  }

  void close() {
    _interpreter?.close();
  }
}