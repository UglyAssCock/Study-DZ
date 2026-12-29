import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../core/dates.dart';
import '../core/store.dart';
import 'coefficients.dart';
import 'curriculum.dart';
import 'library.dart';
import 'progress.dart';
import 'school_calendar.dart';
import 'study_file.dart';

enum Pace {
  light(1),
  steady(2),
  strong(3);

  const Pace(this.sessions);

  /// Sessions per study day.
  final int sessions;
}

enum TaskKind { learn, practise, exam, official, review }

class PlanTask {
  const PlanTask(this.id, this.subject, this.kind, this.minutes, {this.extra = false});
  final String id, subject;
  final TaskKind kind;
  final int minutes;

  /// Added by the student rather than by the plan.
  final bool extra;

  Map<String, dynamic> toJson() => {'id': id, 's': subject, 'k': kind.name, 'm': minutes, if (extra) 'x': true};

  static PlanTask? fromJson(Object? j) {
    if (j is! Map) return null;
    final kind = TaskKind.values.asNameMap()['${j['k']}'];
    return kind == null ? null : PlanTask('${j['id']}', '${j['s']}', kind, j['m'] as int? ?? 30, extra: j['x'] == true);
  }
}

/// The student's choices.
class PlanChoice {
  const PlanChoice({
    required this.level,
    required this.stream,
    required this.pace,
    required this.days,
    required this.weak,
    required this.start,
  });

  final String level, stream;
  final Pace pace;

  /// Study days as in [DateTime.weekday].
  final Set<int> days;
  final Set<String> weak;
  final DateTime start;

  int get sessionMinutes => minutesFor(level);
  int get minutesPerDay => sessionMinutes * pace.sessions;

  static int minutesFor(String level) => switch (levelOf(level).cycle) { Cycle.primary => 20, Cycle.middle => 30, Cycle.high => 45 };

  Map<String, dynamic> toJson() => {
        'level': level,
        'stream': stream,
        'pace': pace.name,
        'days': days.toList()..sort(),
        'weak': weak.toList(),
        'start': dayKey(start),
      };

  static PlanChoice? fromJson(Object? j) {
    if (j is! Map) return null;
    final start = parseDay(j['start']), pace = Pace.values.asNameMap()['${j['pace']}'];
    final days = {for (final d in j['days'] as List? ?? const []) d as int};
    if (start == null || pace == null || days.isEmpty) return null;
    return PlanChoice(
      level: '${j['level']}',
      stream: '${j['stream']}',
      pace: pace,
      days: days,
      weak: {for (final w in j['weak'] as List? ?? const []) '$w'},
      start: start,
    );
  }
}

/// How often each subject comes up: its coefficient, and more when the student finds it hard.
Map<String, double> planWeights(String level, String stream, Set<String> weak) {
  final primary = levelOf(level).cycle == Cycle.primary;
  // Primary marks all count the same, but reading and arithmetic need the most practice.
  const primaryWeight = {'arabic': 3.0, 'math': 3.0, 'french': 2.0, 'english': 1.0, 'science': 1.0, 'islamic': 1.0, 'hisgeo': 1.0, 'civics': 1.0};
  return {
    for (final e in (termCoefficients[tableKey(level, stream)] ?? const <String, int>{}).entries)
      e.key: (primary ? primaryWeight[e.key] ?? 1 : e.value.toDouble()) * (weak.contains(e.key) ? 1.8 : 1),
  };
}

/// Spreads subjects evenly in proportion to their weights ("smooth weighted round robin"), so a big
/// subject comes back often without being repeated all at once, and small ones are not forgotten.
List<String> spread(Map<String, double> weights, int length) {
  if (weights.isEmpty) return const [];
  final total = weights.values.reduce((a, b) => a + b);
  final credit = {for (final k in weights.keys) k: 0.0};
  return List.generate(length, (_) {
    String best = weights.keys.first;
    for (final k in weights.keys) {
      credit[k] = credit[k]! + weights[k]!;
      if (credit[k]! > credit[best]! + 1e-9) best = k;
    }
    credit[best] = credit[best]! - total;
    return best;
  });
}

/// What to do in a session: understand first, then practise, then full papers as the exam gets close.
TaskKind kindFor(int nth, {int? toTermExam, int? toNational}) {
  if (toNational != null && toNational >= 0 && toNational <= 75) {
    return const [TaskKind.official, TaskKind.learn, TaskKind.official, TaskKind.exam][nth % 4];
  }
  if (toTermExam != null && toTermExam <= 10) return const [TaskKind.exam, TaskKind.review][nth % 2];
  if (toTermExam != null && toTermExam <= 28) return const [TaskKind.learn, TaskKind.practise, TaskKind.exam][nth % 3];
  return const [TaskKind.learn, TaskKind.practise][nth % 2];
}

/// The plan of any day is always computed from the student's choices, so nothing has to be generated
/// in advance. Only ticked, added and replaced tasks are stored.
class Planner extends ChangeNotifier {
  Planner(this._store, this._calendar, this._library, this._progress, {DateTime Function()? now}) : _now = now ?? DateTime.now {
    final m = _store.section('plan');
    choice = PlanChoice.fromJson(m['choice']);
    List<PlanTask> tasks(Object? l) => [for (final t in l as List? ?? const []) PlanTask.fromJson(t)].whereType<PlanTask>().toList();
    (m['done'] as Map? ?? const {}).forEach((d, l) => _done['$d'] = tasks(l));
    (m['extra'] as Map? ?? const {}).forEach((d, l) => _extra['$d'] = tasks(l));
    (m['files'] as Map? ?? const {}).forEach((t, p) => _files['$t'] = '$p');
    _store.register('plan', () => {
          'choice': choice?.toJson(),
          'done': {for (final e in _done.entries) e.key: [for (final t in e.value) t.toJson()]},
          'extra': {for (final e in _extra.entries) e.key: [for (final t in e.value) t.toJson()]},
          'files': _files,
        });
  }

  final Store _store;
  final SchoolCalendar _calendar;
  final Library _library;
  final Progress _progress;
  final DateTime Function() _now;

  PlanChoice? choice;
  final Map<String, List<PlanTask>> _done = {}, _extra = {};
  final Map<String, String> _files = {};
  List<String> _sequence = const [];
  String _sequenceOf = '';

  bool get exists => choice != null;

  void choose(PlanChoice c) {
    choice = c;
    _changed();
  }

  void remove() {
    choice = null;
    _changed();
  }

  /// Everything planned for [day], done or not. Past days show only what was really done.
  List<PlanTask> tasksOn(DateTime day) {
    final key = dayKey(day), done = _done[key] ?? const [];
    final planned = [...dayOf(day).isBefore(dayOf(_now())) ? const <PlanTask>[] : _planned(day), ...?_extra[key]];
    final ids = {for (final t in planned) t.id};
    return [...planned, ...done.where((t) => !ids.contains(t.id))];
  }

  bool isDone(DateTime day, PlanTask t) => (_done[dayKey(day)] ?? const []).any((d) => d.id == t.id);
  int doneOn(DateTime day) => _done[dayKey(day)]?.length ?? 0;

  /// Tasks of yesterday that were not done and can be moved to today.
  List<PlanTask> missedYesterday() {
    final y = addDays(dayOf(_now()), -1), done = {for (final t in _done[dayKey(y)] ?? const <PlanTask>[]) t.id};
    final moved = {for (final t in _extra[dayKey(_now())] ?? const <PlanTask>[]) t.id};
    return [..._planned(y), ...?_extra[dayKey(y)]].where((t) => !done.contains(t.id) && !moved.contains('+${t.id}')).toList();
  }

  void moveToToday(List<PlanTask> tasks) {
    (_extra[dayKey(_now())] ??= []).addAll([for (final t in tasks) PlanTask('+${t.id}', t.subject, t.kind, t.minutes, extra: true)]);
    _changed();
  }

  void addTask(DateTime day, String subject, TaskKind kind, int minutes) {
    final id = '${dayKey(day)}#x${_now().microsecondsSinceEpoch}#$subject';
    (_extra[dayKey(day)] ??= []).add(PlanTask(id, subject, kind, minutes, extra: true));
    _changed();
  }

  void removeTask(DateTime day, PlanTask t) {
    _extra[dayKey(day)]?.removeWhere((x) => x.id == t.id);
    _done[dayKey(day)]?.removeWhere((x) => x.id == t.id);
    _changed();
  }

  /// Returns true when the task is now done.
  bool toggle(DateTime day, PlanTask t) {
    final list = _done[dayKey(day)] ??= [];
    final was = list.any((d) => d.id == t.id);
    was ? list.removeWhere((d) => d.id == t.id) : list.add(t);
    _changed();
    return !was;
  }

  /// Subjects of the month with sessions planned and done.
  Map<String, (int done, int planned)> month(int year, int month) {
    final out = <String, (int, int)>{};
    final days = DateTime(year, month + 1, 0).day, today = dayOf(_now());
    for (var d = 1; d <= days; d++) {
      final day = DateTime(year, month, d);
      for (final t in day.isBefore(today) ? [...{for (final t in [..._planned(day), ...?_done[dayKey(day)]]) t.id: t}.values] : tasksOn(day)) {
        final (a, b) = out[t.subject] ?? (0, 0);
        out[t.subject] = (a + (isDone(day, t) ? 1 : 0), b + 1);
      }
    }
    return out;
  }

  List<PlanTask> _planned(DateTime date) {
    final c = choice, day = dayOf(date);
    if (c == null || day.isBefore(c.start) || !c.days.contains(day.weekday)) return const [];
    final exam = _calendar.nextTermExam(c.level, day), national = _calendar.nationalExam(c.level, day);
    // After the last exams there is nothing left to prepare until the next school year.
    if (exam == null && national == null && day.month >= 6 && day.month <= 8) return const [];

    final n = c.pace.sessions, first = _studyDayIndex(c, day) * n;
    final seq = _subjects(c, first + n);
    final toTerm = exam == null ? null : daysBetween(day, exam.start);
    final toNational = national == null ? null : daysBetween(day, national.start);
    final out = <PlanTask>[], today = <String>{};
    for (var i = first; i < first + n; i++) {
      var s = seq[i];
      if (!today.add(s)) {
        // Never the same subject twice in a day.
        s = planWeights(c.level, c.stream, c.weak).keys.firstWhere((k) => !today.contains(k), orElse: () => s);
        today.add(s);
      }
      final nth = seq.take(i).where((x) => x == s).length;
      final kind = kindFor(nth, toTermExam: toTerm, toNational: toNational);
      out.add(PlanTask('${dayKey(day)}#${i - first}#$s#${kind.name}', s, kind, c.sessionMinutes));
    }
    return out;
  }

  static int _studyDayIndex(PlanChoice c, DateTime day) {
    final weeks = daysBetween(c.start, day) ~/ 7;
    var n = weeks * c.days.length;
    for (var d = addDays(c.start, weeks * 7); d.isBefore(day); d = addDays(d, 1)) {
      if (c.days.contains(d.weekday)) n++;
    }
    return n;
  }

  List<String> _subjects(PlanChoice c, int length) {
    final key = '${c.level}|${c.stream}|${(c.weak.toList()..sort()).join(',')}';
    if (_sequenceOf != key || _sequence.length < length) {
      _sequence = spread(planWeights(c.level, c.stream, c.weak), math.max(length, 400) * 2);
      _sequenceOf = key;
    }
    return _sequence;
  }

  /// A suitable document for the task, the same one every time it is asked for.
  StudyFile? fileFor(PlanTask t) {
    final c = choice;
    if (c == null || !_library.ready) return null;
    final saved = _files[t.id];
    if (saved != null) {
      final f = _library.byPath(saved);
      if (f != null) return f;
    }
    final list = _candidates(c, t);
    if (list.isEmpty) return null;
    final fresh = list.where((f) => _progress.markOf(f.path) == null).toList();
    final pick = _pick(fresh.isEmpty ? list : fresh, t.id);
    _remember(t.id, pick);
    return pick;
  }

  /// Another document for the same task.
  void swapFile(PlanTask t) {
    final c = choice;
    if (c == null) return;
    final list = _candidates(c, t).where((f) => f.path != _files[t.id]).toList();
    if (list.isEmpty) return;
    _files.remove(t.id);
    _remember(t.id, _pick(list, '${t.id}${_now().microsecondsSinceEpoch}'));
    notifyListeners();
  }

  void _remember(String id, StudyFile f) {
    _files[id] = f.path;
    if (_files.length > 80) _files.remove(_files.keys.first);
    _store.save();
  }

  List<StudyFile> _candidates(PlanChoice c, PlanTask t) {
    final all = _library.ofSubject(c.level, c.stream, t.subject).where((f) => !f.isImage).toList();
    final term = _calendar.termOf(c.level, _now());
    List<StudyFile> of(Set<DocType> types, {bool sameTerm = true}) {
      final list = all.where((f) => types.contains(f.type) && (!sameTerm || f.term == term || f.term == 0)).toList();
      // Papers written for another stream only when there is nothing else.
      final mine = list.where((f) => f.forStreams.isEmpty || f.forStreams.contains(c.stream)).toList();
      return mine.isEmpty ? list : mine;
    }

    List<StudyFile> solvedFirst(List<StudyFile> l) {
      final s = l.where((f) => f.hasSolution).toList();
      return s.length >= 3 ? s : l;
    }

    // Lessons are missing for many subjects. Then the task says to use the class notebook, instead of
    // suggesting an exam under the name of a lesson.
    const notes = {DocType.lesson, DocType.summary};
    final tries = switch (t.kind) {
      TaskKind.learn || TaskKind.review => [of(notes), of(notes, sameTerm: false)],
      TaskKind.practise => [solvedFirst(of({DocType.test})), solvedFirst(of({DocType.exam}))],
      TaskKind.exam => [solvedFirst(of({DocType.exam})), of({DocType.test})],
      TaskKind.official => [
          _library.official(c.level, subject: t.subject, stream: c.stream),
          solvedFirst(of({DocType.exam})),
        ],
    };
    return tries.firstWhere((l) => l.isNotEmpty, orElse: () => const []);
  }

  static StudyFile _pick(List<StudyFile> list, String seed) {
    int hash(String s) {
      var h = 0x811c9dc5;
      for (final c in s.codeUnits) {
        h = ((h ^ c) * 0x01000193) & 0xffffffff;
      }
      return h;
    }

    return list.reduce((a, b) => hash('$seed${a.path}') <= hash('$seed${b.path}') ? a : b);
  }

  void _changed() {
    // Old days are only needed for the calendar of the last months.
    final limit = dayKey(addDays(_now(), -200));
    _done.removeWhere((d, l) => l.isEmpty || d.compareTo(limit) < 0);
    _extra.removeWhere((d, l) => l.isEmpty || d.compareTo(limit) < 0);
    _store.save();
    notifyListeners();
  }
}
