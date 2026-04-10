import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class GameService {
  static const String _baseUrl = 'https://mobile-game-mu.vercel.app/api';

  static Future<Map<String, String>> _authHeaders() async {
    final token = await AuthService.getToken();
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  // ── Find Match ──────────────────────────────────────────────────
  static Future<MatchResult> findMatch() async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/game/find-match'), 
        headers: await _authHeaders(),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return MatchResult.fromJson(data);
      }
      return MatchResult(status: 'error', message: 'Failed to find match');
    } catch (e) {
      print('Find Match Error: $e');
      return MatchResult(status: 'error', message: 'Connection error');
    }
  }

  // ── Check Match Status (Polling) ────────────────────────────────
  static Future<MatchResult> checkMatchStatus() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/game/match-status'),
        headers: await _authHeaders(),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return MatchResult.fromJson(data);
      }
      return MatchResult(status: 'error', message: 'Failed to check status');
    } catch (e) {
      print('Check Status Error: $e');
      return MatchResult(status: 'error', message: 'Connection error');
    }
  }

  // ── Cancel Matchmaking ──────────────────────────────────────────
  static Future<bool> cancelMatch() async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/game/cancel-match'),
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
        Uri.parse('$_baseUrl/game/exit-match'),
        headers: await _authHeaders(),
        body: jsonEncode({'matchId': matchId}),
      ).timeout(const Duration(seconds: 15));

      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
}

class MatchResult {
  final String status;
  final String message;
  final GameMatch? match;

  MatchResult({required this.status, this.message = '', this.match});

  factory MatchResult.fromJson(Map<String, dynamic> json) {
    return MatchResult(
      status: json['status'] ?? 'error',
      match: json['match'] != null ? GameMatch.fromJson(json['match']) : null,
    );
  }
}

class GameMatch {
  final String id;
  final String sentence;
  final MatchPlayer player1;
  final MatchPlayer player2;

  GameMatch({
    required this.id,
    required this.sentence,
    required this.player1,
    required this.player2,
  });

  factory GameMatch.fromJson(Map<String, dynamic> json) {
    return GameMatch(
      id: json['_id'] ?? '',
      sentence: json['sentence'] ?? '',
      player1: MatchPlayer.fromJson(json['player1'] ?? {}),
      player2: MatchPlayer.fromJson(json['player2'] ?? {}),
    );
  }
}

class MatchPlayer {
  final String userId;
  final String username;
  final String avatar;

  MatchPlayer({
    required this.userId,
    required this.username,
    required this.avatar,
  });

  factory MatchPlayer.fromJson(Map<String, dynamic> json) {
    return MatchPlayer(
      userId: json['user'] ?? '',
      username: json['username'] ?? 'Player',
      avatar: json['avatar'] ?? '',
    );
  }
}
