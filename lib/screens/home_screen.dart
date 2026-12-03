import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:share_plus/share_plus.dart';
import '../config/app_config.dart';
import 'mini_games.dart';

class HomeScreen extends StatefulWidget {
  final bool darkMode;
  final ValueChanged<bool> onThemeChanged;
  const HomeScreen({super.key, required this.darkMode, required this.onThemeChanged});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  int _tab = 0;
  int _selectedGame = 0;
  int _stars = 0;
  int _gamesPlayed = 0;
  int _quizCorrect = 0;
  int _quizWrong = 0;
  int _quizIdx = 0;
  bool _quizAnswered = false;
  String _quizFeedback = '';
  InterstitialAd? _interstitialAd;

  late AnimationController _wheelCtrl;
  double _currentAngle = 0;
  double _targetAngle = 0;
  bool _isSpinning = false;

  final List<int> _spinValues = [10, 20, 30, 40, 50];
  final List<Color> _spinColors = const [
    Color(0xFF10B981), Color(0xFF3B82F6), Color(0xFFF59E0B), Color(0xFF8B5CF6), Color(0xFFEC4899),
  ];

  final List<String> _tttBoard = List.filled(9, '');
  bool _tttOver = false;
  String _tttStatus = '';

  final List _quizQuestions = [
    {'q': '1. In which year did India win its first Cricket World Cup?', 'opts': ['1979', '1983', '1987', '2007'], 'ans': 1},
    {'q': '2. What is the full form of UPI?', 'opts': ['Unified Payments Interface', 'Universal Pay India', 'Unique Payment ID', 'United Pay Integration'], 'ans': 0},
    {'q': '3. Which is the longest sea bridge in India?', 'opts': ['Bandra-Worli Sea Link', 'Atal Setu (MTHL)', 'Pamban Bridge', 'Howrah Bridge'], 'ans': 1},
    {'q': '4. What is Gabbar Singh famous dialogue in Sholay?', 'opts': ['Mogambo khush hua', 'Kitne aadmi the?', 'Mere paas maa hai', 'Pushpa, I hate tears'], 'ans': 1},
    {'q': '5. What gets wetter the more it dries?', 'opts': ['The Sun', 'A Towel', 'Ice', 'Wind'], 'ans': 1},
    {'q': '6. Who scored the very first century in IPL history?', 'opts': ['Virat Kohli', 'Sachin Tendulkar', 'Brendon McCullum', 'Rohit Sharma'], 'ans': 2},
    {'q': '7. Which country is the largest democracy in the world?', 'opts': ['USA', 'India', 'Japan', 'UK'], 'ans': 1},
    {'q': '8. Which Indian city is known as the Pink City?', 'opts': ['Udaipur', 'Jodhpur', 'Jaipur', 'Bikaner'], 'ans': 2},
    {'q': '9. On which part of the Moon did Chandrayaan-3 land?', 'opts': ['North Pole', 'South Pole', 'Equator', 'East Side'], 'ans': 1},
    {'q': '10. Which Indian cricketer is known as Captain Cool?', 'opts': ['Kapil Dev', 'Sourav Ganguly', 'MS Dhoni', 'Virat Kohli'], 'ans': 2},
    {'q': '11. What was Aamir Khan character real name in 3 Idiots?', 'opts': ['Ranchhoddas', 'Phunsukh Wangdu', 'Farhan', 'Raju'], 'ans': 1},
    {'q': '12. Which is the strongest bone in the human body?', 'opts': ['Arm', 'Femur (Thigh)', 'Ear', 'Finger'], 'ans': 1},
    {'q': '13. Which fruit has its seeds on the outside?', 'opts': ['Apple', 'Strawberry', 'Mango', 'Banana'], 'ans': 1},
    {'q': '14. Which planet is known as the Red Planet?', 'opts': ['Venus', 'Mars', 'Jupiter', 'Saturn'], 'ans': 1},
    {'q': '15. If you overtake the person in 2nd place, what place are you in?', 'opts': ['1st Place', '2nd Place', '3rd Place', '4th Place'], 'ans': 1},
  ];

  @override
  void initState() {
    super.initState();
    _wheelCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))
      ..addListener(() {
        setState(() {
          final t = Curves.easeOutCubic.transform(_wheelCtrl.value);
          _currentAngle = _currentAngle + (_targetAngle - _currentAngle) * t * 0.15;
        });
      });
    _loadUserData();
    _loadInterstitial();
  }

  @override
  void dispose() {
    _wheelCtrl.dispose();
    _interstitialAd?.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (doc.exists && mounted) {
        setState(() => _stars = (doc.data()?['coins'] ?? 0) as int);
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

  Future<void> _addStars(int amount) async {
    setState(() {
      _stars += amount;
      _gamesPlayed++;
    });
    if (_gamesPlayed % 3 == 0 && _interstitialAd != null) {
      _interstitialAd!.show();
      _interstitialAd = null;
      _loadInterstitial();
    }
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'coins': FieldValue.increment(amount),
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  Future<void> _spinWheel() async {
    if (_isSpinning) return;
    setState(() => _isSpinning = true);
    final idx = Random().nextInt(_spinValues.length);
    _targetAngle = _currentAngle + (pi * 10) + (idx * (2 * pi / _spinValues.length));
    _wheelCtrl.reset();
    await _wheelCtrl.forward();
    setState(() => _isSpinning = false);
    final won = _spinValues[idx];
    await _addStars(won);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('You scored +$won Stars!')));
    }
  }

  Widget _buildActiveGame() {
    switch (_selectedGame) {
      case 0:
        return Column(
          children: [
            const Icon(Icons.arrow_drop_down, size: 32),
            SizedBox(
              width: 180,
              height: 180,
              child: Transform.rotate(
                angle: _currentAngle,
                child: CustomPaint(painter: _WheelPainter(_spinValues, _spinColors)),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _isSpinning ? null : _spinWheel,
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF059669)),
                child: Text(_isSpinning ? 'Spinning...' : 'Spin Wheel (+10 to 50 Stars)'),
              ),
            ),
          ],
        );
      case 1:
        return Column(
          children: [
            SizedBox(
              width: 210,
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: 9,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 8, crossAxisSpacing: 8),
                itemBuilder: (_, i) => ElevatedButton(
                  onPressed: _tttOver || _tttBoard[i].isNotEmpty ? null : () => _playTtt(i),
                  style: ElevatedButton.styleFrom(padding: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  child: Text(_tttBoard[i], style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: _tttBoard[i] == 'X' ? const Color(0xFF059669) : const Color(0xFFE11D48))),
                ),
              ),
            ),
            if (_tttStatus.isNotEmpty) ...[const SizedBox(height: 10), Text(_tttStatus, style: const TextStyle(fontWeight: FontWeight.bold))],
            if (_tttOver) ...[
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () => setState(() {
                  _tttBoard.fillRange(0, 9, '');
                  _tttOver = false;
                  _tttStatus = '';
                }),
                child: const Text('Play Again'),
              ),
            ],
          ],
        );
      case 2:
        final q = _quizQuestions[_quizIdx % _quizQuestions.length];
        final opts = q['opts'] as List<String>;
        final ans = q['ans'] as int;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Correct: $_quizCorrect | Wrong: $_quizWrong', style: const TextStyle(color: Color(0xFF2563EB), fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(q['q'] as String, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
            const SizedBox(height: 10),
            for (int i = 0; i < opts.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: OutlinedButton(
                  onPressed: _quizAnswered ? null : () {
                    setState(() {
                      _quizAnswered = true;
                      if (i == ans) {
                        _quizCorrect++;
                        _quizFeedback = 'Correct! +25 Stars';
                        _addStars(25);
                      } else {
                        _quizWrong++;
                        _quizFeedback = 'Wrong Answer!';
                      }
                    });
                  },
                  child: Align(alignment: Alignment.centerLeft, child: Text(opts[i])),
                ),
              ),
            if (_quizFeedback.isNotEmpty) ...[
              Text(_quizFeedback, style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () => setState(() {
                  _quizIdx++;
                  _quizAnswered = false;
                  _quizFeedback = '';
                }),
                child: const Text('Next Question →'),
              ),
            ],
          ],
        );
      case 3:
        return MemoryGameWidget(onWin: _addStars);
      case 4:
        return ColorRushWidget(onFinish: _addStars);
      case 5:
        return MathBlitzWidget(onCorrect: _addStars);
      case 6:
        return NumberGuessWidget(onWin: _addStars);
      default:
        return RpsGameWidget(onWin: _addStars);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final games = [
      {'name': 'Spin Wheel', 'icon': Icons.disc_full},
      {'name': 'Tic-Tac-Toe', 'icon': Icons.grid_3x3},
      {'name': 'GK Quiz', 'icon': Icons.quiz},
      {'name': 'Memory Flip', 'icon': Icons.style},
      {'name': 'Color Rush', 'icon': Icons.palette},
      {'name': 'Math Blitz', 'icon': Icons.calculate},
      {'name': 'Number Guess', 'icon': Icons.pin},
      {'name': 'Rock Paper', 'icon': Icons.pan_tool},
    ];

    return Scaffold(
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 44, 20, 18),
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [Color(0xFF047857), Color(0xFF065F46)]),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('KHELO & JEETO ARCADE', style: TextStyle(color: Color(0xFFA7F3D0), fontWeight: FontWeight.w700, fontSize: 12)),
                    Text('★ $_stars Stars', style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
                  ],
                ),
                Chip(label: Text('Games: $_gamesPlayed')),
              ],
            ),
          ),

          Expanded(
            child: IndexedStack(
              index: _tab,
              children: [
                // TAB 0: 8-GAME ARCADE
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    SizedBox(
                      height: 82,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: games.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (_, i) {
                          final selected = _selectedGame == i;
                          return ChoiceChip(
                            selected: selected,
                            onSelected: (_) => setState(() => _selectedGame = i),
                            avatar: Icon(games[i]['icon'] as IconData, size: 18),
                            label: Text(games[i]['name'] as String, style: const TextStyle(fontWeight: FontWeight.bold)),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: _buildActiveGame(),
                      ),
                    ),
                  ],
                ),

                // TAB 1: TROPHIES & HIGH SCORES
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.emoji_events, color: Color(0xFFF59E0B), size: 36),
                        title: Text('Total Game Stars: $_stars', style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('Quiz Correct: $_quizCorrect | Games Played: $_gamesPlayed'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Card(
                      child: ListTile(
                        leading: Icon(Icons.verified, color: _stars >= 100 ? const Color(0xFF059669) : Colors.grey),
                        title: const Text('Bronze Gamer Badge (100+ Stars)'),
                        trailing: Text(_stars >= 100 ? 'Unlocked' : 'Locked'),
                      ),
                    ),
                    Card(
                      child: ListTile(
                        leading: Icon(Icons.military_tech, color: _stars >= 500 ? const Color(0xFF2563EB) : Colors.grey),
                        title: const Text('Pro Champion Badge (500+ Stars)'),
                        trailing: Text(_stars >= 500 ? 'Unlocked' : 'Locked'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () => Share.share('I scored $_stars Stars in Khelo & Jeeto Arcade! Challenge me!'),
                      icon: const Icon(Icons.share),
                      label: const Text('Challenge Friends on WhatsApp'),
                    ),
                  ],
                ),

                // TAB 2: SETTINGS
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    ListTile(
                      leading: const CircleAvatar(backgroundColor: Color(0xFF059669), child: Icon(Icons.mail, color: Colors.white)),
                      title: Text(user?.email ?? 'Player', style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: const Text('Signed In Account'),
                    ),
                    SwitchListTile(
                      title: const Text('Dark Mode (Eye Comfort)'),
                      value: widget.darkMode,
                      onChanged: widget.onThemeChanged,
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
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.gamepad), label: '8 Games'),
          NavigationDestination(icon: Icon(Icons.emoji_events), label: 'Trophies'),
          NavigationDestination(icon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }

  void _playTtt(int idx) {
    setState(() => _tttBoard[idx] = 'X');
    if (_checkTttWin('X')) {
      setState(() {
        _tttOver = true;
        _tttStatus = 'You Won! +30 Stars';
      });
      _addStars(30);
      return;
    }
    final empty = [for (int i = 0; i < 9; i++) if (_tttBoard[i].isEmpty) i];
    if (empty.isEmpty) {
      setState(() {
        _tttOver = true;
        _tttStatus = 'Match Draw!';
      });
      return;
    }
    final bot = empty[Random().nextInt(empty.length)];
    setState(() => _tttBoard[bot] = 'O');
    if (_checkTttWin('O')) {
      setState(() {
        _tttOver = true;
        _tttStatus = 'Bot Won! Try again.';
      });
    }
  }

  bool _checkTttWin(String s) {
    const lines = [
      [0, 1, 2], [3, 4, 5], [6, 7, 8],
      [0, 3, 6], [1, 4, 7], [2, 5, 8],
      [0, 4, 8], [2, 4, 6]
    ];
    return lines.any((l) => _tttBoard[l[0]] == s && _tttBoard[l[1]] == s && _tttBoard[l[2]] == s);
  }
}

class _WheelPainter extends CustomPainter {
  final List<int> values;
  final List<Color> colors;
  _WheelPainter(this.values, this.colors);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final sweep = (2 * pi) / values.length;
    final paint = Paint()..style = PaintingStyle.fill;
    final border = Paint()
      ..style = PaintingStyle.stroke
      ..color = Colors.white
      ..strokeWidth = 2.5;

    for (int i = 0; i < values.length; i++) {
      final start = i * sweep - pi / 2;
      paint.color = colors[i % colors.length];
      canvas.drawArc(Rect.fromCircle(center: center, radius: radius), start, sweep, true, paint);
      canvas.drawArc(Rect.fromCircle(center: center, radius: radius), start, sweep, true, border);

      final textAngle = start + sweep / 2;
      final tx = center.dx + (radius * 0.65) * cos(textAngle);
      final ty = center.dy + (radius * 0.65) * sin(textAngle);
      final tp = TextPainter(
        text: TextSpan(text: '${values[i]}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(tx - tp.width / 2, ty - tp.height / 2));
    }
    canvas.drawCircle(center, 16, Paint()..color = const Color(0xFF0F172A));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
