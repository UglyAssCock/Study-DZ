import 'package:flutter_test/flutter_test.dart';
import 'package:study_dz/core/dates.dart';
import 'package:study_dz/core/store.dart';
import 'package:study_dz/data/streak.dart';

import 'support.dart';

void main() {
  late DateTime now;
  late Store store;
  late Streak s;

  setUp(() {
    now = DateTime(2026, 12, 1, 18);
    store = Store(tempDir());
    s = Streak(store, now: () => now);
  });

  void nextDay([int n = 1]) => now = DateTime(now.year, now.month, now.day + n, 18);
  StudyResult reachGoal() => s.add(Duration(minutes: s.goalMinutes));

  test('a day counts once the daily goal is reached, and only once', () {
    expect(s.current, 0);
    expect(s.atRisk, isFalse);
    expect(s.add(const Duration(minutes: 10)).goalReached, isFalse);
    expect(s.todayPart, closeTo(10 / 15, 1e-9));
    final r = s.add(const Duration(minutes: 5));
    expect((r.goalReached, r.streak), (true, 1));
    expect(s.add(const Duration(minutes: 30)).goalReached, isFalse);
    expect((s.current, s.minutesToday, s.doneToday), (1, 45, true));
  });

  test('consecutive days add up and a missed day starts again', () {
    for (var i = 0; i < 4; i++) {
      reachGoal();
      nextDay();
    }
    expect((s.current, s.atRisk), (4, true)); // today is not over yet
    nextDay();
    expect((s.current, s.atRisk), (0, false));
    reachGoal();
    expect((s.current, s.best, s.totalDays), (1, 4, 5));
  });

  test('seven days win a freeze that saves a missed day', () {
    late StudyResult r;
    for (var i = 0; i < 7; i++) {
      r = reachGoal();
      nextDay();
    }
    expect((r.streak, r.wonFreeze, r.milestone, s.freezes), (7, true, true, 1));
    nextDay(); // one whole day without studying
    s.useFreezes();
    expect((s.current, s.freezes), (7, 0));
    expect(s.isFrozen(addDays(now, -1)), isTrue);
    expect(reachGoal().streak, 8);
  });

  test('freezes are not wasted when they cannot save the streak', () {
    for (var i = 0; i < 7; i++) {
      reachGoal();
      nextDay();
    }
    nextDay(2); // three days missed, one freeze
    s.useFreezes();
    expect((s.current, s.freezes), (0, 1));
  });

  test('at most two freezes are kept', () {
    for (var i = 0; i < 35; i++) {
      reachGoal();
      nextDay();
    }
    expect((s.current, s.freezes), (35, 2));
  });

  test('a task ticked by mistake gives its minutes back, but not a day already won', () {
    s.add(const Duration(minutes: 10));
    s.takeBack(const Duration(minutes: 4));
    expect(s.minutesToday, 6);
    s.add(const Duration(minutes: 20));
    s.takeBack(const Duration(minutes: 60));
    expect((s.minutesToday, s.doneToday), (0, true));
  });

  test('the end of the month, of the year and of winter time change nothing', () {
    now = DateTime(2027, 2, 26, 23, 59);
    for (var i = 0; i < 40; i++) {
      reachGoal();
      nextDay();
    }
    expect(s.current, 40);
  });

  test('everything is still there after a restart', () async {
    s.setGoal(5);
    reachGoal();
    nextDay();
    reachGoal();
    await store.flush();
    final again = Streak(Store(store.dir), now: () => now);
    expect((again.goalMinutes, again.current, again.best, again.minutesToday), (5, 2, 2, 5));
  });
}
