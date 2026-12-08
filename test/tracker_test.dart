import 'package:coded/tracker.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Tracker tracker;
  DateTime date(int day) => DateTime(2026, 12, day, 17);
  String log(int day, [int number = 1]) => tracker.logSolve(
    number: number,
    name: 'Two Sum',
    difficulty: 'easy',
    now: date(day),
  );
  setUp(() => tracker = Tracker());

  test('extra solves replay the daily reference and are never banked', () {
    expect(log(1), 'eva');
    expect(log(1, 2), 'eva');
    expect(tracker.todayCount(date(1)), 2);
    expect(tracker.streak(date(1)), 1);
    expect(tracker.streak(date(2)), 1);
    expect(tracker.catchUpRemaining(date(3)), 2);
    expect(tracker.streak(date(4)), 0);
  });

  test('one missed day can be earned back, preserving the actual history', () {
    for (final day in [1, 2, 3, 4, 5]) {
      log(day);
    }
    expect(tracker.catchUpRemaining(date(7)), 2);
    log(7);
    expect(tracker.catchUpRemaining(date(7)), 1);
    expect(tracker.streak(date(7)), 5);
    expect(log(7, 2), 'gypsy');
    expect(tracker.streak(date(7)), 7);
    expect(tracker.catchUpRemaining(date(7)), 0);
    expect(tracker.todayCount(date(6)), 0);
    expect(log(7, 3), 'gypsy');
    expect(tracker.nextMilestone(date(7)), 14);
  });

  test('first solve on a failed catch-up day starts a fresh streak', () {
    log(1);
    log(2);
    log(4);
    log(5);
    expect(tracker.streak(date(5)), 2);
    log(8);
    log(8, 2);
    expect(tracker.streak(date(8)), 1);
  });

  test('milestones passed during catch-up also unlock a reference', () {
    for (var day = 1; day <= 6; day++) {
      log(day);
    }
    log(8);
    expect(log(8, 2), 'gypsy');
    expect(tracker.streak(date(8)), 8);
  });

  test(
    'previews persist and reserve the remaining unseen unit for milestones',
    () {
      log(1);
      tracker.recordSeen(['gypsy']); // Seen in an older preview-only build.
      expect(() => tracker.preview('gypsy'), throwsStateError);
      tracker.preview('eva');
      expect(tracker.todayCount(date(1)), 1);
      tracker = Tracker.fromJson(tracker.toJson());
      expect(tracker.seen, {'eva', 'gypsy'});
      expect(tracker.unit, 'eva');
      expect(tracker.unlocked, {'eva'});
      expect(tracker.solves.single.difficulty, 'Easy');
      for (var day = 2; day < 7; day++) {
        expect(log(day), 'eva');
      }
      expect(log(7), 'sazabi');
      expect(tracker.solves.first.at, date(7));
    },
  );

  test('invalid solves leave the tracker unchanged', () {
    expect(() => log(1, 0), throwsArgumentError);
    expect(tracker.solves, isEmpty);
    expect(tracker.seen, isEmpty);
  });
}
