import 'curriculum.dart';

enum DocType { lesson, summary, test, exam, book, official }

/// One document of the library.
///
/// The level, subject, term and so on come from the file name. The school, year, topic, number of
/// pages, "has a solution" and "mock exam" come from files/catalog.txt, which tools/catalog builds by
/// reading the documents. They stay empty when they could not be read: the app never guesses them.
class StudyFile {
  StudyFile({
    required this.path,
    required this.level,
    required this.subject,
    required this.stream,
    required this.type,
    required this.term,
    required this.number,
    this.year,
    this.pages = 0,
    this.sizeKb = 0,
    this.school = '',
    this.topic = '',
    this.hasSolution = false,
    this.isMock = false,
    this.forStreams = const [],
    this.docId = '',
    this.search = '',
  });

  final String path, level, subject, number;

  /// Stream code, or 'ALL'.
  final String stream;
  final DocType type;

  /// 1 to 3, or 0 when it is unknown or has no meaning: books, official exams, most lessons.
  final int term;

  /// Year of an official exam, or the first year of the school year (2023 for 2023/2024).
  final int? year;
  final int pages, sizeKb;
  final String school;

  /// What an exam is about, or the title of a lesson, a summary or a book.
  final String topic;
  final bool hasSolution;

  /// Written by a school to prepare for the BAC, the BEM or the primary certificate.
  final bool isMock;

  /// Streams named in the heading of the document, or empty. The file name is less exact: science
  /// streams share their papers, and all first-year papers are filed under both common cores.
  final List<String> forStreams;

  /// The same document is stored once per stream. All its copies share this id.
  final String docId;

  /// Normalised school and topic, ready to be searched.
  final String search;

  bool get isOfficial => type == DocType.official;
  bool get isImage => !path.toLowerCase().endsWith('.pdf');
  Cycle get cycle => levelOf(level).cycle;

  static const _levels = ['1ap', '2ap', '3ap', '4ap', '5ap', '1am', '2am', '3am', '4am', '1as', '2as', '3as'];
  static const _ids = [
    'math', 'arabic', 'physics', 'science', 'french', 'english', 'hisgeo', 'islamic', 'philo', 'civics', 'cs', //
    'accounting', 'economy', 'law', 'engineering', 'amazigh', 'art',
  ];
  static const _alias = {'tech': 'engineering', 'francais': 'french', 'anglais': 'english', 'arabe': 'arabic'};
  static const _streams = {'lp': 'LP', 'ge': 'GE', 'le': 'LE', 'tm': 'TM', 'mt': 'MATH', 'se': 'SE'};
  static final _split = RegExp(r'[_\-/.]+');
  static final _year = RegExp(r'^20(?:0[89]|[1-9]\d)$');
  static final _digits = RegExp(r'^\d+$');

  /// Understands names such as `files/2as/2as_math_mt_t1_exam_12.pdf` or
  /// `files/bac/bac_2018_arabic_le_merged.pdf`. Returns null for anything that is not a document.
  /// [realName] is given when the document is not what its file name says, for example `2as_math_mt_t2_test_12`.
  static StudyFile? fromPath(
    String path, {
    String realName = '',
    int? year,
    int pages = 0,
    int sizeKb = 0,
    String school = '',
    String topic = '',
    bool hasSolution = false,
    bool isMock = false,
    List<String> forStreams = const [],
    String docId = '',
    String search = '',
  }) {
    final lower = path.toLowerCase();
    if (!lower.endsWith('.pdf') && !lower.endsWith('.png') && !lower.endsWith('.jpg') &&
        !lower.endsWith('.jpeg') && !lower.endsWith('.webp')) {
      return null;
    }
    final stem = realName.isNotEmpty ? realName : lower.substring(lower.lastIndexOf('/') + 1, lower.lastIndexOf('.'));
    if (stem == 'icon' || stem.endsWith('_sol') || stem.endsWith('_cor') || stem.endsWith('_corrige')) return null;
    final parts = stem.contains('-') || stem.contains('.') || stem.contains('__') ? stem.split(_split) : stem.split('_');

    final exam = parts.contains('bac') ? '3AS' : parts.contains('bem') ? '4AM' : parts.contains('5eme') ? '5AP' : null;
    var level = exam;
    if (level == null) {
      bool isLevel(String p) => p.length == 3 && _levels.contains(p);
      final l = parts.where(isLevel).firstOrNull ?? (realName.isEmpty ? lower.split('/').where(isLevel).firstOrNull : null);
      level = l?.toUpperCase();
    }
    String? subject = stem.contains('third_lang') ? 'third_lang' : null;
    if (subject == null) {
      for (final p in parts) {
        final id = _alias[p] ?? p;
        if (_ids.contains(id)) {
          subject = id;
          break;
        }
      }
    }
    if (level == null || subject == null) return null;
    // Civil engineering was filed under civics, which is not taught in high school.
    if (subject == 'civics' && level.endsWith('AS')) subject = 'engineering';

    var stream = 'ALL';
    if (stem.contains('_tc_st')) {
      stream = 'TC_ST';
    } else if (stem.contains('_tc_l')) {
      stream = 'TC_L';
    } else {
      for (final p in parts) {
        if (_streams.containsKey(p)) stream = _streams[p]!;
      }
    }
    if (subject == 'accounting' || subject == 'economy' || subject == 'law') stream = 'GE';
    if (subject == 'third_lang') stream = 'LE';
    if (subject == 'engineering') stream = level == '1AS' ? 'TC_ST' : 'TM';

    final hasTerm = parts.contains('t1') || parts.contains('t2') || parts.contains('t3');
    int? nameYear;
    for (final p in parts) {
      if (p.length == 4 && _year.hasMatch(p)) nameYear = int.parse(p);
    }
    bool has(String word) => parts.contains(word) || parts.contains('${word}s');
    final type = has('book')
        ? DocType.book
        : has('lesson')
            ? DocType.lesson
            : has('resume')
                ? DocType.summary
                : has('test')
                    ? DocType.test
                    : exam != null && !hasTerm
                        ? DocType.official
                        : DocType.exam;
    return StudyFile(
      path: path,
      level: level,
      subject: subject,
      stream: stream,
      type: type,
      term: type == DocType.book || type == DocType.official
          ? 0
          : parts.contains('t3')
              ? 3
              : parts.contains('t2')
                  ? 2
                  // Lessons and summaries are all called "t1", whatever their term.
                  : type == DocType.lesson || type == DocType.summary
                      ? 0
                      : 1,
      number: type == DocType.official ? '' : _lastNumber(parts),
      year: type == DocType.official ? (nameYear ?? year) : year,
      pages: pages,
      sizeKb: sizeKb,
      school: school,
      topic: topic,
      hasSolution: hasSolution,
      isMock: isMock,
      forStreams: forStreams,
      docId: docId.isEmpty ? path : docId,
      search: search,
    );
  }

  static String _lastNumber(List<String> parts) {
    for (final p in parts.reversed) {
      if (p.length <= 4 && _digits.hasMatch(p)) return '${int.parse(p)}';
    }
    return '';
  }

  /// Lessons, summaries and most books have a title of their own.
  bool get hasOwnTitle => topic.isNotEmpty && (type == DocType.lesson || type == DocType.summary || type == DocType.book);

  /// One line under the title: the topics, or the school when they are not known.
  String get about => hasOwnTitle ? '' : topic.isNotEmpty ? topic : school;

  /// "بكالوريا", "شهادة التعليم المتوسط"...: which exam an official paper is from.
  String exam(String lang) => switch (level) {
        '3AS' => const L10nText('بكالوريا', 'Baccalauréat', 'Baccalaureate'),
        '4AM' => const L10nText('شهادة التعليم المتوسط', 'BEM', 'BEM'),
        _ => const L10nText('شهادة التعليم الابتدائي', 'Examen de 5ème', 'Primary certificate'),
      }
          .of(lang);

  /// "درس", "ملخص" or "كتاب": what a document with its own title is.
  String kind(String lang) => switch (type) {
        DocType.lesson => const L10nText('درس', 'Cours', 'Lesson'),
        DocType.summary => const L10nText('ملخص', 'Résumé', 'Summary'),
        DocType.book => const L10nText('كتاب', 'Livre', 'Book'),
        _ => const L10nText('', '', ''),
      }
          .of(lang);

  /// "الرياضيات · علوم تجريبية · 2026" for an official paper, "اختبار الفصل الأول" for a school paper, or the
  /// title of the lesson, summary or book. See [heading] for the same in two short lines.
  String title(String lang) {
    if (hasOwnTitle) return topic;
    if (isMock) {
      return switch (level) {
        '3AS' => const L10nText('بكالوريا تجريبية', 'Bac blanc', 'Mock BAC'),
        '4AM' => const L10nText('شهادة المتوسط التجريبية', 'BEM blanc', 'Mock BEM'),
        _ => const L10nText('امتحان تجريبي', 'Examen blanc', 'Mock exam'),
      }
          .of(lang);
    }
    return switch (type) {
      DocType.official => [subjectName(subject, lang, level), if (stream != 'ALL') streamName(stream, lang), '$year'].join(' · '),
      DocType.exam => switch (term) {
          3 => const L10nText('اختبار الفصل الثالث', 'Composition du 3e trimestre', 'Term 3 exam'),
          2 => const L10nText('اختبار الفصل الثاني', 'Composition du 2e trimestre', 'Term 2 exam'),
          _ => const L10nText('اختبار الفصل الأول', 'Composition du 1er trimestre', 'Term 1 exam'),
        }
            .of(lang),
      DocType.test => switch (term) {
          3 => const L10nText('فرض الفصل الثالث', 'Devoir du 3e trimestre', 'Term 3 test'),
          2 => const L10nText('فرض الفصل الثاني', 'Devoir du 2e trimestre', 'Term 2 test'),
          _ => const L10nText('فرض الفصل الأول', 'Devoir du 1er trimestre', 'Term 1 test'),
        }
            .of(lang),
      DocType.lesson || DocType.summary => kind(lang),
      DocType.book => const L10nText('الكتاب المدرسي', 'Manuel scolaire', 'Textbook').of(lang),
    };
  }

  /// For places that show several subjects: the text that has to stand out, always with the subject or the
  /// document's own title, and the smaller line that goes with it.
  ///
  /// An official paper has its subject on the first line and "علوم تجريبية · 2026" on the second, or
  /// "الرياضيات 2026" where there are no streams.
  (String big, String small) heading(String lang) {
    final name = subjectName(subject, lang, level);
    if (isOfficial) return (stream == 'ALL' ? '$name $year' : '$name\n${streamName(stream, lang)} · $year', exam(lang));
    return hasOwnTitle ? (topic, name) : (name, title(lang));
  }

  /// "2023/2024" for school papers, "2024" for official exams, or ''.
  String get yearLabel => year == null
      ? ''
      : isOfficial
          ? '$year'
          : '$year/${year! + 1}';

  String url(String base) => '$base/${path.split('/').map(Uri.encodeComponent).join('/')}';
}

String docTypeName(DocType t, String lang) => switch (t) {
      DocType.lesson => const L10nText('دروس', 'Cours', 'Lessons'),
      DocType.summary => const L10nText('ملخصات', 'Résumés', 'Summaries'),
      DocType.test => const L10nText('فروض', 'Devoirs', 'Tests'),
      DocType.exam => const L10nText('اختبارات', 'Compositions', 'Exams'),
      DocType.book => const L10nText('كتب', 'Manuels', 'Textbooks'),
      DocType.official => const L10nText('مواضيع رسمية', 'Sujets officiels', 'Official exams'),
    }
        .of(lang);

String sizeLabel(int kb, String lang) {
  if (kb <= 0) return '';
  final mb = kb >= 1000;
  final n = mb ? (kb / 1024).toStringAsFixed(kb >= 10240 ? 0 : 1) : '$kb';
  return lang == 'ar' ? '$n ${mb ? 'م.ب' : 'ك.ب'}' : '$n ${mb ? 'MB' : 'KB'}';
}
