import 'dart:async';

import 'package:flutter/material.dart';

import 'alarm_store.dart';
import 'models.dart';
import 'puzzles/math_puzzle.dart';
import 'puzzles/memory_puzzle.dart';
import 'puzzles/shake_puzzle.dart';
import 'puzzles/typing_puzzle.dart';

/// Shown while an alarm rings. The only way out is solving the puzzle.
/// Also used (with [RingScreen.preview]) to try a puzzle from the edit screen.
class RingScreen extends StatefulWidget {
  const RingScreen({super.key, required int alarmId})
      : alarmId = alarmId, // ignore: prefer_initializing_formals
        previewPuzzle = null,
        previewDifficulty = null;

  const RingScreen.preview({
    super.key,
    required PuzzleType puzzle,
    required Difficulty difficulty,
  })  : alarmId = null,
        previewPuzzle = puzzle,
        previewDifficulty = difficulty;

  final int? alarmId;
  final PuzzleType? previewPuzzle;
  final Difficulty? previewDifficulty;

  bool get isPreview => alarmId == null;

  @override
  State<RingScreen> createState() => _RingScreenState();
}

class _RingScreenState extends State<RingScreen> {
  late final WakeAlarm? _alarm = widget.alarmId == null
      ? null
      : AlarmStore.instance.byId(widget.alarmId!);
  late final PuzzleType _puzzle =
      widget.previewPuzzle ?? _alarm?.puzzle ?? PuzzleType.math;
  late final Difficulty _difficulty =
      widget.previewDifficulty ?? _alarm?.difficulty ?? Difficulty.easy;

  Timer? _clock;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(
      const Duration(seconds: 10),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  Future<void> _solved() async {
    if (_done) return;
    _done = true;
    final id = widget.alarmId;
    if (id != null) await AlarmStore.instance.dismissed(id);
    if (mounted) Navigator.of(context).pop();
  }

  String get _now {
    final t = TimeOfDay.now();
    final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m ${t.period == DayPeriod.am ? 'AM' : 'PM'}';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final Widget puzzle = switch (_puzzle) {
      PuzzleType.math => MathPuzzle(difficulty: _difficulty, onSolved: _solved),
      PuzzleType.memory =>
        MemoryPuzzle(difficulty: _difficulty, onSolved: _solved),
      PuzzleType.shake =>
        ShakePuzzle(difficulty: _difficulty, onSolved: _solved),
      PuzzleType.typing =>
        TypingPuzzle(difficulty: _difficulty, onSolved: _solved),
    };
    final label = _alarm?.label ?? '';
    return PopScope(
      // While ringing, the back button does nothing.
      canPop: widget.isPreview,
      child: Scaffold(
        appBar: widget.isPreview
            ? AppBar(title: const Text('puzzle preview 👀'))
            : null,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                if (!widget.isPreview) ...[
                  Text(
                    _now,
                    style: TextStyle(
                      fontSize: 52,
                      fontWeight: FontWeight.w900,
                      color: scheme.primary,
                    ),
                  ),
                  Text(
                    label.isEmpty ? 'wakey wakey ☀️ solve it to stop' : label,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Expanded(child: puzzle),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
