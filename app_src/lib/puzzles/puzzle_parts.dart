import 'package:flutter/material.dart';

/// Row of dots showing how many rounds are finished.
class PuzzleProgress extends StatelessWidget {
  const PuzzleProgress({super.key, required this.done, required this.total});

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < total; i++)
          Container(
            width: 14,
            height: 14,
            margin: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < done ? scheme.primary : scheme.surfaceContainerHighest,
            ),
          ),
      ],
    );
  }
}
