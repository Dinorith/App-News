class News {
  final int id;
  final String title;
  final String slug;
  final String content;
  final String excerpt;
  final int categoryId;
  final String? categoryName;
  final int authorId;
  final List<dynamic> images;
  final String status;
  final DateTime publishedAt;
  final int viewsCount;
  final int sharesCount;

  News({
    required this.id,
    required this.title,
    required this.slug,
    required this.content,
    required this.excerpt,
    required this.categoryId,
    this.categoryName,
    required this.authorId,
    required this.images,
    required this.status,
    required this.publishedAt,
    required this.viewsCount,
    required this.sharesCount,
  });

  // Helper method to get the first image URL
  String get firstImageUrl {
    if (images.isEmpty) return '';

    final firstImage = images.first;
    String imagePath = '';

    // If it's a string, use it directly
    if (firstImage is String) {
      imagePath = firstImage;
    }
    // If it's a map/object, try to extract the URL
    else if (firstImage is Map<String, dynamic>) {
      imagePath =
          firstImage['image'] ??
          firstImage['url'] ??
          firstImage['image_url'] ??
          firstImage['path'] ??
          firstImage['thumbnail'] ??
          firstImage['img'] ??
          firstImage['link'] ??
          firstImage['src'] ??
          '';
    }

    if (imagePath.isEmpty) {
      print('News ID $id: No image path found');
      return '';
    }

    // If it's already a full URL, return it
    if (imagePath.startsWith('http://') || imagePath.startsWith('https://')) {
      print('News ID $id: Full URL found: $imagePath');
      return imagePath;
    }

    // If it's a relative path, construct the full URL
    String fullUrl = '';
    if (imagePath.startsWith('/')) {
      fullUrl = 'http://10.0.2.2:8000$imagePath';
    } else {
      fullUrl = 'http://10.0.2.2:8000/$imagePath';
    }

    print('News ID $id: Constructed URL: $fullUrl');
    return fullUrl;
  }

  factory News.fromJson(Map<String, dynamic> json) {
    // Extract category name from various possible formats
    String categoryName = 'News';
    final category = json['category'];

    if (category != null) {
      if (category is String) {
        categoryName = category;
      } else if (category is Map<String, dynamic>) {
        categoryName = category['name'] ?? category['title'] ?? 'News';
      }
    } else if (json['category_name'] != null) {
      categoryName = json['category_name'];
    }

    return News(
      id: json['id'],
      title: json['title'],
      slug: json['slug'],
      content: json['content'],
      excerpt: json['excerpt'],
      categoryId: json['category_id'],
      categoryName: categoryName,
      authorId: json['author_id'],
      images: json['images'] ?? [],
      status: json['status'],
      publishedAt: DateTime.parse(json['published_at']),
      viewsCount: json['views_count'] ?? 0,
      sharesCount: json['shares_count'] ?? 0,
    );
  }
}
