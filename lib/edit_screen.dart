import 'package:flutter/material.dart';

import 'alarm_store.dart';
import 'models.dart';
import 'ring_screen.dart';

/// Add or change one alarm. Everything fits on one screen.
class EditScreen extends StatefulWidget {
  const EditScreen({
    super.key,
    required this.alarm,
    required this.isNew,
    this.heading,
    this.onSave,
    this.onDelete,
  });

  final WakeAlarm alarm;
  final bool isNew;

  /// Used when setting an alarm for someone else. When [onSave]/[onDelete]
  /// are left out, the alarm is saved on this phone.
  final String? heading;
  final Future<void> Function(WakeAlarm alarm)? onSave;
  final Future<void> Function(WakeAlarm alarm)? onDelete;

  @override
  State<EditScreen> createState() => _EditScreenState();
}

class _EditScreenState extends State<EditScreen> {
  late final WakeAlarm alarm = widget.alarm;
  late final TextEditingController _label =
      TextEditingController(text: alarm.label);

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: alarm.hour, minute: alarm.minute),
    );
    if (picked == null) return;
    setState(() {
      alarm.hour = picked.hour;
      alarm.minute = picked.minute;
    });
  }

  Future<void> _save() async {
    alarm.label = _label.text.trim();
    try {
      await (widget.onSave ?? AlarmStore.instance.save)(alarm);
    } catch (e) {
      _fail('Could not save the alarm.');
      return;
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    try {
      await (widget.onDelete ?? AlarmStore.instance.delete)(alarm);
    } catch (e) {
      _fail('Could not delete the alarm.');
      return;
    }
    if (mounted) Navigator.of(context).pop();
  }

  void _fail(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _tryPuzzle() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RingScreen.preview(
          puzzle: alarm.puzzle,
          difficulty: alarm.difficulty,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final titles = Theme.of(context).textTheme.titleSmall;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.heading ?? (widget.isNew ? 'New alarm' : 'Edit alarm'),
        ),
        actions: [
          if (!widget.isNew)
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: FilledButton(
            onPressed: _save,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
            ),
            child: const Text('Save'),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: _pickTime,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      alarm.timeText,
                      style: TextStyle(
                        fontSize: 76,
                        fontWeight: FontWeight.w300,
                        color: scheme.primary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(alarm.amPm, style: const TextStyle(fontSize: 22)),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text('Repeat', style: titles),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var d = 1; d <= 7; d++)
                _DayDot(
                  letter: dayLetters[d - 1],
                  selected: alarm.days.contains(d),
                  onTap: () => setState(() {
                    if (!alarm.days.remove(d)) alarm.days.add(d);
                  }),
                ),
            ],
          ),
          const SizedBox(height: 24),
          Text('Puzzle', style: titles),
          const SizedBox(height: 8),
          SegmentedButton<PuzzleType>(
            showSelectedIcon: false,
            segments: [
              for (final p in PuzzleType.values)
                ButtonSegment(value: p, label: Text(puzzleNames[p]!)),
            ],
            selected: {alarm.puzzle},
            onSelectionChanged: (s) => setState(() => alarm.puzzle = s.first),
          ),
          const SizedBox(height: 24),
          Text('Difficulty', style: titles),
          const SizedBox(height: 8),
          SegmentedButton<Difficulty>(
            showSelectedIcon: false,
            segments: [
              for (final d in Difficulty.values)
                ButtonSegment(value: d, label: Text(difficultyNames[d]!)),
            ],
            selected: {alarm.difficulty},
            onSelectionChanged: (s) =>
                setState(() => alarm.difficulty = s.first),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _tryPuzzle,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Try this puzzle'),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _label,
            maxLength: 30,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Label (optional)',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
    );
  }
}

class _DayDot extends StatelessWidget {
  const _DayDot({
    required this.letter,
    required this.selected,
    required this.onTap,
  });

  final String letter;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? scheme.primary : scheme.surfaceContainerHighest,
        ),
        child: Text(
          letter,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
