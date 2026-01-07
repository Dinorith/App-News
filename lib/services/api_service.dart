import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/news_model.dart';
import '../models/category_model.dart';

class ApiService {
  static const String baseUrl = "http://10.0.2.2:8000/api";
  String? _token;

  // Singleton instance
  static final ApiService _instance = ApiService._internal();

  factory ApiService() {
    return _instance;
  }

  ApiService._internal();

  // Set authentication token
  void setToken(String? token) {
    _token = token;
  }

  // Ensure token is loaded from SharedPreferences
  Future<void> _ensureToken() async {
    if (_token == null) {
      // Try to load from SharedPreferences directly
      try {
        final prefs = await SharedPreferences.getInstance();
        _token = prefs.getString('auth_token');
      } catch (e) {
        print('Error ensuring token: $e');
      }
    }
  }

  // Helper method to build headers with auth token
  Map<String, String> _buildHeaders({bool needsAuth = false}) {
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (needsAuth && _token != null) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  // PUBLIC ROUTES

  Future<List<Category>> fetchCategories() async {
    try {
      final url = '$baseUrl/news/categories';
      print('Fetching categories from: $url');

      final response = await http
          .get(Uri.parse(url), headers: _buildHeaders())
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw Exception("Request timeout"),
          );

      print('Categories response status: ${response.statusCode}');
      print('Categories response body: ${response.body}');

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        List<dynamic> categoriesList = [];

        if (body is Map && body.containsKey('data')) {
          categoriesList = body['data'] ?? [];
        } else if (body is List) {
          categoriesList = body;
        } else if (body is Map) {
          // If response is a map without 'data', try to use it directly
          categoriesList = [body];
        } else {
          print('Invalid response format: ${body.runtimeType}');
          throw Exception("Invalid response format");
        }

        // Filter out null items and invalid categories
        final categories = categoriesList
            .whereType<Map<String, dynamic>>()
            .map((item) {
              try {
                return Category.fromJson(item);
              } catch (e) {
                print('Error parsing category: $e');
                return null;
              }
            })
            .whereType<Category>()
            .toList();

        print('Successfully loaded ${categories.length} categories');
        return categories;
      } else if (response.statusCode == 404) {
        print('Categories endpoint not found (404)');
        throw Exception(
          "Categories endpoint not found. Check your API configuration.",
        );
      } else {
        print('Failed to load categories: ${response.statusCode}');
        throw Exception("Failed to load categories: ${response.statusCode}");
      }
    } catch (e) {
      print('Error fetching categories: $e');
      throw Exception("Error fetching categories: $e");
    }
  }

  Future<List<News>> fetchNews({int page = 1, String? authToken}) async {
    try {
      final url = Uri.parse('$baseUrl/news/posts?page=$page');
      final headers = {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

      if (authToken != null) {
        headers['Authorization'] = 'Bearer $authToken';
      }

      final response = await http
          .get(url, headers: headers)
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw Exception("Request timeout"),
          );

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        List<dynamic> newsList = [];

        if (body is Map && body.containsKey('data')) {
          newsList = body['data'] ?? [];
        } else if (body is List) {
          newsList = body;
        } else {
          throw Exception("Invalid response format");
        }

        return newsList
            .map((item) => News.fromJson(item as Map<String, dynamic>))
            .toList();
      } else {
        throw Exception("Failed to load news: ${response.statusCode}");
      }
    } catch (e) {
      throw Exception("Error fetching news: $e");
    }
  }

  Future<News> fetchNewsById(String slug) async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/news/posts/$slug'), headers: _buildHeaders())
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw Exception("Request timeout"),
          );

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        final newsData = body is Map && body.containsKey('data')
            ? body['data']
            : body;
        return News.fromJson(newsData as Map<String, dynamic>);
      } else {
        throw Exception("Failed to load news: ${response.statusCode}");
      }
    } catch (e) {
      throw Exception("Error fetching news: $e");
    }
  }

  Future<void> shareNews(int newsPostId) async {
    await _ensureToken();
    if (_token == null) {
      throw Exception("No authentication token found");
    }

    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/news/posts/$newsPostId/share'),
            headers: _buildHeaders(needsAuth: true),
          )
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw Exception("Request timeout"),
          );

      if (response.statusCode == 200) {
        print('Share count incremented');
      } else {
        throw Exception('Failed to share news: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception("Error sharing news: $e");
    }
  }

  Future<List<News>> fetchSavedNews() async {
    await _ensureToken();
    if (_token == null) {
      throw Exception("No authentication token found");
    }

    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/saved-news'),
            headers: _buildHeaders(needsAuth: true),
          )
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw Exception("Request timeout"),
          );

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        List<dynamic> newsList = [];

        if (body is Map && body.containsKey('data')) {
          newsList = body['data'] ?? [];
        } else if (body is List) {
          newsList = body;
        } else {
          throw Exception("Invalid response format");
        }

        return newsList
            .map((item) => News.fromJson(item as Map<String, dynamic>))
            .toList();
      } else if (response.statusCode == 401) {
        throw Exception("Unauthorized: Please sign in again");
      } else {
        throw Exception("Failed to load saved news: ${response.statusCode}");
      }
    } catch (e) {
      throw Exception("Error fetching saved news: $e");
    }
  }

  Future<bool> checkIfNewsSaved(int postId) async {
    await _ensureToken();
    if (_token == null) {
      return false;
    }

    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/saved-news/check/$postId'),
            headers: _buildHeaders(needsAuth: true),
          )
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw Exception("Request timeout"),
          );

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        return body['saved'] ?? body['is_saved'] ?? false;
      }
      return false;
    } catch (e) {
      print('Error checking saved news: $e');
      return false;
    }
  }

  Future<bool> toggleSaveNews(int postId) async {
    await _ensureToken();
    if (_token == null) {
      throw Exception("No authentication token found");
    }

    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/saved-news/toggle'),
            headers: _buildHeaders(needsAuth: true),
            body: jsonEncode({'news_post_id': postId}),
          )
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw Exception("Request timeout"),
          );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return true;
      } else if (response.statusCode == 401) {
        throw Exception("Unauthorized: Please sign in again");
      } else {
        print(
          'Toggle error response: ${response.statusCode} - ${response.body}',
        );
        throw Exception(
          "Failed to toggle saved news: ${response.statusCode} - ${response.body}",
        );
      }
    } catch (e) {
      throw Exception("Error toggling saved news: $e");
    }
  }

  Future<bool> saveNews(int postId) async {
    await _ensureToken();
    if (_token == null) {
      throw Exception("No authentication token found");
    }

    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/saved-news'),
            headers: _buildHeaders(needsAuth: true),
            body: jsonEncode({'news_post_id': postId}),
          )
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw Exception("Request timeout"),
          );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return true;
      } else if (response.statusCode == 401) {
        throw Exception("Unauthorized: Please sign in again");
      } else {
        print('Save error response: ${response.statusCode} - ${response.body}');
        throw Exception(
          "Failed to save news: ${response.statusCode} - ${response.body}",
        );
      }
    } catch (e) {
      throw Exception("Error saving news: $e");
    }
  }

  Future<bool> unsaveNews(int postId) async {
    await _ensureToken();
    if (_token == null) {
      throw Exception("No authentication token found");
    }

    try {
      final response = await http
          .delete(
            Uri.parse('$baseUrl/saved-news/$postId'),
            headers: _buildHeaders(needsAuth: true),
          )
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw Exception("Request timeout"),
          );

      if (response.statusCode == 200 || response.statusCode == 204) {
        return true;
      } else if (response.statusCode == 401) {
        throw Exception("Unauthorized: Please sign in again");
      } else {
        print(
          'Unsave error response: ${response.statusCode} - ${response.body}',
        );
        throw Exception(
          "Failed to unsave news: ${response.statusCode} - ${response.body}",
        );
      }
    } catch (e) {
      throw Exception("Error unsaving news: $e");
    }
  }

  Future<List<Map<String, dynamic>>> fetchNotifications() async {
    await _ensureToken();
    if (_token == null) {
      throw Exception("No authentication token found");
    }

    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/notifications'),
            headers: _buildHeaders(needsAuth: true),
          )
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw Exception("Request timeout"),
          );

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        List<dynamic> notificationsList = [];

        if (body is Map && body.containsKey('data')) {
          notificationsList = body['data'] ?? [];
        } else if (body is List) {
          notificationsList = body;
        } else {
          throw Exception("Invalid response format");
        }

        return notificationsList
            .map((item) => item as Map<String, dynamic>)
            .toList();
      } else {
        throw Exception("Failed to load notifications: ${response.statusCode}");
      }
    } catch (e) {
      throw Exception("Error fetching notifications: $e");
    }
  }

  Future<int> getUnreadNotificationCount() async {
    if (_token == null) {
      return 0;
    }

    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/notifications/unread-count'),
            headers: _buildHeaders(needsAuth: true),
          )
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw Exception("Request timeout"),
          );

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        return body['unread_count'] ?? 0;
      }
      return 0;
    } catch (e) {
      print('Error fetching unread count: $e');
      return 0;
    }
  }

  Future<bool> markNotificationAsRead(int notificationId) async {
    if (_token == null) {
      throw Exception("No authentication token found");
    }

    try {
      final response = await http
          .put(
            Uri.parse('$baseUrl/notifications/$notificationId/read'),
            headers: _buildHeaders(needsAuth: true),
          )
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw Exception("Request timeout"),
          );

      if (response.statusCode == 200) {
        return true;
      } else {
        throw Exception(
          "Failed to mark notification as read: ${response.statusCode}",
        );
      }
    } catch (e) {
      throw Exception("Error marking notification as read: $e");
    }
  }

  Future<bool> markAllNotificationsAsRead() async {
    if (_token == null) {
      throw Exception("No authentication token found");
    }

    try {
      final response = await http
          .put(
            Uri.parse('$baseUrl/notifications/mark-all-read'),
            headers: _buildHeaders(needsAuth: true),
          )
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw Exception("Request timeout"),
          );

      if (response.statusCode == 200) {
        return true;
      } else {
        throw Exception(
          "Failed to mark all notifications as read: ${response.statusCode}",
        );
      }
    } catch (e) {
      throw Exception("Error marking all notifications as read: $e");
    }
  }

  Future<bool> deleteNotification(int notificationId) async {
    if (_token == null) {
      throw Exception("No authentication token found");
    }

    try {
      final response = await http
          .delete(
            Uri.parse('$baseUrl/notifications/$notificationId'),
            headers: _buildHeaders(needsAuth: true),
          )
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw Exception("Request timeout"),
          );

      if (response.statusCode == 200 || response.statusCode == 204) {
        return true;
      } else {
        throw Exception(
          "Failed to delete notification: ${response.statusCode}",
        );
      }
    } catch (e) {
      throw Exception("Error deleting notification: $e");
    }
  }

  Future<bool> reportNews(int newsId, String reason, String description) async {
    if (_token == null) {
      throw Exception("No authentication token found");
    }

    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/news/reports'),
            headers: _buildHeaders(needsAuth: true),
            body: jsonEncode({
              'post_id': newsId,
              'reason': reason,
              'description': description,
            }),
          )
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw Exception("Request timeout"),
          );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return true;
      } else {
        throw Exception("Failed to report news: ${response.statusCode}");
      }
    } catch (e) {
      throw Exception("Error reporting news: $e");
    }
  }
}
