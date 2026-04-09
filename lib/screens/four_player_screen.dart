import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/multiplayer_service.dart';
import '../services/auth_service.dart';

class FourPlayerScreen extends StatefulWidget {
  final MultiplayerMatch matchData;
  const FourPlayerScreen({super.key, required this.matchData});

  @override
  State<FourPlayerScreen> createState() => _FourPlayerScreenState();
}

class _FourPlayerScreenState extends State<FourPlayerScreen> 
    with SingleTickerProviderStateMixin {
  
  // Reading state
  bool _isPlaying = false;
  bool _isFinished = false;
  String? _currentUserId;
  
  // Timer state
  int _secondsElapsed = 0;
  Timer? _timer;

  // UI Animation
  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;

  late String _sentenceToRead;

  @override
  void initState() {
    super.initState();
    _sentenceToRead = widget.matchData.sentence;
    _setupUser();
    
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnim = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _animCtrl, curve: Curves.easeIn));
    
    _animCtrl.forward();
  }

  Future<void> _setupUser() async {
    final user = await AuthService.getUser();
    setState(() {
      _currentUserId = user?['id'];
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _animCtrl.dispose();
    super.dispose();
  }

  void _startReading() {
    setState(() {
      _isPlaying = true;
      _isFinished = false;
      _secondsElapsed = 0;
    });

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _secondsElapsed++;
        });
      }
    });
  }

  void _finishReading() {
    _timer?.cancel();
    setState(() {
      _isPlaying = false;
      _isFinished = true;
    });
  }

  String get _formattedTime {
    final mins = (_secondsElapsed / 60).floor().toString().padLeft(2, '0');
    final secs = (_secondsElapsed % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        children: [
          Container(decoration: const BoxDecoration(gradient: AppTheme.backgroundGradient)),
          CustomPaint(painter: _GridPainter(), size: MediaQuery.of(context).size),
          Positioned(top: -100, right: -50, child: _GlowOrb(color: AppTheme.neonPurple, size: 250)),
          Positioned(bottom: -50, left: -100, child: _GlowOrb(color: AppTheme.neonPink, size: 250)),

          SafeArea(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: Column(
                children: [
                   const SizedBox(height: 10),

                  // ── Top Player Tracker Bar ──────────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: widget.matchData.players.map((p) => _MiniPlayerIndicator(
                        player: p,
                        isMe: p.userId == _currentUserId,
                      )).toList(),
                    ),
                  ),

                  const SizedBox(height: 30),

                  // ── Timer Display ────────────────────────────────────
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _isPlaying ? AppTheme.neonCyan : AppTheme.divider, width: 2),
                      boxShadow: _isPlaying 
                          ? [BoxShadow(color: AppTheme.neonCyan.withOpacity(0.3), blurRadius: 20)]
                          : [],
                    ),
                    child: Column(
                      children: [
                        const Text('TIME ELAPSED', 
                            style: TextStyle(fontSize: 11, color: AppTheme.textHint, fontWeight: FontWeight.bold, letterSpacing: 1)),
                        const SizedBox(height: 8),
                        Text(
                          _formattedTime,
                          style: const TextStyle(
                            fontSize: 48,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 30),

                  // ── Reading Text Block ───────────────────────────────
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceLight.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: AppTheme.divider),
                        ),
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.format_quote_rounded, color: AppTheme.neonPink.withOpacity(0.5), size: 32),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _sentenceToRead,
                                style: TextStyle(
                                  fontSize: 20,
                                  height: 1.6,
                                  fontWeight: FontWeight.w600,
                                  color: _isPlaying ? Colors.white : AppTheme.textSecondary,
                                ),
                                textAlign: TextAlign.left,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  // ── Action Buttons ───────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.all(32),
                    child: _isFinished
                        ? Column(
                            children: [
                              const Text('Waiting for other players to finish...', style: TextStyle(color: AppTheme.textSecondary, fontSize: 16)),
                              const SizedBox(height: 16),
                              SizedBox(
                                width: double.infinity,
                                height: 56,
                                child: ElevatedButton(
                                  onPressed: () async {
                                    await MultiplayerService.exitMatch(widget.matchData.id);
                                    if (context.mounted) Navigator.pop(context);
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppTheme.surface,
                                    side: const BorderSide(color: AppTheme.divider),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                  ),
                                  child: const Text('Leave Match', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                                ),
                              )
                            ],
                          )
                        : SizedBox(
                            width: double.infinity,
                            height: 64,
                            child: ElevatedButton(
                              onPressed: _isPlaying ? _finishReading : _startReading,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _isPlaying ? AppTheme.neonPink : AppTheme.neonPurple,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                elevation: 8,
                                shadowColor: _isPlaying ? AppTheme.neonPink : AppTheme.neonPurple,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(_isPlaying ? Icons.stop_rounded : Icons.mic_rounded, color: Colors.white, size: 28),
                                  const SizedBox(width: 12),
                                  Text(
                                    _isPlaying ? 'FINISH' : 'START READING',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                      letterSpacing: 1.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniPlayerIndicator extends StatelessWidget {
  final MPPlayer player;
  final bool isMe;

  const _MiniPlayerIndicator({required this.player, required this.isMe});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppTheme.surfaceLight,
            border: Border.all(color: isMe ? AppTheme.neonCyan : AppTheme.divider, width: isMe ? 2 : 1),
          ),
          child: player.avatar.isNotEmpty
              ? ClipOval(child: Image.network(player.avatar, fit: BoxFit.cover))
              : Icon(Icons.person, color: isMe ? AppTheme.neonCyan : AppTheme.textHint, size: 24),
        ),
        const SizedBox(height: 6),
        Text(
          isMe ? 'YOU' : player.username,
          style: TextStyle(
            fontSize: 10,
            fontWeight: isMe ? FontWeight.bold : FontWeight.normal,
            color: isMe ? AppTheme.neonCyan : AppTheme.textSecondary,
          ),
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        // A mini status pip to indicate if they are done reading (just visual mockup for now)
        Container(width: 6, height: 6, decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.grey))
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

class _GlowOrb extends StatelessWidget {
  final Color color;
  final double size;
  const _GlowOrb({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color.withOpacity(0.12), Colors.transparent],
        ),
      ),
    );
  }
}
