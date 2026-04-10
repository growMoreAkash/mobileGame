import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class MultiplayerService {
  static const String _baseUrl = 'https://mobile-game-mu.vercel.app/api';

  static Future<Map<String, String>> _authHeaders() async {
    final token = await AuthService.getToken();
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  // ── Find Multiplayer Match ──────────────────────────────────────────
  static Future<MultiplayerMatchResult> findMatch() async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/multiplayer/find-match'),
        headers: await _authHeaders(),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return MultiplayerMatchResult.fromJson(data);
      }
      return MultiplayerMatchResult(status: 'error', message: 'Failed to seek multiplayer match');
    } catch (e) {
      print('Find MP Match Error: $e');
      return MultiplayerMatchResult(status: 'error', message: 'Connection error');
    }
  }

  // ── Check Status ──────────────────────────────────────────────────
  static Future<MultiplayerMatchResult> checkMatchStatus() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/multiplayer/match-status'),
        headers: await _authHeaders(),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return MultiplayerMatchResult.fromJson(data);
      }
      return MultiplayerMatchResult(status: 'error', message: 'Failed to check status');
    } catch (e) {
      print('Check MP Status Error: $e');
      return MultiplayerMatchResult(status: 'error', message: 'Connection error');
    }
  }

  // ── Cancel ────────────────────────────────────────────────────────
  static Future<bool> cancelMatch() async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/multiplayer/cancel-match'),
        headers: await _authHeaders(),
      ).timeout(const Duration(seconds: 15));

      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // ── Exit ──────────────────────────────────────────────────────────
  static Future<bool> exitMatch(String matchId) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/multiplayer/exit-match'),
        headers: await _authHeaders(),
        body: jsonEncode({'matchId': matchId}),
      ).timeout(const Duration(seconds: 15));

      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
}

class MultiplayerMatchResult {
  final String status;
  final String message;
  final int currentCount;
  final MultiplayerMatch? match;

  MultiplayerMatchResult({
    required this.status, 
    this.message = '', 
    this.currentCount = 0,
    this.match
  });

  factory MultiplayerMatchResult.fromJson(Map<String, dynamic> json) {
    return MultiplayerMatchResult(
      status: json['status'] ?? 'error',
      currentCount: json['currentCount'] ?? 0,
      match: json['match'] != null ? MultiplayerMatch.fromJson(json['match']) : null,
    );
  }
}

class MultiplayerMatch {
  final String id;
  final String sentence;
  final List<MPPlayer> players;

  MultiplayerMatch({
    required this.id,
    required this.sentence,
    required this.players,
  });

  factory MultiplayerMatch.fromJson(Map<String, dynamic> json) {
    var list = json['players'] as List? ?? [];
    List<MPPlayer> playersList = list.map((i) => MPPlayer.fromJson(i)).toList();

    return MultiplayerMatch(
      id: json['_id'] ?? '',
      sentence: json['sentence'] ?? '',
      players: playersList,
    );
  }
}

class MPPlayer {
  final String userId;
  final String username;
  final String avatar;

  MPPlayer({
    required this.userId,
    required this.username,
    required this.avatar,
  });

  factory MPPlayer.fromJson(Map<String, dynamic> json) {
    return MPPlayer(
      userId: json['user'] ?? '',
      username: json['username'] ?? 'Player',
      avatar: json['avatar'] ?? '',
    );
  }
}
