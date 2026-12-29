"""What a paper says about itself in its heading: the term, test or exam, mock exam.

The names given to the files are sometimes wrong. [heading] is always folded text (see text.fold) of
the top third of the first page."""
import re

_ORDER = {'الاول': 1, 'اول': 1, 'الثاني': 2, 'ثاني': 2, 'الثالث': 3, 'ثالث': 3}
_TERM = re.compile(r'\b(?:ال|لل|بال|وال|ل|ب)?(?:فصل|ثلاثي)\s*(?:الدراسي )?(الاول|الثاني|الثالث|0?[123])\b')
_TERM_LATIN = re.compile(
    r'\b(premier|1 ?er|1 ?ere|deuxi[eè]me|second|2 ?[eè](?:me|ème)?|2 ?nd|troisi[eè]me|3 ?[eè](?:me|ème)?|first|1 ?st|third|3 ?rd)'
    r'\s*(?:trimestre|trimester|term)\b|\b(?:trimestre|trimester|term)\s*(?:n ?)?(one|two|three|i{1,3}|0?[123])\b')
# In French and English papers the text itself often talks about "the first term of 2008".
_LATIN_TITLE = re.compile(r'\b(?:composition|devoirs?|examen|[eé]valuation|[eé]preuve|contr[oô]le|compo|exam|test|examination|controle|paper)\b')
_MONTHS = {1: 'اكتوبر نوفمبر ديسمبر octobre novembre decembre décembre october november december', 2: 'جانفي فيفري مارس janvier fevrier février mars january february march',
           3: 'افريل ماي جوان avril mai juin april may june'}
_MONTH = {w: t for t, words in _MONTHS.items() for w in words.split()}
_DATE = re.compile(r'\b(?:(\d{1,2}) (\d{1,2}) 20\d\d|20\d\d (\d{1,2}) (\d{1,2}))\b')

_TEST = re.compile(r'\b(?:ال)?(?:فرض|فروض|الفروض)\b|\bdevoirs?\b')
_EXAM = re.compile(r'\b(?:ال)?(?:اختبار|اختيار|امتحان|اختبارات)\b|\b(?:composition|exam|examen|examination)\b')

# "تجريبي" with the usual scan mistakes. The stream "علوم تجريبية" and an experiment are not mock exams.
_NOT_MOCK = re.compile(
    r'(?:ال)?\w?عل\w{1,3} (?:ال)?تج\w*|\bع (?:ال)?تج\w*|\b(?:ال)?(?:شعبه|شروط|نتايج|دراسه|طرق|طريقه) (?:ال)?تجريبيه|تجريبيات'
    r'|\b(?:ال)?(?:ترك\w*|تردكيب|تمرين|منهج|ضمير|عمل|نشاط|وضعيه|قسم|جزء|بروتوكول) (?:ال)?تجريبي\w*')
_EXAM_WORD = (r'(?:ام\w{2,3}ان\w{0,2}|اخ\w{2,3}ا?ر\w{0,2}|اغتبار|بكال\w*(?: وري)?|باكالوريا|باك|شهاده|اهليه|نسخه|نموذج|موضوع|مواضيع|دوره|فروض|تقويم)')
_TRIAL = r'(?:ال|لل)?(?:تجريبي[^\W\d_ه]?|تجرييج|تجريي|تجرييبي|تجربي|تجرببي|تجربيي|تجرب|عجريبي)\d{0,2}'
_MOCK = re.compile(
    rf'{_EXAM_WORD}(?:\W+\w+){{0,7}}?\W+{_TRIAL}\b|\b{_TRIAL}(?:\W+\w+){{0,3}}?\W+(?:ال|لل|ل)?{_EXAM_WORD}'
    rf'|\b{_TRIAL}(?:\W+(?:ال)?(?:مشترك|موحد|ولاييه?|اول|ثاني|ثالث|رقم|\d+)){{0,2}} (?:في|ف|لماده|ل) ?(?:ماده|ماته|ال\w+)'
    r'|\b(?:ال)?(?:اختبار|امتحان)(?:ال)?تج?ري?بي'
    rf'|{_EXAM_WORD}(?:\W+(?:التعليم|المتوسط|الثانوي|الابتدايي|lr|ماي|مارس|افريل|\d+)){{0,2}} (?:ال)?(?:تجريبي[هت]|تجربيه)\b'
    r'|\b(?:ال)?(?:بكالوريا|شهاده|امتحان|باك) (?:ال)?(?:بيضاء|بيضا|ابيض)\b'
    r'|\b(?:bac|bacc|baccalaur[eé]at|bem|b e m|brevet|examen|epreuve|épreuve) blanc(?:he)?\b|\bmock (?:exam|bac|test)\b')
# The real BAC is in June: a school paper "دورة ماي" is a mock exam.
_MOCK_MAY = re.compile(r'\bبكالوريا\b.{0,60}\bدوره (?:ماي|مارس|افريل)\b')


# Written like the real exam, down to its title. The few real ones filed under a school are in fixes.txt.
_LIKE_REAL = re.compile(r'\bامتحان (?:ل|ال)?(?:شهاده|بكالور\w*) ')
_TERM_WORD = re.compile(r'فصل|ثلاثي|وقفه|فرض')


def term_by_date(heading):
    """The terms in which the dates of the heading fall."""
    found = {_MONTH[w] for w in heading.split() if w in _MONTH}
    for a, b, c, d in _DATE.findall(heading):
        month = int(b or c)
        if 1 <= month <= 12:
            found.add(1 if month >= 9 else 2 if month <= 3 else 3)
    return found


def term_of(headings, scan, now):
    """The term of a paper filed under the term [now], when its headings clearly say another one."""
    if any(now in terms_of(h) or now in term_by_date(h) for h in headings):
        return now
    for i, h in enumerate(headings):
        terms = terms_of(h, scan or i > 0)
        if len(terms) == 1:
            return min(terms)
    return now


def terms_of(heading, scan=False):
    """The terms named in the heading. In a scan single digits are not trusted."""
    found = set()
    for word in _TERM.findall(heading):
        if word in _ORDER:
            found.add(_ORDER[word])
        elif not scan:
            found.add(int(word))
    for m in _TERM_LATIN.finditer(heading):
        word = m[1] or m[2]
        if not _LATIN_TITLE.search(heading[max(0, m.start() - 60):m.end() + 40]):
            continue
        digit = re.search(r'[123]', word)
        if digit:
            if not scan:
                found.add(int(digit[0]))
        else:
            found.add(1 if word.startswith(('prem', 'first', 'one')) or word == 'i'
                      else 2 if word.startswith(('deux', 'second', 'two')) or word == 'ii' else 3)
    return found


def kind_of(heading):
    """'test' or 'exam' when the heading says only one of them, or None."""
    test, exam = bool(_TEST.search(heading)), bool(_EXAM.search(heading))
    return None if test == exam else 'test' if test else 'exam'


def is_mock(heading):
    """A paper written to prepare for the BAC, the BEM or the primary certificate, or a "trial exam"."""
    text = _NOT_MOCK.sub(' ', heading)
    return bool(_MOCK.search(text) or _MOCK_MAY.search(text)
                or (_LIKE_REAL.search(text) and not _TERM_WORD.search(text)))


# The file names give one stream to papers written for others: 1AS papers are filed under both common
# cores, and all science streams share theirs. The heading usually names the right one.
_ALL_STREAMS = re.compile(
    r'(?:جميع|كل|كافه) (?:ال)?(?:شعب|اقسام|تخصصات|فروع)|(?:ال)?شعب (?:ال)?(?:علميه|مشتركه|ادبيه)|(?:ال)?اقسام (?:ال)?(?:علميه|ادبيه)'
    r'|toutes? (?:les )?(?:filieres|filières|series|séries|classes)|all (?:streams|classes)')
_N = r'(?:\b[23]|\b(?:ثانيه|ثالثه|الثانيه|الثالثه)) ?(?:as )?(?:ثانوي )?'
_HIGH = {
    'S': re.compile(r'علو\w (?:ال)?تج\w*|\bع (?:ال)?تج?\b|\b[23] ?ع ?ت(?:ج\w*)?\b|\bsciences? exp\w*|\b[23] ?(?:as)? ?(?:s e|se|sc)\b'
                    r'|\bexperimental scien\w*|\bشعبه (?:ال)?تجريبيه'),
    'T': re.compile(r'\bتقني ?(?:ال)?رياض\w*|\bتقن رياض\w*|\b[23] ?ت ?ر\b|\bت ر\b|\btechnique ?math\w*|\bmaths? tech\w*'
                    r'|\bmath\w* technique|\b[23] ?(?:as)? ?(?:tm|t m)\b|\btechnical math\w*'),
    'M': re.compile(r'(?:شعبه|شعب|القسم|المستوي|ثانوي|سنه) (?:ال)?(?:[23] )?(?:ال)?رياض\w*|' + _N + r'(?:ال)?رياض\w*|\b[23] ?(?:ريا|ر)\b'
                    r'|(?:علوم )?تجريبيه (?:و ?)?(?:ال)?رياضيات|رياضيات (?:و ?)?تقني|\b[23] ?(?:as)? ?(?:maths?|m)\b(?! e)'),
    'G': re.compile(r'تسيير (?:و ?)?(?:ال)?اق\w*|اقتصاد و ?تسيير|\b[23] ?(?:ت ا|تا|ت اق|تسيير)\b|\bgestion\b'
                    r'|\b[23] ?(?:as)? ?(?:ge|g e|gest)\b|\bmanagement and econ\w*'),
    'P': re.compile(r'\b(?:ال)?ا ?دا?ب (?:و ?)?(?:ال)?فلسف\w*|\b[23] ?(?:ا ف|اف|اداب|ادب)\b|\blett?res? (?:et|and) phil\w*'
                    r'|\b[23] ?(?:as)? ?(?:lp|l p|l ph|lph)\b|\b(?:literature|letters) and phil\w*'),
    'L': re.compile(r'\b(?:ال)?لغات (?:ال)?اج\w*|\b[23] ?(?:ل ا|لا|ل اج|لغات)\b|\blangues? [eé]tr\w*'
                    r'|\b[23] ?(?:as)? ?(?:le|l e|l etr)\b|\bforeign lang\w*'),
}
_FIRST = {
    'A': re.compile(r'علوم (?:و ?)?(?:ال)?تك\w*|\b(?:ال)?جذع (?:ال)?(?:مشترك )?(?:ال)?علوم|\b(?:1 ?)?ج ?م ?ع(?: ?و? ?ت\w?)?\b|\b1 ?ع ?ت ?ك?\b|\b1 ?ع ?(?:و )?تك\b'
                    r'|\b(?:اولي|الاولي)(?: ثانوي)? (?:علمي|علوم)|\bsciences? et tech\w*|\btc ?s ?t\b|\btcst\b|\b1 ?as ?(?:s ?t|st|sc)\b|\bscientific stream'
                    r'|\bscience and tech\w*'),
    'B': re.compile(r'\bجذع (?:مشترك )?(?:ال)?ا ?دا?ب|\bمشترك (?:ال)?ا ?دا?ب|\b(?:1 ?)?ج ?م ?ا\b|\bج م ?ادب\w*|\b1 ?(?:اداب|ادب|ادبي)\b|\b(?:اولي|الاولي)(?: ثانوي)? (?:اداب|ادبي)'
                    r'|\blettres\b|\btc ?l\b|\b1 ?as ?(?:l|let)\b|\bliterary stream|\bsecond? literary'),
}


def streams_of(level, heading):
    """Streams named in the heading of a high-school paper, as letters: S sciences, M maths, T technical
    maths, G management, P philosophy, L languages; in the first year A sciences, B humanities."""
    if not level.endswith('as'):
        return ''
    if level == '1as':
        if re.search(r'scientific (?:and )?literary|literary (?:and )?scientific|جذع مشترك (?:علوم|اداب) و ?(?:اداب|علوم)', heading):
            return ''
        return ''.join(k for k, rx in _FIRST.items() if rx.search(heading))
    if _ALL_STREAMS.search(heading):
        return ''
    return ''.join(k for k, rx in _HIGH.items() if rx.search(heading))
