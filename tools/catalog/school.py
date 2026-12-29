"""Finds the school that wrote a paper, and gives every school one clean spelling."""
import collections
import math
import re

from text import arabic, clean, fold

_KIND = re.compile(
    r'(?<![\u0621-\u064a])(?:ال)?'
    r'(ثانوي[ةه]|متوسط[ةه]|[اإ]بتدائي[ةه]|[اإ]كمالي[ةه]|متقن[ةه]?|مدرس[ةه]|مدارس|مؤسس[ةه])'
    r'(?![\u0621-\u064a])')
_WORDS = {'ثانوي': 'ثانوية', 'متوسط': 'متوسطة', 'بتدائي': 'ابتدائية', 'كمالي': 'إكمالية', 'متقن': 'متقنة', 'مدرس': 'مدرسة', 'مدارس': 'مدارس', 'مؤسس': 'مؤسسة'}
_YEAR_WORDS = 'السنه السنة سنه الاولي الثانيه الثالثه الرابعه الخامسه اولي ثانيه ثالثه رابعه خامسه المستوي القسم الدراسيه المرحله مرحله اقسام'.split()
_STOP = set(fold('السنة سنة المستوى مستوى المدة مدة التاريخ تاريخ الشعبة شعبة شعب القسم قسم المادة مادة الأستاذ أستاذ الأستاذة أستاذة الأساتذة '
                 'اساتذة يوم الموسم موسم اختبار الاختبار فرض الفرض امتحان الامتحان السداسي الفصل الثلاثي الثلاثى وزارة مديرية الجمهورية ولاية لولاية '
                 'الدراسية دورة المقاطعة مقاطعة التلميذ التلميذة اللقب الاسم الإسم الوطنية التوقيت الحجم المعامل في الأولى الثانية الثالثة '
                 'الرابعة الخامسة أولى ثانية ثالثة رابعة خامسة ساعة ساعات ساعتان المقياس الدرس نموذج الموضوع التقويم تقويم لمادة بمادة هيئة '
                 'العلامة الملاحظة النقطة السبت الاحد الاثنين الثلاثاء الاربعاء الخميس الاسم اعداد من صفحة الصفحة دائرة بلدية هاتف الهاتف رقم رخصة اعتماد فاكس '
                 'خلال تاريخ اليوم الأول الثاني الثالث الدورة السنوي السنوية الابتدائية الثانوية المتوسطة').split())
_MONTHS = set(fold('جانفي فيفري مارس افريل أفريل ماي جوان جويلية أوت سبتمبر أكتوبر نوفمبر ديسمبر').split())
# Words of sentences: a "school" with one of these is a piece of the paper's text.
_TALK = set(fold('إلى الى عن هي هو هم التي الذي الذين هذا هذه لهذا ذلك تلك حتى ليصل تختلف ممكن مواد المواد للمتفاعلات الكيميائي التحول كان كانت حيث كل '
                 'أو لا لم قد ثم كما عند بعد قبل مع ذات قابلة لسعر منتوج النهائية والنهائية والاجسام الاجسام حدث عظيم انتقلت عدد فإن كلاهما موهوب '
                 'اشترت تنتج تبيع بيع شراء إنتاج أسعار قيمة سرعة للمدرسة مدرستي مدرستنا تلاميذ التلاميذ المتطرفة الألف الهمزة الكثافة أيضا نشاطها التجارية '
                 'التجاري انتهاكات حقوق الأطوار المتعددة المغلقة وعاد التعليمية التربوية تربوية معتمدة المصانع المستشفيات طابع إنتاجي انتاجي المذاب ماليا '
                 'واقتصاديا مجموعة عامل أساسي اتصالات سوناطراك صناعية الصناعية القيم لإنتاج الإنتاج محاسبة المؤسسات القرآنية المدرسة المؤسسة').split())
_KIND_OK = {'مؤسسة': re.compile('تعليم|خاص|حر[هة]'), 'مدارس': re.compile('اشبال|شبال|خاص')}
_LABEL = re.compile(r'(?:^|[|\s])(?:ال)?مؤسسة\s*(?:التعليمية|التربوية)?\s*[:/]')
_TITLES = set(fold('الشهيد الشهيدة الشهداء المجاهد المجاهدة العقيد الرائد الشيخ الإخوة الأخوين الاخوان العلامة الدكتور الأمير الإمام').split())
# What is left when a name was cut in the middle.
_CUT = set(fold('و ب بن ابن أبو عبد ال بلدية ولاية أولاد عين سيدي برج بئر حي دار راس رأس بني أم حاسي سوق باب قصر واد وادي تيزي').split()) | _TITLES
_PRIVATE = re.compile('^التربيه و ?التعليم الخاصه ?')
_LATIN = re.compile(r"(?i)\b(lyc[ée]e|c\s?\.?\s?e\s?\.?\s?m\b\.?|coll[èe]ge(?:\s+d['’]\s?enseignement\s+moyen)?|[ée]cole(?:\s+(?:primaire|priv[ée]e|moyenne|fondamentale))?)(?![\w'])\s*[:\-–/]?\s*(.*)")
_ENGLISH = re.compile(r"(?i)\b((?:secondary|high|middle|primary)\s+school)\b\s*[:\-–]?\s*(.*)")
_SMALL = set("de des du la le les l d el al ben bent ibn bou ould si sid abd et i in o m ait aïn ain oued frères freres fréres colonel martyr martyrs "
             "chahid cheikh emir docteur commandant nouveau nouvelle ex".split())
_LATIN_MONTH = re.compile(r'(?i)^(janvier|f[ée]vrier|mars|avril|mai|juin|juillet|ao[uû]t|septembre|octobre|novembre|d[ée]cembre)$')
_NOT_A_NAME = re.compile(
    r"(?i)^(?:ann[ée]e.*|school|year|academic|niveau|level|class[e]?|dur[ée]e|time|date|composition|devoir|test|exam|nom|name|pr[ée]nom|full|mati[èe]re|wilaya|direction|"
    r"minist.*|r[ée]publi.*|people.*|premier|premi[èe]re|deuxi[èe]me|troisi[èe]me|first|second|third|1st|2nd|3rd|trimestre|term|evaluation|[ée]valuation|english|"
    r"fran[çc]ais|anglais|langue|sujet|text[e]?|my|i|he|she|what|how|the|a|an|is|are|our|moyenne|primaire|priv[ée]e?|secondaire|january|february|march|april|may|"
    r"november|december|october|janvier|f[ée]vrier|mars|avril|mai|novembre|d[ée]cembre|octobre|m[ae]rs|prof.*|mr|mme|teacher|pupil.*|student.*|nationale?|education|[ée]ducation|"
    r"ap|am|as|ms|page|tel|wilaya|key|corrig[ée].*)$")

# Private schools with many papers, whose heading is a drawing that scans badly.
_KNOWN = [
    (re.compile(r'(?:موسس\w|تعليم|خا[صض]\w)[^|]{0,12}\bسليم\b|\bسليم\b[^|]{0,30}(?:اعتماد|خا[صض])|(?:ecole|etablissement) salim|salim school'), 'مؤسسة سليم الخاصة'),
    (re.compile(r'\bال[رزج]\w{1,3} و ?ال?ت[فمقن]\w{1,3} (?:ال)?خا|و ?ال?تفوق الخا|erradja|tafaou?k|tafaw?ouk'), 'مدرسة الرجاء والتفوق الخاصة'),
    (re.compile(r'الخا\w{1,2} لل?[تث]\w{3,5} و ?ال?[تث]\w+|d ?education et d ?enseignement|بينيا[تث]?ر|opiniatre'), 'مؤسسة أوبينياتر الخاصة'),
]
# How scans read "محمد", whose letters are written on top of each other.
_MOHAMED = set('مد غد عجد محاد محد ممد مممد كد عمد محمذ محمه محسد محمدا'.split())


_SERVANT = set(fold('الرحمن الرحمان القادر الله الحميد الكريم العزيز السلام الحق الرزاق المجيد الحفيظ المالك النور الغني الهادي المؤمن الوهاب القوي اللطيف الجبار الحليم').split())


def known_school(heading):
    """The big private schools, looked for in the whole folded heading."""
    plain = heading.replace('é', 'e').replace('â', 'a').replace('è', 'e')
    return next((name for rx, name in _KNOWN if rx.search(plain)), '')


def _tokens(text):
    return re.findall(r"[\w'’.]+|[^\w\s]", text)


def arabic_name(text):
    """The school in one piece of text, as (kind, words) or None."""
    text = clean(text)
    found = None
    for m in _KIND.finditer(text):
        lead = text[:m.start()]
        before = fold(lead).split()
        if before and before[-1] in _YEAR_WORDS:
            continue
        near = lead.rstrip()[-1:]
        if before and near not in ':/|_-–.)"' and len(before[-1]) > 2 and before[-1] not in ('المدرسه', 'الموسسه', 'الجزاير', 'الشعبيه', 'الوطنيه', 'مجمع', 'مديريه', 'الانجليزيه', 'الفرنسيه', 'العربيه', 'الرياضيات', 'الفيزياييه', 'الطبيعيه',
                'التكنولوجيا', 'والتكنولوجيا', 'والحياه', 'الاسلاميه', 'المدنيه', 'والجغرافيا', 'الفلسفه'):
            continue
        kind = next(v for k, v in _WORDS.items() if k in m.group(1))
        rest = _name(text[m.end():])
        if not rest or any(fold(w) in _TALK for w in rest):
            continue
        if kind == 'مؤسسة' and _PRIVATE.match(fold(' '.join(rest))):
            n = next(i for i, w in enumerate(rest) if fold(w).startswith('الخاصه'))
            rest = [w for w in rest[n + 1:] if w != '-' or rest[n + 1] != '-']
            if arabic(''.join(rest)) < 3:
                continue
            rest = rest + ['الخاصة'] if len(rest) == 1 else rest
        elif kind == 'مؤسسة' and _LABEL.search(text[:m.end() + 14]):
            kind = ''
        elif kind in _KIND_OK and not _KIND_OK[kind].search(fold(' '.join(rest))):
            continue
        if found is None or found[0] in ('مؤسسة', 'مدرسة'):
            found = (kind, rest)
    return found


def _name(text):
    words = []
    toks = _tokens(text.replace('_', ' '))
    for i, t in enumerate(toks):
        f = fold(t)
        if not f:
            if t in ':|/\\،,؛()[]«»"“”' and words:
                if t in ':|\\،,؛' and not (t == ':' and fold(words[-1]) in _TITLES):
                    break
                if t in '/(' and words[-1] != '-':
                    words.append('-')
            elif t in '-–—' and words and words[-1] != '-':
                words.append('-')
            continue
        if f in _STOP or (words and _KIND.fullmatch(t)):
            break
        if re.fullmatch(r'\d+', f):
            near = fold(' '.join(toks[max(0, i - 1):i + 3])).split()
            if len(f) <= 4 and any(w in _MONTHS for w in near) and not (len(f) == 4 and int(f) > 1975):
                words.append(f)
                continue
            break
        if re.search('[a-z0-9]', f):
            break
        words.append(t.strip('.\'’'))
        if len(words) >= 9:
            break
    while words and (words[-1] == '-' or fold(words[-1]) in _CUT):
        words.pop()
    letters = arabic(''.join(words))
    singles = sum(len(w) == 1 and w not in '-و' for w in words)
    return words if letters >= 4 and singles == 0 else None


def _latin_words(text):
    """The capitalised words at the start of [text]."""
    out = []
    toks = re.findall(r"[A-Za-zÀ-ÿ][\w'’.À-ÿ-]*|[^\w\s]|\d+", text)
    for i, t in enumerate(toks):
        w = t.strip(".'’-")
        if t.isdigit() and (i + 1 < len(toks) and _LATIN_MONTH.match(toks[i + 1]) or i and _LATIN_MONTH.match(toks[i - 1]) and len(t) == 4 and int(t) < 1975):
            out.append(t)
            continue
        if _LATIN_MONTH.match(w) and i and toks[i - 1].isdigit():
            out.append(w)
            continue
        if not re.match('[A-Za-zÀ-ÿ]', t):
            if t in ".'’*\"“”«»" :
                continue
            if t in '-–/(,' and out:
                if out[-1] != '-':
                    out.append('-')
                continue
            break
        if _NOT_A_NAME.match(w) or not (w[0].isupper() or w.lower() in _SMALL):
            break
        out.append(w.title() if w.isupper() and len(w) > 3 else w)
        if t.endswith('.') and len(w) > 3:
            break
        if len(out) >= 8:
            break
    while out and (out[-1] == '-' or out[-1].lower() in _SMALL):
        out.pop()
    return out


def latin_name(text):
    text = clean(text)
    m = _LATIN.search(text)
    if m:
        lead = re.findall(r"[a-zà-ÿ]{2,}", re.sub(r"(?i)nom|et|pr[ée]nom|direction|de|l|[ée]ducation|la|wilaya|r[ée]publique|alg[ée]rienne|populaire|d[ée]mocratique|minist[èe]re|nationale", ' ', text[:m.start()]))
        words = _latin_words(m.group(2).title() if m.group(2)[:1].islower() and ':' in m.group(0)[:len(m.group(1)) + 3] else m.group(2))
        if len(lead) < 2 and len(re.findall('[A-Za-zÀ-ÿ]', ''.join(words))) >= 4:
            kind = fold(m.group(1)).replace(' ', '')
            kind = 'CEM' if kind.startswith(('cem', 'coll', 'ecolemoy', 'écolemoy')) else 'Lycée' if kind.startswith('lyc') else 'École'
            return kind, words
    m = _ENGLISH.search(text)
    if m:
        kind = m.group(1).title()
        after, before = m.group(2), text[:m.start()]
        words = _latin_words(re.sub(r'^\W+', '', after))
        lead = re.findall(r"[\w'’.-]+", before)
        run = _latin_words(before.strip(' *"“”.-'))
        if len(''.join(run)) >= 4 and len([w for w in run if w != '-']) >= len([w for w in lead if re.match('[A-Za-z]', w)]) and len(re.findall(r'\b[a-z]{2,}', after)) < 3:
            return kind, run
        if not lead and len(''.join(words)) >= 5 and len(re.findall(r'\b[a-z]{3,}', after)) < 3:
            return kind, words
    return None


def school_of(headers, scanned):
    """The school named in the heading: a clean name, (kind, words, scanned, confidence), or None."""
    for i, header in enumerate(headers):
        top = [s for s in header if 0 <= s.y < .3 and s.conf >= 40]
        name = known_school(' | '.join(fold(s.text) for s in top if s.y < .2))
        if name:
            return name
        for find in (arabic_name, latin_name):
            for s in sorted(top, key=lambda s: s.y):
                if s.conf < 50 or (find is latin_name and s.y > .2):
                    continue
                found = find(s.text)
                if found:
                    return found[0], found[1], scanned or i > 0, s.conf
    return None


# --- one spelling per school ---------------------------------------------------------------------------

_ALIKE = [set(g) for g in ('بتنثي', 'جحخ', 'دذ', 'رزو', 'سش', 'صض', 'طظ', 'عغ', 'فق', 'هم', 'كل', 'ال', 'مه', 'يى', 'نر')]


def _cost(a, b):
    return 0 if a == b else 0.35 if any(a in g and b in g for g in _ALIKE) else 1


def distance(a, b, most=3.0):
    """Edits between two folded words. Letters that scans confuse (dots) cost little."""
    if abs(len(a) - len(b)) * 0.8 > most:
        return most + 1
    row = [j * 0.8 for j in range(len(b) + 1)]
    for i, x in enumerate(a, 1):
        prev, row[0] = row[0], i * 0.8
        for j, y in enumerate(b, 1):
            prev, row[j] = row[j], min(prev + _cost(x, y), row[j] + 0.8, row[j - 1] + 0.8)
        if min(row) > most:
            return most + 1
    return row[-1]


class Schools:
    """Learns the words and names that appear in headings, then repairs the ones that were read badly.

    [found] is a list of (kind, words, scanned, confidence); [common] the words known from readable documents."""

    def __init__(self, found, common=()):
        self.common = set(common)
        self.text, self.all, self.forms = collections.Counter(), collections.Counter(), collections.defaultdict(collections.Counter)
        self.pairs = collections.Counter()
        names = collections.defaultdict(set)
        for kind, words, scanned, conf in found:
            fs = [fold(w) for w in words if w != '-']
            for w in words:
                f = fold(w)
                if f and (conf >= 90 or not scanned):
                    self.forms[f][w] += 1 if scanned else 3
            for f in set(fs):
                names[f].add(' '.join(fs))
                self.all[f] += 1
                if not scanned:
                    self.text[f] += 1
            for p in zip(fs, fs[1:]):
                self.pairs[p] += 1
        self.spread = {f: len(v) for f, v in names.items()}
        # A word is trusted when a readable document has it, or when it is in the names of several schools.
        self.trusted = {f for f in self.all if self.text[f] or f in self.common or self.spread[f] >= 4}
        self.by_len = collections.defaultdict(list)
        for f in self.trusted:
            if self.all[f] >= 2 and len(f) >= 3:
                self.by_len[len(f)].append(f)
        self.memo = {}

    def repair(self, word, before='', after=''):
        """The word that was probably meant, or None. Only sure cases: the pair of words is known, or it is a
        frequent word that differs by the dots of a letter."""
        key = (word, before, after)
        if key not in self.memo:
            best = (99, None)
            for n in range(len(word) - 1, len(word) + 2):
                for w in self.by_len.get(n, ()):
                    if w == 'الله':
                        continue
                    # The company counts when the neighbour is not a word that goes with everything ("بن", "الشهيد").
                    company = sum(self.pairs[p] for p, o in (((before, w), before), ((w, after), after)) if self.pairs[p] >= 0.1 * self.all[o])
                    limit = 1.05 if company >= 2 and len(word) >= 4 or self.all[w] >= 60 and len(word) >= 5 else 0.4 if self.all[w] >= 20 and len(word) >= 5 else 0
                    d = distance(word, w, limit) if limit else 99
                    if d <= limit:
                        best = min(best, (d - 0.1 * math.log(self.all[w]) - 0.25 * math.log(1 + company), w))
            self.memo[key] = best[1]
        return self.memo[key]

    def spelling(self, f):
        """The usual way to write a folded word; hamza and ta marbuta are kept when enough papers have them."""
        forms = self.forms.get(f)
        if not forms:
            return f
        total = sum(forms.values())
        marks = lambda w: sum(c in 'أإآؤئءة' for c in w) - 9 * w.startswith(('إل', 'أل', 'اال'))
        good = [w for w, n in forms.items() if n >= 0.25 * total or n == max(forms.values())]
        return max(good, key=lambda w: (marks(w), forms[w]))

    def name(self, kind, words, scanned, conf):
        """The clean name, or '' when it cannot be trusted."""
        fs = [fold(w) if w != '-' else '-' for w in words]
        out, doubt = [], 0
        for i, f in enumerate(fs):
            if f == '-' or not f:
                out.append('-')
                continue
            after = next((x for x in fs[i + 1:] if x != '-'), '')
            if scanned and len(f) <= 5 and after in _SERVANT and f not in ('عبد', 'بن', 'ابن') and distance(f, 'عبد') <= 1.05:
                f = 'عبد'
            elif f in _MOHAMED:
                f = 'محمد'
            joined = f[1:] in self.trusted if f[0] in 'بول' else False
            if scanned and f not in self.trusted and not joined and not (f.startswith('لل') and 'ال' + f[2:] in self.trusted):
                before = next((x for x in reversed(out) if x != '-'), '')
                w = self.repair(f, before, after)
                doubt += w is None
                f = w or f
            out.append(f)
        if doubt and conf < 75 or doubt > 1 and conf < 85:
            return ''
        return kind, out

    def label(self, found, level):
        """The name shown in the app, for a result of [school_of] and a level such as "4am"."""
        if not found or isinstance(found, str):
            return found or ''
        kind, words, scanned, conf = found
        name = self.name(kind, words, scanned, conf)
        if not name:
            return ''
        words = [self.spelling(w) if w != '-' else '-' for w in name[1]]
        text = re.sub(r'\s+', ' ', ' '.join(words)).strip(' -')
        if len(words) == 1 and fold(text) in _NO_NAME:
            return ''
        if 'School' in kind:
            return f'{text} {kind}'
        if not kind:
            kind = {'ap': 'مدرسة', 'am': 'متوسطة', 'as': 'ثانوية'}[level[1:]]
        return f'{kind} {text}'


_NO_NAME = set(fold('الجديدة الخاصة المختلطة القديمة المركزية الشهيد الشهداء المعتمدة محمد أحمد علي').split())
