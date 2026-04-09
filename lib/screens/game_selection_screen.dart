import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart'; // explicitly import foundation for kIsWeb
import '../theme/app_theme.dart';
import '../services/user_service.dart';
import 'package:permission_handler/permission_handler.dart';
import 'matchmaking_screen.dart';
import 'multiplayer_matchmaking.dart';
import 'tournament_lobby_screen.dart';

class GameSelectionScreen extends StatefulWidget {
  const GameSelectionScreen({super.key});

  @override
  State<GameSelectionScreen> createState() => _GameSelectionScreenState();
}

class _GameSelectionScreenState extends State<GameSelectionScreen>
    with SingleTickerProviderStateMixin {
  List<LeaderboardPlayer> _leaderboard = [];
  bool _isLoadingLeaderboard = true;

  late AnimationController _animController;
  late Animation<double> _fadeIn;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));
    _fadeIn = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();

    _fetchLeaderboard();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _fetchLeaderboard() async {
    setState(() => _isLoadingLeaderboard = true);
    final data = await UserService.getLeaderboard();
    if (mounted) {
      setState(() {
        _leaderboard = data;
        _isLoadingLeaderboard = false;
      });
    }
  }

  void _onGameSelected(String mode) {
    if (mode == '1v1 Play' || mode == '1-4 Play' || mode == 'Tournament') {
      _showDisclaimerPopup(mode);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$mode Selected - Coming Soon!'),
        backgroundColor: AppTheme.neonPurple,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showDisclaimerPopup(String activeMode) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext ctx) {
        return AlertDialog(
          backgroundColor: AppTheme.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            'Disclaimer',
            style: TextStyle(color: AppTheme.neonPink, fontWeight: FontWeight.bold),
          ),
          content: const Text(
            'Please connect with the proper internet connection. This is not our responsibility. Also, this mode requires microphone and location permissions to function.',
            style: TextStyle(color: AppTheme.textPrimary, fontSize: 14),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop(); // Close dialog
              },
              child: const Text('Cancel', style: TextStyle(color: AppTheme.textSecondary)),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(ctx).pop(); // Close dialog
                await _requestPermissionsAndStart(activeMode);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.neonPurple,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Accept & Continue', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  Future<void> _requestPermissionsAndStart(String activeMode) async {
    // If we are on web, permission_handler sometimes throws MissingPluginException 
    // or doesn't behave like mobile. We bypass the explicit check here for web 
    // because the browser will naturally prompt the user when the microphone is *actually* accessed.
    if (kIsWeb) {
      if (!mounted) return;
      _navigateToReadingScreen(activeMode);
      return;
    }

    // Request permissions sequentially for Mobile (iOS/Android)
    Map<Permission, PermissionStatus> statuses = await [
      Permission.microphone,
      Permission.location,
    ].request();
    
    if (statuses[Permission.microphone]?.isGranted ?? false) { 
      if (!mounted) return;
      _navigateToReadingScreen(activeMode);
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Microphone permission is required to play.'),
          backgroundColor: AppTheme.error,
        ),
      );
    }
  }

  void _navigateToReadingScreen(String activeMode) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => activeMode == '1v1 Play' 
            ? const MatchmakingScreen() 
            : (activeMode == 'Tournament' 
                ? const TournamentLobbyScreen() 
                : const MultiplayerMatchmakingScreen()),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(
          opacity: anim, child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        children: [
          Container(decoration: const BoxDecoration(gradient: AppTheme.backgroundGradient)),
          CustomPaint(painter: _GridPainter(), size: MediaQuery.of(context).size),
          Positioned(top: -50, right: -50, child: _GlowOrb(color: AppTheme.neonPurple, size: 200)),
          Positioned(bottom: 0, left: -50, child: _GlowOrb(color: AppTheme.neonCyan, size: 200)),

          SafeArea(
            child: FadeTransition(
              opacity: _fadeIn,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Top Bar ─────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceLight,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppTheme.divider),
                            ),
                            child: const Icon(Icons.arrow_back_ios_new_rounded,
                                size: 18, color: AppTheme.textPrimary),
                          ),
                        ),
                        const SizedBox(width: 16),
                        const Text('Game Arena',
                            style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textPrimary)),
                      ],
                    ),
                  ),

                  // ── Select Mode Section ────────────────────────
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    child: Text('Select Game Type',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textSecondary)),
                  ),
                  const SizedBox(height: 10),

                  // Game Modes Horizontal List
                  SizedBox(
                    height: 160,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        _GameModeCard(
                          title: '1 VS 1\nBATTLE',
                          icon: Icons.person_rounded,
                          icon2: Icons.person_outline_rounded,
                          color: AppTheme.neonCyan,
                          onTap: () => _onGameSelected('1v1 Play'),
                        ),
                        const SizedBox(width: 16),
                        _GameModeCard(
                          title: 'MULTIPLAYER\n(1-4 PLAYERS)',
                          icon: Icons.groups_rounded,
                          color: AppTheme.neonPurple,
                          onTap: () => _onGameSelected('1-4 Play'),
                        ),
                        const SizedBox(width: 16),
                        _GameModeCard(
                          title: 'PLATINUM\nTOURNAMENT',
                          icon: Icons.emoji_events_rounded,
                          color: AppTheme.neonPink,
                          onTap: () => _onGameSelected('Tournament'),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  // ── Leaderboard Section ────────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.leaderboard_rounded, color: AppTheme.neonPurple, size: 20),
                            SizedBox(width: 8),
                            Text('Global Leaderboard',
                                style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.textPrimary)),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.neonPurple.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppTheme.neonPurple.withOpacity(0.3)),
                          ),
                          child: const Text('Top Players',
                              style: TextStyle(fontSize: 11, color: AppTheme.neonPurple, fontWeight: FontWeight.w700)),
                        )
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  Expanded(
                    child: _isLoadingLeaderboard
                        ? const Center(child: CircularProgressIndicator(color: AppTheme.neonPurple))
                        : _leaderboard.isEmpty
                            ? _buildEmptyLeaderboard()
                            : ListView.builder(
                                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                                itemCount: _leaderboard.length,
                                itemBuilder: (context, index) {
                                  return _LeaderboardTile(player: _leaderboard[index]);
                                },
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

  Widget _buildEmptyLeaderboard() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.military_tech_rounded, size: 48, color: AppTheme.textHint),
          const SizedBox(height: 12),
          const Text('No players ranked yet.',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 15)),
        ],
      ),
    );
  }
}

// ── Shared UI Widgets ───────────────────────────────────────────

class _GameModeCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final IconData? icon2;
  final Color color;
  final VoidCallback onTap;

  const _GameModeCard({
    required this.title,
    required this.icon,
    this.icon2,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 140,
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.3), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.1),
              blurRadius: 15,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Stack(
          children: [
            // Internal Glow
            Positioned(
              bottom: -20,
              right: -20,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withOpacity(0.15),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(icon, color: color, size: 32),
                      if (icon2 != null) ...[
                        const Text(' VS ', style: TextStyle(color: AppTheme.textHint, fontSize: 10, fontWeight: FontWeight.bold)),
                        Icon(icon2, color: color, size: 32),
                      ]
                    ],
                  ),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                      height: 1.2,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LeaderboardTile extends StatelessWidget {
  final LeaderboardPlayer player;
  const _LeaderboardTile({required this.player});

  @override
  Widget build(BuildContext context) {
    final bool isTop3 = player.rank <= 3;
    Color rankColor;
    if (player.rank == 1) {
      rankColor = const Color(0xFFFFD700); // Gold
    } else if (player.rank == 2) {
      rankColor = const Color(0xFFC0C0C0); // Silver
    } else if (player.rank == 3) {
      rankColor = const Color(0xFFCD7F32); // Bronze
    } else {
      rankColor = AppTheme.textSecondary;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isTop3 ? rankColor.withOpacity(0.05) : AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isTop3 ? rankColor.withOpacity(0.3) : AppTheme.divider,
          width: isTop3 ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          // Rank Indicator
          SizedBox(
            width: 30,
            child: Text(
              '#${player.rank}',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: isTop3 ? rankColor : AppTheme.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(width: 12),
          
          // Avatar
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.surfaceLight,
              border: Border.all(color: rankColor.withOpacity(0.5), width: 1.5),
            ),
            child: player.avatar.isNotEmpty
                ? ClipOval(child: Image.network(player.avatar, fit: BoxFit.cover))
                : const Icon(Icons.person, color: AppTheme.textHint),
          ),
          const SizedBox(width: 14),

          // Player Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  player.username,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Level ${player.level} • XP: ${player.xp}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textSecondary,
                  ),
                )
              ],
            ),
          ),

          // Wins
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text('WINS', style: TextStyle(fontSize: 10, color: AppTheme.textHint, fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text(
                '${player.wins}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.neonCyan,
                ),
              ),
            ],
          )
        ],
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF7C3AED).withOpacity(0.035)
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
