class Category {
  final int id;
  final String name;
  final String icon;
  final String imageUrl;
  final String slug;
  final bool isActive;
  final String? description;
  final int? publishedPostsCount;

  Category({
    required this.id,
    required this.name,
    required this.icon,
    required this.imageUrl,
    required this.slug,
    required this.isActive,
    this.description,
    this.publishedPostsCount,
  });

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: json['id'] ?? 0,
      name: json['name'] ?? 'Unknown',
      icon: json['icon'] ?? json['image'] ?? '',
      imageUrl: json['image_url'] ?? json['icon'] ?? '',
      slug: json['slug'] ?? json['url'] ?? '',
      isActive: json['is_active'] ?? true,
      description: json['description'],
      publishedPostsCount: json['published_posts_count'],
    );
  }
}
