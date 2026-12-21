import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../models.dart';

/// Shake the phone hard. Easy: 20 shakes.  Medium: 40.  Hard: 70.
class ShakePuzzle extends StatefulWidget {
  const ShakePuzzle({
    super.key,
    required this.difficulty,
    required this.onSolved,
  });

  final Difficulty difficulty;
  final VoidCallback onSolved;

  @override
  State<ShakePuzzle> createState() => _ShakePuzzleState();
}

class _ShakePuzzleState extends State<ShakePuzzle> {
  static const _gravity = 9.81;
  // How far above/below normal gravity counts as a shake (m/s²).
  static const _threshold = 9.0;
  static const _gap = Duration(milliseconds: 220);

  late final int _target = switch (widget.difficulty) {
    Difficulty.easy => 20,
    Difficulty.medium => 40,
    Difficulty.hard => 70,
  };

  StreamSubscription<AccelerometerEvent>? _sub;
  DateTime _last = DateTime.fromMillisecondsSinceEpoch(0);
  int _count = 0;
  bool _sensorFailed = false;

  @override
  void initState() {
    super.initState();
    _sub = accelerometerEventStream(
      samplingPeriod: SensorInterval.gameInterval,
    ).listen(
      _onEvent,
      onError: (Object _) {
        if (mounted) setState(() => _sensorFailed = true);
      },
      cancelOnError: true,
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _onEvent(AccelerometerEvent e) {
    if (_count >= _target) return;
    final force = sqrt(e.x * e.x + e.y * e.y + e.z * e.z);
    if ((force - _gravity).abs() < _threshold) return;
    final now = DateTime.now();
    if (now.difference(_last) < _gap) return;
    _last = now;
    setState(() => _count++);
    if (_count >= _target) widget.onSolved();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final left = _target - _count;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.vibration, size: 64, color: scheme.primary),
        const SizedBox(height: 16),
        Text(
          '$left',
          style: const TextStyle(fontSize: 96, fontWeight: FontWeight.w300),
        ),
        Text(
          'shakes to go',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 24),
        LinearProgressIndicator(
          value: _count / _target,
          minHeight: 12,
          borderRadius: BorderRadius.circular(6),
        ),
        if (_sensorFailed) ...[
          const SizedBox(height: 24),
          const Text('This phone has no motion sensor.'),
          const SizedBox(height: 8),
          // Never leave someone stuck with an alarm they cannot stop.
          FilledButton(
            onPressed: widget.onSolved,
            child: const Text('Stop alarm'),
          ),
        ],
      ],
    );
  }
}
