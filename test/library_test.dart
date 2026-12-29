import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:study_dz/core/store.dart';
import 'package:study_dz/data/curriculum.dart';
import 'package:study_dz/data/file_filter.dart';
import 'package:study_dz/data/library.dart';
import 'package:study_dz/data/search.dart';
import 'package:study_dz/data/study_file.dart';

import 'support.dart';

StudyFile file(String path, {String school = '', String topic = '', int? year, bool solved = false, String docId = ''}) => StudyFile.fromPath(path,
    school: school, topic: topic, year: year, hasSolution: solved, docId: docId, search: normalise('$school $topic'))!;

void main() {
  group('File names', () {
    test('level, subject, stream, term and kind', () {
      final f = file('files/2as/2as_math_mt_t1_exam_12.pdf');
      expect((f.level, f.subject, f.stream, f.term, f.type, f.number), ('2AS', 'math', 'MATH', 1, DocType.exam, '12'));
      final b = file('files/bac/bac_2018_arabic_le_merged.pdf');
      expect((b.level, b.subject, b.stream, b.term, b.type, b.year), ('3AS', 'arabic', 'LE', 0, DocType.official, 2018));
      expect(file('files/bem/bem_2021_math_merged.pdf').title('ar'), 'شهادة التعليم المتوسط 2021');
      expect(file('files/5ap/5ap_french_t2_test_3.pdf').title('fr'), 'Devoir du 2e trimestre');
      expect(StudyFile.fromPath('files/icon.png'), isNull);
      expect(StudyFile.fromPath('files/3as/notes.txt'), isNull);
    });

    test('every file of the real list is understood', () {
      final paths = const LineSplitter().convert(File('files/index.txt').readAsStringSync()).where((l) => l.trim().isNotEmpty).toList();
      final unknown = paths.where((p) => StudyFile.fromPath(p) == null).toList();
      expect(paths.length, greaterThan(35000));
      expect(unknown, isEmpty);
      final known = {for (final s in allSubjects) s.id};
      expect(realFiles.map((f) => f.subject).toSet().difference(known), isEmpty);
    });

    test('nothing is called "النموذج 37" any more', () {
      for (final f in realFiles) {
        for (final l in ['ar', 'fr', 'en']) {
          final t = f.title(l);
          expect(t, isNot(matches(RegExp('نموذج|null|[Mm]od[eè]le'))), reason: f.path);
          expect(t.trim(), isNotEmpty, reason: f.path);
        }
      }
    });
  });

  group('Catalogue', () {
    const index = 'files/3as/3as_math_se_t1_exam_1.pdf\nfiles/3as/3as_math_tm_t1_exam_9.pdf\nfiles/3as/3as_math_se_t1_exam_2.pdf\n';
    const catalogue = '3as_math_se_t1_exam_1\t4\t812\t2023\ts\tثانوية ابن رشد\tالدوال، الاشتقاق\n3as_math_tm_t1_exam_9\t=3as_math_se_t1_exam_1\n';

    test('school, topic, year, pages and solution are joined with the list', () {
      final f = parseLibrary(index, catalogue).first;
      expect((f.pages, f.sizeKb, f.year, f.hasSolution, f.school, f.topic), (4, 812, 2023, true, 'ثانوية ابن رشد', 'الدوال، الاشتقاق'));
      expect(f.yearLabel, '2023/2024');
    });

    test('a copy shares what is known, a file without a line stays usable', () {
      final l = parseLibrary(index, catalogue);
      expect((l[1].docId, l[1].school, l[1].stream), ('3as_math_se_t1_exam_1', 'ثانوية ابن رشد', 'TM'));
      expect((l[2].school, l[2].year, l[2].hasSolution), ('', null, false));
    });

    test('each document appears once in a list', () {
      final lib = Library(Store(tempDir()))..setFiles(parseLibrary(index, catalogue));
      expect(lib.of('3AS', 'SE').map((f) => f.path), ['files/3as/3as_math_se_t1_exam_1.pdf', 'files/3as/3as_math_se_t1_exam_2.pdf']);
      expect(lib.of('3AS', 'TM').first.path, 'files/3as/3as_math_tm_t1_exam_9.pdf', reason: 'the copy of the own stream comes first');
    });

    test('the real catalogue is well formed', () {
      final names = {for (final f in realFiles) catalogueName(f.path)};
      final lines = const LineSplitter().convert(File('files/catalog.txt').readAsStringSync());
      for (final l in lines) {
        final c = l.split('\t');
        expect(names, contains(c.first), reason: l);
        if (c.length == 2) {
          expect(c[1], startsWith('='), reason: l);
          expect(names, contains(c[1].substring(1)), reason: l);
          continue;
        }
        expect(c.length, 7, reason: l);
        if (c[3].isNotEmpty) expect(int.parse(c[3]), inInclusiveRange(2003, 2026), reason: l);
      }
    });
  });

  group('Search', () {
    final files = [
      file('files/3as/3as_math_se_t1_exam_1.pdf', school: 'ثانوية محمد بوضياف', topic: 'الدوال الأسية', year: 2023, solved: true),
      file('files/3as/3as_physics_se_t2_test_4.pdf', year: 2022),
      file('files/4am/4am_math_t3_exam_7.pdf', school: 'متوسطة الأمير عبد القادر', topic: 'الدوال التآلفية'),
      file('files/bac/bac_2023_math_se_merged.pdf', solved: true),
      file('files/2as/2as_french_lp_t1_test_3.pdf', topic: 'Le reportage touristique'),
    ];
    List<int> find(String q) {
      final s = SearchQuery(q);
      return s.isEmpty ? [] : [for (final (i, f) in files.indexed) if (s.matches(f)) i];
    }

    test('understands how students write', () {
      expect(find('رياضيات'), [0, 2, 3]);
      expect(find('الرياضيات الثالثة ثانوي'), [0, 3]);
      expect(find('math 3as'), [0, 3]);
      expect(find('اختبار رياضيات الفصل الأول مع الحل'), [0]);
      expect(find('فرض فيزياء'), [1]);
      expect(find('بكالوريا رياضيات 2023'), [0, 3]);
      expect(find('شهادة التعليم المتوسط'), [2]);
    });

    test('finds topics and schools whatever the spelling', () {
      expect(find('الدوال'), [0, 2]);
      expect(find('الدوال الاسيه'), [0]);
      expect(find('بوضياف'), [0]);
      expect(find('متوسطة الامير'), [2]);
      expect(find('reportage'), [4]);
      expect(find('REPORTAGE TOURISTIQUE'), [4]);
    });

    test('a year finds both school years that contain it', () {
      expect(find('2023'), [0, 1, 3]);
      expect(find('2024'), [0]);
    });

    test('empty and meaningless questions find nothing', () {
      expect(find(''), isEmpty);
      expect(find('  ؟ '), isEmpty);
      expect(find('كلمة لا وجود لها'), isEmpty);
    });

    test('is quick on the whole library', () {
      final lib = Library(Store(tempDir()))..setFiles(realFiles);
      lib.search(SearchQuery('رياضيات'), level: '3AS', stream: 'SE'); // warm up
      for (final q in ['رياضيات', 'اختبار الفصل الأول', 'الدوال الأسية', '2023 مع الحل', 'xyz']) {
        final w = Stopwatch()..start();
        final found = lib.search(SearchQuery(q), level: '3AS', stream: 'SE');
        expect(w.elapsedMilliseconds, lessThan(400), reason: '$q took ${w.elapsedMilliseconds} ms for ${found.length} documents');
        // ignore: avoid_print
        print('$q: ${found.length} documents, ${w.elapsedMilliseconds} ms');
      }
    });

    test('the own level and stream come first', () {
      final lib = Library(Store(tempDir()))..setFiles(realFiles);
      final found = lib.search(SearchQuery('رياضيات'), level: '2AS', stream: 'GE');
      final own = lib.ofSubject('2AS', 'GE', 'math').length;
      expect(found.take(own).every((f) => f.level == '2AS' && Library.suits(f, 'GE')), isTrue);
      expect(found.skip(own + 200).any((f) => f.level != '2AS'), isTrue);
    });
  });

  test('filters can be combined', () {
    final files = [
      file('files/3as/3as_math_se_t1_exam_1.pdf', year: 2023, solved: true, topic: 'الدوال'),
      file('files/3as/3as_math_se_t1_test_2.pdf', year: 2023),
      file('files/3as/3as_math_se_t2_exam_3.pdf', year: 2021, solved: true),
    ];
    List<int> on(FileFilter f) => [for (final x in f.apply(files, isSaved: (f) => f.number == '3')) files.indexOf(x)];
    expect(on(const FileFilter()), [0, 1, 2]);
    expect(on(const FileFilter(types: {DocType.exam})), [0, 2]);
    expect(on(const FileFilter(types: {DocType.exam}, term: 1)), [0]);
    expect(on(const FileFilter(year: 2023)), [0, 1]);
    expect(on(const FileFilter(solved: true)), [0, 2]);
    expect(on(const FileFilter(saved: true)), [2]);
    expect(on(const FileFilter(text: 'الدوال')), [0]);
    expect(const FileFilter(year: 2023).copyWith(year: () => null).isEmpty, isTrue);
    expect(FileFilter.years(files), {2023: 2, 2021: 1});
  });

  test('official exams: newest first, one per year for a stream', () {
    final lib = Library(Store(tempDir()))..setFiles(realFiles);
    final bac = lib.official('3AS', subject: 'math', stream: 'SE');
    expect(bac, isNotEmpty);
    final years = bac.map((f) => f.year!).toList();
    expect(years.toSet().length, years.length);
    expect(years, [...years]..sort((a, b) => b.compareTo(a)));
  });
}
