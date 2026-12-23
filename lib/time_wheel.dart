import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'theme.dart';

/// Three scroll wheels: hour, minute, AM/PM.
class TimeWheel extends StatefulWidget {
  const TimeWheel({
    super.key,
    required this.hour,
    required this.minute,
    required this.onChanged,
  });

  /// 24-hour values.
  final int hour;
  final int minute;
  final void Function(int hour, int minute) onChanged;

  @override
  State<TimeWheel> createState() => _TimeWheelState();
}

class _TimeWheelState extends State<TimeWheel> {
  late int _hour12 = widget.hour % 12 == 0 ? 12 : widget.hour % 12;
  late int _minute = widget.minute;
  late bool _pm = widget.hour >= 12;

  late final _hourCtl = FixedExtentScrollController(initialItem: _hour12 - 1);
  late final _minuteCtl = FixedExtentScrollController(initialItem: _minute);
  late final _amPmCtl = FixedExtentScrollController(initialItem: _pm ? 1 : 0);

  @override
  void dispose() {
    _hourCtl.dispose();
    _minuteCtl.dispose();
    _amPmCtl.dispose();
    super.dispose();
  }

  void _emit() {
    final hour24 = (_hour12 % 12) + (_pm ? 12 : 0);
    widget.onChanged(hour24, _minute);
  }

  Widget _wheel({
    required FixedExtentScrollController controller,
    required List<String> labels,
    required bool looping,
    required ValueChanged<int> onPicked,
  }) {
    return Expanded(
      child: CupertinoPicker(
        scrollController: controller,
        itemExtent: 54,
        looping: looping,
        diameterRatio: 1.25,
        squeeze: 1.05,
        selectionOverlay: const SizedBox.shrink(),
        onSelectedItemChanged: (i) {
          onPicked(i);
          _emit();
        },
        children: [
          for (final label in labels)
            Center(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.w900,
                  color: Cute.ink,
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 200,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Cute.pastels[1],
        borderRadius: BorderRadius.circular(36),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // The pill that marks the chosen time.
          Container(
            height: 60,
            margin: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
            ),
          ),
          Row(
            children: [
              _wheel(
                controller: _hourCtl,
                labels: [for (var h = 1; h <= 12; h++) '$h'],
                looping: true,
                onPicked: (i) => _hour12 = i + 1,
              ),
              const Text(
                ':',
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w900,
                  color: Cute.ink,
                ),
              ),
              _wheel(
                controller: _minuteCtl,
                labels: [
                  for (var m = 0; m < 60; m++) m.toString().padLeft(2, '0'),
                ],
                looping: true,
                onPicked: (i) => _minute = i,
              ),
              _wheel(
                controller: _amPmCtl,
                labels: const ['AM', 'PM'],
                looping: false,
                onPicked: (i) => _pm = i == 1,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
