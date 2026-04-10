import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class TournamentService {
  static const String _baseUrl = 'https://mobile-game-mu.vercel.app/api';

  static Future<Map<String, String>> _authHeaders() async {
    final token = await AuthService.getToken();
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  static Future<bool> enterLobby() async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/tournament/enter-lobby'),
        headers: await _authHeaders(),
      ).timeout(const Duration(seconds: 15));
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  static Future<TournamentState?> getLobbyState() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/tournament/state'),
        headers: await _authHeaders(),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return TournamentState.fromJson(jsonDecode(response.body));
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  static Future<bool> sendMessage(String text) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/tournament/chat'),
        headers: await _authHeaders(),
        body: jsonEncode({'text': text}),
      ).timeout(const Duration(seconds: 10));
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  static Future<String?> joinGame() async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/tournament/join-game'),
        headers: await _authHeaders(),
      ).timeout(const Duration(seconds: 15));
      
      if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          return data['sentence'];
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  static Future<bool> finishGame(int timeTaken) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/tournament/finish-game'),
        headers: await _authHeaders(),
        body: jsonEncode({'timeTaken': timeTaken}),
      ).timeout(const Duration(seconds: 15));
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> leaveLobby() async {
      try {
      final response = await http.post(
        Uri.parse('$_baseUrl/tournament/leave'),
        headers: await _authHeaders(),
      ).timeout(const Duration(seconds: 15));
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
}

// ── Models ──────────────────────────────────────────────────────────

class TournamentState {
  final List<TourneyMessage> messages;
  final List<TourneyParticipant> participants;

  TournamentState({required this.messages, required this.participants});

  factory TournamentState.fromJson(Map<String, dynamic> json) {
    var mList = json['messages'] as List? ?? [];
    var pList = json['participants'] as List? ?? [];
    return TournamentState(
      messages: mList.map((i) => TourneyMessage.fromJson(i)).toList(),
      participants: pList.map((i) => TourneyParticipant.fromJson(i)).toList(),
    );
  }
}

class TourneyMessage {
  final String id;
  final String userId;
  final String username;
  final String text;

  TourneyMessage({required this.id, required this.userId, required this.username, required this.text});

  factory TourneyMessage.fromJson(Map<String, dynamic> json) {
    return TourneyMessage(
      id: json['_id'] ?? '',
      userId: json['user'] ?? '',
      username: json['username'] ?? 'User',
      text: json['text'] ?? '',
    );
  }
}

class TourneyParticipant {
  final String userId;
  final String username;
  final String avatar;
  final String status;
  final int timeTaken;

  TourneyParticipant({
    required this.userId, required this.username, 
    required this.avatar, required this.status, required this.timeTaken
  });

  factory TourneyParticipant.fromJson(Map<String, dynamic> json) {
    return TourneyParticipant(
      userId: json['user'] ?? '',
      username: json['username'] ?? 'Player',
      avatar: json['avatar'] ?? '',
      status: json['status'] ?? 'in_lobby',
      timeTaken: json['timeTaken'] ?? 0,
    );
  }
}
