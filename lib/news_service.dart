import 'dart:convert';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'secrets.dart';

class Article {
  final String title;
  final String description;
  final String source;
  final String articleUrl;
  final String date;
  final String imageUrl;
  bool isFavorite;

  Article({
    required this.title,
    required this.description,
    required this.source,
    required this.articleUrl,
    required this.date,
    required this.imageUrl,
    this.isFavorite = false,
  });

  Map<String, dynamic> toJson() => {
    'title': title,
    'description': description,
    'source': source,
    'articleUrl': articleUrl,
    'date': date,
    'imageUrl': imageUrl,
    'isFavorite': isFavorite,
  };

  factory Article.fromJson(Map<String, dynamic> json) => Article(
    title: json['title'],
    description: json['description'],
    source: json['source'],
    articleUrl: json['articleUrl'] ?? '',
    date: json['date'],
    imageUrl: json['imageUrl'],
    isFavorite: json['isFavorite'] ?? false,
  );
}

class NewsService {
  // ⚠️ YOUR GEMINI API KEY ONLY
  static const String _apiKey = googleGeminiApiKeyNews; 

  Future<List<Article>> getFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final String? savedString = prefs.getString('favorite_articles');
    if (savedString == null) return [];
    final List<dynamic> jsonList = jsonDecode(savedString);
    return jsonList.map((e) => Article.fromJson(e)).toList();
  }

  Future<void> saveFavorites(List<Article> articles) async {
    final prefs = await SharedPreferences.getInstance();
    final String encoded = jsonEncode(articles.map((e) => e.toJson()).toList());
    await prefs.setString('favorite_articles', encoded);
  }

  // UPDATED: Now accepts a list of titles to exclude
  Future<List<Article>> generateNews(String countryCode, {List<String> excludedTitles = const []}) async {
    // Note: 'gemini-2.5-flash-lite' is used for efficiency.
    final model = GenerativeModel(model: 'gemini-2.5-flash-lite', apiKey: _apiKey);

    // --- NEW LOGIC: CONDITIONAL LANGUAGE INSTRUCTION ---
    String languageInstruction = '';
    if (countryCode == 'PH') {
      // Use Tagalog (Filipino) for the Philippines context
      languageInstruction = 'Write the title and description in Tagalog (Filipino).';
    } else {
      // Default to English for all other countries
      languageInstruction = 'Write the title and description in English.';
    }
    // --- END NEW LOGIC ---

    // We join the previous titles to tell Gemini what to skip
    String exclusions = excludedTitles.isNotEmpty 
        ? "Do NOT include these topics: ${excludedTitles.join(', ')}." 
        : "";

    final prompt = '''
      List 5 REAL, recent breaking news headlines about SMS Scams, Cybersecurity, Hacking, or Tech Scams in "$countryCode".
      
      $languageInstruction  <--- INJECTED LANGUAGE
      
      $exclusions
      
      Strictly return this JSON format:
      [
        {
          "title": "The exact headline of the real news event",
          "description": "A 2-sentence summary.",
          "source": "The specific newspaper name (e.g. Inquirer, BBC)",
          "image_prompt": "A cinematic, symbolic illustration of the news topic. Focus on objects, technology, silhouettes, or environments. Do NOT depict specific real-life celebrities, politicians, or recognizable faces. Keep it abstract and atmospheric."
        }
      ]
      Return ONLY raw JSON.
    ''';

    try {
      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);
      String? responseText = response.text;

      if (responseText == null) return [];

      responseText = responseText.replaceAll('```json', '').replaceAll('```', '').trim();
      final List<dynamic> data = jsonDecode(responseText);

      return data.map((item) {
        // 1. Image Generation (Flux Model) - Lower res for speed
        final encodedPrompt = Uri.encodeComponent(item['image_prompt']);
        final seed = item['title'].hashCode; 
        final imageUrl = 'https://image.pollinations.ai/prompt/$encodedPrompt?width=400&height=300&nologo=true&seed=$seed&model=flux';

        // 2. The "I'm Feeling Lucky" Link
        final query = Uri.encodeComponent("${item['title']} ${item['source']}");
        final luckyLink = 'https://www.google.com/search?q=$query&btnI=1';

        return Article(
          title: item['title'],
          description: item['description'],
          source: item['source'],
          articleUrl: luckyLink,
          date: 'Today', 
          imageUrl: imageUrl, 
        );
      }).toList();

    } catch (e) {
      print("Gemini Error: $e");
      return [];
    }
  }
}