import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../core/dates.dart';
import '../core/store.dart';

/// What happened after some study time was added.
class StudyResult {
  const StudyResult({this.goalReached = false, this.streak = 0, this.wonFreeze = false});
  final bool goalReached, wonFreeze;
  final int streak;

  bool get milestone => goalReached && Streak.milestones.contains(streak);
}

/// A streak that was just broken, and the days that broke it.
class LostStreak {
  const LostStreak(this.days, this.missed);
  final int days;
  final List<DateTime> missed;
}

/// Days in a row on which the student reached the daily goal, as in Duolingo.
///
/// Study time is the time spent reading in the app plus the length of the plan tasks ticked off. Seven
/// days in a row win a "freeze", which saves the streak on a missed day. At most two are kept. One more
/// can be won each day by watching an ad, and a streak that was just lost can be won back the same way.
class Streak extends ChangeNotifier {
  Streak(this._store, {DateTime Function()? now}) : _now = now ?? DateTime.now {
    final m = _store.section('streak');
    goalMinutes = m['goal'] as int? ?? 15;
    freezes = m['freezes'] as int? ?? 0;
    best = m['best'] as int? ?? 0;
    _gift = m['gift'] as String?;
    _repaired = parseDay(m['repaired']);
    (m['days'] as Map? ?? const {}).forEach((k, v) => _seconds['$k'] = v as int);
    _done.addAll([for (final d in m['done'] as List? ?? const []) '$d']);
    _frozen.addAll([for (final d in m['frozen'] as List? ?? const []) '$d']);
    _store.register('streak', () => {
          'goal': goalMinutes,
          'freezes': freezes,
          'best': best,
          'gift': _gift,
          'repaired': _repaired == null ? null : dayKey(_repaired!),
          'days': _seconds,
          'done': _done.toList(),
          'frozen': _frozen.toList(),
        });
    useFreezes();
  }

  static const goals = [5, 10, 15, 30, 45, 60];
  static const milestones = {3, 7, 14, 30, 50, 100, 150, 200, 365};
  static const maxFreezes = 2;

  /// A lost streak can be won back when it had at least [worthSaving] days and not more than [repairDays]
  /// were missed, and not again in the [daysBetweenRepairs] days after that.
  static const worthSaving = 3, repairDays = 2, daysBetweenRepairs = 7;

  final Store _store;
  final DateTime Function() _now;
  final Map<String, int> _seconds = {};
  final Set<String> _done = {}, _frozen = {};
  int goalMinutes = 15, freezes = 0, best = 0;
  String? _gift;
  DateTime? _repaired;

  bool isDone(DateTime day) => _done.contains(dayKey(day));
  bool isFrozen(DateTime day) => _frozen.contains(dayKey(day));
  int minutesOn(DateTime day) => (_seconds[dayKey(day)] ?? 0) ~/ 60;
  int get minutesToday => minutesOn(_now());
  bool get doneToday => isDone(_now());
  double get todayPart => doneToday ? 1 : math.min(1, (_seconds[dayKey(_now())] ?? 0) / (goalMinutes * 60));
  int get totalDays => _done.length;

  int get current {
    final today = dayOf(_now());
    var n = isDone(today) ? 1 : 0;
    for (var d = addDays(today, -1); isDone(d) || isFrozen(d); d = addDays(d, -1)) {
      if (isDone(d)) n++;
    }
    return n;
  }

  /// There is a streak to lose and today's goal is not reached yet.
  bool get atRisk => !doneToday && current > 0;

  /// Covers missed days with freezes. Called when the app starts and when a new day begins.
  void useFreezes() {
    if (_done.isEmpty) return;
    final today = dayOf(_now());
    var d = addDays(today, -1);
    final missed = <String>[];
    while (!isDone(d) && !isFrozen(d) && missed.length <= maxFreezes) {
      missed.add(dayKey(d));
      d = addDays(d, -1);
    }
    if (missed.isEmpty || missed.length > freezes) return;
    _frozen.addAll(missed);
    freezes -= missed.length;
    _changed();
  }

  /// One extra freeze a day, until the student has as many as can be kept.
  bool get canGetFreeze => current > 0 && freezes < maxFreezes && _gift != dayKey(_now());

  void giveFreeze() {
    if (!canGetFreeze) return;
    freezes++;
    _gift = dayKey(_now());
    _changed();
  }

  bool canRepairOn(DateTime day) => _repaired == null || daysBetween(_repaired!, day) >= daysBetweenRepairs;

  /// The streak that can still be won back today, or null.
  LostStreak? get lost {
    if (!canRepairOn(_now())) return null;
    var d = addDays(dayOf(_now()), -1);
    final missed = <DateTime>[];
    for (; !isDone(d) && !isFrozen(d); d = addDays(d, -1)) {
      missed.add(d);
      if (missed.length > repairDays) return null;
    }
    var n = 0;
    for (; isDone(d) || isFrozen(d); d = addDays(d, -1)) {
      if (isDone(d)) n++;
    }
    return missed.isEmpty || n < worthSaving ? null : LostStreak(n, missed);
  }

  /// Counts the missed days as frozen, so the streak goes on.
  void repair() {
    final l = lost;
    if (l == null) return;
    _frozen.addAll(l.missed.map(dayKey));
    _repaired = dayOf(_now());
    best = math.max(best, current);
    _changed();
  }

  StudyResult add(Duration time) {
    if (time <= Duration.zero) return const StudyResult();
    useFreezes();
    final key = dayKey(_now());
    _seconds[key] = (_seconds[key] ?? 0) + time.inSeconds;
    var result = const StudyResult();
    if (!_done.contains(key) && _seconds[key]! >= goalMinutes * 60) {
      _done.add(key);
      final n = current;
      best = math.max(best, n);
      final won = n % 7 == 0 && freezes < maxFreezes;
      if (won) freezes++;
      result = StudyResult(goalReached: true, streak: n, wonFreeze: won);
    }
    _trim();
    _changed();
    return result;
  }

  /// Takes back the minutes of a task that was ticked by mistake. A day that already counts stays.
  void takeBack(Duration time) {
    final key = dayKey(_now());
    _seconds[key] = math.max(0, (_seconds[key] ?? 0) - time.inSeconds);
    _changed();
  }

  void setGoal(int minutes) {
    goalMinutes = minutes;
    _changed();
  }

  /// Minutes are only shown for recent weeks; the days themselves are kept for good.
  void _trim() {
    if (_seconds.length <= 120) return;
    final oldest = _seconds.keys.toList()..sort();
    oldest.take(_seconds.length - 120).forEach(_seconds.remove);
  }

  void _changed() {
    _store.save();
    notifyListeners();
  }
}
