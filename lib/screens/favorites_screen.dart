import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/news_model.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/saved_news_service.dart';
import '../utils/theme_colors.dart';
import '../widgets/news_card.dart';
import 'news_detail_screen.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({Key? key}) : super(key: key);

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  late Future<List<News>> _savedNewsFuture;
  final AuthService _authService = AuthService();
  final TextEditingController _searchController = TextEditingController();
  bool _isGridView = false;
  String _searchQuery = '';
  late SavedNewsService _savedNewsService;

  @override
  void initState() {
    super.initState();
    _savedNewsFuture = Future.value([]);
    _loadSavedNews();
  }

  Future<void> _loadSavedNews() async {
    await _authService.init();
    _savedNewsService = SavedNewsService(authToken: _authService.token ?? '');
    setState(() {
      _savedNewsFuture = _savedNewsService.getSavedNews();
    });
  }

  void _refreshAfterNavigation() {
    // Refresh when returning from detail screen
    _refreshSavedNews();
  }

  void _filterArticles(String query) {
    setState(() {
      _searchQuery = query;
    });
  }

  void _toggleViewType() {
    setState(() {
      _isGridView = !_isGridView;
    });
  }

  Future<void> _refreshSavedNews() async {
    setState(() {
      _savedNewsFuture = _savedNewsService.getSavedNews();
    });
  }

  Future<void> _removeSavedNews(int postId) async {
    try {
      await _savedNewsService.removeSavedNews(postId);
      _refreshSavedNews();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('News removed from saved')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text(
          'Saved Articles',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1F2937),
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: IconButton(
              icon: Icon(
                _isGridView ? Icons.list : Icons.grid_view,
                color: const Color(0xFF0066FF),
              ),
              onPressed: _toggleViewType,
              tooltip: _isGridView ? 'List View' : 'Grid View',
            ),
          ),
        ],
      ),
      body: FutureBuilder<List<News>>(
        future: _savedNewsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 64,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Error loading saved articles',
                    style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _refreshSavedNews,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0066FF),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                    ),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          final savedNews = snapshot.data ?? [];

          // Filter by search query
          final filteredNews = _searchQuery.isEmpty
              ? savedNews
              : savedNews.where((news) {
                  return news.title.toLowerCase().contains(
                        _searchQuery.toLowerCase(),
                      ) ||
                      news.excerpt.toLowerCase().contains(
                        _searchQuery.toLowerCase(),
                      );
                }).toList();

          return Column(
            children: [
              // Search Bar
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0066FF).withOpacity(0.08),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: _filterArticles,
                    decoration: InputDecoration(
                      hintText: 'Search saved articles...',
                      hintStyle: TextStyle(color: Colors.grey.shade400),
                      prefixIcon: const Icon(
                        Icons.search,
                        color: Color(0xFF0066FF),
                      ),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: Icon(
                                Icons.clear,
                                color: Colors.grey.shade400,
                              ),
                              onPressed: () {
                                _searchController.clear();
                                _filterArticles('');
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
              ),
              // Articles List/Grid
              Expanded(
                child: filteredNews.isEmpty
                    ? _buildEmptyState()
                    : _isGridView
                    ? _buildGridView(filteredNews)
                    : _buildListView(filteredNews),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.bookmark_outline, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            'No saved articles',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Articles you bookmark will appear here',
            style: TextStyle(fontSize: 14, color: Colors.grey[400]),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildListView(List<News> articles) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: articles.length,
      itemBuilder: (context, index) {
        final article = articles[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => NewsDetailScreen(news: article),
                ),
              ).then((_) {
                // Refresh when returning from detail screen
                _refreshAfterNavigation();
              });
            },
            child: Dismissible(
              key: Key(article.id.toString()),
              direction: DismissDirection.endToStart,
              onDismissed: (_) => _removeSavedNews(article.id),
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 20),
                decoration: BoxDecoration(
                  color: Colors.red.shade400,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.delete_outline, color: Colors.white),
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.06),
                      blurRadius: 12,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    // Image
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 100,
                        height: 100,
                        color: Colors.grey.shade200,
                        child: article.firstImageUrl.isNotEmpty
                            ? CachedNetworkImage(
                                imageUrl: article.firstImageUrl,
                                fit: BoxFit.cover,
                                memCacheHeight: 200,
                                memCacheWidth: 200,
                                progressIndicatorBuilder:
                                    (context, url, downloadProgress) {
                                      return Center(
                                        child: CircularProgressIndicator(
                                          value: downloadProgress.progress,
                                        ),
                                      );
                                    },
                                errorWidget: (context, url, error) {
                                  return const Icon(Icons.image_not_supported);
                                },
                              )
                            : const Icon(Icons.image_not_supported),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Content
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            article.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1F2937),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            article.excerpt,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${article.viewsCount} views',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildGridView(List<News> articles) {
    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.85,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: articles.length,
      itemBuilder: (context, index) {
        final article = articles[index];
        return GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => NewsDetailScreen(news: article),
              ),
            ).then((_) {
              // Refresh when returning from detail screen
              _refreshAfterNavigation();
            });
          },
          child: NewsCard(news: article),
        );
      },
    );
  }
}
