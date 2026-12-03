import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// ==========================================
// 4. VOID SLICER (Fast Swipe Arcade)
// ==========================================
class VoidSlicerGame extends StatefulWidget {
  final ValueChanged<int> onGameOver;
  final bool hapticsEnabled;
  const VoidSlicerGame({super.key, required this.onGameOver, required this.hapticsEnabled});

  @override
  State<VoidSlicerGame> createState() => _VoidSlicerGameState();
}

class _VoidSlicerGameState extends State<VoidSlicerGame> {
  final List> _items = [];
  final List<Offset> _trail = [];
  int _score = 0;
  int _lives = 3;
  bool _alive = true;
  Timer? _loop;
  final Random _rng = Random();
  int _tick = 0;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    _loop?.cancel();
    _items.clear();
    _trail.clear();
    _score = 0;
    _lives = 3;
    _alive = true;
    _tick = 0;

    _loop = Timer.periodic(const Duration(milliseconds: 16), (_) {
      if (!mounted || !_alive) return;
      _tick++;
      setState(() {
        if (_tick % 36 == 0) {
          final isBomb = _rng.nextDouble() < 0.22;
          _items.add({
            'x': 0.15 + _rng.nextDouble() * 0.7,
            'y': 1.02,
            'vx': (_rng.nextDouble() - 0.5) * 0.012,
            'vy': -(0.025 + _rng.nextDouble() * 0.01),
            'bomb': isBomb,
          });
        }
        for (final it in _items) {
          it['x'] = (it['x'] as double) + (it['vx'] as double);
          it['y'] = (it['y'] as double) + (it['vy'] as double);
          it['vy'] = (it['vy'] as double) + 0.00065;
        }
        _items.removeWhere((it) {
          final missed = (it['y'] as double) > 1.12 && !(it['bomb'] as bool);
          if (missed) {
            _lives--;
            if (_lives <= 0) {
              _alive = false;
              _loop?.cancel();
              widget.onGameOver(_score);
            }
          }
          return (it['y'] as double) > 1.12;
        });
        if (_trail.length > 10) _trail.removeAt(0);
      });
    });
  }

  void _onSwipe(Offset pos, Size box) {
    if (!_alive) return;
    setState(() {
      _trail.add(pos);
      _items.removeWhere((it) {
        final ix = (it['x'] as double) * box.width;
        final iy = (it['y'] as double) * box.height;
        final hit = (Offset(ix, iy) - pos).distance < 34;
        if (hit) {
          if (it['bomb'] as bool) {
            _alive = false;
            _loop?.cancel();
            if (widget.hapticsEnabled) HapticFeedback.heavyImpact();
            widget.onGameOver(_score);
          } else {
            _score += 10;
            if (widget.hapticsEnabled) HapticFeedback.selectionClick();
          }
        }
        return hit;
      });
    });
  }

  @override
  void dispose() {
    _loop?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('SCORE: $_score', style: const TextStyle(color: Colors.roseAccent, fontWeight: FontWeight.w800, fontSize: 16)),
              Text('LIVES: ${"♥️ " * _lives}', style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (ctx, constraints) => GestureDetector(
              onPanUpdate: (d) => _onSwipe(d.localPosition, constraints.biggest),
              child: Container(
                margin: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A0912),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.roseAccent.withOpacity(0.4)),
                ),
                child: CustomPaint(
                  size: Size.infinite,
                  painter: _SlicerPainter(_items, _trail),
                ),
              ),
            ),
          ),
        ),
        if (!_alive)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: ElevatedButton.icon(
              onPressed: () => setState(_start),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.roseAccent, foregroundColor: Colors.white),
              icon: const Icon(Icons.replay),
              label: Text('SLICE AGAIN (SCORE: $_score)', style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
      ],
    );
  }
}

class _SlicerPainter extends CustomPainter {
  final List> items;
  final List<Offset> trail;
  _SlicerPainter(this.items, this.trail);

  @override
  void paint(Canvas canvas, Size size) {
    for (final it in items) {
      final center = Offset((it['x'] as double) * size.width, (it['y'] as double) * size.height);
      final isBomb = it['bomb'] as bool;
      canvas.drawCircle(center, 18, Paint()..color = isBomb ? Colors.red : Colors.amberAccent);
      if (isBomb) {
        canvas.drawCircle(center, 7, Paint()..color = Colors.black);
      }
    }
    if (trail.length > 1) {
      final p = Paint()..color = Colors.white..strokeWidth = 4..strokeCap = StrokeCap.round;
      for (int i = 0; i < trail.length - 1; i++) {
        canvas.drawLine(trail[i], trail[i + 1], p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ==========================================
// 5. ECHO PATH (Musical Memory & Rhythm Tap)
// ==========================================
class EchoPathGame extends StatefulWidget {
  final ValueChanged<int> onGameOver;
  final bool hapticsEnabled;
  const EchoPathGame({super.key, required this.onGameOver, required this.hapticsEnabled});

  @override
  State<EchoPathGame> createState() => _EchoPathGameState();
}

class _EchoPathGameState extends State<EchoPathGame> {
  final List<int> _sequence = [];
  int _userStep = 0;
  int? _activeNode;
  bool _showing = false;
  int _level = 1;
  String _status = 'Tap Start to watch the musical pattern!';
  final List<Color> _nodeColors = const [
    Colors.cyanAccent, Colors.purpleAccent, Colors.pinkAccent,
    Colors.amberAccent, Colors.greenAccent, Colors.blueAccent,
    Colors.orangeAccent, Colors.tealAccent, Colors.indigoAccent,
  ];

  Future<void> _startRound() async {
    _sequence.add(Random().nextInt(9));
    _userStep = 0;
    setState(() {
      _showing = true;
      _status = 'Watch Level $_level sequence...';
    });
    for (final node in _sequence) {
      await Future.delayed(const Duration(milliseconds: 350));
      if (!mounted) return;
      setState(() => _activeNode = node);
      if (widget.hapticsEnabled) HapticFeedback.selectionClick();
      await Future.delayed(const Duration(milliseconds: 380));
      if (!mounted) return;
      setState(() => _activeNode = null);
    }
    if (mounted) {
      setState(() {
        _showing = false;
        _status = 'Your turn! Repeat the pattern.';
      });
    }
  }

  void _tapNode(int idx) {
    if (_showing || _sequence.isEmpty) return;
    if (widget.hapticsEnabled) HapticFeedback.lightImpact();
    if (_sequence[_userStep] == idx) {
      _userStep++;
      if (_userStep == _sequence.length) {
        setState(() {
          _level++;
          _status = 'Perfect! Next round starting...';
        });
        Future.delayed(const Duration(milliseconds: 600), _startRound);
      }
    } else {
      final pts = (_level - 1) * 15;
      widget.onGameOver(pts);
      setState(() {
        _status = 'Wrong note! Final Level: $_level (+$pts Stars)';
        _sequence.clear();
        _level = 1;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text('LEVEL $_level', style: const TextStyle(color: Colors.purpleAccent, fontWeight: FontWeight.w800, fontSize: 18)),
          const SizedBox(height: 6),
          Text(_status, style: const TextStyle(color: Colors.white70, fontSize: 13)),
          const SizedBox(height: 16),
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: 1,
                child: GridView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: 9,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 12, crossAxisSpacing: 12),
                  itemBuilder: (_, i) {
                    final lit = _activeNode == i;
                    final col = _nodeColors[i];
                    return GestureDetector(
                      onTap: () => _tapNode(i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        decoration: BoxDecoration(
                          color: lit ? col : col.withOpacity(0.18),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: col.withOpacity(0.7)),
                        ),
                        child: Icon(Icons.music_note, color: lit ? Colors.black : col),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          if (_sequence.isEmpty)
            ElevatedButton(
              onPressed: _startRound,
              style: ElevatedButton.styleFrom(backgroundColor: Colors.purpleAccent, foregroundColor: Colors.white),
              child: const Text('START ECHO PATH', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
        ],
      ),
    );
  }
}

// ==========================================
// 6. NUMBER FLOW (2048 Logic Merge)
// ==========================================
class NumberFlowGame extends StatefulWidget {
  final ValueChanged<int> onGameOver;
  final bool hapticsEnabled;
  const NumberFlowGame({super.key, required this.onGameOver, required this.hapticsEnabled});

  @override
  State<NumberFlowGame> createState() => _NumberFlowGameState();
}

class _NumberFlowGameState extends State<NumberFlowGame> {
  late List<int> _board;
  int _score = 0;
  int _best = 0;
  final Random _rng = Random();

  @override
  void initState() {
    super.initState();
    _restart();
  }

  void _restart() {
    _board = List.filled(16, 0);
    _score = 0;
    _spawn();
    _spawn();
  }

  void _spawn() {
    final empty = [for (int i = 0; i < 16; i++) if (_board[i] == 0) i];
    if (empty.isEmpty) return;
    _board[empty[_rng.nextInt(empty.length)]] = _rng.nextDouble() < 0.9 ? 2 : 4;
  }

  List<int> _slideLine(List<int> line) {
    final nums = line.where((x) => x != 0).toList();
    final out = <int>[];
    int i = 0;
    while (i < nums.length) {
      if (i + 1 < nums.length && nums[i] == nums[i + 1]) {
        final merged = nums[i] * 2;
        out.add(merged);
        _score += merged;
        if (_score > _best) _best = _score;
        i += 2;
      } else {
        out.add(nums[i]);
        i++;
      }
    }
    while (out.length < 4) {
      out.add(0);
    }
    return out;
  }

  void _move(String dir) {
    final prev = List<int>.from(_board);
    for (int r = 0; r < 4; r++) {
      List<int> line;
      if (dir == 'L') {
        line = [for (int c = 0; c < 4; c++) _board[r * 4 + c]];
        final res = _slideLine(line);
        for (int c = 0; c < 4; c++) { _board[r * 4 + c] = res[c]; }
      } else if (dir == 'R') {
        line = [for (int c = 3; c >= 0; c--) _board[r * 4 + c]];
        final res = _slideLine(line);
        for (int c = 0; c < 4; c++) { _board[r * 4 + (3 - c)] = res[c]; }
      } else if (dir == 'U') {
        line = [for (int c = 0; c < 4; c++) _board[c * 4 + r]];
        final res = _slideLine(line);
        for (int c = 0; c < 4; c++) { _board[c * 4 + r] = res[c]; }
      } else {
        line = [for (int c = 3; c >= 0; c--) _board[c * 4 + r]];
        final res = _slideLine(line);
        for (int c = 0; c < 4; c++) { _board[(3 - c) * 4 + r] = res[c]; }
      }
    }
    if (prev.toString() != _board.toString()) {
      _spawn();
      if (widget.hapticsEnabled) HapticFeedback.selectionClick();
      setState(() {});
    }
  }

  Color _tileColor(int v) {
    switch (v) {
      case 0: return const Color(0xFF1E293B);
      case 2: return const Color(0xFF334155);
      case 4: return const Color(0xFF0F766E);
      case 8: return const Color(0xFF059669);
      case 16: return const Color(0xFF2563EB);
      case 32: return const Color(0xFF7C3AED);
      case 64: return const Color(0xFFDB2777);
      default: return const Color(0xFFD97706);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('SCORE: $_score', style: const TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.w800, fontSize: 16)),
              Text('BEST: $_best', style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: GestureDetector(
              onVerticalDragEnd: (d) {
                if ((d.primaryVelocity ?? 0) < -100) _move('U');
                if ((d.primaryVelocity ?? 0) > 100) _move('D');
              },
              onHorizontalDragEnd: (d) {
                if ((d.primaryVelocity ?? 0) < -100) _move('L');
                if ((d.primaryVelocity ?? 0) > 100) _move('R');
              },
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: GridView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: 16,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, mainAxisSpacing: 8, crossAxisSpacing: 8),
                    itemBuilder: (_, i) {
                      final v = _board[i];
                      return Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: _tileColor(v), borderRadius: BorderRadius.circular(12)),
                        child: Text(v == 0 ? '' : '$v', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 20)),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              OutlinedButton.icon(
                onPressed: () {
                  if (_score > 0) widget.onGameOver((_score ~/ 10).clamp(5, 300));
                  setState(_restart);
                },
                icon: const Icon(Icons.save_alt),
                label: const Text('Save & Restart'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
