import 'package:http/http.dart' as http;
import 'dart:convert';
import '../utils/constants.dart';
import '../models/news_model.dart';

class SavedNewsService {
  final String authToken;

  SavedNewsService({required this.authToken});

  // Get all saved news with pagination
  Future<List<News>> getSavedNews({int page = 1}) async {
    try {
      final response = await http
          .get(
            Uri.parse('${ApiConstants.baseUrl}/saved-news?page=$page'),
            headers: {
              'Authorization': 'Bearer $authToken',
              'Content-Type': 'application/json',
            },
          )
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw Exception("Request timeout"),
          );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        List<dynamic> savedNewsData = data['data'] ?? [];

        return savedNewsData
            .map((item) => News.fromJson(item as Map<String, dynamic>))
            .toList();
      } else {
        throw Exception('Failed to load saved news: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching saved news: $e');
    }
  }

  // Save a news post
  Future<bool> saveNews(int newsPostId) async {
    try {
      final response = await http
          .post(
            Uri.parse('${ApiConstants.baseUrl}/saved-news'),
            headers: {
              'Authorization': 'Bearer $authToken',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'news_post_id': newsPostId}),
          )
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw Exception("Request timeout"),
          );

      if (response.statusCode == 201 || response.statusCode == 200) {
        return true;
      } else {
        throw Exception('Failed to save news: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error saving news: $e');
    }
  }

  // Toggle save/unsave
  Future<bool> toggleSaveNews(int newsPostId) async {
    try {
      final response = await http
          .post(
            Uri.parse('${ApiConstants.baseUrl}/saved-news/toggle'),
            headers: {
              'Authorization': 'Bearer $authToken',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'news_post_id': newsPostId}),
          )
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw Exception("Request timeout"),
          );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['is_saved'] ?? false;
      } else {
        throw Exception('Failed to toggle save: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error toggling save: $e');
    }
  }

  // Check if news is saved
  Future<bool> checkIfSaved(int postId) async {
    try {
      final response = await http
          .get(
            Uri.parse('${ApiConstants.baseUrl}/saved-news/check/$postId'),
            headers: {
              'Authorization': 'Bearer $authToken',
              'Content-Type': 'application/json',
            },
          )
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw Exception("Request timeout"),
          );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['is_saved'] ?? false;
      } else {
        throw Exception('Failed to check save status: ${response.statusCode}');
      }
    } catch (e) {
      return false;
    }
  }

  // Remove saved news
  Future<void> removeSavedNews(int postId) async {
    try {
      final response = await http
          .delete(
            Uri.parse('${ApiConstants.baseUrl}/saved-news/$postId'),
            headers: {
              'Authorization': 'Bearer $authToken',
              'Content-Type': 'application/json',
            },
          )
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw Exception("Request timeout"),
          );

      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception('Failed to remove saved news: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error removing saved news: $e');
    }
  }
}
