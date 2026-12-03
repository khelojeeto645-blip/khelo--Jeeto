import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// ==========================================
// 1. NEON ECLIPSE (Space Reflex Dodge)
// ==========================================
class NeonEclipseGame extends StatefulWidget {
  final ValueChanged<int> onGameOver;
  final bool hapticsEnabled;
  const NeonEclipseGame({super.key, required this.onGameOver, required this.hapticsEnabled});

  @override
  State<NeonEclipseGame> createState() => _NeonEclipseGameState();
}

class _NeonEclipseGameState extends State<NeonEclipseGame> {
  double _shipX = 0.5;
  int _score = 0;
  int _multiplier = 1;
  bool _alive = true;
  double _speed = 0.011;
  Timer? _loop;
  final List> _obstacles = [];
  final List> _orbs = [];
  final Random _rng = Random();
  int _tick = 0;

  @override
  void initState() {
    super.initState();
    _startLoop();
  }

  void _startLoop() {
    _loop?.cancel();
    _shipX = 0.5;
    _score = 0;
    _multiplier = 1;
    _alive = true;
    _speed = 0.011;
    _obstacles.clear();
    _orbs.clear();
    _tick = 0;

    _loop = Timer.periodic(const Duration(milliseconds: 16), (_) {
      if (!mounted || !_alive) return;
      _tick++;
      setState(() {
        _speed = min(0.026, 0.011 + (_tick * 0.000012));
        if (_tick % 38 == 0) {
          _obstacles.add({'x': 0.1 + _rng.nextDouble() * 0.8, 'y': -0.05, 'w': 0.22});
        }
        if (_tick % 52 == 0) {
          _orbs.add({'x': 0.12 + _rng.nextDouble() * 0.76, 'y': -0.05});
        }
        for (final o in _obstacles) {
          o['y'] = o['y']! + _speed;
        }
        for (final orb in _orbs) {
          orb['y'] = orb['y']! + _speed;
        }
        _obstacles.removeWhere((o) => o['y']! > 1.1);
        _orbs.removeWhere((orb) => orb['y']! > 1.1);

        // Orb pickup
        _orbs.removeWhere((orb) {
          final hit = (orb['x']! - _shipX).abs() < 0.09 && (orb['y']! - 0.84).abs() < 0.07;
          if (hit) {
            _score += 10 * _multiplier;
            if (_score % 50 == 0 && _multiplier < 5) _multiplier++;
            if (widget.hapticsEnabled) HapticFeedback.selectionClick();
          }
          return hit;
        });

        // Laser collision
        for (final o in _obstacles) {
          if ((o['x']! - _shipX).abs() < (o['w']! / 2 + 0.035) && (o['y']! - 0.84).abs() < 0.045) {
            _alive = false;
            _loop?.cancel();
            if (widget.hapticsEnabled) HapticFeedback.heavyImpact();
            widget.onGameOver(_score);
            break;
          }
        }
        if (_tick % 12 == 0) _score += 1;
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
              Text('SCORE: $_score', style: const TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.w800, fontSize: 16)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: Colors.purpleAccent.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
                child: Text('${_multiplier}x BOOST', style: const TextStyle(color: Colors.purpleAccent, fontWeight: FontWeight.bold, fontSize: 12)),
              ),
            ],
          ),
        ),
        Expanded(
          child: GestureDetector(
            onHorizontalDragUpdate: (d) {
              if (!_alive) return;
              final w = MediaQuery.of(context).size.width;
              setState(() => _shipX = (_shipX + d.delta.dx / w).clamp(0.08, 0.92));
            },
            onTapDown: (d) {
              if (!_alive) return;
              final w = MediaQuery.of(context).size.width;
              setState(() => _shipX = (d.localPosition.dx < w / 2 ? _shipX - 0.12 : _shipX + 0.12).clamp(0.08, 0.92));
            },
            child: Container(
              margin: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF060B18),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.cyanAccent.withOpacity(0.35), width: 1.5),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: CustomPaint(
                  size: Size.infinite,
                  painter: _NeonPainter(_shipX, _obstacles, _orbs),
                ),
              ),
            ),
          ),
        ),
        if (!_alive)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: ElevatedButton.icon(
              onPressed: () => setState(_startLoop),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.cyanAccent, foregroundColor: Colors.black),
              icon: const Icon(Icons.replay),
              label: Text('PLAY AGAIN (SCORE: $_score)', style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
      ],
    );
  }
}

class _NeonPainter extends CustomPainter {
  final double shipX;
  final List> obstacles;
  final List> orbs;
  _NeonPainter(this.shipX, this.obstacles, this.orbs);

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()..color = Colors.cyanAccent.withOpacity(0.08)..strokeWidth = 1;
    for (int i = 1; i < 6; i++) {
      final x = size.width * (i / 6);
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    final laserPaint = Paint()..color = const Color(0xFFFF2A85)..strokeWidth = 6..strokeCap = StrokeCap.round;
    for (final o in obstacles) {
      final cx = o['x']! * size.width;
      final cy = o['y']! * size.height;
      final hw = (o['w']! * size.width) / 2;
      canvas.drawLine(Offset(cx - hw, cy), Offset(cx + hw, cy), laserPaint);
    }
    final orbPaint = Paint()..color = Colors.amberAccent;
    for (final orb in orbs) {
      canvas.drawCircle(Offset(orb['x']! * size.width, orb['y']! * size.height), 9, orbPaint);
    }
    final sx = shipX * size.width;
    final sy = size.height * 0.84;
    final path = Path()
      ..moveTo(sx, sy - 18)
      ..lineTo(sx - 15, sy + 14)
      ..lineTo(sx + 15, sy + 14)
      ..close();
    canvas.drawPath(path, Paint()..color = Colors.cyanAccent);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ==========================================
// 2. QUANTUM CUBE (4x4 Lights-Out Pattern)
// ==========================================
class QuantumCubeGame extends StatefulWidget {
  final ValueChanged<int> onGameOver;
  final bool hapticsEnabled;
  const QuantumCubeGame({super.key, required this.onGameOver, required this.hapticsEnabled});

  @override
  State<QuantumCubeGame> createState() => _QuantumCubeGameState();
}

class _QuantumCubeGameState extends State<QuantumCubeGame> {
  late List<bool> _grid;
  int _moves = 12;
  int _level = 1;
  bool _won = false;

  @override
  void initState() {
    super.initState();
    _initLevel();
  }

  void _initLevel() {
    _grid = List.filled(16, false);
    _moves = 12 + _level * 2;
    _won = false;
    final rng = Random(_level * 42);
    for (int i = 0; i < 3 + _level; i++) {
      _toggleAt(rng.nextInt(16), countMove: false);
    }
  }

  void _toggleAt(int idx, {bool countMove = true}) {
    final r = idx ~/ 4, c = idx % 4;
    void flip(int rr, int cc) {
      if (rr >= 0 && rr < 4 && cc >= 0 && cc < 4) {
        _grid[rr * 4 + cc] = !_grid[rr * 4 + cc];
      }
    }
    flip(r, c);
    flip(r - 1, c);
    flip(r + 1, c);
    flip(r, c - 1);
    flip(r, c + 1);
    if (countMove) {
      _moves--;
      if (widget.hapticsEnabled) HapticFeedback.lightImpact();
      if (_grid.every((v) => !v)) {
        _won = true;
        final pts = 30 + _moves * 5;
        widget.onGameOver(pts);
      } else if (_moves <= 0) {
        widget.onGameOver(5);
      }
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
              Text('LEVEL $_level', style: const TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.w800, fontSize: 16)),
              Text('MOVES LEFT: $_moves', style: TextStyle(color: _moves <= 3 ? Colors.redAccent : Colors.white, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 8),
          const Text('Turn OFF all glowing blue cubes to clear the level!', style: TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 16),
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: 1,
                child: GridView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: 16,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, mainAxisSpacing: 10, crossAxisSpacing: 10),
                  itemBuilder: (_, i) {
                    final on = _grid[i];
                    return GestureDetector(
                      onTap: (_won || _moves <= 0) ? null : () => setState(() => _toggleAt(i)),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        decoration: BoxDecoration(
                          color: on ? const Color(0xFF2563EB) : const Color(0xFF1E293B),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: on ? [BoxShadow(color: Colors.blueAccent.withOpacity(0.5), blurRadius: 12)] : [],
                          border: Border.all(color: on ? Colors.lightBlueAccent : Colors.white12),
                        ),
                        child: Icon(on ? Icons.grid_view_rounded : Icons.check, color: on ? Colors.white : Colors.white24),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          if (_won)
            ElevatedButton(
              onPressed: () => setState(() {
                _level++;
                _initLevel();
              }),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent, foregroundColor: Colors.white),
              child: const Text('NEXT LEVEL', style: TextStyle(fontWeight: FontWeight.bold)),
            )
          else if (_moves <= 0)
            ElevatedButton(
              onPressed: () => setState(_initLevel),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
              child: const Text('OUT OF MOVES — RETRY', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
        ],
      ),
    );
  }
}

// ==========================================
// 3. RUNE RUNNER (Endless Temple Jumper)
// ==========================================
class RuneRunnerGame extends StatefulWidget {
  final ValueChanged<int> onGameOver;
  final bool hapticsEnabled;
  const RuneRunnerGame({super.key, required this.onGameOver, required this.hapticsEnabled});

  @override
  State<RuneRunnerGame> createState() => _RuneRunnerGameState();
}

class _RuneRunnerGameState extends State<RuneRunnerGame> {
  double _playerY = 0.72;
  double _velY = 0;
  int _jumps = 0;
  int _distance = 0;
  bool _alive = true;
  Timer? _loop;
  final List<double> _spikes = [1.2, 1.85];
  final Random _rng = Random();

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    _loop?.cancel();
    _playerY = 0.72;
    _velY = 0;
    _jumps = 0;
    _distance = 0;
    _alive = true;
    _spikes
      ..clear()
      ..addAll([1.1, 1.75]);

    _loop = Timer.periodic(const Duration(milliseconds: 16), (_) {
      if (!mounted || !_alive) return;
      setState(() {
        _distance++;
        _velY += 0.0022;
        _playerY += _velY;
        if (_playerY >= 0.72) {
          _playerY = 0.72;
          _velY = 0;
          _jumps = 0;
        }
        final speed = min(0.024, 0.012 + _distance * 0.00001);
        for (int i = 0; i < _spikes.length; i++) {
          _spikes[i] -= speed;
          if (_spikes[i] < -0.1) {
            _spikes[i] = 1.15 + _rng.nextDouble() * 0.45;
          }
          if ((_spikes[i] - 0.22).abs() < 0.055 && _playerY > 0.63) {
            _alive = false;
            _loop?.cancel();
            if (widget.hapticsEnabled) HapticFeedback.heavyImpact();
            widget.onGameOver((_distance ~/ 10).clamp(5, 500));
          }
        }
      });
    });
  }

  void _jump() {
    if (!_alive || _jumps >= 2) return;
    setState(() {
      _velY = _jumps == 0 ? -0.042 : -0.036;
      _jumps++;
    });
    if (widget.hapticsEnabled) HapticFeedback.selectionClick();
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
              Text('DISTANCE: ${_distance}m', style: const TextStyle(color: Color(0xFF34D399), fontWeight: FontWeight.w800, fontSize: 16)),
              const Text('Tap: Jump | Double-Tap: High', style: TextStyle(color: Colors.white60, fontSize: 11)),
            ],
          ),
        ),
        Expanded(
          child: GestureDetector(
            onTap: _jump,
            child: Container(
              margin: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF071A15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFF10B981).withOpacity(0.4)),
              ),
              child: CustomPaint(
                size: Size.infinite,
                painter: _RunnerPainter(_playerY, _spikes),
              ),
            ),
          ),
        ),
        if (!_alive)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: ElevatedButton.icon(
              onPressed: () => setState(_start),
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF10B981), foregroundColor: Colors.black),
              icon: const Icon(Icons.replay),
              label: Text('RUN AGAIN (${_distance}m)', style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
      ],
    );
  }
}

class _RunnerPainter extends CustomPainter {
  final double py;
  final List<double> spikes;
  _RunnerPainter(this.py, this.spikes);

  @override
  void paint(Canvas canvas, Size size) {
    final floorY = size.height * 0.78;
    canvas.drawLine(Offset(0, floorY), Offset(size.width, floorY), Paint()..color = const Color(0xFF10B981)..strokeWidth = 4);

    // Runner Box
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(size.width * 0.22, py * size.height), width: 28, height: 34), const Radius.circular(6)),
      Paint()..color = const Color(0xFF34D399),
    );

    // Temple Traps
    final trapPaint = Paint()..color = Colors.orangeAccent;
    for (final sx in spikes) {
      final cx = sx * size.width;
      final path = Path()
        ..moveTo(cx, floorY - 28)
        ..lineTo(cx - 14, floorY)
        ..lineTo(cx + 14, floorY)
        ..close();
      canvas.drawPath(path, trapPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
