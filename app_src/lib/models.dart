import 'dart:convert';

enum PuzzleType { math, memory, shake, typing }

enum Difficulty { easy, medium, hard }

const puzzleNames = {
  PuzzleType.math: 'Math',
  PuzzleType.memory: 'Memory',
  PuzzleType.shake: 'Shake',
  PuzzleType.typing: 'Typing',
};

const difficultyNames = {
  Difficulty.easy: 'Easy',
  Difficulty.medium: 'Medium',
  Difficulty.hard: 'Hard',
};

const dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
const dayShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// One alarm as the user sees it.
class WakeAlarm {
  WakeAlarm({
    required this.id,
    required this.hour,
    required this.minute,
    Set<int>? days,
    this.label = '',
    this.puzzle = PuzzleType.math,
    this.difficulty = Difficulty.easy,
    this.enabled = true,
    this.remoteId,
    this.fromName = '',
    this.ringAt,
  }) : days = days ?? <int>{};

  final int id;
  int hour;
  int minute;

  /// Weekdays the alarm repeats on, 1 = Monday ... 7 = Sunday.
  /// Empty means it rings once.
  Set<int> days;
  String label;
  PuzzleType puzzle;
  Difficulty difficulty;
  bool enabled;

  /// Set when someone else created this alarm for you: the id of the shared
  /// alarm online, and that person's name.
  String? remoteId;
  String fromName;

  bool get fromPartner => remoteId != null;

  /// When this alarm is next due. Still in the past = it went off and the
  /// puzzle has not been solved yet.
  DateTime? ringAt;

  bool get repeats => days.isNotEmpty;

  String get timeText {
    final h = hour % 12 == 0 ? 12 : hour % 12;
    final m = minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String get amPm => hour < 12 ? 'AM' : 'PM';

  String get daysText {
    if (days.isEmpty) return 'Once';
    if (days.length == 7) return 'Every day';
    if (days.length == 5 && !days.contains(6) && !days.contains(7)) {
      return 'Weekdays';
    }
    if (days.length == 2 && days.contains(6) && days.contains(7)) {
      return 'Weekends';
    }
    final sorted = days.toList()..sort();
    return sorted.map((d) => dayShort[d - 1]).join(' ');
  }

  String get summary =>
      '$daysText  ·  ${puzzleNames[puzzle]} (${difficultyNames[difficulty]})';

  /// The next moment this alarm should ring, strictly after [from].
  DateTime nextTime([DateTime? from]) {
    final now = from ?? DateTime.now();
    for (var i = 0; i <= 7; i++) {
      final d = DateTime(now.year, now.month, now.day + i, hour, minute);
      if (d.isAfter(now) && (days.isEmpty || days.contains(d.weekday))) {
        return d;
      }
    }
    return DateTime(now.year, now.month, now.day + 1, hour, minute);
  }

  WakeAlarm copy() => WakeAlarm(
        id: id,
        hour: hour,
        minute: minute,
        days: {...days},
        label: label,
        puzzle: puzzle,
        difficulty: difficulty,
        enabled: enabled,
        remoteId: remoteId,
        fromName: fromName,
        ringAt: ringAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'hour': hour,
        'minute': minute,
        'days': days.toList(),
        'label': label,
        'puzzle': puzzle.name,
        'difficulty': difficulty.name,
        'enabled': enabled,
        'remoteId': remoteId,
        'fromName': fromName,
        'ringAt': ringAt?.millisecondsSinceEpoch,
      };

  factory WakeAlarm.fromJson(Map<String, dynamic> j) => WakeAlarm(
        id: j['id'] as int,
        hour: j['hour'] as int,
        minute: j['minute'] as int,
        days: (j['days'] as List).map((e) => e as int).toSet(),
        label: (j['label'] as String?) ?? '',
        puzzle: PuzzleType.values.firstWhere(
          (p) => p.name == j['puzzle'],
          orElse: () => PuzzleType.math,
        ),
        difficulty: Difficulty.values.firstWhere(
          (d) => d.name == j['difficulty'],
          orElse: () => Difficulty.easy,
        ),
        enabled: (j['enabled'] as bool?) ?? true,
        remoteId: j['remoteId'] as String?,
        fromName: (j['fromName'] as String?) ?? '',
        ringAt: j['ringAt'] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(j['ringAt'] as int),
      );

  static String encodeList(List<WakeAlarm> list) =>
      jsonEncode(list.map((a) => a.toJson()).toList());

  static List<WakeAlarm> decodeList(String raw) => (jsonDecode(raw) as List)
      .map((e) => WakeAlarm.fromJson(e as Map<String, dynamic>))
      .toList();
}
