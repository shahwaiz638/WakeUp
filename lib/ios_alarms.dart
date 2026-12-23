import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// iPhone only (iOS 26+): asks Apple's AlarmKit to show the alarm on the Lock
/// Screen with a "Solve puzzle" button, the way the Clock app does.
/// A few backup alerts follow one minute apart until the puzzle is solved.
/// On Android and older iPhones every call quietly does nothing.
class IosAlarms {
  static const _channel = MethodChannel('wakey/alarmkit');

  /// Extra alerts after the first one.
  static const backups = 3;

  static bool get _ios => defaultTargetPlatform == TargetPlatform.iOS;

  // AlarmKit wants UUIDs; build stable ones from the alarm id and slot.
  static List<String> _ids(int alarmId) => [
        for (var slot = 0; slot <= backups; slot++)
          '00000000-0000-4000-8000-'
              '${(alarmId * 16 + slot).toRadixString(16).padLeft(12, '0')}',
      ];

  static Future<void> schedule(int alarmId, DateTime at, String title) async {
    if (!_ios) return;
    try {
      await _channel.invokeMethod<bool>('schedule', {
        'ids': _ids(alarmId),
        'times': [
          for (var slot = 0; slot <= backups; slot++)
            at.add(Duration(minutes: slot)).millisecondsSinceEpoch,
        ],
        'title': title,
      });
    } catch (e) {
      debugPrint('AlarmKit schedule failed: $e');
    }
  }

  static Future<void> cancel(int alarmId) async {
    if (!_ios) return;
    try {
      await _channel.invokeMethod<bool>('cancel', {'ids': _ids(alarmId)});
    } catch (e) {
      debugPrint('AlarmKit cancel failed: $e');
    }
  }
}
