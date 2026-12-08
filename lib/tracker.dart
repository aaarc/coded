import 'dart:convert';

const referenceIds = ['eva', 'gypsy', 'sazabi'];
const _difficulties = ['Easy', 'Medium', 'Hard'];
const _milestones = [7, 14, 30, 60, 90, 180, 365];

class Solve {
  const Solve({
    required this.number,
    required this.name,
    required this.difficulty,
    required this.at,
    required this.unit,
  });

  final int number;
  final String name;
  final String difficulty;
  final DateTime at;
  final String unit;

  Map<String, Object> _toMap() => {
    'number': number,
    'name': name,
    'difficulty': difficulty,
    'at': at.toIso8601String(),
    'unit': unit,
  };
}

// Use the civil calendar day to keep daylight-saving transitions out of the
// streak arithmetic. Logged times are stored as local wall-clock values.
int _day(DateTime date) =>
    DateTime.utc(date.year, date.month, date.day).millisecondsSinceEpoch ~/
    Duration.millisecondsPerDay;

class Tracker {
  Tracker();

  final List<Solve> _solves = [];
  final Set<String> _seen = {};
  final Map<int, int> _counts = {};
  String _unit = referenceIds.first;

  List<Solve> get solves => List.unmodifiable(_solves);
  Set<String> get seen => Set.unmodifiable(_seen);
  Set<String> get unlocked =>
      _solves.map((s) => s.unit).where(referenceIds.contains).toSet();
  String get unit => _unit;

  Tracker.fromJson(String source) {
    final json = jsonDecode(source) as Map<String, dynamic>;
    for (final row in json['solves'] as List? ?? const []) {
      final solve = Solve(
        number: row['number'] as int,
        name: row['name'] as String,
        difficulty: row['difficulty'] as String,
        at: DateTime.parse(row['at'] as String).toLocal(),
        unit: row['unit'] as String? ?? referenceIds.first,
      );
      _solves.add(solve);
      _counts.update(_day(solve.at), (n) => n + 1, ifAbsent: () => 1);
      _seen.add(solve.unit);
    }
    _solves.sort((a, b) => b.at.compareTo(a.at));
    _seen.addAll((json['seen'] as List? ?? []).whereType<String>());
    final selected = json['unit'];
    if (selected is String && unlocked.contains(selected)) {
      _unit = selected;
    } else if (_solves.isNotEmpty) {
      _unit = _solves.first.unit;
    }
  }

  String toJson() => jsonEncode({
    'version': 1,
    'unit': _unit,
    'seen': _seen.toList(),
    'solves': _solves.map((s) => s._toMap()).toList(),
  });

  void recordSeen(Iterable<String> ids) =>
      _seen.addAll(ids.where(referenceIds.contains));

  void preview(String unit) {
    if (!unlocked.contains(unit)) throw StateError('Animation is locked');
    _seen.add(unit);
    _unit = unit;
  }

  int todayCount([DateTime? now]) => _counts[_day(now ?? DateTime.now())] ?? 0;

  int streak([DateTime? now]) => _status(now ?? DateTime.now()).days;

  int catchUpRemaining([DateTime? now]) =>
      _status(now ?? DateTime.now()).remaining;

  int nextMilestone([DateTime? now]) => _nextAfter(streak(now));

  int _nextAfter(int length) => _milestones.firstWhere(
    (milestone) => milestone > length,
    orElse: () => (length ~/ 365 + 1) * 365,
  );

  ({int days, int remaining}) _status(DateTime now) {
    final today = _day(now);
    final past = _counts.keys.where((day) => day < today).toList()..sort();
    var length = 0;
    int? previous;
    for (final day in past) {
      final gap = previous == null ? 0 : day - previous;
      if (gap == 1 || (gap == 2 && _counts[day]! >= 2)) {
        length += gap;
      } else {
        length = 1;
      }
      previous = day;
    }
    final count = _counts[today] ?? 0;
    final gap = previous == null ? 0 : today - previous;
    if (gap == 1) return (days: length + (count > 0 ? 1 : 0), remaining: 0);
    if (gap == 2) {
      if (count < 2) return (days: length, remaining: 2 - count);
      return (days: length + 2, remaining: 0);
    }
    return (days: count > 0 ? 1 : 0, remaining: 0);
  }

  String logSolve({
    required int number,
    required String name,
    required String difficulty,
    DateTime? now,
  }) {
    if (number < 1) throw ArgumentError.value(number, 'number');
    final title = name.trim();
    if (title.isEmpty) throw ArgumentError.value(name, 'name');
    final level = _difficulties.firstWhere(
      (value) => value.toLowerCase() == difficulty.trim().toLowerCase(),
      orElse: () => throw ArgumentError.value(difficulty, 'difficulty'),
    );
    final at = (now ?? DateTime.now()).toLocal();
    final day = _day(at);
    final milestone = nextMilestone(at);
    final count = _counts.update(day, (n) => n + 1, ifAbsent: () => 1);
    final reachedMilestone = streak(at) >= milestone;
    final latest = _solves.where((s) => !s.at.isAfter(at)).firstOrNull;
    final earned = unlocked;
    final known = referenceIds.where(earned.contains).toList();
    final locked = referenceIds.where((id) => !earned.contains(id));
    if (reachedMilestone && locked.isNotEmpty) {
      _unit = locked.firstWhere(
        (id) => !_seen.contains(id),
        orElse: () => locked.first,
      );
    } else if (count > 1 && latest != null && _day(latest.at) == day) {
      _unit = latest.unit;
    } else if (known.isNotEmpty) {
      final index = known.indexOf(latest?.unit ?? '');
      _unit = known[(index + 1) % known.length];
    } else {
      _unit = referenceIds.first;
    }
    _seen.add(_unit);
    final solve = Solve(
      number: number,
      name: title,
      difficulty: level,
      at: at,
      unit: _unit,
    );
    final insertion = _solves.indexWhere((s) => !s.at.isAfter(at));
    _solves.insert(insertion < 0 ? _solves.length : insertion, solve);
    return _unit;
  }
}
