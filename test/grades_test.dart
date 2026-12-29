import 'package:flutter_test/flutter_test.dart';
import 'package:study_dz/core/store.dart';
import 'package:study_dz/data/coefficients.dart';
import 'package:study_dz/data/curriculum.dart';
import 'package:study_dz/data/grades.dart';

import 'support.dart';

void main() {
  late Store store;
  late Grades g;
  setUp(() => g = Grades(store = Store(tempDir())));

  void mark(String level, String stream, Sheet s, String subject, {double? work, double? test, double? exam}) {
    if (work != null) g.setMark(level, stream, s, subject, MarkPart.work, work);
    if (test != null) g.setMark(level, stream, s, subject, MarkPart.test, test);
    if (exam != null) g.setMark(level, stream, s, subject, MarkPart.exam, exam);
  }

  test('nothing is typed, so no average is shown', () {
    for (final l in levels) {
      for (final s in Sheet.values) {
        final r = g.result(l.code, validStream(l.code, null), s);
        expect((r.average, r.filled), (null, 0), reason: '${l.code} $s');
        expect(r.total, greaterThan(4));
      }
    }
  });

  test('average of a subject', () {
    expect(subjectAverage([14, 12, 16], single: false), closeTo((13 + 32) / 3, 1e-9));
    expect(subjectAverage([null, 12, 15], single: false), closeTo((12 + 30) / 3, 1e-9)); // missing is not zero
    expect(subjectAverage([null, null, 15], single: false), 15);
    expect(subjectAverage([14, 12, null], single: false), isNull);
    expect(subjectAverage([null, null, 8], single: true), 8);
  });

  test('the general average uses the coefficients of the subjects that have marks', () {
    final c = termCoefficients['3AS|SE']!;
    mark('3AS', 'SE', Sheet.exam, 'math', exam: 16);
    mark('3AS', 'SE', Sheet.exam, 'english', exam: 10);
    final r = g.result('3AS', 'SE', Sheet.exam);
    expect(r.average, closeTo((16 * c['math']! + 10 * c['english']!) / (c['math']! + c['english']!), 1e-9));
    expect((r.filled, r.complete), (2, false));
  });

  test('marks stay after a restart, separately for every level, stream and term', () async {
    mark('3AS', 'SE', Sheet.term1, 'math', work: 15, test: 13.5, exam: 12.25);
    mark('3AS', 'GE', Sheet.term1, 'math', exam: 9);
    mark('3AS', 'SE', Sheet.term2, 'math', exam: 18);
    await store.flush();
    final again = Grades(Store(store.dir));
    expect(again.marks('3AS', 'SE', Sheet.term1, 'math'), [15, 13.5, 12.25]);
    expect(again.marks('3AS', 'GE', Sheet.term1, 'math'), [null, null, 9]);
    expect(again.marks('3AS', 'SE', Sheet.term2, 'math'), [null, null, 18]);
    expect(again.marks('3AS', 'LE', Sheet.term1, 'math'), [null, null, null]);
  });

  test('a mark can be erased and impossible marks are limited', () {
    mark('5AP', '', Sheet.term1, 'math', exam: 14);
    expect(g.marks('5AP', '', Sheet.term1, 'math').last, 10);
    g.setMark('5AP', '', Sheet.term1, 'math', MarkPart.exam, null);
    expect(g.hasMarks('5AP', '', Sheet.term1), isFalse);
  });

  test('art in the BEM only adds the points above 10', () {
    g.setOption('4AM', '', 'sport', false);
    g.setOption('4AM', '', 'art', true);
    for (final r in g.rows('4AM', '', Sheet.exam)) {
      mark('4AM', '', Sheet.exam, r.subject, exam: 12);
    }
    final all = examCoefficients['4AM']!.values.reduce((a, b) => a + b);
    expect(g.result('4AM', '', Sheet.exam).average, closeTo(12 + 2 / all, 1e-9));
    mark('4AM', '', Sheet.exam, 'art', exam: 4);
    expect(g.result('4AM', '', Sheet.exam).average, closeTo(12, 1e-9));
  });

  test('the year is the mean of the known terms, typed averages win', () {
    mark('2AM', '', Sheet.term1, 'math', exam: 12);
    expect(g.yearAverage('2AM', ''), 12);
    g.setTypedAverage('2AM', '', Sheet.term2, 15);
    expect(g.yearAverage('2AM', ''), closeTo(13.5, 1e-9));
    g.setTypedAverage('2AM', '', Sheet.term2, null);
    expect(g.yearAverage('2AM', ''), 12);
  });

  test('what is needed to pass', () {
    expect(neededPerTerm(10, [8]), closeTo(11, 1e-9));
    expect(neededPerTerm(10, [8, 9]), closeTo(13, 1e-9));
    expect(neededPerTerm(10, [18, 14]), lessThan(0));

    for (final s in ['science', 'math']) {
      mark('3AS', 'SE', Sheet.exam, s, exam: 8);
    }
    final rows = g.rows('3AS', 'SE', Sheet.exam), r = g.result('3AS', 'SE', Sheet.exam);
    bool filled(GradeRow x) => g.average('3AS', 'SE', Sheet.exam, x.subject) != null;
    final need = neededInRest(10, r, rows, filled)!;
    for (final x in rows.where((x) => !filled(x)).toList()) {
      mark('3AS', 'SE', Sheet.exam, x.subject, exam: need);
    }
    expect(g.result('3AS', 'SE', Sheet.exam).average, closeTo(10, 1e-6));
  });

  test('the effect of a better exam mark is the real one', () {
    for (final x in g.rows('3AS', 'MATH', Sheet.term1)) {
      mark('3AS', 'MATH', Sheet.term1, x.subject, work: 12, test: 11, exam: 10);
    }
    final row = g.rows('3AS', 'MATH', Sheet.term1).firstWhere((x) => x.subject == 'math');
    final before = g.result('3AS', 'MATH', Sheet.term1);
    final gain = gainOf(row, g.marks('3AS', 'MATH', Sheet.term1, 'math'), before, single: false, max: 20);
    mark('3AS', 'MATH', Sheet.term1, 'math', exam: 12);
    expect(g.result('3AS', 'MATH', Sheet.term1).average! - before.average!, closeTo(gain, 1e-9));
  });
}
