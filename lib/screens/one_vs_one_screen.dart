import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/game_service.dart';

class OneVsOneScreen extends StatefulWidget {
  final GameMatch matchData;
  const OneVsOneScreen({super.key, required this.matchData});

  @override
  State<OneVsOneScreen> createState() => _OneVsOneScreenState();
}

class _OneVsOneScreenState extends State<OneVsOneScreen> 
    with SingleTickerProviderStateMixin {
  
  // Reading state
  bool _isPlaying = false;
  bool _isFinished = false;
  
  // Timer state
  int _secondsElapsed = 0;
  Timer? _timer;

  // UI Animation
  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;

  // Use dynamic sentence
  late String _sentenceToRead;

  @override
  void initState() {
    super.initState();
    _sentenceToRead = widget.matchData.sentence;
    
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnim = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _animCtrl, curve: Curves.easeIn));
    
    _animCtrl.forward();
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

    // In the future, this is where we'd submit audio to backend 
    // and route to the results screen.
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
          Positioned(top: -100, right: -50, child: _GlowOrb(color: AppTheme.neonCyan, size: 250)),
          Positioned(bottom: -50, left: -100, child: _GlowOrb(color: AppTheme.neonPink, size: 250)),

          SafeArea(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: Column(
                children: [
                  // ── App Bar ──────────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () async {
                            await GameService.exitMatch(widget.matchData.id);
                            if (context.mounted) Navigator.pop(context);
                          },
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceLight,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppTheme.divider),
                            ),
                            child: const Icon(Icons.close_rounded,
                                size: 18, color: AppTheme.textPrimary),
                          ),
                        ),
                        const Expanded(
                          child: Center(
                            child: Text('1 VS 1 BATTLE',
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.neonCyan,
                                    letterSpacing: 1.5)),
                          ),
                        ),
                        const SizedBox(width: 38), // Balance alignment
                      ],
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

                  const SizedBox(height: 40),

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
                                  fontSize: 22,
                                  height: 1.6,
                                  fontWeight: FontWeight.w600,
                                  color: _isPlaying ? Colors.white : AppTheme.textSecondary,
                                ),
                                textAlign: TextAlign.left,
                              ),
                              const SizedBox(height: 16),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Icon(Icons.format_quote_rounded, color: AppTheme.neonPink.withOpacity(0.5), size: 32),
                                ],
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
                              const Text('Evaluating results...', style: TextStyle(color: AppTheme.textSecondary, fontSize: 16)),
                              const SizedBox(height: 16),
                              SizedBox(
                                width: double.infinity,
                                height: 56,
                                child: ElevatedButton(
                                  onPressed: () async {
                                    await GameService.exitMatch(widget.matchData.id);
                                    if (context.mounted) Navigator.pop(context);
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppTheme.surface,
                                    side: const BorderSide(color: AppTheme.divider),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                  ),
                                  child: const Text('Back to Arena', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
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
                                backgroundColor: _isPlaying ? AppTheme.neonPink : AppTheme.neonCyan,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                elevation: 8,
                                shadowColor: _isPlaying ? AppTheme.neonPink : AppTheme.neonCyan,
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

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF7C3AED).withOpacity(0.04)
      ..strokeWidth = 1.0;
    const step = 40.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

class _GlowOrb extends StatelessWidget {
  final Color color;
  final double size;
  const _GlowOrb({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color.withOpacity(0.12), Colors.transparent],
        ),
      ),
    );
  }
}
