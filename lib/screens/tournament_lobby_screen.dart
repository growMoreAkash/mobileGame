import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/tournament_service.dart';
import '../services/auth_service.dart';
import 'tournament_reading_screen.dart';

class TournamentLobbyScreen extends StatefulWidget {
  const TournamentLobbyScreen({super.key});

  @override
  State<TournamentLobbyScreen> createState() => _TournamentLobbyScreenState();
}

class _TournamentLobbyScreenState extends State<TournamentLobbyScreen> {
  final TextEditingController _chatCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  
  Timer? _pollingTimer;
  List<TourneyMessage> _messages = [];
  List<TourneyParticipant> _participants = [];
  String? _myUserId;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initLobby();
  }

  Future<void> _initLobby() async {
    final user = await AuthService.getUser();
    _myUserId = user?['id'];

    final success = await TournamentService.enterLobby();
    if (success && mounted) {
      _startPolling();
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to enter tournament')));
        Navigator.pop(context);
      }
    }
  }

  void _startPolling() {
    _fetchState(); // fetch immediately
    _pollingTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      if (mounted) _fetchState();
    });
  }

  Future<void> _fetchState() async {
    final state = await TournamentService.getLobbyState();
    if (state != null && mounted) {
      setState(() {
        _messages = state.messages;
        _participants = state.participants;
        _isLoading = false;
      });
      // Optionally scroll to bottom if new message
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _sendMessage() async {
    final copy = _chatCtrl.text.trim();
    if (copy.isEmpty) return;
    _chatCtrl.clear();

    await TournamentService.sendMessage(copy);
    _fetchState(); // Immediately fetch to show my message fast
  }

  Future<void> _joinContest() async {
    final sentence = await TournamentService.joinGame();
    if (sentence != null && mounted) {
      Navigator.push(
        context,
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => TournamentReadingScreen(sentence: sentence),
          transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
        ),
      ).then((_) {
        // When coming back, let's refresh status
        _fetchState();
      });
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to initiate contest')));
      }
    }
  }

  Future<void> _leaveLobby() async {
    _pollingTimer?.cancel();
    await TournamentService.leaveLobby();
    if (mounted) Navigator.pop(context);
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _chatCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(backgroundColor: AppTheme.background, body: Center(child: CircularProgressIndicator(color: AppTheme.neonCyan)));
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        children: [
          Container(decoration: const BoxDecoration(gradient: AppTheme.backgroundGradient)),
          SafeArea(
            child: Column(
              children: [
                // ── Header ──────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppTheme.textPrimary), onPressed: _leaveLobby),
                      const Text('PLATINUM TOURNAMENT', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.neonCyan, letterSpacing: 1)),
                      const SizedBox(width: 48), // balance
                    ],
                  ),
                ),

                Expanded(
                  child: Row(
                    children: [
                      // ── Left: Chat Room ────────────────────────────────
                      Expanded(
                        flex: 3,
                        child: Container(
                          margin: const EdgeInsets.fromLTRB(16, 8, 8, 16),
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceLight.withOpacity(0.5),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppTheme.divider),
                          ),
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                width: double.infinity,
                                decoration: const BoxDecoration(
                                  color: AppTheme.surface,
                                  borderRadius: BorderRadius.vertical(top: Radius.circular(20))
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.forum_rounded, color: AppTheme.neonPink, size: 20),
                                    const SizedBox(width: 8),
                                    const Text('GLOBAL CHAT', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ),
                              Expanded(
                                child: ListView.builder(
                                  controller: _scrollCtrl,
                                  padding: const EdgeInsets.all(12),
                                  itemCount: _messages.length,
                                  itemBuilder: (ctx, i) {
                                    final msg = _messages[i];
                                    final isMe = msg.userId == _myUserId;
                                    return Align(
                                      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                                      child: Container(
                                        margin: const EdgeInsets.only(bottom: 12),
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                        decoration: BoxDecoration(
                                          color: isMe ? AppTheme.neonPurple.withOpacity(0.3) : AppTheme.surface,
                                          borderRadius: BorderRadius.circular(16),
                                          border: Border.all(color: isMe ? AppTheme.neonPurple.withOpacity(0.5) : AppTheme.divider),
                                        ),
                                        child: Column(
                                          crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                                          children: [
                                            Text(isMe ? 'You' : msg.username, style: TextStyle(fontSize: 10, color: isMe ? AppTheme.neonPurple : AppTheme.textHint, fontWeight: FontWeight.bold)),
                                            const SizedBox(height: 4),
                                            Text(msg.text, style: const TextStyle(color: Colors.white, fontSize: 13)),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              // Chat Input
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: const BoxDecoration(
                                  border: Border(top: BorderSide(color: AppTheme.divider))
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        controller: _chatCtrl,
                                        style: const TextStyle(color: Colors.white, fontSize: 14),
                                        decoration: InputDecoration(
                                          hintText: 'Type message...',
                                          hintStyle: const TextStyle(color: AppTheme.textHint),
                                          filled: true,
                                          fillColor: AppTheme.surface,
                                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                                        ),
                                        onSubmitted: (_) => _sendMessage(),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    GestureDetector(
                                      onTap: _sendMessage,
                                      child: Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: const BoxDecoration(color: AppTheme.neonCyan, shape: BoxShape.circle),
                                        child: const Icon(Icons.send_rounded, color: Colors.black, size: 20),
                                      ),
                                    )
                                  ],
                                ),
                              )
                            ],
                          ),
                        ),
                      ),
                      
                      // ── Right: Players & Actions ─────────────────────────
                      Expanded(
                        flex: 2,
                        child: Container(
                          margin: const EdgeInsets.fromLTRB(8, 8, 16, 16),
                          child: Column(
                            children: [
                              Expanded(
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: AppTheme.surfaceLight.withOpacity(0.5),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: AppTheme.divider),
                                  ),
                                  child: Column(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(12),
                                        width: double.infinity,
                                        decoration: const BoxDecoration(
                                          color: AppTheme.surface,
                                          borderRadius: BorderRadius.vertical(top: Radius.circular(20))
                                        ),
                                        child: Row(
                                          children: [
                                            const Icon(Icons.group_rounded, color: AppTheme.neonCyan, size: 20),
                                            const SizedBox(width: 8),
                                            Text('PLAYERS (${_participants.length})', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                                          ],
                                        ),
                                      ),
                                      Expanded(
                                        child: ListView.builder(
                                          padding: const EdgeInsets.all(12),
                                          itemCount: _participants.length,
                                          itemBuilder: (ctx, i) {
                                            final p = _participants[i];
                                            bool isReading = p.status == 'reading';
                                            bool isFinished = p.status == 'finished';
                                            return Padding(
                                              padding: const EdgeInsets.only(bottom: 12),
                                              child: Row(
                                                children: [
                                                  Container(
                                                    width: 32, height: 32,
                                                    decoration: BoxDecoration(
                                                      shape: BoxShape.circle, color: AppTheme.surface,
                                                      border: Border.all(color: isReading ? AppTheme.neonPink : (isFinished ? AppTheme.neonCyan : AppTheme.divider))
                                                    ),
                                                    child: const Icon(Icons.person, color: Colors.white, size: 16),
                                                  ),
                                                  const SizedBox(width: 10),
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment: CrossAxisAlignment.start,
                                                      children: [
                                                        Text(p.userId == _myUserId ? 'YOU' : p.username, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                                                        Text(isFinished ? 'Finished (${p.timeTaken}s)' : (isReading ? 'Reading Game' : 'In Lobby'), 
                                                          style: TextStyle(fontSize: 10, color: isFinished ? AppTheme.neonCyan : (isReading ? AppTheme.neonPink : AppTheme.textHint))),
                                                      ],
                                                    ),
                                                  )
                                                ],
                                              ),
                                            );
                                          },
                                        ),
                                      )
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              SizedBox(
                                width: double.infinity,
                                height: 60,
                                child: ElevatedButton(
                                  onPressed: _joinContest,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppTheme.neonPink,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                    elevation: 8, shadowColor: AppTheme.neonPink.withOpacity(0.5)
                                  ),
                                  child: const Text('JOIN CONTEST', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
                                ),
                              )
                            ],
                          ),
                        ),
                      )
                    ],
                  ),
                )
              ],
            ),
          )
        ],
      )
    );
  }
}
