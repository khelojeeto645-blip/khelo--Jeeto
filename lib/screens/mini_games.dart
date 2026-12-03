import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

// 1. MEMORY CARD FLIP GAME
class MemoryGameWidget extends StatefulWidget {
  final ValueChanged<int> onWin;
  const MemoryGameWidget({super.key, required this.onWin});

  @override
  State<MemoryGameWidget> createState() => _MemoryGameWidgetState();
}

class _MemoryGameWidgetState extends State<MemoryGameWidget> {
  final List<IconData> _icons = [
    Icons.star, Icons.favorite, Icons.bolt, Icons.diamond, Icons.rocket_launch, Icons.emoji_events
  ];
  late List<IconData> _cards;
  late List<bool> _revealed;
  late List<bool> _matched;
  int? _firstIdx;
  bool _busy = false;
  int _moves = 0;

  @override
  void initState() {
    super.initState();
    _reset();
  }

  void _reset() {
    _cards = [..._icons, ..._icons]..shuffle();
    _revealed = List.filled(12, false);
    _matched = List.filled(12, false);
    _firstIdx = null;
    _busy = false;
    _moves = 0;
  }

  void _tapCard(int i) {
    if (_busy || _revealed[i] || _matched[i]) return;
    setState(() => _revealed[i] = true);
    if (_firstIdx == null) {
      _firstIdx = i;
    } else {
      _moves++;
      final prev = _firstIdx!;
      _firstIdx = null;
      if (_cards[prev] == _cards[i]) {
        setState(() {
          _matched[prev] = true;
          _matched[i] = true;
        });
        if (_matched.every((m) => m)) {
          widget.onWin(40);
        }
      } else {
        _busy = true;
        Future.delayed(const Duration(milliseconds: 650), () {
          if (mounted) {
            setState(() {
              _revealed[prev] = false;
              _revealed[i] = false;
              _busy = false;
            });
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final won = _matched.every((m) => m);
    return Column(
      children: [
        Text('Moves: $_moves ${won ? "• You Won +40 Stars!" : ""}', style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 12,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, mainAxisSpacing: 8, crossAxisSpacing: 8),
          itemBuilder: (_, i) {
            final open = _revealed[i] || _matched[i];
            return ElevatedButton(
              onPressed: () => _tapCard(i),
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.zero,
                backgroundColor: open ? const Color(0xFF059669) : const Color(0xFF1E293B),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Icon(open ? _cards[i] : Icons.question_mark, size: 22),
            );
          },
        ),
        const SizedBox(height: 12),
        FilledButton(onPressed: () => setState(_reset), child: const Text('Restart Memory Game')),
      ],
    );
  }
}

// 2. COLOR TAP RUSH (15-SECOND REFLEX)
class ColorRushWidget extends StatefulWidget {
  final ValueChanged<int> onFinish;
  const ColorRushWidget({super.key, required this.onFinish});

  @override
  State<ColorRushWidget> createState() => _ColorRushWidgetState();
}

class _ColorRushWidgetState extends State<ColorRushWidget> {
  final List _palette = [
    {'name': 'GREEN', 'color': const Color(0xFF059669)},
    {'name': 'BLUE', 'color': const Color(0xFF2563EB)},
    {'name': 'RED', 'color': const Color(0xFFE11D48)},
    {'name': 'AMBER', 'color': const Color(0xFFD97706)},
  ];
  int _targetIdx = 0;
  int _score = 0;
  int _timeLeft = 15;
  bool _running = false;
  Timer? _t;

  void _start() {
    _t?.cancel();
    setState(() {
      _score = 0;
      _timeLeft = 15;
      _running = true;
      _targetIdx = Random().nextInt(4);
    });
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_timeLeft <= 1) {
        _t?.cancel();
        setState(() {
          _timeLeft = 0;
          _running = false;
        });
        if (_score > 0) widget.onFinish(_score * 5);
      } else {
        setState(() => _timeLeft--);
      }
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final target = _palette[_targetIdx];
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Score: $_score', style: const TextStyle(fontWeight: FontWeight.bold)),
            Text('Time: ${_timeLeft}s', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          _running ? 'Tap: ${target['name']}' : 'Tap Start to Play!',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: target['color'] as Color),
        ),
        const SizedBox(height: 14),
        GridView.count(
          shrinkWrap: true,
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 2.2,
          physics: const NeverScrollableScrollPhysics(),
          children: List.generate(4, (i) {
            final item = _palette[i];
            return ElevatedButton(
              onPressed: !_running ? null : () {
                if (i == _targetIdx) {
                  setState(() {
                    _score++;
                    _targetIdx = Random().nextInt(4);
                  });
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: item['color'] as Color, foregroundColor: Colors.white),
              child: Text(item['name'] as String, style: const TextStyle(fontWeight: FontWeight.bold)),
            );
          }),
        ),
        const SizedBox(height: 12),
        if (!_running) FilledButton(onPressed: _start, child: const Text('Start 15s Rush')),
      ],
    );
  }
}

// 3. SPEED MATH BLITZ
class MathBlitzWidget extends StatefulWidget {
  final ValueChanged<int> onCorrect;
  const MathBlitzWidget({super.key, required this.onCorrect});

  @override
  State<MathBlitzWidget> createState() => _MathBlitzWidgetState();
}

class _MathBlitzWidgetState extends State<MathBlitzWidget> {
  int _a = 4, _b = 7, _ans = 11;
  List<int> _opts = [9, 11, 13, 15];
  String _msg = '';

  @override
  void initState() {
    super.initState();
    _next();
  }

  void _next() {
    final r = Random();
    _a = r.nextInt(15) + 2;
    _b = r.nextInt(15) + 2;
    _ans = _a + _b;
    _opts = [_ans, _ans + 2, _ans - 1, _ans + 4]..shuffle();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text('What is $_a + $_b ?', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _opts.map((o) => FilledButton.tonal(
            onPressed: () {
              if (o == _ans) {
                widget.onCorrect(10);
                setState(() {
                  _msg = 'Correct! +10 Stars';
                  _next();
                });
              } else {
                setState(() => _msg = 'Try again!');
              }
            },
            child: Text('$o', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          )).toList(),
        ),
        if (_msg.isNotEmpty) ...[const SizedBox(height: 10), Text(_msg, style: const TextStyle(fontWeight: FontWeight.w600))],
      ],
    );
  }
}

// 4. NUMBER GUESS (1-50)
class NumberGuessWidget extends StatefulWidget {
  final ValueChanged<int> onWin;
  const NumberGuessWidget({super.key, required this.onWin});

  @override
  State<NumberGuessWidget> createState() => _NumberGuessWidgetState();
}

class _NumberGuessWidgetState extends State<NumberGuessWidget> {
  int _secret = Random().nextInt(50) + 1;
  int _tries = 0;
  String _hint = 'Guess a number between 1 and 50';
  final _ctrl = TextEditingController();

  void _guess() {
    final val = int.tryParse(_ctrl.text.trim());
    if (val == null) return;
    _ctrl.clear();
    setState(() {
      _tries++;
      if (val == _secret) {
        _hint = 'Bingo! Found $_secret in $_tries tries (+25 Stars)!';
        widget.onWin(25);
        _secret = Random().nextInt(50) + 1;
        _tries = 0;
      } else if (val < _secret) {
        _hint = '$val is Too Low! Try higher.';
      } else {
        _hint = '$val is Too High! Try lower.';
      }
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(_hint, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: TextField(controller: _ctrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Enter 1–50', border: OutlineInputBorder()))),
            const SizedBox(width: 8),
            FilledButton(onPressed: _guess, child: const Text('Check')),
          ],
        ),
      ],
    );
  }
}

// 5. ROCK PAPER SCISSORS
class RpsGameWidget extends StatefulWidget {
  final ValueChanged<int> onWin;
  const RpsGameWidget({super.key, required this.onWin});

  @override
  State<RpsGameWidget> createState() => _RpsGameWidgetState();
}

class _RpsGameWidgetState extends State<RpsGameWidget> {
  final List<String> _moves = ['Rock', 'Paper', 'Scissors'];
  String _result = 'Pick your move!';

  void _play(String user) {
    final bot = _moves[Random().nextInt(3)];
    String res;
    if (user == bot) {
      res = 'Draw! Both picked $user.';
    } else if ((user == 'Rock' && bot == 'Scissors') ||
        (user == 'Paper' && bot == 'Rock') ||
        (user == 'Scissors' && bot == 'Paper')) {
      res = 'You Win! $user beats $bot (+15 Stars)';
      widget.onWin(15);
    } else {
      res = 'Bot Wins! $bot beats $user.';
    }
    setState(() => _result = res);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(_result, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: _moves.map((m) => FilledButton.tonal(onPressed: () => _play(m), child: Text(m))).toList(),
        ),
      ],
    );
  }
}
