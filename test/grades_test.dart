import 'dart:io';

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

  void mark(String level, String stream, Sheet s, String subject, {double? work, double? test, double? practical, double? exam}) {
    if (practical != null) g.setMark(level, stream, s, subject, MarkPart.practical, practical);
    if (work != null) g.setMark(level, stream, s, subject, MarkPart.work, work);
    if (test != null) g.setMark(level, stream, s, subject, MarkPart.test, test);
    if (exam != null) g.setMark(level, stream, s, subject, MarkPart.exam, exam);
  }

  test('nothing is typed, so no average is shown', () {
    for (final l in levels) {
      for (final s in Sheet.values) {
        final r = g.result(l.code, validStream(l.code, null), s);
        expect((r.average, r.filled), (null, 0), reason: '${l.code} $s');
        expect(r.total, greaterThanOrEqualTo(4));
      }
    }
  });

  test('average of a subject, as in the circular of 24 October 2026', () {
    // Order: class work, test, oral or practical, exam.
    expect(subjectAverage(Cycle.primary, [8, null, null, 6]), 7);
    expect(subjectAverage(Cycle.middle, [14, 12, null, 16]), closeTo((13 + 32) / 3, 1e-9));
    expect(subjectAverage(Cycle.high, [14, 12, null, 16]), closeTo((14 + 12 + 32) / 4, 1e-9));
    expect(subjectAverage(Cycle.high, [14, 12, 18, 16]), closeTo((14 + 12 + 18 + 32) / 5, 1e-9));
    // A missing mark is not a zero.
    expect(subjectAverage(Cycle.middle, [null, 12, null, 15]), closeTo((12 + 30) / 3, 1e-9));
    expect(subjectAverage(Cycle.high, [null, 12, null, 15]), closeTo((12 + 30) / 3, 1e-9));
    for (final c in Cycle.values) {
      expect(subjectAverage(c, [null, null, null, 8]), 8);
      expect(subjectAverage(c, [14, 12, 13, null]), isNull);
    }
  });

  test('every subject has the right marks', () {
    int boxes(String level, String stream, Sheet s, String subject) => g.rows(level, stream, s).firstWhere((r) => r.subject == subject).parts.length;
    expect([for (final s in ['arabic', 'math', 'islamic', 'sport']) boxes('5AP', '', Sheet.term1, s)], [2, 2, 1, 1]);
    expect([for (final s in ['arabic', 'math', 'sport']) boxes('4AM', '', Sheet.term1, s)], [3, 3, 3]);
    expect([for (final s in ['physics', 'science', 'arabic', 'math', 'islamic', 'sport']) boxes('3AS', 'SE', Sheet.term1, s)], [4, 4, 4, 3, 3, 3]);
    expect([for (final s in ['physics', 'arabic', 'math']) boxes('3AS', 'SE', Sheet.exam, s)], [1, 1, 1]);
  });

  test('the sum of the coefficients is the one of eddirasa.com', () {
    int sum(String level, [String stream = '']) => g.rows(level, stream, Sheet.term2).fold(0, (a, r) => a + r.coefficient);
    // With sport, and art where the site counts it.
    expect({for (final l in levels.where((l) => !l.hasStreams)) l.code: sum(l.code)},
        {'1AP': 6, '2AP': 6, '3AP': 9, '4AP': 11, '5AP': 11, '1AM': 14, '2AM': 20, '3AM': 20, '4AM': 27});
    expect({for (final s in commonCores) s.code: sum('1AS', s.code)}, {'TC_ST': 30, 'TC_L': 26});
    expect({for (final s in bacStreams) s.code: sum('2AS', s.code)}, {'SE': 28, 'MATH': 27, 'TM': 29, 'GE': 27, 'LP': 30, 'LE': 26});
    expect({for (final s in bacStreams) s.code: sum('3AS', s.code)}, {'SE': 30, 'MATH': 29, 'TM': 33, 'GE': 34, 'LP': 27, 'LE': 28});
    // Art has no coefficient in the BEM.
    expect(g.rows('4AM', '', Sheet.exam).fold(0, (a, r) => a + r.coefficient), 26);
  });

  test('the same answers as the calculators of eddirasa.com', () {
    final lines = File('test/data/eddirasa.txt').readAsLinesSync().where((l) => l.isNotEmpty && !l.startsWith('#')).toList();
    expect(lines.length, 23); // every level and stream, the BEM and the BAC; the site's 3AP still has French and civics
    for (final line in lines) {
      final [level, stream, sheetName, average, marks] = line.split('\t');
      final sheet = Sheet.values.byName(sheetName), typed = {for (final m in marks.split(' ')) m.split('=').first: m.split('=').last.split('/')};
      for (final o in optionalSubjects(level).keys) {
        g.setOption(level, stream, o, typed.containsKey(o));
      }
      typed.forEach((subject, values) {
        for (final p in MarkPart.values) {
          g.setMark(level, stream, sheet, subject, p, double.tryParse(values[p.index]));
        }
      });
      final r = g.result(level, stream, sheet);
      expect(r.complete, isTrue, reason: line);
      expect({for (final x in g.rows(level, stream, sheet)) x.subject}, typed.keys.toSet(), reason: line);
      expect(r.average, closeTo(double.parse(average), .0051), reason: line);
    }
  });

  test('projects and reading only add points in high school', () {
    for (final r in g.rows('2AS', 'SE', Sheet.term1)) {
      if (!r.bonus) mark('2AS', 'SE', Sheet.term1, r.subject, work: 12, test: 12, exam: 12);
    }
    final before = g.result('2AS', 'SE', Sheet.term1);
    expect((before.average, before.complete), (12, true)); // nothing is missing without them
    mark('2AS', 'SE', Sheet.term1, 'projects', exam: 17);
    mark('2AS', 'SE', Sheet.term1, 'reading', exam: 8); // below 10 takes nothing away
    expect(g.result('2AS', 'SE', Sheet.term1).average, closeTo(12 + 7 / 28, 1e-9));
    expect(g.rows('3AS', 'SE', Sheet.exam).where((r) => r.bonus), isEmpty);
    expect(g.rows('4AM', '', Sheet.term1).where((r) => r.bonus), isEmpty);
  });

  test('a language that has just started has no mark in the first term', () {
    bool has(String level, Sheet s, String subject) => g.rows(level, '', s).any((r) => r.subject == subject);
    g.setOption('4AP', '', 'amazigh', true);
    for (final (level, subject) in [('3AP', 'english'), ('4AP', 'french'), ('4AP', 'amazigh')]) {
      expect((has(level, Sheet.term1, subject), has(level, Sheet.term2, subject)), (false, true), reason: '$level $subject');
    }
    expect((has('4AP', Sheet.term1, 'english'), has('5AP', Sheet.term1, 'french')), (true, true));
  });

  test('optional subjects', () {
    expect(g.options('4AM', ''), {'sport', 'art'});
    g.setOption('4AM', '', 'music', true); // one or the other
    expect(g.options('4AM', ''), {'sport', 'music'});
    g.setOption('5AP', '', 'art', false);
    expect(g.options('5AP', ''), {'sport', 'music'});
    g.setOption('4AM', '', 'cs', true);
    expect([for (final s in [Sheet.term1, Sheet.exam]) g.rows('4AM', '', s).any((r) => r.subject == 'cs')], [true, false]);
  });

  test('the choice of optional subjects stays after a restart', () async {
    g.setOption('4AM', '', 'amazigh', true);
    g.setOption('4AM', '', 'sport', false);
    await store.flush();
    g = Grades(Store(store.dir));
    expect(g.options('4AM', ''), {'art', 'amazigh'});
    expect(g.options('3AM', ''), {'sport', 'art'}, reason: 'other classes keep the usual ones');
  });

  test('every class can add its optional subjects, and they come last', () {
    Set<String> offered(String level, Sheet s) => g.optionalOn(level, s).toSet();
    expect(offered('5AP', Sheet.term1), {'sport', 'art', 'music', 'amazigh'});
    expect(offered('4AP', Sheet.term1), {'sport', 'art', 'music'}, reason: 'Tamazight gets remarks in the first term');
    expect(offered('4AP', Sheet.term2), {'sport', 'art', 'music', 'amazigh'});
    expect(offered('1AM', Sheet.term1), {'sport', 'art', 'music', 'cs', 'amazigh'});
    expect(offered('4AM', Sheet.exam), {'sport', 'art', 'music', 'amazigh'});
    expect(offered('2AS', Sheet.term1), {'sport', 'art', 'amazigh'});
    expect(offered('3AS', Sheet.exam), {'sport', 'amazigh'});
    for (final level in ['1AP', '2AP', '3AP', '4AP', '5AP', '1AM', '2AM', '3AM', '4AM']) {
      for (final s in optionalSubjects(level).keys) {
        g.setOption(level, '', s, true);
      }
    }
    for (final (level, stream) in [('5AP', ''), ('4AM', ''), ('1AS', 'TC_ST'), ('2AS', 'GE'), ('3AS', 'LE')]) {
      final optional = [for (final r in g.rows(level, stream, Sheet.term1)) r.optional];
      expect(optional, [...optional.where((o) => !o), ...optional.where((o) => o)], reason: level);
      expect(optional.where((o) => o), isNotEmpty, reason: level);
    }
  });

  test('a student can correct a coefficient', () async {
    int english(Sheet s) => g.rows('4AM', '', s).firstWhere((r) => r.subject == 'english').coefficient;
    expect(english(Sheet.term1), 3);
    g.setCoefficient('4AM', '', 'english', 2);
    expect((english(Sheet.term1), english(Sheet.term2), english(Sheet.exam)), (2, 2, 2));
    mark('4AM', '', Sheet.term1, 'english', exam: 18);
    mark('4AM', '', Sheet.term1, 'math', exam: 9);
    expect(g.result('4AM', '', Sheet.term1).average, closeTo((18 * 2 + 9 * 4) / 6, 1e-9));
    await store.flush();
    g = Grades(Store(store.dir));
    expect(english(Sheet.term1), 2);
    g.setCoefficient('4AM', '', 'english', null);
    expect(english(Sheet.term1), 3);
    expect(coefficients['4AM']!['english'], 3);
  });

  test('the general average uses the coefficients of the subjects that have marks', () {
    final c = coefficients['3AS|SE']!;
    mark('3AS', 'SE', Sheet.exam, 'math', exam: 16);
    mark('3AS', 'SE', Sheet.exam, 'english', exam: 10);
    final r = g.result('3AS', 'SE', Sheet.exam);
    expect(r.average, closeTo((16 * c['math']! + 10 * c['english']!) / (c['math']! + c['english']!), 1e-9));
    expect((r.filled, r.complete), (2, false));
  });

  test('marks stay after a restart, separately for every level, stream and term', () async {
    mark('3AS', 'SE', Sheet.term1, 'math', work: 15, test: 13.5, exam: 12.25);
    mark('3AS', 'SE', Sheet.term1, 'physics', practical: 17, exam: 12);
    mark('3AS', 'GE', Sheet.term1, 'math', exam: 9);
    mark('3AS', 'SE', Sheet.term2, 'math', exam: 18);
    await store.flush();
    final again = Grades(Store(store.dir));
    expect(again.marks('3AS', 'SE', Sheet.term1, 'math'), [15, 13.5, null, 12.25]);
    expect(again.marks('3AS', 'SE', Sheet.term1, 'physics'), [null, null, 17, 12]);
    expect(again.marks('3AS', 'GE', Sheet.term1, 'math'), [null, null, null, 9]);
    expect(again.marks('3AS', 'SE', Sheet.term2, 'math'), [null, null, null, 18]);
    expect(again.marks('3AS', 'LE', Sheet.term1, 'math'), [null, null, null, null]);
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
    final all = coefficients['4AM']!.values.reduce((a, b) => a + b);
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
    for (final (level, stream) in const [('3AS', 'MATH'), ('4AM', ''), ('5AP', '')]) {
      final max = maxMark(level);
      for (final x in g.rows(level, stream, Sheet.term1)) {
        mark(level, stream, Sheet.term1, x.subject, work: max * .6, test: max * .55, practical: max * .7, exam: max * .5);
      }
      for (final row in g.rows(level, stream, Sheet.term1)) {
        final before = g.result(level, stream, Sheet.term1);
        final gain = gainOf(row, levelOf(level).cycle, g.marks(level, stream, Sheet.term1, row.subject), before, max: max);
        mark(level, stream, Sheet.term1, row.subject, exam: max * .5 + 2);
        expect(g.result(level, stream, Sheet.term1).average! - before.average!, closeTo(gain, 1e-9), reason: '$level ${row.subject}');
      }
    }
  });
}
