import 'package:flutter/material.dart';

import 'alarm_store.dart';
import 'models.dart';
import 'ring_screen.dart';
import 'theme.dart';
import 'time_wheel.dart';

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
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(
          widget.heading ?? (widget.isNew ? 'new alarm ⏰' : 'edit alarm ✏️'),
          style: Cute.title.copyWith(fontSize: 22),
        ),
        actions: [
          if (!widget.isNew)
            IconButton(
              tooltip: 'Delete',
              icon: const Text('🗑️', style: TextStyle(fontSize: 22)),
              onPressed: _delete,
            ),
          const SizedBox(width: 6),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: FilledButton(
            onPressed: _save,
            style: FilledButton.styleFrom(
              backgroundColor: Cute.pink,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(60),
              shape: const StadiumBorder(),
              textStyle: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            child: const Text('save it 💖'),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        children: [
          TimeWheel(
            hour: alarm.hour,
            minute: alarm.minute,
            onChanged: (h, m) {
              alarm.hour = h;
              alarm.minute = m;
            },
          ),
          const SizedBox(height: 22),
          const Text('repeat', style: Cute.section),
          const SizedBox(height: 10),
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
          const SizedBox(height: 22),
          const Text('puzzle', style: Cute.section),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final p in PuzzleType.values)
                _Pill(
                  label: '${puzzleEmoji[p.index]} ${puzzleNames[p]}',
                  selected: alarm.puzzle == p,
                  color: Cute.pastel(p.index),
                  onTap: () => setState(() => alarm.puzzle = p),
                ),
            ],
          ),
          const SizedBox(height: 22),
          const Text('how hard', style: Cute.section),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final d in Difficulty.values)
                _Pill(
                  label: '${difficultyEmoji[d.index]} ${difficultyNames[d]}',
                  selected: alarm.difficulty == d,
                  color: Cute.pastel(d.index + 2),
                  onTap: () => setState(() => alarm.difficulty = d),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: _tryPuzzle,
              style: TextButton.styleFrom(foregroundColor: Cute.pink),
              child: const Text(
                'try this puzzle 👀',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _label,
            maxLength: 30,
            textCapitalization: TextCapitalization.sentences,
            style: const TextStyle(fontWeight: FontWeight.w700),
            decoration: InputDecoration(
              hintText: 'name it (optional)',
              filled: true,
              fillColor: Cute.cloud,
              counterText: '',
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide.none,
              ),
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
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 42,
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? Cute.pink : Cute.cloud,
        ),
        child: Text(
          letter,
          style: TextStyle(
            fontWeight: FontWeight.w900,
            color: selected ? Colors.white : Cute.soft,
          ),
        ),
      ),
    );
  }
}

/// A rounded, tappable choice. The chosen one gets a dark outline.
class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? color : Cute.cloud,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? Cute.ink : Colors.transparent,
            width: 2,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: selected ? Cute.ink : Cute.soft,
          ),
        ),
      ),
    );
  }
}
