import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../models.dart';
import 'puzzle_parts.dart';

/// Some tiles light up for a moment; tap the same tiles from memory.
/// Easy: 3x3, 3 tiles, 1 round.  Medium: 4x4, 5 tiles, 2 rounds.
/// Hard: 5x5, 7 tiles, 3 rounds.  A wrong tap restarts the round.
class MemoryPuzzle extends StatefulWidget {
  const MemoryPuzzle({
    super.key,
    required this.difficulty,
    required this.onSolved,
  });

  final Difficulty difficulty;
  final VoidCallback onSolved;

  @override
  State<MemoryPuzzle> createState() => _MemoryPuzzleState();
}

class _MemoryPuzzleState extends State<MemoryPuzzle> {
  final _rng = Random();
  late final int _size;
  late final int _count;
  late final int _rounds;

  Set<int> _pattern = {};
  final Set<int> _found = {};
  int? _wrongTile;
  bool _showing = true;
  int _round = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    switch (widget.difficulty) {
      case Difficulty.easy:
        _size = 3;
        _count = 3;
        _rounds = 1;
      case Difficulty.medium:
        _size = 4;
        _count = 5;
        _rounds = 2;
      case Difficulty.hard:
        _size = 5;
        _count = 7;
        _rounds = 3;
    }
    _newPattern();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _newPattern() {
    final tiles = List<int>.generate(_size * _size, (i) => i)..shuffle(_rng);
    _pattern = tiles.take(_count).toSet();
    _found.clear();
    _wrongTile = null;
    _showing = true;
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 1800), () {
      if (mounted) setState(() => _showing = false);
    });
  }

  void _tap(int i) {
    if (_showing || _wrongTile != null || _found.contains(i)) return;
    if (_pattern.contains(i)) {
      setState(() => _found.add(i));
      if (_found.length == _pattern.length) {
        _timer?.cancel();
        _timer = Timer(const Duration(milliseconds: 400), () {
          if (!mounted) return;
          if (_round + 1 >= _rounds) {
            setState(() => _round = _rounds);
            widget.onSolved();
          } else {
            setState(() {
              _round++;
              _newPattern();
            });
          }
        });
      }
    } else {
      setState(() => _wrongTile = i);
      _timer?.cancel();
      _timer = Timer(const Duration(milliseconds: 700), () {
        if (mounted) setState(_newPattern);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        PuzzleProgress(done: _round, total: _rounds),
        const SizedBox(height: 8),
        Text(
          _showing ? 'Remember the lit tiles' : 'Tap the tiles that were lit',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 1,
              child: GridView.count(
                crossAxisCount: _size,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                padding: const EdgeInsets.all(8),
                children: [
                  for (var i = 0; i < _size * _size; i++)
                    GestureDetector(
                      onTap: () => _tap(i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          color: i == _wrongTile
                              ? scheme.error
                              : (_showing && _pattern.contains(i)) ||
                                      _found.contains(i)
                                  ? scheme.primary
                                  : scheme.surfaceContainerHighest,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
