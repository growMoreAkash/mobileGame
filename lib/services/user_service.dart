import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class UserService {
  static const String _baseUrl = 'https://mobile-game-mu.vercel.app/api';

  static Future<Map<String, String>> _authHeaders() async {
    final token = await AuthService.getToken();
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  // ── Get Leaderboard ──────────────────────────────────────────
  static Future<List<LeaderboardPlayer>> getLeaderboard() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/users/leaderboard'),
        headers: await _authHeaders(),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['leaderboard'] != null) {
          final list = data['leaderboard'] as List;
          return list.map((json) => LeaderboardPlayer.fromJson(json)).toList();
        }
      }
      return [];
    } catch (e) {
      print('Leaderboard fetch error: $e');
      return [];
    }
  }
}

class LeaderboardPlayer {
  final String id;
  final String username;
  final String avatar;
  final int wins;
  final int xp;
  final int level;
  final int rank;

  LeaderboardPlayer({
    required this.id,
    required this.username,
    required this.avatar,
    required this.wins,
    required this.xp,
    required this.level,
    required this.rank,
  });

  factory LeaderboardPlayer.fromJson(Map<String, dynamic> json) {
    return LeaderboardPlayer(
      id: json['_id'] ?? '',
      username: json['username'] ?? 'Player',
      avatar: json['avatar'] ?? '',
      wins: json['wins'] ?? 0,
      xp: json['xp'] ?? 0,
      level: json['level'] ?? 1,
      rank: json['rank'] ?? 0,
    );
  }
}
