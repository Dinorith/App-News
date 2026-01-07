import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../models/news_model.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/saved_news_service.dart';
import '../utils/theme_colors.dart';

class NewsDetailScreen extends StatefulWidget {
  final News news;

  const NewsDetailScreen({super.key, required this.news});

  @override
  State<NewsDetailScreen> createState() => _NewsDetailScreenState();
}

class _NewsDetailScreenState extends State<NewsDetailScreen> {
  bool _isBookmarked = false;
  bool _isLoading = false;
  final AuthService _authService = AuthService();
  late SavedNewsService _savedNewsService;
  late ApiService _apiService;

  @override
  void initState() {
    super.initState();
    _initializeAndCheck();
  }

  Future<void> _initializeAndCheck() async {
    try {
      await _authService.init();
      _savedNewsService = SavedNewsService(authToken: _authService.token ?? '');
      _apiService = ApiService();
      _apiService.setToken(_authService.token);
      await _checkIfSaved();
    } catch (e) {
      debugPrint('Error initializing: $e');
    }
  }

  Future<void> _checkIfSaved() async {
    if (!mounted) return;
    try {
      final isSaved = await _savedNewsService.checkIfSaved(widget.news.id);
      if (mounted) {
        setState(() => _isBookmarked = isSaved);
      }
    } catch (e) {
      debugPrint('Error checking if saved: $e');
    }
  }

  Future<void> _toggleSaveNews() async {
    setState(() => _isLoading = true);
    try {
      bool isSaved = await _savedNewsService.toggleSaveNews(widget.news.id);
      if (mounted) {
        setState(() => _isBookmarked = isSaved);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isSaved ? 'Article saved' : 'Article removed'),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(milliseconds: 1500),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _shareNews() async {
    try {
      // Call API to record the share
      await _apiService.shareNews(widget.news.id);

      // Show native share dialog
      await Share.share(
        '${widget.news.title}\n\n${widget.news.excerpt}\n\nRead more in our news app!',
        subject: widget.news.title,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Article shared successfully'),
            behavior: SnackBarBehavior.floating,
            duration: Duration(milliseconds: 1500),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error sharing: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error sharing: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // Header Image Section
          SliverAppBar(
            expandedHeight: 350,
            pinned: true,
            elevation: 0,
            stretch: true,
            backgroundColor: Colors.white,
            leading: Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Center(
                child: CircleAvatar(
                  backgroundColor: Colors.white.withOpacity(0.9),
                  child: IconButton(
                    icon: const Icon(
                      Icons.arrow_back_ios_new,
                      size: 18,
                      color: Colors.black,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ),
            ),
            actions: [
              CircleAvatar(
                backgroundColor: Colors.white.withOpacity(0.9),
                child: IconButton(
                  icon: const Icon(Icons.share, color: Colors.black),
                  onPressed: _shareNews,
                ),
              ),
              const SizedBox(width: 8),
              CircleAvatar(
                backgroundColor: Colors.white.withOpacity(0.9),
                child: IconButton(
                  icon: Icon(
                    _isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                    color: _isBookmarked
                        ? const Color(0xFF0066FF)
                        : Colors.black,
                  ),
                  onPressed: _isLoading ? null : _toggleSaveNews,
                ),
              ),
              const SizedBox(width: 16),
            ],
            flexibleSpace: FlexibleSpaceBar(
              stretchModes: const [StretchMode.zoomBackground],
              background: widget.news.firstImageUrl.isNotEmpty
                  ? Image.network(
                      widget.news.firstImageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: Colors.grey.shade200,
                        child: const Icon(Icons.broken_image),
                      ),
                    )
                  : Container(color: Colors.grey.shade200),
            ),
          ),

          // Content Section
          SliverToBoxAdapter(
            child: Container(
              // Negative margin via transform can sometimes cause hit-test issues.
              // We use a decoration with a radius to create the "float" effect.
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 32, 24, 50),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Category & Date
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0066FF).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            widget.news.categoryName ?? 'News',
                            style: const TextStyle(
                              color: Color(0xFF0066FF),
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Icon(
                          Icons.access_time,
                          size: 14,
                          color: Colors.grey.shade500,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _formatDate(widget.news.publishedAt),
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Main Title
                    Text(
                      widget.news.title,
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1A1A1A),
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Author Section
                    Row(
                      children: [
                        const CircleAvatar(
                          radius: 18,
                          backgroundColor: Color(0xFF0066FF),
                          child: Icon(
                            Icons.person,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          "Editorial Team",
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          "${widget.news.viewsCount} views",
                          style: TextStyle(
                            color: Colors.grey.shade500,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 48, thickness: 1),

                    // Excerpt
                    Text(
                      widget.news.excerpt,
                      style: TextStyle(
                        fontSize: 17,
                        color: Colors.grey.shade800,
                        fontStyle: FontStyle.italic,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Content Body
                    Text(
                      widget.news.content,
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey.shade800,
                        height: 1.8,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}
