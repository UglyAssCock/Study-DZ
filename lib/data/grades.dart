import 'package:flutter/foundation.dart';

import '../core/store.dart';
import 'coefficients.dart';
import 'curriculum.dart';

/// Which marks a sheet holds: one of the three terms, or the BEM / BAC itself.
enum Sheet { term1, term2, term3, exam }

/// The three marks of a subject in a term. Official exams and primary school use only [exam].
enum MarkPart { work, test, exam }

class GradeRow {
  const GradeRow(this.subject, this.coefficient, {this.bonus = false});
  final String subject;
  final int coefficient;

  /// Only the points above half the maximum count, and the coefficient does not (art in the BEM).
  final bool bonus;
}

class GradeResult {
  const GradeResult(this.points, this.coefficients, this.filled, this.total);
  final double points;
  final int coefficients, filled, total;

  /// Null until at least one subject has a mark: the app never shows an invented average.
  double? get average => coefficients == 0 ? null : points / coefficients;
  bool get complete => total > 0 && filled == total;
}

int maxMark(String level) => levelOf(level).cycle == Cycle.primary ? 10 : 20;

/// True when a subject has a single mark instead of continuous work, test and exam.
bool singleMark(String level, Sheet sheet) => sheet == Sheet.exam || levelOf(level).cycle == Cycle.primary;

String? officialExam(String level) => switch (level) { '4AM' => 'BEM', '3AS' => 'BAC', _ => null };

/// Average of a subject, or null when the exam mark is missing.
///
/// Term average = ((continuous work + test) / 2 + exam x 2) / 3. A missing work or test mark is left
/// out instead of being counted as zero.
double? subjectAverage(List<double?> marks, {required bool single}) {
  final exam = marks[2];
  if (exam == null) return null;
  if (single) return exam;
  final others = [marks[0], marks[1]].whereType<double>().toList();
  if (others.isEmpty) return exam;
  return (others.reduce((a, b) => a + b) / others.length + exam * 2) / 3;
}

/// The marks typed in the calculator. They are saved for every level, stream and term.
class Grades extends ChangeNotifier {
  Grades(this._store) {
    final m = _store.section('grades');
    (m['marks'] as Map? ?? const {}).forEach((sheet, subjects) {
      (subjects as Map).forEach((s, v) {
        _marks.putIfAbsent('$sheet', () => {})['$s'] = [for (final x in v as List) (x as num?)?.toDouble()];
      });
    });
    (m['options'] as Map? ?? const {}).forEach((k, v) => _options['$k'] = {for (final o in v as List) '$o'});
    (m['typed'] as Map? ?? const {}).forEach((k, v) => _typed['$k'] = (v as num).toDouble());
    (m['goals'] as Map? ?? const {}).forEach((k, v) => _goals['$k'] = (v as num).toDouble());
    _store.register('grades', () => {
          'marks': _marks,
          'options': {for (final e in _options.entries) e.key: e.value.toList()},
          'typed': _typed,
          'goals': _goals,
        });
  }

  final Store _store;
  final Map<String, Map<String, List<double?>>> _marks = {};
  final Map<String, Set<String>> _options = {};
  final Map<String, double> _typed = {}, _goals = {};

  String _key(String level, String stream, Sheet sheet) => '${tableKey(level, stream)}|${sheet.name}';

  Set<String> options(String level, String stream) => _options[tableKey(level, stream)] ?? const {'sport'};

  void setOption(String level, String stream, String subject, bool on) {
    final next = {...options(level, stream)};
    on ? next.add(subject) : next.remove(subject);
    _options[tableKey(level, stream)] = next;
    _changed();
  }

  /// Optional subjects that exist in [level].
  static List<String> availableOptions(String level) => [
        'sport',
        if (level != '1AP' && level != '2AP') 'amazigh',
        if (level != '2AS' && level != '3AS') 'art',
      ];

  List<GradeRow> rows(String level, String stream, Sheet sheet) {
    final key = tableKey(level, stream);
    final base = (sheet == Sheet.exam ? examCoefficients[key] : null) ?? termCoefficients[key] ?? const {};
    final chosen = options(level, stream);
    return [
      for (final e in base.entries) GradeRow(e.key, e.value),
      for (final o in availableOptions(level))
        if (chosen.contains(o))
          GradeRow(o, optionalCoefficients[o]!, bonus: o == 'art' && level == '4AM' && sheet == Sheet.exam),
    ];
  }

  List<double?> marks(String level, String stream, Sheet sheet, String subject) =>
      _marks[_key(level, stream, sheet)]?[subject] ?? const [null, null, null];

  void setMark(String level, String stream, Sheet sheet, String subject, MarkPart part, double? value) {
    final sheetMarks = _marks.putIfAbsent(_key(level, stream, sheet), () => {});
    final m = sheetMarks.putIfAbsent(subject, () => [null, null, null]);
    m[part.index] = value?.clamp(0, maxMark(level)).toDouble();
    if (m.every((x) => x == null)) sheetMarks.remove(subject);
    _changed();
  }

  void clear(String level, String stream, Sheet sheet) {
    _marks.remove(_key(level, stream, sheet));
    _changed();
  }

  bool hasMarks(String level, String stream, Sheet sheet) => _marks[_key(level, stream, sheet)]?.isNotEmpty ?? false;

  double? average(String level, String stream, Sheet sheet, String subject) =>
      subjectAverage(marks(level, stream, sheet, subject), single: singleMark(level, sheet));

  GradeResult result(String level, String stream, Sheet sheet) {
    var points = 0.0, coefficients = 0, filled = 0;
    final all = rows(level, stream, sheet);
    for (final r in all) {
      final a = average(level, stream, sheet, r.subject);
      if (a == null) continue;
      filled++;
      if (r.bonus) {
        final half = maxMark(level) / 2;
        if (a > half) points += a - half;
      } else {
        points += a * r.coefficient;
        coefficients += r.coefficient;
      }
    }
    return GradeResult(points, coefficients, filled, all.length);
  }

  /// Average of a term copied from the school report, for students who do not type every mark.
  double? typedAverage(String level, String stream, Sheet term) => _typed[_key(level, stream, term)];

  void setTypedAverage(String level, String stream, Sheet term, double? value) {
    value == null ? _typed.remove(_key(level, stream, term)) : _typed[_key(level, stream, term)] = value;
    _changed();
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
    _changed();
  }

  void _changed() {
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
double gainOf(GradeRow row, List<double?> marks, GradeResult r, {required bool single, required int max, double step = 2}) {
  final exam = marks[2];
  if (exam == null || r.coefficients == 0) return 0;
  final raised = [marks[0], marks[1], (exam + step).clamp(0, max).toDouble()];
  final before = subjectAverage(marks, single: single)!, after = subjectAverage(raised, single: single)!;
  final half = max / 2;
  final change = row.bonus ? (after > half ? after - half : 0) - (before > half ? before - half : 0) : (after - before) * row.coefficient;
  return change / r.coefficients;
}
