import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthService {
  // ── Change this to your Express.js server URL ──────────────
  static const String _baseUrl = 'https://mobile-game-mu.vercel.app/api/auth';
  // Use 10.0.2.2 for Android emulator (maps to localhost)
  // Use your machine's IP (e.g. http://192.168.x.x:5000) for real device

  static const _storage = FlutterSecureStorage();
  static const _tokenKey = 'auth_token';
  static const _userKey  = 'user_data';

  // ── SIGN UP ────────────────────────────────────────────────
  static Future<AuthResult> signUp({
    required String username,
    required String email,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': username,
          'email': email,
          'password': password,
        }),
      ).timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);

      if (response.statusCode == 201 || response.statusCode == 200) {
        // Save token & user to secure storage
        await _storage.write(key: _tokenKey, value: data['token']);
        await _storage.write(key: _userKey, value: jsonEncode(data['user']));
        return AuthResult.success(data['message'] ?? 'Account created!');
      } else {
        return AuthResult.failure(data['message'] ?? 'Sign up failed.');
      }
    } on Exception catch (e) {
      return AuthResult.failure('Connection error. Please try again.');
    }
  }

  // ── LOGIN ──────────────────────────────────────────────────
  static Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'password': password,
        }),
      ).timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        await _storage.write(key: _tokenKey, value: data['token']);
        await _storage.write(key: _userKey, value: jsonEncode(data['user']));
        return AuthResult.success(data['message'] ?? 'Welcome back!');
      } else {
        return AuthResult.failure(data['message'] ?? 'Invalid credentials.');
      }
    } on Exception catch (e) {
      return AuthResult.failure('Connection error. Please try again.');
    }
  }

  // ── LOGOUT ─────────────────────────────────────────────────
  static Future<void> logout() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _userKey);
  }

  // ── HELPERS ────────────────────────────────────────────────
  static Future<String?> getToken() async {
    return await _storage.read(key: _tokenKey);
  }

  static Future<bool> isLoggedIn() async {
    final token = await _storage.read(key: _tokenKey);
    return token != null && token.isNotEmpty;
  }

  static Future<Map<String, dynamic>?> getUser() async {
    final userJson = await _storage.read(key: _userKey);
    if (userJson == null) return null;
    return jsonDecode(userJson) as Map<String, dynamic>;
  }
}

// ── Result wrapper ─────────────────────────────────────────────
class AuthResult {
  final bool success;
  final String message;

  AuthResult._({required this.success, required this.message});

  factory AuthResult.success(String message) =>
      AuthResult._(success: true, message: message);

  factory AuthResult.failure(String message) =>
      AuthResult._(success: false, message: message);
}
