import 'dart:math';

import 'package:flutter/material.dart';

import '../models.dart';
import 'puzzle_parts.dart';

/// Solve a few sums on a big keypad.
/// Easy: 3 x (a + b).  Medium: 3 x (a x b + c).  Hard: 5 x (a x b - c), bigger.
class MathPuzzle extends StatefulWidget {
  const MathPuzzle({
    super.key,
    required this.difficulty,
    required this.onSolved,
  });

  final Difficulty difficulty;
  final VoidCallback onSolved;

  @override
  State<MathPuzzle> createState() => _MathPuzzleState();
}

class _MathPuzzleState extends State<MathPuzzle> {
  final _rng = Random();
  late final int _total = widget.difficulty == Difficulty.hard ? 5 : 3;
  int _done = 0;
  String _question = '';
  int _answer = 0;
  String _input = '';
  bool _wrong = false;

  @override
  void initState() {
    super.initState();
    _next();
  }

  int _between(int lo, int hi) => lo + _rng.nextInt(hi - lo + 1);

  void _next() {
    switch (widget.difficulty) {
      case Difficulty.easy:
        final a = _between(11, 49), b = _between(11, 49);
        _question = '$a + $b';
        _answer = a + b;
      case Difficulty.medium:
        final a = _between(3, 9), b = _between(6, 12), c = _between(11, 49);
        _question = '$a × $b + $c';
        _answer = a * b + c;
      case Difficulty.hard:
        final a = _between(12, 19), b = _between(6, 9), c = _between(11, 59);
        _question = '$a × $b − $c';
        _answer = a * b - c;
    }
    _input = '';
    _wrong = false;
  }

  void _key(String k) {
    if (k == 'OK') {
      _check();
      return;
    }
    setState(() {
      _wrong = false;
      if (k == '⌫') {
        if (_input.isNotEmpty) {
          _input = _input.substring(0, _input.length - 1);
        }
      } else if (_input.length < 5) {
        _input += k;
      }
    });
  }

  void _check() {
    if (_input.isEmpty) return;
    if (int.tryParse(_input) != _answer) {
      setState(() {
        _input = '';
        _wrong = true;
      });
      return;
    }
    if (_done + 1 >= _total) {
      setState(() => _done = _total);
      widget.onSolved();
    } else {
      setState(() {
        _done++;
        _next();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '⌫', '0', 'OK'];
    return Column(
      children: [
        PuzzleProgress(done: _done, total: _total),
        const Spacer(),
        Text(
          _question,
          style: const TextStyle(fontSize: 46, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        Text(
          _wrong ? 'Try again' : (_input.isEmpty ? '?' : _input),
          style: TextStyle(
            fontSize: 38,
            color: _wrong ? scheme.error : scheme.primary,
          ),
        ),
        const Spacer(),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 1.9,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          children: [
            for (final k in keys)
              FilledButton.tonal(
                onPressed: () => _key(k),
                style: FilledButton.styleFrom(
                  backgroundColor: k == 'OK' ? scheme.primary : null,
                  foregroundColor: k == 'OK' ? scheme.onPrimary : null,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(k, style: const TextStyle(fontSize: 24)),
              ),
          ],
        ),
      ],
    );
  }
}
