import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart'; 
import 'news_details_page.dart';
import 'news_service.dart';
import '../utils/constants.dart';

class NewsPage extends StatefulWidget {
  final String countryCode;

  const NewsPage({super.key, required this.countryCode});

  @override
  State<NewsPage> createState() => _NewsPageState();
}

class _NewsPageState extends State<NewsPage> with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  final NewsService _newsService = NewsService();
  final ScrollController _scrollController = ScrollController();

  List<Article> _generatedArticles = [];
  List<Article> _favoriteArticles = [];
  
  bool _isInitialLoading = true;
  bool _isLoadingMore = false;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _scrollController.addListener(_onScroll);
    
    // Runs ONCE when first built. Saved by KeepAlive.
    _loadInitialData();
  }

  // 1. THIS IS THE NEW FIX FOR LANGUAGE TOGGLING
  @override
  void didUpdateWidget(NewsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // If the Dashboard passes a DIFFERENT country code (e.g. 'USA' -> 'PH'),
    // we must reload the data.
    if (oldWidget.countryCode != widget.countryCode) {
      print("🌍 Country changed detected: Reloading News...");
      _loadInitialData();
    }
  }

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _scrollController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200 &&
        !_isLoadingMore &&
        !_isInitialLoading &&
        _tabController.index == 0) {
      _loadMoreNews();
    }
  }

  Future<void> _loadInitialData() async {
    if (!mounted) return;
    setState(() => _isInitialLoading = true);
    
    try {
      final favs = await _newsService.getFavorites();
      final news = await _newsService.generateNews(widget.countryCode);
      
      if (mounted) {
        setState(() {
          _favoriteArticles = favs;
          _generatedArticles = news;
          _syncFavorites();
          _isInitialLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isInitialLoading = false);
    }
  }

  Future<void> _loadMoreNews() async {
    if (!mounted) return;
    setState(() => _isLoadingMore = true);

    try {
      List<String> existingTitles = _generatedArticles.map((a) => a.title).toList();
      final moreNews = await _newsService.generateNews(
        widget.countryCode, 
        excludedTitles: existingTitles
      );

      if (mounted) {
        setState(() {
          _generatedArticles.addAll(moreNews);
          _syncFavorites();
          _isLoadingMore = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }

  void _syncFavorites() {
    for (var article in _generatedArticles) {
      final isFav = _favoriteArticles.any((fav) => fav.title == article.title);
      article.isFavorite = isFav;
    }
  }

  Future<void> _toggleFavorite(Article article) async {
    setState(() {
      if (article.isFavorite) {
        article.isFavorite = false;
        _favoriteArticles.removeWhere((fav) => fav.title == article.title);
      } else {
        article.isFavorite = true;
        _favoriteArticles.add(article);
      }
    });
    await _newsService.saveFavorites(_favoriteArticles);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // Required for KeepAlive

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: const BackButton(color: Colors.black),
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            const Text("AI News ", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: navyBlue,
                borderRadius: BorderRadius.circular(4)
              ),
              child: Text(
                widget.countryCode.toUpperCase(), 
                style: const TextStyle(color: Colors.white, fontSize: 12)
              ),
            ),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: navyBlue,
          unselectedLabelColor: Colors.grey,
          indicatorColor: navyBlue,
          tabs: const [
            Tab(text: "Live Feed"),
            Tab(text: "Favorites"),
          ],
        ),
      ),
      body: _isInitialLoading 
        ? const Center(child: CircularProgressIndicator(color: navyBlue))
        : TabBarView(
            controller: _tabController,
            children: [
              _buildFeedList(),
              _buildFavList(),
            ],
          ),
    );
  }

  Widget _buildFeedList() {
    if (_generatedArticles.isEmpty) {
      return _buildEmptyState("Asking Gemini...", _loadInitialData);
    }

    return RefreshIndicator(
      onRefresh: _loadInitialData,
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.all(20),
        itemCount: _generatedArticles.length + (_isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == _generatedArticles.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 24.0),
              child: Center(child: CircularProgressIndicator(color: navyBlue)),
            );
          }
          final article = _generatedArticles[index];
          return _buildNewsCard(article);
        },
      ),
    );
  }

  Widget _buildFavList() {
    if (_favoriteArticles.isEmpty) {
      return _buildEmptyState("No saved articles yet.", null);
    }
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: _favoriteArticles.length,
      itemBuilder: (context, index) {
        final article = _favoriteArticles[index];
        return _buildNewsCard(article);
      },
    );
  }

  Widget _buildEmptyState(String text, VoidCallback? onRetry) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.newspaper, size: 60, color: Colors.grey),
          const SizedBox(height: 16),
          Text(text, style: const TextStyle(color: Colors.grey)),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: const Text("Retry")),
        ],
      ),
    );
  }

  Widget _buildNewsCard(Article article) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => NewsDetailsPage(article: article),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              child: Hero(
                tag: article.title, 
                child: CachedNetworkImage(
                  imageUrl: article.imageUrl,
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Shimmer.fromColors(
                    baseColor: Colors.grey[300]!,
                    highlightColor: Colors.grey[100]!,
                    child: Container(
                      height: 200,
                      width: double.infinity,
                      color: Colors.white,
                    ),
                  ),
                  errorWidget: (context, url, error) => Container(
                    height: 200,
                    color: Colors.grey.shade200,
                    child: const Center(child: Icon(Icons.broken_image, color: Colors.grey)),
                  ),
                ),
              ),
            ),
            
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          article.source, 
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 10, color: navyBlue),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(article.date, style: const TextStyle(color: Colors.grey, fontSize: 10)),
                      const Spacer(),
                      
                      GestureDetector(
                        onTap: () => _toggleFavorite(article),
                        child: Icon(
                          article.isFavorite ? Icons.bookmark : Icons.bookmark_border,
                          color: article.isFavorite ? navyBlue : Colors.grey,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    article.title,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, height: 1.2),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    article.description,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, color: Colors.black54, height: 1.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}