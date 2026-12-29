import 'curriculum.dart';
import 'study_file.dart';

/// Makes different spellings comparable: "الأُولى" and "الاولي", "É" and "e", "٢٠٢٤" and "2024".
String normalise(String s) {
  final out = StringBuffer();
  var space = true;
  for (final r in s.toLowerCase().runes) {
    if ((r >= 0x64B && r <= 0x65F) || r == 0x640 || r == 0x670) continue; // vowel marks, stretching
    String c;
    if (r >= 0x660 && r <= 0x669) {
      c = String.fromCharCode(r - 0x660 + 48);
    } else if (r >= 0x6F0 && r <= 0x6F9) {
      c = String.fromCharCode(r - 0x6F0 + 48);
    } else {
      c = _same[r] ?? String.fromCharCode(r);
    }
    final code = c.codeUnitAt(0);
    final letter = (code >= 48 && code <= 57) || (code >= 97 && code <= 122) || (code >= 0x620 && code <= 0x6D3) || code >= 0x2D30 && code <= 0x2D7F;
    if (letter) {
      out.write(c);
      space = false;
    } else if (!space) {
      out.write(' ');
      space = true;
    }
  }
  return out.toString().trimRight();
}

const _same = <int, String>{
  0x622: 'ا', 0x623: 'ا', 0x625: 'ا', 0x671: 'ا', 0x649: 'ي', 0x6CC: 'ي', 0x626: 'ي', 0x624: 'و', 0x629: 'ه', //
  0x6BE: 'ه', 0x6D5: 'ه', 0x6A9: 'ك', 0x6A4: 'ف', 0x6AF: 'ق',
  0xE0: 'a', 0xE2: 'a', 0xE4: 'a', 0xE7: 'c', 0xE8: 'e', 0xE9: 'e', 0xEA: 'e', 0xEB: 'e', 0xEE: 'i', 0xEF: 'i',
  0xF4: 'o', 0xF6: 'o', 0xF9: 'u', 0xFB: 'u', 0xFC: 'u', 0x153: 'oe',
};

/// What one word (or known expression) of a query can mean.
class _Meaning {
  const _Meaning({this.levels, this.subjects, this.streams, this.types, this.term, this.cycle, this.solution = false, this.mock = false});
  final Set<String>? levels, subjects, streams;
  final Set<DocType>? types;
  final int? term;
  final Cycle? cycle;
  final bool solution, mock;

  bool matches(StudyFile f) =>
      (levels == null || levels!.contains(f.level)) &&
      (subjects == null || subjects!.contains(f.subject)) &&
      (streams == null || (f.forStreams.isEmpty ? streams!.contains(f.stream) : f.forStreams.any(streams!.contains))) &&
      (types == null || types!.contains(f.type)) &&
      (term == null || term == f.term) &&
      (cycle == null || cycle == f.cycle) &&
      (!solution || f.hasSolution) &&
      (!mock || f.isMock);
}

_Meaning _subj(String id) => _Meaning(subjects: {id});
_Meaning _lvl(String c) => _Meaning(levels: {c});
_Meaning _strm(String c) => _Meaning(streams: {c});

/// Written already normalised and without a leading "ال".
final Map<String, List<_Meaning>> _dictionary = () {
  final d = <String, List<_Meaning>>{};
  void add(List<String> words, _Meaning m) {
    for (final w in words) {
      (d[_bare(normalise(w))] ??= []).add(m);
    }
  }

  add(['عربية', 'لغة عربية', 'ادب عربي', 'arabe', 'arabic'], _subj('arabic'));
  add(['رياضيات', 'رياضية', 'ماط', 'math', 'maths', 'mathematiques', 'mathematics'], _subj('math'));
  add(['فيزياء', 'فيزيائية', 'علوم فيزيائية', 'كيمياء', 'physique', 'physics', 'chimie'], _subj('physics'));
  add(['علوم طبيعية', 'طبيعة', 'علوم طبيعة وحياة', 'علوم الطبيعة والحياة', 'تربية علمية', 'snv', 'svt', 'biologie', 'science', 'sciences'], _subj('science'));
  add(['علوم'], const _Meaning(subjects: {'science', 'physics'}));
  add(['علوم'], _strm('SE'));
  add(['اسلامية', 'تربية اسلامية', 'علوم اسلامية', 'شريعة', 'islamique', 'islamic'], _subj('islamic'));
  add(['تاريخ', 'جغرافيا', 'اجتماعيات', 'تاريخ وجغرافيا', 'histoire', 'geographie', 'geo', 'history', 'geography'], _subj('hisgeo'));
  add(['مدنية', 'تربية مدنية', 'civique', 'civics'], _subj('civics'));
  add(['فرنسية', 'لغة فرنسية', 'francais', 'french'], _subj('french'));
  add(['انجليزية', 'لغة انجليزية', 'anglais', 'english'], _subj('english'));
  add(['معلوماتية', 'اعلام الي', 'اعلام الالي', 'informatique', 'info', 'computer'], _subj('cs'));
  add(['فلسفة', 'philo', 'philosophie', 'philosophy'], _subj('philo'));
  add(['محاسبة', 'تسيير محاسبي', 'تسيير محاسبي ومالي', 'comptabilite', 'compta', 'accounting'], _subj('accounting'));
  add(['اقتصاد', 'مناجمنت', 'اقتصاد ومناجمنت', 'economie', 'economics', 'management'], _subj('economy'));
  add(['قانون', 'droit', 'law'], _subj('law'));
  add(['تكنولوجيا', 'هندسة', 'هندسة مدنية', 'هندسة كهربائية', 'هندسة ميكانيكية', 'هندسة طرائق', 'technologie', 'genie', 'technology', 'engineering'], _subj('engineering'));
  add(['اسبانية', 'المانية', 'ايطالية', 'لغة ثالثة', 'لغة اجنبية ثالثة', 'espagnol', 'allemand', 'italien'], _subj('third_lang'));
  add(['امازيغية', 'لغة امازيغية', 'tamazight', 'amazigh'], _subj('amazigh'));

  add(['علوم تجريبية', 'تجريبية', 'sciences experimentales'], _strm('SE'));
  add(['شعبة رياضيات', 'رياضيات شعبة'], _strm('MATH'));
  add(['تقني رياضي', 'تقني', 'رياضي', 'technique mathematique'], _strm('TM'));
  add(['تسيير واقتصاد', 'تسيير', 'gestion', 'gestion et economie'], _strm('GE'));
  add(['اداب وفلسفة', 'اداب', 'lettres'], const _Meaning(streams: {'LP', 'TC_L'}));
  add(['لغات اجنبية', 'لغات', 'langues'], _strm('LE'));
  add(['جذع مشترك علوم', 'جذع مشترك علوم وتكنولوجيا'], _strm('TC_ST'));
  add(['جذع مشترك اداب', 'جذع مشترك ادب'], _strm('TC_L'));

  const ord = [
    ['اولي', 'اول', 'واحده', '1', '1ere'], ['ثانيه', 'ثاني', '2', '2eme'], ['ثالثه', 'ثالث', '3', '3eme'], //
    ['رابعه', 'رابع', '4', '4eme'], ['خامسه', 'خامس', '5', '5eme'],
  ];
  const cyc = [
    ('AP', ['ابتدايي', 'primaire'], 5), ('AM', ['متوسط', 'moyen', 'moyenne'], 4), ('AS', ['ثانوي', 'secondaire', 'lycee'], 3), //
  ];
  for (final (suffix, names, n) in cyc) {
    for (var i = 0; i < n; i++) {
      final code = '${i + 1}$suffix';
      add([code], _lvl(code));
      for (final o in ord[i]) {
        for (final c in names) {
          add(['$o $c', 'سنه $o $c'], _lvl(code));
        }
      }
    }
  }
  add(['ابتدائي', 'primaire', 'primary'], const _Meaning(cycle: Cycle.primary));
  add(['متوسط', 'moyen', 'cem', 'middle'], const _Meaning(cycle: Cycle.middle));
  add(['ثانوي', 'secondaire', 'lycee', 'high school'], const _Meaning(cycle: Cycle.high));

  add(['بكالوريا', 'باكالوريا', 'باك', 'bac', 'baccalaureat'], const _Meaning(levels: {'3AS'}));
  add(['موضوع بكالوريا', 'مواضيع بكالوريا', 'bac officiel'], const _Meaning(levels: {'3AS'}, types: {DocType.official}));
  add(['بيام', 'bem', 'شهادة التعليم المتوسط', 'شهاده المتوسط'], const _Meaning(levels: {'4AM'}));
  add(['سانكيام', '5eme', 'شهادة التعليم الابتدائي', 'شهاده الابتدائي'], const _Meaning(levels: {'5AP'}));
  add(['تجريبي', 'تجريبية', 'امتحان تجريبي', 'اختبار تجريبي', 'blanc', 'examen blanc', 'mock', 'mock exam'], const _Meaning(mock: true));
  add(['بكالوريا تجريبية', 'بكالوريا تجريبي', 'باكالوريا تجريبية', 'باك تجريبي', 'bac blanc', 'mock bac'], const _Meaning(levels: {'3AS'}, mock: true));
  add(['بيام تجريبي', 'شهادة المتوسط التجريبية', 'شهادة التعليم المتوسط التجريبية', 'bem blanc', 'mock bem'], const _Meaning(levels: {'4AM'}, mock: true));
  add(['رسمي', 'رسمية', 'officiel', 'official'], const _Meaning(types: {DocType.official}));

  add(['اختبار', 'اختبارات', 'امتحان', 'امتحانات', 'composition', 'examen', 'exam'], const _Meaning(types: {DocType.exam, DocType.official}));
  add(['فرض', 'فروض', 'devoir', 'devoirs', 'test'], const _Meaning(types: {DocType.test}));
  add(['درس', 'دروس', 'مذكرة', 'مذكرات', 'cours', 'lesson'], const _Meaning(types: {DocType.lesson, DocType.summary}));
  add(['ملخص', 'ملخصات', 'resume', 'summary'], const _Meaning(types: {DocType.summary}));
  add(['كتاب', 'كتب', 'livre', 'manuel', 'book'], const _Meaning(types: {DocType.book}));
  add(['حل', 'حلول', 'مع حل', 'مع الحل', 'تصحيح', 'مع التصحيح', 'مصحح', 'محلول', 'محلوله', 'corrige', 'solution', 'correction'], const _Meaning(solution: true));

  const terms = [['اول', '1', '1er', 't1'], ['ثاني', '2', '2eme', '2e', 't2'], ['ثالث', '3', '3eme', '3e', 't3']];
  for (var t = 0; t < 3; t++) {
    for (final o in terms[t]) {
      add(['فصل $o', 'ثلاثي $o', 'trimestre $o', '$o trimestre', 'term $o'], _Meaning(term: t + 1));
    }
    add(['t${t + 1}'], _Meaning(term: t + 1));
  }
  return d;
}();

String _bare(String s) =>
    s.split(' ').map((w) => w.length > 4 && w.startsWith('ال') ? w.substring(2) : w.length > 5 && w.startsWith('وال') ? 'و${w.substring(3)}' : w).join(' ');

final int _longest = _dictionary.keys.map((k) => ' '.allMatches(k).length + 1).reduce((a, b) => a > b ? a : b);
const _noise = {'في', 'ماده', 'مع', 'من', 'سنه', 'فصل', 'شعبه', 'de', 'du', 'la', 'le', 'en', 'et', 'و', 'لغه'};

class _Term {
  _Term(this.text, this.meanings);
  final String text;
  final List<_Meaning> meanings;
}

/// A query split into words the app understands ("رياضيات", "3AS", "مع الحل", "2024") and words that
/// are looked for in school names and topics.
class SearchQuery {
  SearchQuery(String text) {
    final words = normalise(text).split(' ').where((w) => w.isNotEmpty).toList();
    var i = 0;
    while (i < words.length) {
      var used = 0;
      for (var n = _longest; n > 0 && used == 0; n--) {
        if (i + n > words.length) continue;
        final phrase = words.sublist(i, i + n).join(' ');
        final m = _dictionary[_bare(phrase)];
        if (m != null) {
          _terms.add(_Term(phrase, m));
          used = n;
        }
      }
      if (used == 0) {
        final w = words[i];
        final y = int.tryParse(w);
        if (y != null && y >= 2005 && y <= 2040) {
          _years.add(y);
        } else if (!_noise.contains(w) && (w.length > 1 || words.length == 1)) {
          _terms.add(_Term(w, const []));
        }
        used = 1;
      }
      i += used;
    }
  }

  final List<_Term> _terms = [];
  final List<int> _years = [];

  bool get isEmpty => _terms.isEmpty && _years.isEmpty;

  bool matches(StudyFile f) {
    if (_years.isNotEmpty) {
      final y = f.year;
      if (y == null) return false;
      // "2024" finds the 2024 exam and both school years that contain 2024.
      if (!_years.every((q) => y == q || (!f.isOfficial && y + 1 == q))) return false;
    }
    for (final t in _terms) {
      if (t.meanings.any((m) => m.matches(f))) continue;
      if (f.search.isNotEmpty && (f.search.contains(t.text) || f.search.contains(_bare(t.text)))) continue;
      return false;
    }
    return true;
  }

  /// False when a subject of the question is only found in the topic, the school or the stream: "رياضيات" is
  /// also a stream, and a word in the topics of philosophy.
  bool isAbout(StudyFile f) => _terms.every((t) {
        final subjects = t.meanings.where((m) => m.subjects != null);
        return subjects.isEmpty || subjects.any((m) => m.matches(f));
      });
}
