import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/tournament_service.dart';

class TournamentReadingScreen extends StatefulWidget {
  final String sentence;
  const TournamentReadingScreen({super.key, required this.sentence});

  @override
  State<TournamentReadingScreen> createState() => _TournamentReadingScreenState();
}

class _TournamentReadingScreenState extends State<TournamentReadingScreen> 
    with SingleTickerProviderStateMixin {
  
  bool _isPlaying = false;
  int _secondsElapsed = 0;
  Timer? _timer;

  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnim = Tween<double>(begin: 0, end: 1).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeIn));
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
      _secondsElapsed = 0;
    });

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) setState(() => _secondsElapsed++);
    });
  }

  void _finishReading() async {
    _timer?.cancel();
    // Fire to backend
    await TournamentService.finishGame(_secondsElapsed);
    
    if (mounted) {
      // Pop back to the lobby
      Navigator.pop(context);
    }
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
          Positioned(top: -100, right: -50, child: Container(width: 250, height: 250, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [AppTheme.neonPurple.withOpacity(0.12), Colors.transparent])))),
          
          SafeArea(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: Column(
                children: [
                  const SizedBox(height: 20),
                  const Text('PLATINUM CONTEST', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppTheme.neonCyan, letterSpacing: 2)),
                  const SizedBox(height: 40),

                  // ── Timer Display ────────────────────────────────────
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
                    decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: _isPlaying ? AppTheme.neonPink : AppTheme.divider, width: 2)),
                    child: Column(
                      children: [
                        const Text('TIME ELAPSED', style: TextStyle(fontSize: 12, color: AppTheme.textHint, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                        const SizedBox(height: 8),
                        Text(_formattedTime, style: const TextStyle(fontSize: 56, fontWeight: FontWeight.w900, color: Colors.white, fontFeatures: [FontFeature.tabularFigures()])),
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
                        decoration: BoxDecoration(color: AppTheme.surfaceLight.withOpacity(0.5), borderRadius: BorderRadius.circular(24), border: Border.all(color: AppTheme.divider)),
                        child: SingleChildScrollView(
                          child: Text(widget.sentence, style: TextStyle(fontSize: 22, height: 1.6, fontWeight: FontWeight.w600, color: _isPlaying ? Colors.white : AppTheme.textSecondary))),
                      ),
                    ),
                  ),

                  // ── Action Buttons ───────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.all(32),
                    child: SizedBox(
                      width: double.infinity, height: 64,
                      child: ElevatedButton(
                        onPressed: _isPlaying ? _finishReading : _startReading,
                        style: ElevatedButton.styleFrom(backgroundColor: _isPlaying ? AppTheme.neonCyan : AppTheme.neonPink, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(_isPlaying ? Icons.stop_rounded : Icons.mic_rounded, color: Colors.black, size: 28),
                            const SizedBox(width: 12),
                            Text(_isPlaying ? 'SUBMIT SCORE' : 'START READING', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.black, letterSpacing: 1.5)),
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
