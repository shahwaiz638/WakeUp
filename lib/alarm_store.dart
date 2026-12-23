import 'package:alarm/alarm.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ios_alarms.dart';
import 'models.dart';

/// Keeps the list of alarms, saves it on the phone, and keeps the
/// system alarm schedule in step with it.
class AlarmStore extends ChangeNotifier {
  AlarmStore._();
  static final AlarmStore instance = AlarmStore._();

  static const _listKey = 'alarms';
  static const _nextIdKey = 'nextId';

  final List<WakeAlarm> alarms = [];
  int _nextId = 1;

  /// Hooks used by cloud.dart to report what happened to a partner's alarm.
  void Function(String remoteId, bool enabled)? onRemoteToggled;
  void Function(String remoteId, bool stillEnabled)? onRemoteSolved;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    // Pick up changes saved while the app was in the background.
    await prefs.reload();
    _nextId = prefs.getInt(_nextIdKey) ?? 1;
    final raw = prefs.getString(_listKey);
    alarms.clear();
    if (raw != null && raw.isNotEmpty) {
      try {
        alarms.addAll(WakeAlarm.decodeList(raw));
      } catch (_) {
        // Saved data is unreadable; start with an empty list.
      }
    }
    _sort();
    // Re-arm everything in case the phone restarted or an alarm was missed.
    // Alarms that are ringing or already waiting are left untouched.
    final now = DateTime.now();
    var touched = false;
    for (final a in alarms) {
      if (!a.enabled) continue;
      try {
        if (await Alarm.isRinging(a.id)) continue;
        // iPhone: the alarm went off while the app was closed and the puzzle
        // is still unsolved (for example after tapping "Solve puzzle" on the
        // Lock Screen). Ring inside the app now so the puzzle shows.
        final due = a.ringAt;
        if (defaultTargetPlatform == TargetPlatform.iOS &&
            due != null &&
            now.isAfter(due) &&
            now.difference(due) < const Duration(minutes: 30)) {
          await Alarm.set(
            alarmSettings: _settings(a, now.add(const Duration(seconds: 1))),
          );
          continue;
        }
        final existing = await Alarm.getAlarm(a.id);
        if (existing != null && existing.dateTime.isAfter(now)) continue;
      } catch (e) {
        debugPrint('Could not check alarm ${a.id}: $e');
      }
      await _schedule(a);
      touched = true;
    }
    if (touched) await _persist();
    notifyListeners();
  }

  WakeAlarm? byId(int id) {
    for (final a in alarms) {
      if (a.id == id) return a;
    }
    return null;
  }

  /// A fresh alarm with default settings, not saved yet.
  WakeAlarm draft() {
    final now = DateTime.now();
    return WakeAlarm(id: _nextId, hour: now.hour, minute: now.minute);
  }

  Future<void> save(WakeAlarm alarm) async {
    final i = alarms.indexWhere((a) => a.id == alarm.id);
    if (i >= 0) {
      alarms[i] = alarm;
    } else {
      alarms.add(alarm);
      _nextId = alarm.id + 1;
    }
    alarm.enabled = true;
    _sort();
    await _schedule(alarm);
    await _persist();
    notifyListeners();
  }

  Future<void> setEnabled(WakeAlarm alarm, bool enabled) async {
    alarm.enabled = enabled;
    if (enabled) {
      await _schedule(alarm);
    } else {
      await _unschedule(alarm);
    }
    await _persist();
    notifyListeners();
    final remoteId = alarm.remoteId;
    if (remoteId != null) onRemoteToggled?.call(remoteId, enabled);
  }

  /// Makes the alarms other people set for you match [remote].
  /// Each entry must have [WakeAlarm.remoteId] set; its `id` is ignored.
  Future<void> applyRemote(List<WakeAlarm> remote) async {
    var changed = false;
    final keep = <String>{};
    for (final r in remote) {
      final remoteId = r.remoteId;
      if (remoteId == null) continue;
      keep.add(remoteId);
      final i = alarms.indexWhere((a) => a.remoteId == remoteId);
      final next = WakeAlarm(
        id: i >= 0 ? alarms[i].id : _nextId,
        hour: r.hour,
        minute: r.minute,
        days: {...r.days},
        label: r.label,
        puzzle: r.puzzle,
        difficulty: r.difficulty,
        enabled: r.enabled,
        remoteId: remoteId,
        fromName: r.fromName,
      );
      if (i >= 0) {
        final old = alarms[i];
        final same = old.hour == next.hour &&
            old.minute == next.minute &&
            old.days.length == next.days.length &&
            old.days.containsAll(next.days) &&
            old.label == next.label &&
            old.puzzle == next.puzzle &&
            old.difficulty == next.difficulty &&
            old.enabled == next.enabled &&
            old.fromName == next.fromName;
        if (same) continue;
        alarms[i] = next;
      } else {
        alarms.add(next);
        _nextId++;
      }
      changed = true;
      var ringing = false;
      try {
        ringing = await Alarm.isRinging(next.id);
      } catch (_) {}
      if (ringing) continue; // never touch an alarm that is going off
      if (next.enabled) {
        await _schedule(next);
      } else {
        await _unschedule(next);
      }
    }
    final gone = alarms
        .where((a) => a.remoteId != null && !keep.contains(a.remoteId))
        .toList();
    for (final a in gone) {
      alarms.remove(a);
      await _unschedule(a);
      changed = true;
    }
    if (!changed) return;
    _sort();
    await _persist();
    notifyListeners();
  }

  Future<void> delete(WakeAlarm alarm) async {
    alarms.removeWhere((a) => a.id == alarm.id);
    await _unschedule(alarm);
    await _persist();
    notifyListeners();
  }

  /// Called after the puzzle is solved.
  Future<void> dismissed(int id) async {
    await Alarm.stop(id);
    await IosAlarms.cancel(id);
    final alarm = byId(id);
    if (alarm == null) return;
    if (alarm.repeats) {
      await _schedule(alarm);
    } else {
      alarm.enabled = false;
      alarm.ringAt = null;
    }
    await _persist();
    notifyListeners();
    final remoteId = alarm.remoteId;
    if (remoteId != null) onRemoteSolved?.call(remoteId, alarm.enabled);
  }

  void _sort() {
    alarms.sort(
      (a, b) => (a.hour * 60 + a.minute).compareTo(b.hour * 60 + b.minute),
    );
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_listKey, WakeAlarm.encodeList(alarms));
    await prefs.setInt(_nextIdKey, _nextId);
  }

  String _title(WakeAlarm alarm) => alarm.label.isNotEmpty
      ? alarm.label
      : (alarm.fromPartner ? 'Alarm from ${alarm.fromName}' : 'Wake up');

  AlarmSettings _settings(WakeAlarm alarm, DateTime when) => AlarmSettings(
        id: alarm.id,
        dateTime: when,
        // null = the phone's default alarm sound.
        assetAudioPath: null,
        loopAudio: true,
        vibrate: true,
        warningNotificationOnKill:
            defaultTargetPlatform == TargetPlatform.iOS,
        androidFullScreenIntent: true,
        // Swiping the app away must not silence the alarm.
        androidStopAlarmOnTermination: false,
        volumeSettings: const VolumeSettings.fixed(
          volume: 0.9,
          volumeEnforced: true,
        ),
        notificationSettings: NotificationSettings(
          title: _title(alarm),
          body: 'Open the app and solve the puzzle to stop the alarm.',
          // No stop button and no swipe-to-stop: only the puzzle stops it.
          stopButton: null,
          androidStopAlarmOnDismiss: false,
        ),
      );

  Future<void> _schedule(WakeAlarm alarm) async {
    final when = alarm.nextTime();
    alarm.ringAt = when;
    try {
      await Alarm.set(alarmSettings: _settings(alarm, when));
    } catch (e) {
      debugPrint('Could not schedule alarm ${alarm.id}: $e');
    }
    await IosAlarms.schedule(alarm.id, when, _title(alarm));
  }

  Future<void> _unschedule(WakeAlarm alarm) async {
    alarm.ringAt = null;
    await Alarm.stop(alarm.id);
    await IosAlarms.cancel(alarm.id);
  }
}
