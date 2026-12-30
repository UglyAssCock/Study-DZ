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
      expect(file('files/5ap/5ap_french_t2_test_3.pdf').title('fr'), 'Devoir du 2e trimestre');
      expect(StudyFile.fromPath('files/icon.png'), isNull);
      expect(StudyFile.fromPath('files/3as/notes.txt'), isNull);
    });

    test('an official paper is called subject, stream and year', () {
      final bac = file('files/bac/bac_2026_physics_se_merged.pdf');
      expect(bac.title('ar'), 'العلوم الفيزيائية · علوم تجريبية · 2026');
      expect(bac.heading('ar'), ('العلوم الفيزيائية\nعلوم تجريبية · 2026', 'بكالوريا'));
      expect(file('files/bac/bac_2018_arabic_le_merged.pdf').heading('fr'), ('Arabe\nLangues étrangères · 2018', 'Baccalauréat'));
      expect(file('files/bem/bem_2021_math_merged.pdf').heading('ar'), ('الرياضيات 2021', 'شهادة التعليم المتوسط'));
      expect(file('files/5eme/5eme_2008_french_merged.pdf').heading('ar'), ('اللغة الفرنسية 2008', 'شهادة التعليم الابتدائي'));
      // Where subjects are mixed, a school paper starts with its subject too.
      expect(file('files/5ap/5ap_french_t2_test_3.pdf').heading('fr'), ('Français', 'Devoir du 2e trimestre'));
      expect(file('files/3as/3as_math_se_t1_resume_4.pdf', topic: 'النهايات').heading('ar'), ('النهايات', 'الرياضيات'));
    });

    test('every year of the official papers is there', () {
      Set<int?> years(String level, String subject, [String stream = '']) =>
          {for (final f in realFiles) if (f.isOfficial && f.level == level && f.subject == subject && (stream.isEmpty || f.stream == stream)) f.year};
      final all = [for (var y = 2008; y <= 2026; y++) y];
      for (final s in const ['arabic', 'math', 'french']) {
        // There was no exam in 2020, and the last one was in 2021.
        expect(years('5AP', s), containsAll([for (var y = 2008; y <= 2021; y++) if (y != 2020) y]), reason: s);
      }
      for (final s in const ['arabic', 'math', 'french', 'english', 'physics', 'science', 'islamic', 'hisgeo', 'civics']) {
        expect(years('4AM', s), containsAll(all), reason: s);
      }
      for (final s in const ['SE', 'MATH', 'TM', 'GE', 'LP', 'LE']) {
        for (final subject in const ['arabic', 'math', 'french', 'english', 'islamic', 'hisgeo', 'philo']) {
          expect(years('3AS', subject, s), containsAll(all), reason: '$subject $s');
        }
      }
    });

    test('civil engineering is not civics, and the term of a lesson called t1 is unknown', () {
      final f = file('files/2as/2as_civics_tm_t1_exam_16.pdf');
      expect((f.subject, f.stream), ('engineering', 'TM'));
      expect(file('files/4am/4am_civics_t1_exam_16.pdf').subject, 'civics');
      expect(file('files/3as/3as_math_se_t1_lesson_4.pdf').term, 0);
      expect(file('files/3as/3as_math_se_t2_resume_4.pdf').term, 2);
      expect(realFiles.where((f) => f.subject == 'civics' && f.cycle == Cycle.high), isEmpty);
    });

    test('lessons, summaries and books show their own title', () {
      expect(file('files/3as/3as_math_se_t1_resume_4.pdf', topic: 'النهايات').title('ar'), 'النهايات');
      expect(file('files/2as/2as_math_mt_book_1.pdf', topic: 'حلول تمارين الكتاب').title('ar'), 'حلول تمارين الكتاب');
      expect(file('files/2as/2as_math_mt_book_1.pdf').title('ar'), 'الكتاب المدرسي');
      expect(file('files/3as/3as_math_se_t1_exam_4.pdf', topic: 'النهايات').title('ar'), 'اختبار الفصل الأول');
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
          expect(t, isNot(matches(RegExp(r'النموذج \d|null|[Mm]od[eè]le \d'))), reason: f.path);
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

    test('a wrong file name is corrected, in every copy', () {
      const wrong = 'files/3as/3as_math_mt_t1_exam_1.pdf\nfiles/3as/3as_math_se_t1_exam_1.pdf\nfiles/3as/3as_math_tm_t1_exam_9.pdf\n';
      const right = '3as_math_mt_t1_exam_1\t4\t812\t2023\t\t\t\t3as_philo_mt_t2_test_1\n3as_math_se_t1_exam_1\t=3as_math_mt_t1_exam_1\t3as_philo_se_t2_test_1\n'
          '3as_math_tm_t1_exam_9\t8\t900\t2026\t\t\t\tbac_2026_third_lang_le_merged bac_2026_third_lang_lp_merged\n';
      final l = parseLibrary(wrong, right);
      expect([for (final f in l) (f.path, f.subject, f.stream, f.term, f.type)], [
        ('files/3as/3as_math_mt_t1_exam_1.pdf', 'philo', 'MATH', 2, DocType.test),
        ('files/3as/3as_math_se_t1_exam_1.pdf', 'philo', 'SE', 2, DocType.test),
        ('files/3as/3as_math_tm_t1_exam_9.pdf', 'third_lang', 'LE', 0, DocType.official),
        ('files/3as/3as_math_tm_t1_exam_9.pdf', 'third_lang', 'LE', 0, DocType.official),
      ]);
      expect(l.last.exam('ar'), 'بكالوريا');
    });

    test('mock exams have their own name, damaged files are left out', () {
      final l = parseLibrary(
        'files/3as/3as_math_se_t3_exam_1.pdf\nfiles/4am/4am_math_t3_exam_2.pdf\nfiles/3as/3as_hisgeo_lesson_75.pdf\n',
        '3as_math_se_t3_exam_1\t4\t812\t2023\tsm\t\t\n4am_math_t3_exam_2\t4\t812\t\tm\t\t\n3as_hisgeo_lesson_75\t0\t9\t\tx\t\t\n',
      );
      expect(l.map((f) => f.title('ar')), ['بكالوريا تجريبية', 'شهادة المتوسط التجريبية']);
      expect((l.first.hasSolution, l.first.term), (true, 3));
    });

    test('the stream named in a paper is used, whatever the file name says', () {
      const index = 'files/1as/1as_math_tc_l_t1_exam_1.pdf\nfiles/1as/1as_math_tc_st_t1_exam_1.pdf\nfiles/1as/1as_math_tc_l_t1_exam_2.pdf\n'
          'files/1as/1as_math_tc_st_t1_exam_2.pdf\nfiles/1as/1as_math_tc_l_t1_exam_3.pdf\nfiles/1as/1as_math_tc_st_t1_exam_3.pdf\n'
          'files/3as/3as_math_se_t1_exam_4.pdf\nfiles/3as/3as_math_se_t1_exam_5.pdf\nfiles/3as/3as_math_se_t1_exam_6.pdf\n';
      const catalogue = '1as_math_tc_l_t1_exam_1\t1\t9\t\tA\t\t\n1as_math_tc_st_t1_exam_1\t=1as_math_tc_l_t1_exam_1\n'
          '1as_math_tc_l_t1_exam_2\t1\t9\t\tB\t\t\n1as_math_tc_st_t1_exam_2\t=1as_math_tc_l_t1_exam_2\n'
          '1as_math_tc_l_t1_exam_3\t1\t9\t\t\t\t\n1as_math_tc_st_t1_exam_3\t=1as_math_tc_l_t1_exam_3\n'
          '3as_math_se_t1_exam_4\t1\t9\t\tsMT\t\t\n3as_math_se_t1_exam_5\t1\t9\t\tS\t\t\n';
      final lib = Library(Store(tempDir()))..setFiles(parseLibrary(index, catalogue));
      Set<String> numbers(List<StudyFile> l) => {for (final f in l) f.number};
      expect(numbers(lib.of('1AS', 'TC_ST')), {'1', '3'});
      expect(numbers(lib.of('1AS', 'TC_L')), {'2', '3'});
      expect(numbers(lib.of('1AS')), {'1', '2', '3'});
      // Later on the science streams share their papers; a filter keeps the own ones.
      final shared = lib.of('3AS', 'TM');
      expect(numbers(shared), {'4', '5', '6'});
      expect(numbers(const FileFilter(stream: 'TM').apply(shared, isSaved: (_) => false)), {'4'});
      expect(numbers(lib.search(SearchQuery('تقني رياضي'))), {'4'});
    });

    test('each document appears once in a list', () {
      final lib = Library(Store(tempDir()))..setFiles(parseLibrary(index, catalogue));
      expect(lib.of('3AS', 'SE').map((f) => f.path), ['files/3as/3as_math_se_t1_exam_1.pdf', 'files/3as/3as_math_se_t1_exam_2.pdf']);
      expect(lib.of('3AS', 'TM').first.path, 'files/3as/3as_math_tm_t1_exam_9.pdf', reason: 'the copy of the own stream comes first');
    });

    test('the real catalogue is well formed', () {
      final names = {for (final p in const LineSplitter().convert(File('files/index.txt').readAsStringSync())) catalogueName(p.trim())};
      final lines = const LineSplitter().convert(File('files/catalog.txt').readAsStringSync());
      for (final l in lines) {
        final c = l.split('\t');
        expect(names, contains(c.first), reason: l);
        final copy = c.length > 1 && c[1].startsWith('=');
        if (copy) {
          expect(names, contains(c[1].substring(1)), reason: l);
          expect(c.length, inInclusiveRange(2, 3), reason: l);
        } else {
          expect(c.length, inInclusiveRange(7, 8), reason: l);
          if (c[3].isNotEmpty) expect(int.parse(c[3]), inInclusiveRange(2003, 2026), reason: l);
          expect(c[4], matches(RegExp(r'^[smx]*[SMTGPL]*[AB]*$')), reason: l);
        }
        final real = c.length == (copy ? 3 : 8) ? c.last : '';
        for (final n in real.split(' ')) {
          if (n.isNotEmpty) expect(StudyFile.fromPath('files/x.pdf', realName: n), isNotNull, reason: l);
        }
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
      StudyFile.fromPath('files/3as/3as_physics_mt_t3_exam_2.pdf', isMock: true)!,
      StudyFile.fromPath('files/4am/4am_physics_t3_exam_2.pdf', isMock: true)!,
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
      expect(find('شهادة التعليم المتوسط'), [2, 6]);
    });

    test('finds mock exams', () {
      expect(find('بكالوريا تجريبية'), [5]);
      expect(find('بكالوريا تجريبي فيزياء'), [5]);
      expect(find('bac blanc'), [5]);
      expect(find('امتحان تجريبي'), [5, 6]);
      expect(find('علوم تجريبية'), [0, 1, 3]);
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

    test('papers of the subject come before papers that only mention it', () {
      final lib = Library(Store(tempDir()))
        ..setFiles([
          file('files/3as/3as_philo_mt_t1_exam_1.pdf', topic: 'الرياضيات واليقين', year: 2025, solved: true),
          file('files/2as/2as_math_se_t1_exam_2.pdf', year: 2020),
          file('files/3as/3as_math_se_t1_exam_3.pdf', year: 2019),
        ]);
      expect(lib.search(SearchQuery('رياضيات'), level: '3AS', stream: 'MATH').map((f) => f.number), ['3', '2', '1']);
      expect(lib.search(SearchQuery('رياضيات فلسفة'), level: '3AS', stream: 'MATH').map((f) => f.number), ['1']);
    });

    test('the own level and stream come first', () {
      final lib = Library(Store(tempDir()))..setFiles(realFiles);
      final found = lib.search(SearchQuery('رياضيات'), level: '2AS', stream: 'GE');
      final own = lib.ofSubject('2AS', 'GE', 'math').length;
      expect(found.take(own).every((f) => f.level == '2AS' && Library.suits(f, 'GE')), isTrue);
      expect(found.skip(own + 200).any((f) => f.level != '2AS'), isTrue);
    });
  });

  group('Streams', () {
    StudyFile named(String path, List<String> streams) => StudyFile.fromPath(path, forStreams: streams)!;

    test('a paper is shown to the streams its heading names', () {
      final f = named('files/3as/3as_science_se_t2_exam_5.pdf', const ['SE', 'MATH']);
      expect([for (final s in bacStreams) if (Library.suits(f, s.code)) s.code], ['SE', 'MATH']);
      // The natural sciences of the other papers are too much for the mathematics stream.
      expect(Library.suits(file('files/3as/3as_science_se_t2_exam_6.pdf'), 'MATH'), isFalse);
      // A heading read wrongly does not give a stream a subject that it is not taught.
      final wrong = named('files/3as/3as_accounting_ge_t1_exam_29.pdf', const ['MATH', 'GE']);
      expect([for (final s in bacStreams) if (Library.suits(wrong, s.code)) s.code], ['GE']);
    });

    test('management shares the philosophy of the science streams, and nothing else', () {
      expect(Library.suits(file('files/3as/3as_philo_mt_t1_exam_1.pdf'), 'GE'), isTrue);
      expect(Library.suits(file('files/3as/3as_philo_lp_t1_exam_1.pdf'), 'GE'), isFalse);
      expect(Library.suits(file('files/3as/3as_math_se_t1_exam_1.pdf'), 'GE'), isFalse);
    });

    test('every main subject of a stream has documents, and philosophy starts with the third year', () {
      final lib = Library(Store(tempDir()))..setFiles(realFiles);
      for (final s in const ['SE', 'MATH', 'TM', 'GE', 'LE']) {
        // The school book was imported for foreign languages too.
        expect(lib.ofSubject('2AS', s, 'philo').where((f) => f.type != DocType.book), isEmpty, reason: s);
        expect(lib.ofSubject('3AS', s, 'philo').length, greaterThan(100), reason: s);
      }
      expect(lib.ofSubject('3AS', 'LP', 'third_lang'), isEmpty);
      expect(lib.ofSubject('2AS', 'LP', 'philo').length, greaterThan(60));
      const main = {
        'SE': ['arabic', 'math', 'physics', 'science'], 'MATH': ['arabic', 'math', 'physics', 'science'], 'TM': ['arabic', 'math', 'physics', 'engineering'],
        'GE': ['arabic', 'math', 'accounting', 'economy', 'law'], 'LP': ['arabic', 'philo'], 'LE': ['arabic', 'french', 'english', 'third_lang'],
      };
      main.forEach((stream, subjects) {
        for (final level in const ['2AS', '3AS']) {
          for (final s in subjects) {
            expect(lib.ofSubject(level, stream, s), isNotEmpty, reason: '$level $stream $s');
          }
        }
      });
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
