import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/game_service.dart';
import '../services/auth_service.dart';
import 'one_vs_one_screen.dart';

class MatchmakingScreen extends StatefulWidget {
  const MatchmakingScreen({super.key});

  @override
  State<MatchmakingScreen> createState() => _MatchmakingScreenState();
}

class _MatchmakingScreenState extends State<MatchmakingScreen> 
    with TickerProviderStateMixin {
  
  Timer? _pollingTimer;
  bool _isMatched = false;
  GameMatch? _activeMatch;
  String? _currentUserId;

  // Animations
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  // VS Animation setup
  late AnimationController _vsCtrl;
  late Animation<Offset> _leftSlide;
  late Animation<Offset> _rightSlide;

  @override
  void initState() {
    super.initState();

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1, milliseconds: 500),
    )..repeat(reverse: true);

    _pulseAnim = Tween<double>(begin: 1.0, end: 1.4).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );

    _vsCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));

    _leftSlide = Tween<Offset>(begin: const Offset(-1.5, 0), end: Offset.zero)
        .animate(CurvedAnimation(parent: _vsCtrl, curve: Curves.easeOutBack));
    
    _rightSlide = Tween<Offset>(begin: const Offset(1.5, 0), end: Offset.zero)
        .animate(CurvedAnimation(parent: _vsCtrl, curve: Curves.easeOutBack));

    _initMatchmaking();
  }

  Future<void> _initMatchmaking() async {
    final user = await AuthService.getUser();
    _currentUserId = user?['id'];

    // 1. Tell server we are looking
    final result = await GameService.findMatch();
    
    if (!mounted) return;

    if (result.status == 'error') {
      _showError('Connection failed. Returning to Arena.');
      return;
    } else if (result.status == 'matched' && result.match != null) {
      _handleMatchFound(result.match!);
    } else {
      // 2. We are in 'searching' state. Start polling every 2 seconds.
      _startPolling();
    }
  }

  void _startPolling() {
    _pollingTimer = Timer.periodic(const Duration(seconds: 2), (timer) async {
      final res = await GameService.checkMatchStatus();
      if (res.status == 'matched' && res.match != null) {
        timer.cancel(); // Stop polling
        if (mounted) {
          _handleMatchFound(res.match!);
        }
      }
    });
  }

  void _handleMatchFound(GameMatch match) {
    setState(() {
      _isMatched = true;
      _activeMatch = match;
    });

    // Start VS reveal animation
    _vsCtrl.forward();

    // After brief reveal, navigate to the game
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          PageRouteBuilder(
            pageBuilder: (_, __, ___) => OneVsOneScreen(matchData: match),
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
    await GameService.cancelMatch();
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
    _vsCtrl.dispose();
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

  // ── Searching State ──────────────────────────────────────────────────
  Widget _buildSearchingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ScaleTransition(
            scale: _pulseAnim,
            child: Container(
              width: 120, height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppTheme.primaryGradient,
                boxShadow: [
                  BoxShadow(color: AppTheme.neonPurple.withOpacity(0.5), blurRadius: 40, spreadRadius: 10),
                ],
              ),
              child: const Icon(Icons.radar_rounded, size: 60, color: Colors.white),
            ),
          ),
          const SizedBox(height: 60),
          const Text('SEARCHING FOR OPPONENT...',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.textPrimary, letterSpacing: 2)),
          const SizedBox(height: 12),
          const Text('Connecting to active players globally',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
          
          const SizedBox(height: 60),
          TextButton(
            onPressed: _cancelSearch,
            child: const Text('CANCEL', style: TextStyle(color: AppTheme.neonPink, fontSize: 16, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // ── Match Found State (VS Animation) ─────────────────────────────────
  Widget _buildFoundState() {
    if (_activeMatch == null || _currentUserId == null) return const SizedBox();

    final isP1 = _activeMatch!.player1.userId == _currentUserId;
    final myPlayer = isP1 ? _activeMatch!.player1 : _activeMatch!.player2;
    final opponent = isP1 ? _activeMatch!.player2 : _activeMatch!.player1;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('MATCH FOUND!',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppTheme.neonCyan, letterSpacing: 3)),
          const SizedBox(height: 40),
          
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // You
              SlideTransition(
                position: _leftSlide,
                child: _PlayerBox(player: myPlayer, isYou: true),
              ),

              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Text('VS', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: AppTheme.neonPink, fontStyle: FontStyle.italic)),
              ),

              // Opponent
              SlideTransition(
                position: _rightSlide,
                child: _PlayerBox(player: opponent, isYou: false),
              ),
            ],
          ),
          
          const SizedBox(height: 40),
          const CircularProgressIndicator(color: AppTheme.neonCyan),
          const SizedBox(height: 12),
          const Text('Preparing Arena...', style: TextStyle(color: AppTheme.textSecondary)),
        ],
      ),
    );
  }
}

class _PlayerBox extends StatelessWidget {
  final MatchPlayer player;
  final bool isYou;
  
  const _PlayerBox({required this.player, required this.isYou});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 90, height: 90,
          decoration: BoxDecoration(
            shape: BoxShape.rectangle,
            borderRadius: BorderRadius.circular(20),
            color: AppTheme.surfaceLight,
            border: Border.all(color: isYou ? AppTheme.neonCyan : AppTheme.neonPurple, width: 2),
            boxShadow: [
              BoxShadow(color: (isYou ? AppTheme.neonCyan : AppTheme.neonPurple).withOpacity(0.3), blurRadius: 20)
            ]
          ),
          child: player.avatar.isNotEmpty
              ? ClipRRect(borderRadius: BorderRadius.circular(18), child: Image.network(player.avatar, fit: BoxFit.cover))
              : Icon(Icons.person_rounded, size: 40, color: AppTheme.textHint),
        ),
        const SizedBox(height: 12),
        Text(isYou ? 'YOU' : player.username,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white)),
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
