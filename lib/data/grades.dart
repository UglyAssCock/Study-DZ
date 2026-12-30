import 'package:flutter/foundation.dart';

import '../core/store.dart';
import 'coefficients.dart';
import 'curriculum.dart';

/// Which marks a sheet holds: one of the three terms, or the BEM / BAC itself.
enum Sheet { term1, term2, term3, exam }

/// The marks of a subject. [practical] is the oral mark of a language or the practical work of a science,
/// both in high school only. Every subject has an [exam] mark; without it there is no average.
enum MarkPart { work, test, practical, exam }

const _noMarks = <double?>[null, null, null, null];
const _languages = {'arabic', 'french', 'english', 'third_lang', 'amazigh'};
const _withPracticals = {'physics', 'science', 'engineering', 'cs'};

bool isLanguage(String subject) => _languages.contains(subject);

/// The marks a subject gets on a sheet, as in the ministry's circular no. 522 of 24 October 2026.
List<MarkPart> markParts(String level, Sheet sheet, String subject) {
  if (sheet == Sheet.exam) return const [MarkPart.exam];
  return switch (levelOf(level).cycle) {
    Cycle.primary => isLanguage(subject) || subject == 'math' ? const [MarkPart.work, MarkPart.exam] : const [MarkPart.exam],
    Cycle.middle => const [MarkPart.work, MarkPart.test, MarkPart.exam],
    Cycle.high => isLanguage(subject) || _withPracticals.contains(subject) ? MarkPart.values : const [MarkPart.work, MarkPart.test, MarkPart.exam],
  };
}

/// Languages that a class starts to learn get remarks instead of a mark in the first term.
Set<String> remarksOnly(String level, Sheet sheet) => sheet != Sheet.term1
    ? const {}
    : switch (level) {
        '3AP' => const {'english'},
        '4AP' => const {'french', 'amazigh'},
        _ => const {},
      };

class GradeRow {
  const GradeRow(this.subject, this.parts, {this.coefficient = 0, this.usual = 0, this.optional = false, this.bonus = false});
  final String subject;

  /// The boxes to fill, the exam last.
  final List<MarkPart> parts;

  /// [usual] comes from the table, [coefficient] is the one in use: a student can change it.
  final int coefficient, usual;

  /// The student can say that they do not take this subject.
  final bool optional;

  /// Only the points above half the maximum count, and there is no coefficient: projects and reading in high
  /// school, art and music in the BEM.
  final bool bonus;
}

/// What a mark without a coefficient adds to the points: the part above half the maximum.
double bonusPoints(double? mark, int max) => mark == null || mark <= max / 2 ? 0 : mark - max / 2;

class GradeResult {
  const GradeResult(this.points, this.coefficients, this.filled, this.total);
  final double points;

  /// Subjects without a coefficient are not part of [filled] and [total]: nothing is missing without them.
  final int coefficients, filled, total;

  /// Null until at least one subject has a mark: the app never shows an invented average.
  double? get average => coefficients == 0 ? null : points / coefficients;
  bool get complete => total > 0 && filled == total;
}

int maxMark(String level) => levelOf(level).cycle == Cycle.primary ? 10 : 20;

String? officialExam(String level) => switch (level) { '4AM' => 'BEM', '3AS' => 'BAC', _ => null };

/// Average of a subject, or null when the exam mark is missing.
///
/// Primary: (work + exam) / 2. Middle: ((work + test) / 2 + exam x 2) / 3. High school: (work + test +
/// exam x 2) / 4, or (work + test + oral or practical + exam x 2) / 5. A missing mark is left out instead
/// of being counted as zero.
double? subjectAverage(Cycle cycle, List<double?> marks) {
  final exam = marks[MarkPart.exam.index];
  if (exam == null) return null;
  final others = [for (final p in MarkPart.values) if (p != MarkPart.exam) marks[p.index]].whereType<double>().toList();
  if (others.isEmpty) return exam;
  final n = others.length, sum = others.reduce((a, b) => a + b);
  return switch (cycle) {
    Cycle.primary => (sum / n + exam) / 2,
    Cycle.middle => (sum / n + exam * 2) / 3,
    Cycle.high => (sum + exam * 2) / (n + 2),
  };
}

/// The marks typed in the calculator. They are saved for every level, stream and term.
class Grades extends ChangeNotifier {
  Grades(this._store) {
    final m = _store.section('grades');
    (m['marks'] as Map? ?? const {}).forEach((sheet, subjects) {
      (subjects as Map).forEach((s, v) {
        if (v is! List || v.length != MarkPart.values.length) return;
        _marks.putIfAbsent('$sheet', () => {})['$s'] = [for (final x in v) (x as num?)?.toDouble()];
      });
    });
    (m['options'] as Map? ?? const {}).forEach((k, v) => _options['$k'] = {for (final o in v as List) '$o'});
    (m['coefficients'] as Map? ?? const {}).forEach((k, v) => _changed['$k'] = {for (final e in (v as Map).entries) '${e.key}': (e.value as num).toInt()});
    (m['typed'] as Map? ?? const {}).forEach((k, v) => _typed['$k'] = (v as num).toDouble());
    (m['goals'] as Map? ?? const {}).forEach((k, v) => _goals['$k'] = (v as num).toDouble());
    _store.register('grades', () => {
          'marks': _marks,
          'options': {for (final e in _options.entries) e.key: e.value.toList()},
          'coefficients': _changed,
          'typed': _typed,
          'goals': _goals,
        });
  }

  final Store _store;
  final Map<String, Map<String, List<double?>>> _marks = {};
  final Map<String, Set<String>> _options = {};
  final Map<String, Map<String, int>> _changed = {};
  final Map<String, double> _typed = {}, _goals = {};

  String _key(String level, String stream, Sheet sheet) => '${tableKey(level, stream)}|${sheet.name}';

  /// The optional subjects this student takes.
  Set<String> options(String level, String stream) =>
      _options[tableKey(level, stream)] ?? {for (final e in optionalSubjects(level).entries) if (e.value.$2) e.key};

  /// The optional subjects a student can add to this sheet. The BEM has no computer science.
  List<String> optionalOn(String level, Sheet sheet) => [
        for (final s in optionalSubjects(level).keys)
          if (!remarksOnly(level, sheet).contains(s) && !(sheet == Sheet.exam && s == 'cs')) s,
      ];

  void setOption(String level, String stream, String subject, bool on) {
    final next = {...options(level, stream)};
    on ? next.add(subject) : next.remove(subject);
    if (on && levelOf(level).cycle == Cycle.middle) {
      if (subject == 'art') next.remove('music');
      if (subject == 'music') next.remove('art');
    }
    _options[tableKey(level, stream)] = next;
    _save();
  }

  /// Uses another coefficient for [subject]; null goes back to the usual one.
  void setCoefficient(String level, String stream, String subject, int? value) {
    final mine = _changed.putIfAbsent(tableKey(level, stream), () => {});
    value == null ? mine.remove(subject) : mine[subject] = value.clamp(1, 10);
    if (mine.isEmpty) _changed.remove(tableKey(level, stream));
    _save();
  }

  /// The subjects of a sheet, the optional ones last.
  List<GradeRow> rows(String level, String stream, Sheet sheet) {
    final key = tableKey(level, stream), mine = _changed[key] ?? const {}, chosen = options(level, stream), skip = remarksOnly(level, sheet), exam = sheet == Sheet.exam;
    GradeRow row(String subject, int usual, {bool optional = false}) {
      final parts = markParts(level, sheet, subject);
      return exam && (subject == 'art' || subject == 'music')
          ? GradeRow(subject, parts, optional: true, bonus: true)
          : GradeRow(subject, parts, coefficient: mine[subject] ?? usual, usual: usual, optional: optional);
    }

    return [
      for (final e in (coefficients[key] ?? const <String, int>{}).entries)
        if (!skip.contains(e.key)) row(e.key, e.value),
      if (!exam && levelOf(level).cycle == Cycle.high)
        for (final s in const ['projects', 'reading']) GradeRow(s, const [MarkPart.exam], bonus: true),
      for (final s in optionalOn(level, sheet))
        if (chosen.contains(s)) row(s, optionalSubjects(level)[s]!.$1, optional: true),
    ];
  }

  List<double?> marks(String level, String stream, Sheet sheet, String subject) =>
      _marks[_key(level, stream, sheet)]?[subject] ?? _noMarks;

  void setMark(String level, String stream, Sheet sheet, String subject, MarkPart part, double? value) {
    final sheetMarks = _marks.putIfAbsent(_key(level, stream, sheet), () => {});
    final m = sheetMarks.putIfAbsent(subject, () => [..._noMarks]);
    m[part.index] = value?.clamp(0, maxMark(level)).toDouble();
    if (m.every((x) => x == null)) sheetMarks.remove(subject);
    _save();
  }

  void clear(String level, String stream, Sheet sheet) {
    _marks.remove(_key(level, stream, sheet));
    _save();
  }

  bool hasMarks(String level, String stream, Sheet sheet) => _marks[_key(level, stream, sheet)]?.isNotEmpty ?? false;

  double? average(String level, String stream, Sheet sheet, String subject) =>
      subjectAverage(levelOf(level).cycle, marks(level, stream, sheet, subject));

  GradeResult result(String level, String stream, Sheet sheet) {
    var points = 0.0, sum = 0, filled = 0, total = 0;
    for (final r in rows(level, stream, sheet)) {
      final a = average(level, stream, sheet, r.subject);
      if (r.bonus) {
        points += bonusPoints(a, maxMark(level));
        continue;
      }
      total++;
      if (a == null) continue;
      filled++;
      points += a * r.coefficient;
      sum += r.coefficient;
    }
    return GradeResult(points, sum, filled, total);
  }

  /// Average of a term copied from the school report, for students who do not type every mark.
  double? typedAverage(String level, String stream, Sheet term) => _typed[_key(level, stream, term)];

  void setTypedAverage(String level, String stream, Sheet term, double? value) {
    value == null ? _typed.remove(_key(level, stream, term)) : _typed[_key(level, stream, term)] = value;
    _save();
  }

  double? termAverage(String level, String stream, Sheet term) =>
      typedAverage(level, stream, term) ?? result(level, stream, term).average;

  /// Averages of the three terms, without those that are not known yet.
  List<double> termAverages(String level, String stream) =>
      [Sheet.term1, Sheet.term2, Sheet.term3].map((s) => termAverage(level, stream, s)).whereType<double>().toList();

  /// Mean of the terms that have an average.
  double? yearAverage(String level, String stream) {
    final t = termAverages(level, stream);
    return t.isEmpty ? null : t.reduce((a, b) => a + b) / t.length;
  }

  /// The average the student aims at. Passing is the starting point.
  double goal(String level, String stream) => _goals[tableKey(level, stream)] ?? maxMark(level) / 2;

  void setGoal(String level, String stream, double value) {
    _goals[tableKey(level, stream)] = value;
    _save();
  }

  void _save() {
    _store.save();
    notifyListeners();
  }
}

/// Average needed in each remaining term to finish the year at [goal]. It can be above the maximum
/// mark, which means the goal cannot be reached any more, or below zero when it is already certain.
double neededPerTerm(double goal, List<double> doneTerms) =>
    (goal * 3 - doneTerms.fold(0.0, (a, b) => a + b)) / (3 - doneTerms.length);

/// Average needed in the subjects that have no mark yet to reach [goal], or null when none is left.
double? neededInRest(double goal, GradeResult r, List<GradeRow> rows, bool Function(GradeRow) filled) {
  final rest = rows.where((x) => !x.bonus && !filled(x)).fold<int>(0, (a, x) => a + x.coefficient);
  return rest == 0 ? null : (goal * (r.coefficients + rest) - r.points) / rest;
}

/// Number of points the average gains when the exam mark of a subject goes up by [step].
double gainOf(GradeRow row, Cycle cycle, List<double?> marks, GradeResult r, {required int max, double step = 2}) {
  final exam = marks[MarkPart.exam.index];
  if (exam == null || r.coefficients == 0) return 0;
  final raised = [...marks]..[MarkPart.exam.index] = (exam + step).clamp(0, max).toDouble();
  final before = subjectAverage(cycle, marks)!, after = subjectAverage(cycle, raised)!;
  return (row.bonus ? bonusPoints(after, max) - bonusPoints(before, max) : (after - before) * row.coefficient) / r.coefficients;
}
