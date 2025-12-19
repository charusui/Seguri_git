import 'package:flutter/services.dart';

class SpamTokenizer {
  Map<String, int> _vocabMap = {};
  final int _maxLength = 20; 

  Future<void> loadVocab() async {
    try {
      final vocabString = await rootBundle.loadString('assets/tflite/vocab.txt');
      // Fix: Handle Windows (\r\n) and Unix (\n) line endings safely
      final lines = vocabString.replaceAll('\r\n', '\n').split('\n');
      
      _vocabMap = {};
      for (int i = 0; i < lines.length; i++) {
        String word = lines[i].trim();
        // Index 0 is reserved for Padding in Keras
        // Index 1 is reserved for [UNK] in Keras
        if (word.isNotEmpty) {
          _vocabMap[word] = i;
        }
      }
      print("✅ Tokenizer loaded: ${_vocabMap.length} words");
    } catch (e) {
      print("❌ Error loading vocab: $e");
    }
  }

  List<double> tokenize(String text) {
    List<double> input = List.filled(_maxLength, 0.0);
    
    // 1. Normalize: Lowercase + Remove punctuation
    // This Regex matches anything that is NOT a letter, number, or whitespace
    String cleanText = text.toLowerCase().replaceAll(RegExp(r'[^\w\s]'), ''); 
    List<String> words = cleanText.split(RegExp(r'\s+')); // Split by any whitespace

    // 2. Debug Print (See what the AI sees!)
    List<String> foundWords = [];
    
    for (int i = 0; i < _maxLength; i++) {
      if (i < words.length) {
        String word = words[i];
        if (_vocabMap.containsKey(word)) {
          input[i] = _vocabMap[word]!.toDouble();
          foundWords.add(word);
        } else {
          input[i] = 1.0; // ID 1 is [UNK] (Unknown)
          foundWords.add("[UNK]");
        }
      } else {
        input[i] = 0.0; // ID 0 is Padding
      }
    }
    
    // Check your console when scanning! 
    // If you see mostly [UNK], your vocab is broken.
    print("AI Input: $foundWords"); 
    
    return input;
  }
}