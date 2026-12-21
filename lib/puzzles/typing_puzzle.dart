import 'dart:math';

import 'package:flutter/material.dart';

import '../models.dart';

/// Type the shown text exactly. Capital letters don't matter on Easy and
/// Medium; on Hard they do. Pasting is switched off.
class TypingPuzzle extends StatefulWidget {
  const TypingPuzzle({
    super.key,
    required this.difficulty,
    required this.onSolved,
  });

  final Difficulty difficulty;
  final VoidCallback onSolved;

  @override
  State<TypingPuzzle> createState() => _TypingPuzzleState();
}

class _TypingPuzzleState extends State<TypingPuzzle> {
  static const _easy = [
    'I am awake',
    'Time to get up',
    'Good morning',
    'Feet on the floor',
  ];
  static const _medium = [
    'I am getting out of bed right now',
    'Today is going to be a good day',
    'No more snoozing, the day has started',
  ];
  static const _hard = [
    'I am awake, out of bed, and I will not go back to sleep.',
    'The morning is mine: lights on, water first, then the day.',
    'Seven quick steps to the window, open it, and breathe in.',
  ];

  late final String _phrase;
  final _controller = TextEditingController();
  bool _solved = false;

  bool get _caseMatters => widget.difficulty == Difficulty.hard;

  @override
  void initState() {
    super.initState();
    final list = switch (widget.difficulty) {
      Difficulty.easy => _easy,
      Difficulty.medium => _medium,
      Difficulty.hard => _hard,
    };
    _phrase = list[Random().nextInt(list.length)];
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _clean(String s) {
    final t = s.trim().replaceAll(RegExp(r'\s+'), ' ');
    return _caseMatters ? t : t.toLowerCase();
  }

  /// How many characters from the start are correct so far.
  int get _matched {
    final typed = _clean(_controller.text), goal = _clean(_phrase);
    var i = 0;
    while (i < typed.length && i < goal.length && typed[i] == goal[i]) {
      i++;
    }
    return i;
  }

  void _changed(String _) {
    setState(() {});
    if (!_solved && _clean(_controller.text) == _clean(_phrase)) {
      _solved = true;
      FocusScope.of(context).unfocus();
      widget.onSolved();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final typedLength = _clean(_controller.text).length;
    final ok = _matched == typedLength;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          Text(
            'Type this to stop the alarm',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              _phrase,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 24, height: 1.35),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            autofocus: true,
            autocorrect: false,
            enableSuggestions: false,
            enableInteractiveSelection: false, // no paste
            maxLines: null,
            style: const TextStyle(fontSize: 20),
            onChanged: _changed,
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              hintText: 'Start typing',
              errorText: ok ? null : 'Typo: fix the last letters',
              helperText: _caseMatters ? 'Capital letters matter' : null,
            ),
          ),
        ],
      ),
    );
  }
}
