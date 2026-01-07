import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';

class AuthService {
  final String baseUrl = "http://10.0.2.2:8000/api";
  String? _token;
  Map<String, dynamic>? _userData;

  // Singleton instance
  static final AuthService _instance = AuthService._internal();

  factory AuthService() {
    return _instance;
  }

  AuthService._internal();

  String? get token => _token;
  bool get isLoggedIn => _token != null;
  Map<String, dynamic>? get userData => _userData;

  // Ensure token is loaded from SharedPreferences
  Future<void> ensureInitialized() async {
    if (_token == null) {
      await init();
    }
  }

  // Initialize by loading saved token
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('auth_token');
    final userJson = prefs.getString('user_data');
    if (userJson != null) {
      _userData = jsonDecode(userJson);
    }
    // Set token to ApiService if available
    if (_token != null) {
      ApiService().setToken(_token);
    }
  }

  Future<bool> signUp({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/sign-up'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'name': name,
              'email': email,
              'password': password,
              'password_confirmation': passwordConfirmation,
            }),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 201 || response.statusCode == 200) {
        if (response.body.trim().startsWith('{')) {
          final data = jsonDecode(response.body);
          if (data.containsKey('token') || data.containsKey('access_token')) {
            _token = data['token'] ?? data['access_token'];
            // Extract and save user data
            if (data.containsKey('user')) {
              _userData = data['user'];
            }
            // Save to SharedPreferences
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString('auth_token', _token!);
            if (_userData != null) {
              await prefs.setString('user_data', jsonEncode(_userData));
            }
            // Set token to ApiService
            ApiService().setToken(_token);
            return true;
          } else if (data.containsKey('error') || data.containsKey('message')) {
            throw Exception(
              data['error'] ?? data['message'] ?? 'Sign up failed',
            );
          } else {
            throw Exception('Sign up failed: Unexpected response content.');
          }
        } else {
          throw Exception('Server error: Unexpected response format.');
        }
      } else {
        if (response.body.trim().startsWith('{')) {
          final error = jsonDecode(response.body);
          throw Exception(
            error['error'] ?? error['message'] ?? 'Sign up failed',
          );
        } else {
          throw Exception('Server error: Unexpected response format.');
        }
      }
    } catch (e) {
      throw Exception('Sign up error: $e');
    }
  }

  Future<bool> signIn({required String email, required String password}) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/sign-in'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'email': email, 'password': password}),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        if (response.body.trim().startsWith('{')) {
          final data = jsonDecode(response.body);
          if (data.containsKey('token') || data.containsKey('access_token')) {
            _token = data['token'] ?? data['access_token'];
            // Extract and save user data
            if (data.containsKey('user')) {
              _userData = data['user'];
            }
            // Save to SharedPreferences
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString('auth_token', _token!);
            if (_userData != null) {
              await prefs.setString('user_data', jsonEncode(_userData));
            }
            // Set token to ApiService
            ApiService().setToken(_token);
            return true;
          } else if (data.containsKey('error') || data.containsKey('message')) {
            throw Exception(
              data['error'] ?? data['message'] ?? 'Invalid credentials',
            );
          } else {
            throw Exception('Sign in failed: Unexpected response content.');
          }
        } else {
          throw Exception('Server error: Unexpected response format.');
        }
      } else {
        if (response.body.trim().startsWith('{')) {
          final error = jsonDecode(response.body);
          throw Exception(
            error['error'] ?? error['message'] ?? 'Invalid credentials',
          );
        } else {
          throw Exception('Server error: Unexpected response format.');
        }
      }
    } catch (e) {
      throw Exception('Sign in error: $e');
    }
  }

  Future<void> logout() async {
    _token = null;
    _userData = null;
    ApiService().setToken(null);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('user_data');
  }

  Future<Map<String, dynamic>> fetchUserProfile() async {
    // First try to return cached user data
    if (_userData != null) {
      return _userData!;
    }

    // If no cached data, try to load from SharedPreferences
    try {
      final prefs = await SharedPreferences.getInstance();
      final userJson = prefs.getString('user_data');
      if (userJson != null) {
        _userData = jsonDecode(userJson);
        return _userData!;
      }
    } catch (e) {
      print('Error loading user data from cache: $e');
    }

    // If still no data, throw error
    throw Exception('No user profile data available. Please sign in again.');
  }

  Future<void> updateUserProfile({required String name}) async {
    if (_token == null) {
      throw Exception('No authentication token. Please sign in again.');
    }

    try {
      final response = await http
          .put(
            Uri.parse('$baseUrl/user/profile'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $_token',
            },
            body: jsonEncode({'name': name}),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data.containsKey('user')) {
          _userData = data['user'];
          // Save updated user data to SharedPreferences
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('user_data', jsonEncode(_userData));
        }
      } else {
        final error = jsonDecode(response.body);
        throw Exception(
          error['error'] ?? error['message'] ?? 'Failed to update profile',
        );
      }
    } catch (e) {
      throw Exception('Error updating profile: $e');
    }
  }
}
