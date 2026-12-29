"""Reads a document: its text layer, and pictures of its pages with tesseract (languages ara, fra, eng)."""
import csv
import ctypes
import io
import os
import re
import subprocess
import unicodedata

import pypdfium2 as pdfium
import pypdfium2.raw as raw

from text import Seg, clean, fold, lines

_ALEF = set('اأإآٱ')
_LATIN = {'french': 'fra', 'english': 'eng', 'third_lang': 'fra'}
# Words of nearly every heading: without them the text layer is missing or its letters are scrambled.
_USUAL = set(fold('الجمهورية وزارة التربية الوطنية مديرية ثانوية متوسطة ابتدائية مدرسة المستوى السنة المدة مادة اختبار فرض الفصل الثلاثي التمرين الأول '
                  'république ministère lycée collège cem école niveau durée composition devoir trimestre année text texte school level term exam test time name').split())


def _fix_ligatures(units):
    """One glyph that stands for several letters (لا, لله ...) is reported as separate letters with the same box.
    Some fonts give them in reverse; the very common لا tells which case a page is in."""
    runs, i, reverse, forward = [], 0, 0, 0
    while i < len(units):
        j = i + 1
        while j < len(units) and units[j][1:] == units[i][1:] and units[i][2] > units[i][1]:
            j += 1
        if j - i > 1 and all('\u0600' <= u[0][0] <= '\u06ff' for u in units[i:j]):
            runs.append((i, j))
            a, b = units[i][0], units[i + 1][0]
            if j - i == 2:
                reverse += a in _ALEF and b == 'ل'
                forward += a == 'ل' and b in _ALEF
        i = j
    if reverse >= forward:
        for i, j in runs:
            units[i:j] = units[i:j][::-1]
    return [(c,) + u[1:] for u in units for c in u[0]]


def _characters(page, limit):
    text = page.get_textpage()
    left, right, bottom, top = (ctypes.c_double() for _ in range(4))
    out = []
    for i in range(min(text.count_chars(), limit)):
        code = raw.FPDFText_GetUnicode(text, i)
        if code == 0 or code >= 0xFFFE or 0xD800 <= code <= 0xDFFF:
            continue
        raw.FPDFText_GetCharBox(text, i, left, right, bottom, top)
        out.append((unicodedata.normalize('NFKC', chr(code)), round(left.value, 2), round(right.value, 2), round(bottom.value, 2), round(top.value, 2)))
    return _fix_ligatures(out)


def _segments(chars, width, height):
    """Groups characters that follow each other on a line."""
    out, now, last, new_line, space = [], None, None, False, False
    for c, l, r, b, t in chars:
        if c in '\r\n':
            new_line = True
            continue
        if c.isspace():
            space = True
            continue
        fresh = now is None or new_line
        if not fresh:
            pl, pr, pb, pt = last
            size = max(now['h'], 6)
            fresh = max(l - pr, pl - r) > 1.7 * size or min(t, pt) - max(b, pb) < -0.4 * size
        if fresh:
            now = {'text': '', 'h': max(t - b, 1), 'x0': l, 'x1': r, 'y': (b + t) / 2}
            out.append(now)
        elif space:
            now['text'] += ' '
        now['text'] += c
        now['h'], now['x0'], now['x1'] = max(now['h'], t - b), min(now['x0'], l), max(now['x1'], r)
        last, new_line, space = (l, r, b, t), False, False
    return [Seg(s['x0'] / width, s['x1'] / width, 1 - s['y'] / height, s['h'] / height, clean(s['text'])) for s in out if clean(s['text'])]


def _recognise(page, language, width, y0, y1):
    """The pieces of text seen between y0 and y1 (parts of the page height)."""
    w, h = page.get_size()
    image = page.render(scale=width / w, grayscale=True).to_pil()
    height = image.height
    image = image.crop((0, int(height * y0), image.width, int(height * y1)))
    png = io.BytesIO()
    image.save(png, 'PNG', compress_level=1)
    try:
        run = subprocess.run(['tesseract', '-', '-', '-l', language, '--psm', '6', 'tsv'], input=png.getvalue(), capture_output=True, timeout=90,
                             env=dict(os.environ, OMP_THREAD_LIMIT='1'))
    except subprocess.TimeoutExpired:
        return []
    found = {}
    for row in csv.reader(io.StringIO(run.stdout.decode('utf-8', 'ignore')), delimiter='\t', quoting=csv.QUOTE_NONE):
        if len(row) >= 12 and row[0] == '5' and row[11].strip():
            found.setdefault((int(row[2]), int(row[3]), int(row[4])), []).append((int(row[6]), int(row[7]), int(row[8]), float(row[10]), row[11]))
    out = []
    for key in sorted(found):
        words, group = found[key], []
        y = (min(w[1] for w in words) + int(height * y0)) / height

        def close():
            text = clean(' '.join(w[4] for w in group))
            if text:
                out.append(Seg(min(w[0] for w in group) / width, max(w[0] + w[2] for w in group) / width, y, 0.012, text, round(sum(w[3] for w in group) / len(group))))
            group.clear()
        for w in words:
            if group:
                p = group[-1]
                if max(w[0] - (p[0] + p[2]), p[0] - (w[0] + w[2])) > width * 0.036:
                    close()
            group.append(w)
        if group:
            close()
    return out


def _tops(segs):
    return [' '.join(s.text for s in l) for l in lines(segs)] + [s.text for s in segs if s.conf > 50]


def _letters(text):
    return len(re.findall(r'[^\W\d_]', text))


def read(path, name):
    """The reading of a PDF, as described in describe.py."""
    out = {'name': name, 'pages': 0, 'bytes': os.path.getsize(path), 'scan': False, 'headers': [[]], 'tops': [], 'text': ''}
    try:
        doc = pdfium.PdfDocument(path)
        pages = out['pages'] = len(doc)
    except Exception:
        return out
    language = 'ara' + next(('+' + v for k, v in _LATIN.items() if f'_{k}_' in name), '')
    book = '_book_' in name
    header, texts = [], []
    for i in range(min(pages, 4 if book else 20)):
        page = doc[i]
        if i == 0:
            chars = _characters(page, 3200)
            header = _segments(chars[:1500], *page.get_size())
        texts.append(re.sub(r'[ \t]+', ' ', unicodedata.normalize('NFKC', page.get_textpage().get_text_range()))[:6000])
    out['tops'] = [t.split('\n') for t in texts]
    out['text'] = ' \n '.join(texts)
    readable = len(set(fold(' '.join(s.text for s in header)).split()) & _USUAL) >= 2
    if book:
        out['headers'] = [header]
        return out
    top = _recognise(doc[0], language, 1240, 0, .45)
    rest = _recognise(doc[0], language, 1000, .45, 1)
    out['scan'] = not readable
    out['headers'] = [header, top] if readable else [top]
    seen = [' '.join(s.text for s in top + rest)]
    for i in range(1, min(pages, 20)):
        if i == 1 or _letters(texts[i]) < 60:
            segs = _recognise(doc[i], language, 1000, 0, 1 if i == 1 else .15)
            seen.append(' '.join(s.text for s in segs))
            out['tops'][i] = (out['tops'][i] if _letters(texts[i]) >= 60 else []) + _tops(segs)
    if not readable:
        out['tops'][0] = _tops(top + rest)
        out['text'] = ' \n '.join(seen + [t for t in texts if _letters(t) > 200])
    else:
        out['text'] += ' \n ' + ' \n '.join(seen)
    return out
