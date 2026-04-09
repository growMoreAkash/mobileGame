import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/multiplayer_service.dart';
import '../services/auth_service.dart';
import 'four_player_screen.dart';

class MultiplayerMatchmakingScreen extends StatefulWidget {
  const MultiplayerMatchmakingScreen({super.key});

  @override
  State<MultiplayerMatchmakingScreen> createState() => _MultiplayerMatchmakingScreenState();
}

class _MultiplayerMatchmakingScreenState extends State<MultiplayerMatchmakingScreen> 
    with TickerProviderStateMixin {
  
  Timer? _pollingTimer;
  bool _isMatched = false;
  MultiplayerMatch? _activeMatch;
  String? _currentUserId;
  int _playersInQueue = 1;

  // Animations
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  // Reveal Animation for 4 players
  late AnimationController _revealCtrl;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1, milliseconds: 500),
    )..repeat(reverse: true);

    _pulseAnim = Tween<double>(begin: 1.0, end: 1.3).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );

    _revealCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));

    _scaleAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _revealCtrl, curve: Curves.elasticOut)
    );

    _initMatchmaking();
  }

  Future<void> _initMatchmaking() async {
    final user = await AuthService.getUser();
    _currentUserId = user?['id'];

    final result = await MultiplayerService.findMatch();
    
    if (!mounted) return;

    if (result.status == 'error') {
      _showError('Connection failed. Returning to Arena.');
      return;
    } else if (result.status == 'matched' && result.match != null) {
      _handleMatchFound(result.match!);
    } else {
      setState(() {
        _playersInQueue = result.currentCount;
      });
      _startPolling();
    }
  }

  void _startPolling() {
    _pollingTimer = Timer.periodic(const Duration(seconds: 2), (timer) async {
      final res = await MultiplayerService.checkMatchStatus();
      
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (res.status == 'matched' && res.match != null) {
        timer.cancel(); // Stop polling! We have 4 players!
        _handleMatchFound(res.match!);
      } else {
        setState(() {
          _playersInQueue = res.currentCount > 0 ? res.currentCount : 1; 
        });
      }
    });
  }

  void _handleMatchFound(MultiplayerMatch match) {
    setState(() {
      _isMatched = true;
      _activeMatch = match;
    });

    _revealCtrl.forward();

    // After brief reveal showing all 4 players, blast them into the arena
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          PageRouteBuilder(
            pageBuilder: (_, __, ___) => FourPlayerScreen(matchData: match),
            transitionsBuilder: (_, anim, __, child) => FadeTransition(
              opacity: anim, child: child,
            ),
          ),
        );
      }
    });
  }

  void _cancelSearch() async {
    _pollingTimer?.cancel();
    await MultiplayerService.cancelMatch();
    if (mounted) {
      Navigator.pop(context);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    Navigator.pop(context);
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _pulseCtrl.dispose();
    _revealCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        children: [
          Container(decoration: const BoxDecoration(gradient: AppTheme.backgroundGradient)),
          CustomPaint(painter: _GridPainter(), size: MediaQuery.of(context).size),

          if (!_isMatched) _buildSearchingState() else _buildFoundState(),
        ],
      ),
    );
  }

  Widget _buildSearchingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              ScaleTransition(
                scale: _pulseAnim,
                child: Container(
                  width: 140, height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [AppTheme.neonPurple, AppTheme.neonPink],
                    ),
                    boxShadow: [
                      BoxShadow(color: AppTheme.neonPink.withOpacity(0.5), blurRadius: 40, spreadRadius: 10),
                    ],
                  ),
                ),
              ),
              const Icon(Icons.group_add_rounded, size: 50, color: Colors.white),
            ],
          ),
          const SizedBox(height: 50),
          const Text('WAITING FOR PLAYERS...',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.textPrimary, letterSpacing: 2)),
          const SizedBox(height: 12),
          
          // Players found indicator
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.surfaceLight,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.neonCyan.withOpacity(0.5)),
            ),
            child: Text(
              '$_playersInQueue / 4 JOINED',
              style: const TextStyle(color: AppTheme.neonCyan, fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          
          const SizedBox(height: 60),
          TextButton(
            onPressed: _cancelSearch,
            child: const Text('CANCEL LOBBY', style: TextStyle(color: AppTheme.textSecondary, fontSize: 14, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildFoundState() {
    if (_activeMatch == null) return const SizedBox();

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('LOBBY FULL!',
              style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: AppTheme.neonCyan, letterSpacing: 3)),
          const SizedBox(height: 40),
          
          ScaleTransition(
            scale: _scaleAnim,
            child: Wrap(
              spacing: 20,
              runSpacing: 20,
              alignment: WrapAlignment.center,
              children: _activeMatch!.players.map((p) {
                bool isMe = p.userId == _currentUserId;
                return _PlayerBox(player: p, isYou: isMe);
              }).toList(),
            ),
          ),
          
          const SizedBox(height: 50),
          const CircularProgressIndicator(color: AppTheme.neonPink),
          const SizedBox(height: 16),
          const Text('Connecting to 4-Player Arena...', style: TextStyle(color: AppTheme.textSecondary)),
        ],
      ),
    );
  }
}

class _PlayerBox extends StatelessWidget {
  final MPPlayer player;
  final bool isYou;
  
  const _PlayerBox({required this.player, required this.isYou});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 80, height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.rectangle,
            borderRadius: BorderRadius.circular(20),
            color: AppTheme.surfaceLight,
            border: Border.all(color: isYou ? AppTheme.neonCyan : AppTheme.neonPink, width: 2),
            boxShadow: [
              BoxShadow(color: (isYou ? AppTheme.neonCyan : AppTheme.neonPink).withOpacity(0.3), blurRadius: 20)
            ]
          ),
          child: player.avatar.isNotEmpty
              ? ClipRRect(borderRadius: BorderRadius.circular(18), child: Image.network(player.avatar, fit: BoxFit.cover))
              : Icon(Icons.person_rounded, size: 40, color: AppTheme.textHint),
        ),
        const SizedBox(height: 8),
        Text(isYou ? 'YOU' : player.username,
            style: TextStyle(fontSize: 14, fontWeight: isYou ? FontWeight.w900 : FontWeight.w700, color: isYou ? AppTheme.neonCyan : Colors.white)),
      ],
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF7C3AED).withOpacity(0.04)..strokeWidth = 1.0;
    const step = 40.0;
    for (double x = 0; x < size.width; x += step) canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    for (double y = 0; y < size.height; y += step) canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
  }
  @override bool shouldRepaint(_) => false;
}
