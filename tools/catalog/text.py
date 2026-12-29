"""Helpers for the text found in the documents: cleaning, digits, lines."""
import re
import unicodedata

_DIGITS = str.maketrans('٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹', '01234567890123456789')
_LETTERS = str.maketrans({'ی': 'ي', 'ى': 'ى', 'ھ': 'ه', 'ہ': 'ه', 'ک': 'ك', 'ګ': 'ك', 'ۃ': 'ة', 'ٱ': 'ا'})
_MARKS = re.compile('[\u0610-\u061a\u064b-\u065f\u0670\u06d6-\u06ed\u0640\u200b-\u200f\u202a-\u202e\u2066-\u2069\ufeff\ufffd]')


def clean(s):
    """Readable text: no vowel signs, stretching or invisible characters, ordinary digits."""
    s = unicodedata.normalize('NFKC', s).translate(_LETTERS).translate(_DIGITS)
    return re.sub(r'\s+', ' ', _MARKS.sub('', s)).strip()


def fold(s):
    """For comparing: also ignores the usual spelling differences of alef, ta marbuta and ya."""
    s = clean(s).lower()
    s = re.sub('[أإآ]', 'ا', s)
    # Some fonts swap the letters of a joined pair: "االجابة", "املوضوع", "احلل", "اجلزء".
    s = re.sub(r'\bاال(?=\w)', 'الا', re.sub(r'\bا([مجحخ])ل(?=\w)', r'ال\1', s))
    s = s.replace('ة', 'ه').replace('ى', 'ي').replace('ؤ', 'و').replace('ئ', 'ي').replace('ء', '')
    return re.sub(r'\s+', ' ', re.sub(r'[^\w]+', ' ', s.replace('_', ' '))).strip()


def arabic(s):
    return len(re.findall('[\u0621-\u064a]', s))


class Seg:
    """A piece of a line. Positions are parts of the page: 0 is left or top, 1 is right or bottom."""
    __slots__ = ('x0', 'x1', 'y', 'h', 'text', 'conf')

    def __init__(self, x0, x1, y, h, text, conf=100):
        self.x0, self.x1, self.y, self.h, self.text, self.conf = x0, x1, y, h, text, conf

    def __repr__(self):
        return f'<{self.y:.2f} {self.x0:.2f}-{self.x1:.2f} {self.conf} {self.text}>'


def lines(segs, rtl=True):
    """Groups segments that are side by side, in reading order."""
    out = []
    for s in sorted(segs, key=lambda s: s.y):
        if out and abs(out[-1][0].y - s.y) < 0.6 * max(out[-1][0].h, s.h, 0.008):
            out[-1].append(s)
        else:
            out.append([s])
    for l in out:
        l.sort(key=lambda s: -s.x1 if rtl else s.x0)
    return out
