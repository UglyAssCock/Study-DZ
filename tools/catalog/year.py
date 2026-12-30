"""Finds the school year of a paper."""
import datetime
import re

from text import clean, fold

# The school year begins in September. 2026 stands for 2026/2027.
_TODAY = datetime.date.today()
FIRST, LAST = 2004, _TODAY.year - (_TODAY.month < 9)
_NUM = r'(?<!\d)(\d{4})(?!\d)'
_PAIR = re.compile(r'(?<!\d)(\d{4})\s*[/\\\-–—_.,:|]?\s*(\d{4})(?!\d)')
_SHORT = re.compile(r'(?<!\d)(20\d\d)\s*[/\\\-–—]\s*(\d\d)(?![\d/\-])')
_DATE = re.compile(r'(?<!\d)(\d{1,2})\s*[/\\\-–—.]\s*(\d{1,2})\s*[/\\\-–—.]\s*(20\d\d)(?!\d)')
_DATE_BACK = re.compile(r'(?<!\d)(20\d\d)\s*[/\\\-–—.]\s*(\d{1,2})\s*[/\\\-–—.]\s*(\d{1,2})(?!\d)')
_MONTHS = {}
for i, names in enumerate([
    'جانفي يناير janvier january', 'فيفري فبراير fevrier février february', 'مارس mars march', 'افريل ابريل april avril',
    'ماي مايو mai may', 'جوان يونيو juin june', 'جويليه يوليو juillet july', 'اوت اغسطس aout août august', 'سبتمبر septembre september',
    'اكتوبر octobre october', 'نوفمبر novembre november', 'ديسمبر دسمبر decembre décembre december']):
    for n in names.split():
        _MONTHS[n] = i + 1
_KEY = re.compile(r'السنه|الموسم|الدراسي|الدراسيه|دراسي|annee|année|scolaire|academic|school year|دوره')


def _month(word):
    """1 to 12, allowing one wrong letter in words of four letters or more (scans)."""
    w = fold(word)
    if w in _MONTHS:
        return _MONTHS[w]
    if len(w) >= 4 and w[0] > '\u0600':
        for name, n in _MONTHS.items():
            if len(name) == len(w) and name[0] > '\u0600' and sum(a != b for a, b in zip(name, w)) == 1:
                return n
    return None


def _pair(a, b):
    """First year of two consecutive years written in any order, also when a font reversed the digits."""
    for x, y in ((a, b), (a[::-1], b[::-1])):
        x, y = int(x), int(y)
        if abs(x - y) == 1 and FIRST <= min(x, y) <= LAST:
            return min(x, y)
    return None


def _from_month(month, year):
    """School year a date belongs to. Nothing is written in July and August."""
    if month in (7, 8) or not FIRST <= year <= LAST + 1:
        return None
    y = year if month >= 9 else year - 1
    return y if FIRST <= y <= LAST else None


def year_of(texts, term=0):
    """First year of the school year, or None. [texts] are the pieces of the header, in reading order."""
    strong, weak = [], []
    for t in texts:
        t = clean(t)
        key = bool(_KEY.search(fold(t)))
        for a, b in _PAIR.findall(t):
            y = _pair(a, b)
            if y:
                (strong if key else weak).append(y)
        if key and not _PAIR.search(t):  # digits torn apart: "2019/ 20 20"
            digits = re.sub(r'\D', '', t)
            y = _pair(digits[:4], digits[4:]) if len(digits) == 8 else None
            if y:
                strong.append(y)
        for a, b in _SHORT.findall(t):
            if int(b) == int(a) % 100 + 1 and FIRST <= int(a) <= LAST:
                (strong if key else weak).append(int(a))
    for found in (strong, weak):
        if found:
            return found[0] if len(set(found)) == 1 else None
    dates = []
    for t in texts:
        t = clean(t)
        for d, m, y in _DATE.findall(t):
            d, m, y = int(d), int(m), int(y)
            if 1 <= m <= 12 and 1 <= d <= 31:
                dates.append(_from_month(m, y))
        for y, m, d in _DATE_BACK.findall(t):
            d, m, y = int(d), int(m), int(y)
            if m > 12 >= d:
                d, m = m, d
            if 1 <= m <= 12 and 1 <= d <= 31:
                dates.append(_from_month(m, y))
        words = re.findall(r'\d+|[^\W\d_]+', t)
        for i, w in enumerate(words):
            m = None if w.isdigit() else _month(w)
            if not m:
                continue
            for n in words[i + 1:i + 3]:
                if re.fullmatch(r'20\d\d', n):
                    dates.append(_from_month(m, int(n)))
                    break
                if re.fullmatch(r'\d\d02', n) and _from_month(m, int(n[::-1])):
                    dates.append(_from_month(m, int(n[::-1])))
                    break
    dates = [d for d in dates if d is not None]
    if dates:
        return dates[0] if len(set(dates)) == 1 else None
    return None
