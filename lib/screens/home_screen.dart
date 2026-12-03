import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../config/app_config.dart';
import 'games_part1.dart';
import 'games_part2.dart';

class HomeScreen extends StatefulWidget {
  final bool darkMode;
  final ValueChanged<bool> onThemeChanged;
  const HomeScreen({super.key, required this.darkMode, required this.onThemeChanged});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _navIdx = 1; // Library Active by default
  int _coins = 0;
  int _gamesPlayed = 0;
  bool _soundOn = true;
  bool _hapticsOn = true;
  String _searchQuery = '';
  bool _showSearch = false;

  InterstitialAd? _interstitialAd;
  DateTime _lastAdShown = DateTime.fromMillisecondsSinceEpoch(0);

  final List> _games = [
    {'id': 0, 'title': 'NEON ECLIPSE', 'sub': 'Space Dodge', 'icon': Icons.rocket_launch_rounded, 'c1': const Color(0xFF0EA5E9), 'c2': const Color(0xFF6366F1)},
    {'id': 1, 'title': 'QUANTUM CUBE', 'sub': 'Pattern Puzzle', 'icon': Icons.view_in_ar_rounded, 'c1': const Color(0xFF2563EB), 'c2': const Color(0xFF1D4ED8)},
    {'id': 2, 'title': 'RUNE RUNNER', 'sub': 'Temple Jump', 'icon': Icons.directions_run_rounded, 'c1': const Color(0xFF10B981), 'c2': const Color(0xFF047857)},
    {'id': 3, 'title': 'VOID SLICER', 'sub': 'Swipe Arcade', 'icon': Icons.flash_on_rounded, 'c1': const Color(0xFFE11D48), 'c2': const Color(0xFF9F1239)},
    {'id': 4, 'title': 'ECHO PATH', 'sub': 'Rhythm Memory', 'icon': Icons.music_note_rounded, 'c1': const Color(0xFF9333EA), 'c2': const Color(0xFF581C87)},
    {'id': 5, 'title': 'NUMBER FLOW', 'sub': '2048 Merge', 'icon': Icons.grid_4x4_rounded, 'c1': const Color(0xFFD97706), 'c2': const Color(0xFF92400E)},
  ];

  @override
  void initState() {
    super.initState();
    _loadStats();
    _loadInterstitial();
  }

  @override
  void dispose() {
    _interstitialAd?.dispose();
    super.dispose();
  }

  Future<void> _loadStats() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (doc.exists && mounted) {
        setState(() => _coins = (doc.data()?['coins'] ?? 0) as int);
      }
    } catch (_) {}
  }

  void _loadInterstitial() {
    InterstitialAd.load(
      adUnitId: AppConfig.interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _interstitialAd = ad,
        onAdFailedToLoad: (_) => _interstitialAd = null,
      ),
    );
  }

  Future<void> _recordScore(int earnedPoints) async {
    setState(() {
      _coins += earnedPoints;
      _gamesPlayed++;
    });
    // Policy-safe 90-second cooldown between interstitial ads
    final now = DateTime.now();
    if (_interstitialAd != null && now.difference(_lastAdShown).inSeconds >= 90) {
      _lastAdShown = now;
      _interstitialAd!.show();
      _interstitialAd = null;
      _loadInterstitial();
    }
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      try {
        await FirebaseFirestore.instance.collection('users').doc(uid).set({
          'coins': FieldValue.increment(earnedPoints),
        }, SetOptions(merge: true));
      } catch (_) {}
    }
  }

  void _openGame(Map<String, dynamic> game) {
    final id = game['id'] as int;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: const Color(0xFF0B1120),
          appBar: AppBar(
            backgroundColor: const Color(0xFF0B1120),
            foregroundColor: Colors.white,
            title: Text(game['title'] as String, style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
          body: switch (id) {
            0 => NeonEclipseGame(onGameOver: _recordScore, hapticsEnabled: _hapticsOn),
            1 => QuantumCubeGame(onGameOver: _recordScore, hapticsEnabled: _hapticsOn),
            2 => RuneRunnerGame(onGameOver: _recordScore, hapticsEnabled: _hapticsOn),
            3 => VoidSlicerGame(onGameOver: _recordScore, hapticsEnabled: _hapticsOn),
            4 => EchoPathGame(onGameOver: _recordScore, hapticsEnabled: _hapticsOn),
            _ => NumberFlowGame(onGameOver: _recordScore, hapticsEnabled: _hapticsOn),
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final filtered = _games.where((g) => (g['title'] as String).toLowerCase().contains(_searchQuery.toLowerCase())).toList();

    return Scaffold(
      backgroundColor: const Color(0xFF0B1120),
      body: SafeArea(
        child: Column(
          children: [
            // Top Header Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Color(0xFF38BDF8), Color(0xFF6366F1)]),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Center(child: Text('AB', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14))),
                      ),
                      const SizedBox(width: 10),
                      const Text('ARCADE BOX', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18, letterSpacing: 0.6)),
                    ],
                  ),
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => setState(() => _showSearch = !_showSearch),
                        icon: const Icon(Icons.search_rounded, color: Colors.white70),
                      ),
                      GestureDetector(
                        onTap: () => setState(() => _navIdx = 3),
                        child: const CircleAvatar(
                          radius: 18,
                          backgroundColor: Color(0xFF1E293B),
                          child: Icon(Icons.person_rounded, color: Color(0xFF38BDF8)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            if (_showSearch)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                child: TextField(
                  style: const TextStyle(color: Colors.white),
                  onChanged: (v) => setState(() => _searchQuery = v),
                  decoration: InputDecoration(
                    hintText: 'Search 6 solo games...',
                    hintStyle: const TextStyle(color: Colors.white38),
                    filled: true,
                    fillColor: const Color(0xFF1E293B),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                    prefixIcon: const Icon(Icons.search, color: Colors.white54),
                  ),
                ),
              ),

            Expanded(
              child: IndexedStack(
                index: _navIdx,
                children: [
                  // TAB 0: HOME
                  ListView(
                    padding: const EdgeInsets.all(18),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Color(0xFF1E3A8A), Color(0xFF4C1D95)]),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('FEATURED CHALLENGE', style: TextStyle(color: Colors.cyanAccent, fontSize: 11, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 6),
                            const Text('NEON ECLIPSE', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 4),
                            const Text('Dodge incoming laser walls & collect energy orbs!', style: TextStyle(color: Colors.white70, fontSize: 13)),
                            const SizedBox(height: 14),
                            ElevatedButton(
                              onPressed: () => _openGame(_games[0]),
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.cyanAccent, foregroundColor: Colors.black),
                              child: const Text('PLAY NOW', style: TextStyle(fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(child: _statBox('TOTAL POINTS', '$_coins', Colors.amberAccent)),
                          const SizedBox(width: 12),
                          Expanded(child: _statBox('GAMES PLAYED', '$_gamesPlayed', Colors.cyanAccent)),
                        ],
                      ),
                    ],
                  ),

                  // TAB 1: GAME LIBRARY (3x2 Grid)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Game Library', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
                        const Text('Unique Solo Adventures', style: TextStyle(color: Colors.white54, fontSize: 13)),
                        const SizedBox(height: 14),
                        Expanded(
                          child: GridView.builder(
                            itemCount: filtered.length,
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 12,
                              childAspectRatio: 0.88,
                            ),
                            itemBuilder: (_, i) {
                              final g = filtered[i];
                              return Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [(g['c1'] as Color).withOpacity(0.28), const Color(0xFF111827)],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: (g['c1'] as Color).withOpacity(0.6), width: 1.3),
                                ),
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(colors: [g['c1'] as Color, g['c2'] as Color]),
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Icon(g['icon'] as IconData, color: Colors.white, size: 32),
                                    ),
                                    Column(
                                      children: [
                                        Text(g['title'] as String, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
                                        Text(g['sub'] as String, style: const TextStyle(color: Colors.white60, fontSize: 11)),
                                      ],
                                    ),
                                    SizedBox(
                                      width: double.infinity,
                                      height: 32,
                                      child: ElevatedButton(
                                        onPressed: () => _openGame(g),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: g['c1'] as Color,
                                          foregroundColor: Colors.white,
                                          padding: EdgeInsets.zero,
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                        ),
                                        child: const Text('PLAY NOW', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),

                  // TAB 2: LEADERBOARD
                  ListView(
                    padding: const EdgeInsets.all(18),
                    children: [
                      const Text('Global Leaderboard', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 12),
                      _leaderTile(1, user?.email?.split('@')[0] ?? 'You', _coins, true),
                      _leaderTile(2, 'NeonMaster', 2450, false),
                      _leaderTile(3, 'QuantumPro', 1980, false),
                      _leaderTile(4, 'RuneKing', 1520, false),
                      _leaderTile(5, 'VoidNinja', 1100, false),
                    ],
                  ),

                  // TAB 3: PROFILE
                  ListView(
                    padding: const EdgeInsets.all(18),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(18)),
                        child: Row(
                          children: [
                            const CircleAvatar(radius: 28, backgroundColor: Color(0xFF38BDF8), child: Icon(Icons.person, color: Colors.black, size: 30)),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(user?.email?.split('@')[0] ?? 'Arcade Player', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17)),
                                  Text(user?.email ?? '', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(child: _statBox('ARCADE POINTS', '$_coins', Colors.amberAccent)),
                          const SizedBox(width: 12),
                          Expanded(child: _statBox('GAMES PLAYED', '$_gamesPlayed', Colors.greenAccent)),
                        ],
                      ),
                      const SizedBox(height: 14),
                      SwitchListTile(
                        title: const Text('Game Sound Effects', style: TextStyle(color: Colors.white)),
                        value: _soundOn,
                        onChanged: (v) => setState(() => _soundOn = v),
                      ),
                      SwitchListTile(
                        title: const Text('Haptic Vibration', style: TextStyle(color: Colors.white)),
                        value: _hapticsOn,
                        onChanged: (v) => setState(() => _hapticsOn = v),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.tonal(
                        onPressed: () => FirebaseAuth.instance.signOut(),
                        child: const Text('Logout Account'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF0F172A),
        indicatorColor: const Color(0xFF38BDF8).withOpacity(0.2),
        selectedIndex: _navIdx,
        onDestinationSelected: (i) => setState(() => _navIdx = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_rounded, color: Colors.white70), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.grid_view_rounded, color: Color(0xFF38BDF8)), label: 'Library'),
          NavigationDestination(icon: Icon(Icons.emoji_events_rounded, color: Colors.white70), label: 'Leaderboard'),
          NavigationDestination(icon: Icon(Icons.person_rounded, color: Colors.white70), label: 'Profile'),
        ],
      ),
    );
  }

  Widget _statBox(String label, String val, Color col) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(val, style: TextStyle(color: col, fontSize: 24, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }

  Widget _leaderTile(int rank, String name, int pts, bool isMe) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isMe ? const Color(0xFF1E3A8A) : const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Text('#$rank', style: const TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(width: 12),
          Expanded(child: Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
          Text('$pts pts', style: const TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}
