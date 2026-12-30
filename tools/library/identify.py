"""What a new document is: level, subject, streams, term and kind, from the words of the website and from the
heading of the document. Every text is folded first (see tools/catalog/text.py): no vowel signs, "ا" for "أ"..."""
import os
import re
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'catalog'))
import identity  # noqa: E402

_ORDER = {'اولي': 1, 'ثانيه': 2, 'ثالثه': 3, 'رابعه': 4, 'خامسه': 5, 'اول': 1, 'ثاني': 2, 'ثالث': 3, 'رابع': 4, 'خامس': 5,
          'first': 1, 'second': 2, 'third': 3, 'fourth': 4, 'fifth': 5, 'premiere': 1, 'deuxieme': 2, 'troisieme': 3, 'quatrieme': 4, 'cinquieme': 5}
_CYCLE = {'ابتدايي': 'ap', 'ابتداي': 'ap', 'متوسط': 'am', 'ثانوي': 'as', 'primary': 'ap', 'primaire': 'ap', 'middle': 'am', 'moyen': 'am', 'moyenne': 'am',
          'medium': 'am', 'secondary': 'as', 'secondaire': 'as', 'ap': 'ap', 'am': 'am', 'as': 'as', 'ms': 'am'}
_NTH = r'(?:ال)?(اولي|ثانيه|ثالثه|رابعه|خامسه|ثالث|رابع|خامس)|0?([1-5])'
_LEVEL_ARABIC = re.compile(rf'(?<!\w)(?:{_NTH})(?: (?:من )?(?:مرحله )?(?:ال)?(?:تعليم|طور|سنه))? ?(?:ال)?(ابتدايي|ابتداي|متوسط|ثانوي)(?!ه)')
_LEVEL_LATIN = re.compile(r'(?<![\w])([1-5]) ?(?:ere|ère|er|eme|ème|e|è|st|nd|rd|th)? ?(?:annee |année |year )?(a ?p|a ?m|a ?s|m ?s)(?![a-z])')
_LEVEL_LATIN_BACK = re.compile(r'\b(ap|am|as|ms) ?([1-5])\b')
_LEVEL_WORDS = re.compile(r'\b(first|second|third|fourth|fifth|premi[eè]re|deuxi[eè]me|troisi[eè]me|quatri[eè]me|cinqui[eè]me|[1-5] ?(?:ere|ère|eme|ème|st|nd|rd|th))'
                          r'(?: ann[eé]e| year| grade)? (?:de l enseignement |of )?(primary|primaire|middle|moyenne?|medium|secondary|secondaire)\b')
# "2 ع ت", "ثانيه تسيير": only high school has streams.
_LEVEL_STREAM = re.compile(r'(?<!\w)(?:(?:ال)?(ثانيه|ثالثه)|([23])) ?(?:ال)?(?:ع ?ت|ت ?ر|ت ?ا|ا ?ف|ل ?ا|علوم|رياضيات|تقني|تسيير|اداب|لغات)(?!\w)')
_FIRST_STREAM = re.compile(r'\b(?:(?:ال)?جذع (?:ال)?مشترك|ج م ع ?ت?|tcst|tc st|tcl)\b')
_FINAL = re.compile(r'\b(?:ال)?(?:سنه|سنوات|اقسام|قسم|مستوي) (?:ال)?نهايي\w*|\bterminale\b')
_CERTIFICATE = [('5ap', r'شهاده (?:نهايه )?(?:مرحله )?(?:ال)?تعليم (?:ال)?ابتداي|نهايه مرحله (?:ال)?تعليم (?:ال)?ابتداي|سانكيام|\bcinqui?eme\b'),
                ('4am', r'شهاده (?:ال)?تعليم (?:ال)?متوسط|\bبيام\b|\bb ?e ?m\b'), ('3as', r'\b(?:ال|لل?)?(?:بكالوريا|باك)\b|\bbac(?:calaur\w+)?\b')]
_CERTIFICATE = [(level, re.compile(rx)) for level, rx in _CERTIFICATE]


def levels_of(text):
    """The levels named in a text, such as {'3as'}."""
    found = set()
    for word, digit, cycle in _LEVEL_ARABIC.findall(text):
        found.add(f'{digit or _ORDER[word]}{_CYCLE[cycle]}')
    for digit, cycle in _LEVEL_LATIN.findall(text):
        found.add(digit + _CYCLE[cycle.replace(' ', '')])
    for cycle, digit in _LEVEL_LATIN_BACK.findall(text):
        found.add(digit + _CYCLE[cycle])
    for word, cycle in _LEVEL_WORDS.findall(text):
        found.add(f"{word[0] if word[0].isdigit() else _ORDER[word.replace('è', 'e')]}{_CYCLE[cycle]}")
    found = {l for l in found if l[1:] == 'ap' or l[1:] == 'am' and l[0] <= '4' or l[0] <= '3'}
    if not found:
        for word, digit in _LEVEL_STREAM.findall(text):
            found.add(f'{digit or _ORDER[word]}as')
    if not found and _FIRST_STREAM.search(text):
        found.add('1as')
    if not found and _FINAL.search(text):
        found.add('3as')
    if not found:
        found = {level for level, rx in _CERTIFICATE if rx.search(text)}
    return found


# Names of streams contain names of subjects: they are taken out before the subject is looked for.
_LONG = (r'(?:ال)?علوم (?:ال)?تجريبيه|(?:ال)?علوم و ?(?:ال)?تكنولوجيا|(?:ال)?جذع (?:ال)?مشترك (?:ال)?(?:علوم|اداب)|(?:ال)?تقني (?:ال)?رياضي(?:ات)?|(?:ال)?اداب و ?(?:ال)?فلسفه'
         r'|(?:ال)?لغات (?:ال)?اجنبيه|(?:ال)?تسيير و ?(?:ال)?اقتصاد')
_ANY = rf'(?:{_LONG}|(?:ال)?(?:رياضيات|علوم|تسيير|لغات|اداب|فلسفه))'
_STREAM_NAMES = re.compile(
    rf'(?:(?:ال)?شعبه|(?:ال)?شعب|شعبتي|(?:ال)?شعبتين|قسم) {_ANY}(?: (?:و ?)?{_ANY})*|{_LONG}|\b[23] ?(?:رياضيات|علوم|اداب|لغات|تسيير)\b'
    r'|sciences? exp\w*|experimental sciences?|sciences? et tech\w*|lett?res? et phil\w*|langues? etr\w*|langues? étr\w*|gestion et econ\w*|math\w* tech\w*|technical math\w*|management (?:and )?econ\w*'
    r'|literature (?:and )?phil\w*|foreign lang\w*|natural science stream')
# In the title of a page or of a link one word is enough.
_SUBJECTS = {
    'math': r'رياضيات|\bmath(?:s|ematiques?|ématiques?|ematics)?\b',
    'arabic': r'(?:لغه|اللغه) (?:ال)?عربيه|(?:ال)?ادب (?:ال)?عربي|\bعربيه\b|\barab(?:e|ic)\b',
    'physics': r'فيزيا\w*|\bphysi(?:que|cs?|ques)\b',
    'science': r'\b(?:ال)?علوم\b(?! (?:ال)?(?:فيزيا\w*|اسلاميه))|تربيه (?:ال)?علميه|\bsciences?\b(?! (?:islam|phys))|\bsvt\b',
    'french': r'فرنسيه|\bfran[cç]ais(?:e)?\b|\bfrench\b',
    'english': r'انجليزيه|انكليزيه|\benglish\b|\banglais\b',
    'hisgeo': r'\b(?:ال)?تاريخ\b(?! \d)|جغرافي\w*|اجتماعيات|\bhis ?geo\b|\bhistoire\b|\bhistory\b|\bgeograph\w+',
    'islamic': r'اسلاميه|شريعه|\bislami\w+',
    'philo': r'فلسف(?:ه|ي\w*)|\bphilo\w*',
    'civics': r'مدنيه|\bcivi(?:c|cs|que)\b',
    'cs': r'اعلام (?:ال)?الي|معلوماتيه|\binformati(?:que|cs)\b|\bcomputer\b',
    'accounting': r'محاسب\w*|\bcomptabilit\w+|\baccounting\b|تسيير (?:ال)?مالي',
    'economy': r'اقتصاد|ماناجم\w*|مناجم\w*|\beconom(?:ie|y|ics)\b',
    'law': r'\b(?:ال)?قانون\b|\bdroit\b|\blaw\b',
    'engineering': r'هندسه (?:ال)?(?:مدنيه|كهرباييه|ميكانيكيه|\w*طرايق)|تكنولوجيا|\bgenie\b|\bgénie\b|\bengineering\b|\btechnologie\b',
    'amazigh': r'امازيغيه|\btamazi\w+|\bamazigh\b',
    'art': r'\b(?:ال)?(?:تشكيليه|فنيه|موسيقيه|موسيقي|رسم)\b|\bdessin\b|\bmusique\b',
    'third_lang': r'اسبانيه|المانيه|ايطاليه|روسيه|\bespa[gñ]\w+|\ballemand\b|\bitalien\b|\bspanish\b|\bgerman\b|\bitalian\b|\bdeutsch\w*',
}
_SUBJECTS = {name: re.compile(rx) for name, rx in _SUBJECTS.items()}
# The heading of a document is followed by its first lines, which can be about anything: only full names count.
_NAMED = r'(?:ماده|الماده|مادهال?|في|لماده|نشاط|mati[eè]re|subject) (?:ال)?'
_STRICT = {
    'math': _NAMED + r'(?:رياضيات|math\w*)|\b(?:composition|devoir|[eé]preuve) (?:\w+ ){0,4}math[eé]?matiques|\bmathematics (?:exam|test)',
    'arabic': r'(?:ماده|في|الماده|نشاط) (?:ال)?لغه (?:ال)?عربيه|(?:ال)?لغه (?:ال)?عربيه و ?ادابها|ماده (?:ال)?ادب (?:ال)?عربي',
    'physics': r'(?:ال)?علوم (?:ال)?فيزيا\w+|' + _NAMED + r'فيزيا\w*|\b(?:sciences? physiques?|physics (?:exam|test))\b',
    'science': r'علوم (?:ال)?طبيعه|(?:ال)?علوم (?:ال)?طبيعيه|تربيه (?:ال)?علميه|' + _NAMED + r'علوم ط\w*',
    'french': r'(?:ال)?لغه (?:ال)?فرنسيه|\bfran[cç]ais\b(?= (?:du|de|n|pour|\d))|\b(?:de|en|du|matiere|matière|langue) fran[cç]aise?\b',
    'english': r'(?:ال)?لغه (?:ال)?انجليزيه|\benglish (?:\w+ )?(?:exam\w*|test|paper|language|composition)|\b(?:exam|test|paper)\w* (?:of|in|at) (?:the )?english\b|\b(?:term|year) english\b',
    'hisgeo': r'(?:ال)?تاريخ و ?(?:ال)?جغرافيا|ماده (?:ال)?(?:تاريخ|جغرافيا)|(?:ماده|في) (?:ال)?اجتماعيات',
    'islamic': r'(?:ال)?(?:تربيه|علوم|شريعه) (?:ال)?اسلاميه',
    'philo': r'(?:ماده|في|الماده) (?:ال)?فلسفه',
    'civics': r'(?:ال)?تربيه (?:ال)?مدنيه|(?:ماده|في) (?:ال)?مدنيه',
    'cs': r'(?:ال)?اعلام (?:ال)?الي|(?:ماده|في) (?:ال)?معلوماتيه',
    'accounting': _NAMED + r'(?:تسيير (?:ال)?)?(?:محاسب\w*|مالي)|(?:ال)?تسيير (?:ال)?محاسبي',
    'economy': r'(?:ال)?اقتصاد و ?(?:ال)?منا?ج\w*|ماده (?:ال)?اقتصاد',
    'law': r'(?:ماده|في|الماده) (?:ال)?قانون\b',
    'engineering': r'(?:ال)?هندسه (?:ال)?(?:مدنيه|كهرباييه|ميكانيكيه|\w*طرايق)|(?:ماده|في) (?:ال)?تكنولوجيا',
    'amazigh': r'(?:ال)?لغه (?:ال)?امازيغيه|\btamazi\w+',
    'art': r'(?:ال)?تربيه (?:ال)?(?:تشكيليه|فنيه|موسيقيه)',
    'third_lang': r'(?:ال)?لغه (?:ال)?(?:اسبانيه|المانيه|ايطاليه|روسيه)|\bespañol\b|\bdeutsch\w*|\bitaliano\b',
}
_STRICT = {name: re.compile(rx) for name, rx in _STRICT.items()}


def _named(text, rules):
    rest = _STREAM_NAMES.sub(' ', text)
    found = {name for name, rx in rules.items() if rx.search(rest)}
    if 'engineering' in found:
        found -= {'civics', 'science', 'physics'}
    return found


def subjects_of_title(text):
    """The subjects named in the title of a page, of a link or of a file."""
    return _named(text, _SUBJECTS)


def subjects_of(heading):
    """The subjects named in the heading of a document."""
    return _named(heading, _STRICT)


_BOOK = re.compile(r'(?:ال)?كتاب|(?:ال)?كتب|\blivres?\b|\bmanuel\b|\bbooks?\b|\btextbook')
_SUMMARY = re.compile(r'ملخص|ملخصات|تلخيص|خلاصه|حوصله|مطويه|مطويات|خرايط ذهنيه|خريطه ذهنيه|\br[eé]sum[eé]s?\b|\bsummar\w+|\bfiches?\b')
_LESSON = re.compile(r'\b(?:ال)?(?:درس|دروس|مذكره|مذكرات|شرح|سلسله|سلاسل|تمارين|بطاقات|بطاقه|وحده|مراجعه|مقاله|مقالات|قواعد|تحضير نص|تحليل|برنامج)\b|\bcours\b|\blessons?\b|\bs[eé]ries?\b|\bexercices?\b')
_TEST = re.compile(r'\b(?:ال|لل)?(?:فرض|فروض)\b|\b(?:ال)?(?:تقويم (?:ال)?تشخيصي|واجب منزلي|واجبات منزليه)\b|\bdevoirs?\b|\btests?\b|\bhomework\b')
_EXAM = re.compile(r'\b(?:ال|لل)?(?:اختبار|اختبارات|امتحان|امتحانات)\b|\bcompositions?\b|\bexam(?:s|en|ens|ination)?\b|\b(?:ال|لل?)?بكالوريا\b|\bbac\b|\bbem\b')
_SOLUTION = re.compile(r'\b(?:ال)?(?:تصحيح|حل|حلول|اجابه|اجابات|تصحيحات)\b|\bcorrig\w*|\bcorrection\b|\bsolutions?\b|\bcor\b|\bsol\b')
_OFFICIAL = re.compile(r'الديوان الوطني (?:لل|ال)?امتحانات')


def kinds_of(text):
    """'exam', 'test', 'lesson', 'resume' and 'book' as far as the text names them."""
    return {kind for kind, rx in (('book', _BOOK), ('resume', _SUMMARY), ('lesson', _LESSON), ('test', _TEST), ('exam', _EXAM)) if rx.search(text)}


def names_solution(text):
    return bool(_SOLUTION.search(text))


_TRIAL = re.compile(r'\bمقترح\w*|\bتجريبي(?:ه|ات)?\b|\bbac blanc\b|\bbem blanc\b|\bblanc\b|\bmock\b|نماذج|نموذج|توقعات|اشبال')
_REAL = re.compile(r'\b(?:ال|لل?)?(?:بكالوريا|باك)\b|\bbac\b|شهاده (?:ال)?تعليم|\bbem\b|\bبيام\b')


def names_mock(text):
    """A title such as "موضوع مقترح لبكالوريا 2022"."""
    text = _STREAM_NAMES.sub(' ', text)
    return bool(identity.is_mock(text) or _REAL.search(text) and _TRIAL.search(text))


def is_official(text):
    """A real BAC, BEM or primary certificate paper, not a trial exam."""
    return bool(_OFFICIAL.search(text)) and not identity.is_mock(text)


_EXAM_TERM = re.compile(r'\b(?:ال)?(?:اختبار|امتحان|تقويم) (?:ال)?(اول|ثاني|ثالث|اخير|1|2|3)\b')


def terms_of(text, scan=False):
    """The terms named in a text. There is one exam in each term, so "الاختبار الثاني" is in the second."""
    found = identity.terms_of(text, scan)
    if not found:
        for word in _EXAM_TERM.findall(text):
            if not (scan and word.isdigit()):
                found.add(3 if word == 'اخير' else int(word) if word.isdigit() else _ORDER[word])
    return found


_CODES = {'S': 'se', 'M': 'mt', 'T': 'tm', 'G': 'ge', 'P': 'lp', 'L': 'le', 'A': 'tc_st', 'B': 'tc_l'}
_ALL, _SCIENCE, _LETTERS = ['se', 'mt', 'tm', 'ge', 'lp', 'le'], ['se', 'mt', 'tm', 'ge'], ['lp', 'le']


def shared_with(level, subject, stream):
    """The streams that write the same papers as [stream], which each get a copy under their own name.

    This must stay the same as get_sibling_streams in .github/workflows/auto_import.yml, which adds missing copies
    (test_library.py compares them)."""
    if level == '3as':
        if subject in ('islamic', 'amazigh'):
            return _ALL
        if subject in ('arabic', 'french', 'english', 'hisgeo') and stream in _SCIENCE:
            return _SCIENCE
        if subject == 'hisgeo' and stream in _LETTERS:
            return _LETTERS
        if subject == 'philo' and stream in _SCIENCE:
            return ['se', 'mt'] if stream in ('se', 'mt') else ['tm', 'ge']
        if subject == 'physics' and stream in ('mt', 'tm'):
            return ['mt', 'tm']
    elif level == '2as':
        if subject in ('islamic', 'amazigh'):
            return _ALL
        if subject in ('arabic', 'french', 'english', 'hisgeo'):
            return _LETTERS if stream in _LETTERS else _SCIENCE
        if subject in ('math', 'physics') and stream in ('se', 'mt', 'tm'):
            return ['se', 'mt', 'tm']
        if subject == 'science' and stream in ('se', 'mt'):
            return ['se', 'mt']
        if subject == 'philo' and stream in _LETTERS:
            return _LETTERS
    elif level == '1as' and subject != 'engineering' and stream in ('tc_st', 'tc_l'):
        return ['tc_st', 'tc_l']
    return [stream]


_GROUPS = (('all', re.compile(r'\b(?:جميع|كل|كافه|لجميع|لكل|لكافه) (?:ال)?(?:شعب|تخصصات|اقسام)')),
           ('technical', re.compile(r'\bتسيير و ?تقني\b|\bتقني و ?تسيير\b')),
           ('letters', re.compile(r'\b(?:ال|لل)?(?:شعب|اقسام) (?:ال)?ادبيه\b|\bادبي(?:ين)?\b|\bliterary\b')),
           ('science', re.compile(r'\b(?:ال|لل)?(?:شعب|اقسام) (?:ال)?(?:علميه|علوم)\b|\bعلمي(?:ين)?\b')))


def group_of(text):
    """'all', 'science', 'technical' (with management) or 'letters' when a title only names a group of streams."""
    return next((name for name, rx in _GROUPS if rx.search(text)), '')


def streams_for(level, subject, letters, group=''):
    """(codes of the streams, True when they had to be guessed) of a high-school paper. [letters] as in identity.streams_of."""
    if not level.endswith('as'):
        return [], False
    only = {'accounting': 'ge', 'economy': 'ge', 'law': 'ge', 'third_lang': 'le', 'engineering': 'tc_st' if level == '1as' else 'tm'}.get(subject)
    if only:
        return [only], False
    if level == '2as' and subject == 'philo':
        return _LETTERS, False  # the science streams start with philosophy in the third year
    named = [_CODES[l] for l in letters]
    if not named and group and level != '1as':
        # Management has its own mathematics, and only two streams learn natural sciences in depth.
        science = {'math': ['se', 'mt', 'tm'], 'physics': ['se', 'mt', 'tm'], 'science': ['se', 'mt']}.get(subject, _SCIENCE)
        named = {'science': science, 'technical': ['tm', 'ge'], 'letters': _LETTERS, 'all': science if subject in ('math', 'physics', 'science') else _ALL}[group]
    guessed = not named and level != '1as' and subject not in ('islamic', 'amazigh')
    if not named:
        named = ['tc_st'] if level == '1as' else ['lp'] if subject == 'philo' else ['se']
    found = {s for n in named for s in shared_with(level, subject, n)}
    return [s for s in ['tc_st', 'tc_l'] + _ALL if s in found], guessed
