"""Finds what a paper is about, from the lists in topics_*.txt."""
import functools
import glob
import os
import re

from text import fold

_ACCENTS = str.maketrans('àâäáçéèêëíîïñóôöòúùûüœ', 'aaaaceeeeiiinoooouuuuo')
# Official headings and school names use words that are also topics: "Algerian Democratic
# Republic", "Lycée Émir Abdelkader", "8 May 1945 school"...
_HEADINGS = re.compile(
    r'(الجمهوريه )?الجزايريه (الديمقراطيه|الديموقراطيه)( الشعبيه)?|الديمقراطيه الشعبيه|وزاره التربيه( الوطنيه)?'
    r'|مديريه التربيه( (لولايه|ولايه) \w+( \w+)?)?|(ل|ب)?ولايه \w+|بلديه \w+|داير[هة] \w+|مفتشيه التعليم \w+'
    r'|الديوان الوطني للامتحانات والمسابقات|التربيه (الوطنيه|الاسلاميه|المدنيه|التحضيريه)|العلوم الاسلاميه'
    r'|موسسه التربيه والتعليم الخاصه \w+|حي قعلول برج البحري|(افضل )?الصلاه والسلام|الصلاه و السلام'
    r'|المده( الزمنيه)?( المقرره)?( \d+)?( (ساعه|ساعتان|ساعتين|دقيقه|سا|واحده|ونصف|نصف|و|د|\d+)){1,5}'
    r'|republique algerienne democratique et populaire'
    r'|ministere de l education( nationale)?|direction de l education')
_SCHOOL = re.compile(r'(?<!\w)(ثانويه|الثانويه|متقنه|متوسطه|اكماليه|المتقنه|مدرسه|ابتداييه|المدرسه الابتداييه)( \w+){1,4}')
_NAMED_AFTER = {'hisgeo', 'islamic', 'civics', 'philo', 'arabic'}


def simple(text):
    """Folded text without accents."""
    return fold(text).translate(_ACCENTS)


@functools.lru_cache(maxsize=400_000)
def _bases(word):
    """The word without the article and joined letters: والاحتمالات, بالاحتمالات, احتمالات → احتمالات."""
    out = [word]
    if word[0] < '\u0600':
        return tuple(out)
    todo = [word]
    for _ in range(2):
        again = []
        for w in todo:
            for start in ('ال', 'لل', 'و', 'ف', 'ب', 'ك', 'ل'):
                rest = w[len(start):]
                if w.startswith(start) and len(rest) >= 3 and rest not in out:
                    out.append(rest)
                    again.append(rest)
        todo = again
    return tuple(out)


def _words(expression):
    out = []
    for w in simple(expression.replace('*', ' XXANY ').replace(' XXANY', 'XXANY')).split():
        any_end = w.endswith('xxany')
        w = w[:-5] if any_end else w
        if w.startswith('ال') and len(w) >= 5:
            w = w[2:]
        out.append((w, any_end))
    return tuple(out)


class Topics:
    """The topics of one subject at one level."""

    def __init__(self, entries):
        self.names = [name for name, _, _ in entries]
        self.first = {}   # first word -> [(topic, number of the expression, strong, words)]
        self.starts = {}  # same for expressions whose first word may have any ending
        n = 0
        for i, (_, strong, weak) in enumerate(entries):
            for expressions, is_strong in ((strong, True), (weak, False)):
                for e in expressions:
                    words = _words(e)
                    n += 1
                    if words:
                        (self.starts if words[0][1] else self.first).setdefault(words[0][0], []).append((i, n, is_strong, words))
        self.lengths = sorted({len(k) for k in self.starts})

    def _match(self, tokens, at, words):
        for k, (w, any_end) in enumerate(words):
            if at + k >= len(tokens):
                return False
            bases = _bases(tokens[at + k])
            if any_end:
                if not any(b.startswith(w) for b in bases):
                    return False
            elif w not in bases:
                return False
        return True

    def scores(self, text):
        """[(score, topic)] with the best first. Only topics that are really there."""
        tokens = text.split()
        found = {}
        for at, token in enumerate(tokens):
            for base in _bases(token):
                candidates = list(self.first.get(base, ()))
                for n in self.lengths:
                    candidates += self.starts.get(base[:n], ()) if len(base) >= n else ()
                for topic, number, strong, words in candidates:
                    if len(words) == 1 or self._match(tokens, at, words):
                        hits = found.setdefault(topic, {}).setdefault((strong, number), set())
                        hits.add(at)
        out = []
        for topic, hits in found.items():
            strong = [len(v) for (s, _), v in hits.items() if s]
            weak = [len(v) for (s, _), v in hits.items() if not s]
            if not strong and len(weak) < 2:
                continue
            score = 3 * min(len(strong), 4) + sum(min(n - 1, 3) for n in strong) + min(len(weak), 3)
            out.append((score, self.names[topic]))
        out.sort(key=lambda e: -e[0])
        return out


class Themes(Topics):
    """The theme of a text: its words are counted, single mentions mean nothing."""

    def scores(self, text):
        tokens = text.split()
        found = {}
        for at, token in enumerate(tokens):
            for base in _bases(token):
                candidates = list(self.first.get(base, ()))
                for n in self.lengths:
                    candidates += self.starts.get(base[:n], ()) if len(base) >= n else ()
                for topic, number, _, words in candidates:
                    if len(words) == 1 or self._match(tokens, at, words):
                        found.setdefault(topic, {}).setdefault(number, set()).add(at)
        out = []
        for topic, hits in found.items():
            counts = [len(v) for v in hits.values()]
            total = sum(min(n, 5) for n in counts)
            if (len(counts) >= 2 and total >= 4) or (len(counts) == 1 and total >= 5):
                out.append((2 * len(counts) + total, self.names[topic]))
        out.sort(key=lambda e: -e[0])
        # The second theme must be nearly as present as the first.
        return [e for i, e in enumerate(out[:2]) if i == 0 or e[0] >= max(8, 0.75 * out[0][0])]


_WORDS = {
    'الإسبانية': 'que los las una por con para como esta ser hay mas muy el pero cuando se del es',
    'الألمانية': 'die der und das ist ein mit dem den ich sie nicht eine von oder wie sind auf im',
    'الإيطالية': 'che di il per una sono non gli della nel con piu anche come questo le ha lo',
    'الروسية': 'и в не на что я он с это как по но мы она',
    'التركية': 've bir bu için çok da de ile ne kadar olarak var',
}


def language_of(text):
    """The third language a paper is written in, or None."""
    words = text.split()
    counts = {name: sum(words.count(w) for w in set(line.split())) for name, line in _WORDS.items()}
    best, second = sorted(counts.items(), key=lambda e: -e[1])[:2]
    return best[0] if best[1] >= 6 and best[1] >= 1.8 * second[1] else None


def _read():
    lists = {}
    for path in sorted(glob.glob(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'topics_*.txt'))):
        targets = []
        with open(path, encoding='utf-8') as f:
            all_lines = f.readlines()
        for line in all_lines:
            line = line.strip()
            if not line or line.startswith('#'):
                continue
            if line.startswith('@'):
                kind = Themes if line.startswith('@@') else Topics
                subject, *levels = line.strip('@').split()
                targets = [(subject, level, kind) for level in levels]
                continue
            name, _, rest = line.partition(' = ')
            expressions = [e.strip() for e in rest.split(';') if e.strip()]
            strong = [e for e in expressions if not e.startswith('~')]
            weak = [e[1:] for e in expressions if e.startswith('~')]
            for t in targets:
                lists.setdefault(t, []).append((name.strip(), strong, weak))
    out = {}
    for (subject, level, kind), entries in lists.items():
        out.setdefault((subject, level), []).append(kind(entries))
    return out


_LISTS = None


def topics_of(subject, level, folded, most=3):
    """Up to [most] topics, the clearest first. [folded] is the result of `simple`."""
    global _LISTS
    if _LISTS is None:
        _LISTS = _read()
    lists = _LISTS.get((subject, level)) or _LISTS.get((subject, 'all'))
    if not folded:
        return []
    if subject == 'third_lang':
        name = language_of(folded)
        return [name] if name else []
    if not lists:
        return []
    text = _HEADINGS.sub(' ', folded)
    if subject in _NAMED_AFTER:
        text = _SCHOOL.sub(' ', text)
    out = []
    for l in lists:
        scores = l.scores(text)
        if not scores:
            continue
        # A topic only mentioned in passing is left out when others are much clearer.
        least = max(3, scores[0][0] * 0.4)
        out += [name for score, name in scores if score >= least or score == scores[0][0]]
    return out[:most]
