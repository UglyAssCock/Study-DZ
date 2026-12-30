"""Checks the documents downloaded by collect.py and proposes what to do with each of them.

    python3 tools/library/check.py FOLDER

It writes FOLDER/plan.tsv, with a line for each document, and FOLDER/sheet_1.png, sheet_2.png... with the first
page of each document that can be added, and next to it, in blue, the one of the library it looks like. Look at
every page, correct plan.tsv, then run add.py.

decision   add: everything is clear. look: read "why", then write add or skip. skip: not wanted.
name       level_subject_streams_term_kind, for example 2am_science_t1_test or 3as_arabic_se+mt+tm+ge_t2_exam
title      what the app shows, only for lessons, summaries and books
number     0012+0013 is a paper and its solution, which add.py puts together in this order
facts      what the website says and the paper does not show: solved, mock (written like a BAC or BEM)"""
import collections
import multiprocessing
import os
import re
import subprocess
import sys
import urllib.parse

import pypdfium2 as pdfium
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.join(os.path.dirname(HERE), 'catalog')]
import identify  # noqa: E402
import identity  # noqa: E402
import prints  # noqa: E402
from describe import headings  # noqa: E402
from read_pdf import read  # noqa: E402
from solution import has_solution  # noqa: E402
from text import fold  # noqa: E402

ROOT = prints.ROOT
COLUMNS = ['number', 'decision', 'name', 'title', 'facts', 'why', 'pages', 'site', 'address']
_NOT_HERE = re.compile(r'\bتحضيري|\b(?:ال)?جامع(?:ي|يه|ه)\b|\bماستر\b|\bليسانس\b|\bدكتوراه\b|\bprescolaire\b|\buniversit')
_FOR_TEACHERS = re.compile(r'مذكرات|مذكره|توزيع سنوي|تدرج|تدرجات|مخطط سنوي|مخططات|دفتر|وثيقه مرافقه|منهاج|بيداغوجي|بطاقات فنيه')
_WITH_SOLUTION = re.compile(r'(?:مع|\bو) ?(?:ال)?(?:تصحيح|حل|حلول|اجابه|اجابات)\b|محلول|مرفق\w* ب\w*(?:حل|تصحيح)|\b(?:avec|et) (?:sa |la |le )?(?:solution|corrig\w*|correction)|\bwith (?:the )?(?:solution|answers?|correction)|\bcorrig[eé]e?s?\b')
_NOISE = re.compile(r'^\s*(?:تحميل|حمل|تنزيل)\s+|\s*[|–—].*$|\s*\b(?:pdf|download)\b\s*|\.pdf$', re.I)
_UNNAMED = re.compile(r'^(?:تحميل|عرض|لتحميل|اضغط|إضغط|الملف|رابط|pdf|download|\W|\d)', re.I)


def _one(site, paper, what, doubts):
    """The value on which the website and the paper agree, or the paper's when they do not."""
    for a, b in ((paper, site), (site, paper)):
        if len(a) == 1 and (not b or a <= b):
            return next(iter(a))
    if len(site & paper) == 1:
        return next(iter(site & paper))
    if not site and not paper:
        doubts.append(f'{what} unknown')
        return None

    def words(values):
        return '/'.join(map(str, sorted(values))) or 'nothing'
    doubts.append(f'{what}: the site says {words(site)}, the paper {words(paper)}')
    return sorted(paper or site)[0]


def _first(function, texts):
    return next((v for v in map(function, texts) if v), set())


def identify_document(site, way, address, heads, scan):
    """(name, kind, doubts) of a document. [site] are the texts of the website about it, [way] the titles of the
    pages that lead to it, [heads] the folded heading of the document, once for each time it was read."""
    doubts = []
    texts = [fold(' '.join(site)), *map(fold, reversed(way.split(' > '))), fold(urllib.parse.unquote(urllib.parse.urlsplit(address).path))]
    level = _one(_first(identify.levels_of, texts), _first(identify.levels_of, heads), 'level', doubts)
    subject = _one(_first(identify.subjects_of_title, texts), _first(identify.subjects_of, heads), 'subject', doubts)
    for what, value, function in (('level', level, identify.levels_of), ('subject', subject, identify.subjects_of_title)):
        lists = _first(function, texts[1:-1])
        if value and lists and value not in lists:
            doubts.append(f"{what}: the list is for {'/'.join(sorted(lists))}")
    # Physics and technology are one subject in middle school; in high school civil engineering is technology.
    if subject == 'engineering' and level and level.endswith('am'):
        subject = 'physics'
    if subject == 'civics' and level and level.endswith('as'):
        subject = 'engineering'

    mock = identify.names_mock(texts[0]) or any(map(identity.is_mock, heads))
    said, found = _first(identify.kinds_of, texts), next((k for k in map(identity.kind_of, heads) if k), None)
    papers = said & {'exam', 'test'}
    if 'book' in said and not papers:
        kind = 'book'
    elif 'resume' in said and not papers:
        kind = 'resume'
    elif 'lesson' in said and not papers:
        kind = 'lesson'
    elif said - papers:
        kind = found or 'lesson'
        doubts.append('kind: the site says ' + '/'.join(sorted(said)))
    elif found and (not papers or found in papers):
        kind = found
    elif len(papers) == 1:
        kind = next(iter(papers))
        if found:
            doubts.append(f'kind: the site says {kind}, the paper {found}')
    elif mock:
        kind = 'exam'
    else:
        kind = 'exam'
        doubts.append('kind unknown')

    parts = [level or '???', subject or '???']
    if level and level.endswith('as') and subject:
        letters = _first(lambda t: identity.streams_of(level, t), heads + texts) or ''
        streams, guessed = identify.streams_for(level, subject, letters, _first(identify.group_of, heads + texts) or '')
        parts.append('+'.join(streams))
        if guessed:
            doubts.append('stream unknown')
    if kind in ('exam', 'test'):
        dates = _first(identity.term_by_date, heads)
        named, paper = _first(identify.terms_of, texts), _first(lambda t: identify.terms_of(t, scan), heads) or dates
        # A trial exam prepares for the exam of June.
        term = 3 if mock and not named and not paper else _one(named, paper, 'term', doubts) or 1
        lists = _first(identify.terms_of, texts[1:-1])
        if lists and term not in lists:
            doubts.append(f"term: the list is for {'/'.join(map(str, sorted(lists)))}")
        parts.append(f't{term}')
    elif kind != 'book':
        parts.append('t1')
    if any(_NOT_HERE.search(t) for t in texts):
        doubts.append('not for a level of the app')
    if any(_FOR_TEACHERS.search(t) for t in texts):
        doubts.append('for teachers?')
    if any(identify.is_official(h) for h in heads):
        doubts.append('an official paper: see README.md')
    return '_'.join(parts + [kind]), kind, doubts


def title_of(site):
    """The title of a lesson, a summary or a book."""
    for text in site:
        text = re.sub(r'\s+', ' ', _NOISE.sub('', text)).strip(' -_.:')
        if len(text) > 6 and not _UNNAMED.match(text):
            return text[:110]
    return ''


def _work(job):
    path, site = job
    try:
        paper = prints.print_of(path)
    except Exception:
        return None
    subject = next(iter(identify.subjects_of_title(fold(' '.join(site)))), 'french')
    reading = read(path, f'x_{subject}_x')
    return paper, headings(reading), reading['scan'], has_solution(reading['tops'])


def _pairs(rows):
    """{number of a paper: number of its solution} where a page gives them as two documents."""
    places = collections.defaultdict(list)
    for number, title, line, text, _, page, _ in rows:
        places[page, line].append((number, identify.names_solution(fold(text))))
    out = {}
    for group in places.values():
        papers, solutions = [n for n, s in group if not s], [n for n, s in group if s]
        if len(papers) == len(solutions) == 1:
            out[papers[0]] = solutions[0]
    return out


def _library():
    """({content: name}, {name: path}) of all documents."""
    from update import name_of
    tree = subprocess.run(['git', '-C', ROOT, '-c', 'core.quotepath=off', 'ls-tree', '-r', 'HEAD', 'files/'], capture_output=True, text=True, check=True).stdout
    contents, paths = {}, {}
    for line in tree.splitlines():
        info, path = line.split('\t')
        paths[name_of(path)] = path
        contents.setdefault(info.split()[2], name_of(path))
    return contents, paths


def _books():
    """{(level, subject): [name, pages]} of the books, from the catalogue."""
    from describe import parse
    out = collections.defaultdict(list)
    with open(os.path.join(ROOT, 'files/catalog.txt'), encoding='utf-8') as f:
        for line in f:
            name, pages, *_ = line.rstrip('\n').split('\t')
            if '_book' in name and not pages.startswith('='):
                parts = parse(name.lower())
                if parts:
                    out[parts['level'], parts['subject']].append(f'{name} ({pages} pages)')
    return out


def _picture(folder, name, path):
    """The file of a document of the library. In a clone without the PDFs it is fetched from git."""
    file = os.path.join(ROOT, path)
    if os.path.exists(file):
        return file
    file = os.path.join(folder, 'library', os.path.basename(path))
    if not os.path.exists(file):
        os.makedirs(os.path.dirname(file), exist_ok=True)
        with open(file, 'wb') as f:
            subprocess.run(['git', '-C', ROOT, 'cat-file', 'blob', f'HEAD:{path}'], stdout=f, check=True)
    return file


def content_id(path):
    return subprocess.run(['git', 'hash-object', '--no-filters', path], capture_output=True, text=True, check=True).stdout.strip()


def draw(folder, plan, like):
    """Pictures of the first pages, 24 on each sheet. [like] = {number: file of the document it looks like}."""
    font = ImageFont.load_default(15)
    cells = []
    for row in plan:
        if row['decision'] != 'skip':
            number = row['number'][:4]
            cells.append((os.path.join(folder, number + '.pdf'), 'green' if row['decision'] == 'add' else 'red', f"{row['number']}  {row['pages']} p.", row['name']))
            if number in like:
                cells.append((like[number], 'blue', f'{number} looks like', os.path.basename(like[number])[:-4]))
    wide, high, across = 330, 300, 6
    for old in os.listdir(folder):
        if re.fullmatch(r'sheet_\d+\.png', old):
            os.remove(os.path.join(folder, old))
    for k in range(0, len(cells), 24):
        part = cells[k:k + 24]
        sheet = Image.new('RGB', (across * (wide + 6), -(-len(part) // across) * (high + 44)), 'white')
        pen = ImageDraw.Draw(sheet)
        for i, (file, colour, first, second) in enumerate(part):
            x, y = i % across * (wide + 6), i // across * (high + 44)
            page = pdfium.PdfDocument(file)[0]
            image = page.render(scale=wide / page.get_size()[0]).to_pil().convert('RGB')
            sheet.paste(image.crop((0, 0, wide, min(high, image.height))), (x, y + 38))
            pen.text((x + 2, y + 2), first, fill=colour, font=font)
            pen.text((x + 2, y + 19), second, fill=colour, font=font)
        sheet.save(os.path.join(folder, f'sheet_{k // 24 + 1}.png'))
    return -(-len(cells) // 24)


def check(folder):
    with open(os.path.join(folder, 'found.tsv'), encoding='utf-8') as f:
        rows = [l.rstrip('\n').split('\t') for l in f]
    prints.main()  # documents added in another way may have no fingerprint yet
    (library, paths), books, plan, solutions, like = _library(), _books(), [], _pairs(rows), {}
    with open(prints.PRINTS, encoding='utf-8') as f:
        known = prints.Known(f)
    texts = {n: [t for t in (line, text, title) if t] for n, title, line, text, *_ in rows}
    # The line of the list names the document best, the text of the link is often only "download".
    path = {n: os.path.join(folder, n + '.pdf') for n in texts}
    with multiprocessing.Pool() as pool:
        seen = dict(zip(texts, pool.map(_work, [(path[n], texts[n]) for n in texts], chunksize=1)))
    here = prints.Known([])
    for number, title, line, text, way, page, address in rows:
        row = dict.fromkeys(COLUMNS, '') | {'number': number, 'site': ' | '.join(texts[number]), 'address': address}
        plan.append(row)
        if number in solutions.values():
            row.update(decision='skip', why='the solution of ' + next(p for p, s in solutions.items() if s == number))
            continue
        copy = library.get(content_id(path[number]))
        if seen[number] is None or not seen[number][0][0]:
            row.update(decision='skip', why='damaged or locked')
            continue
        paper, heads, scan, solved = seen[number]
        row['pages'] = paper[0]
        if copy:
            row.update(decision='skip', why='already there: ' + copy)
            continue
        twin, inside = known.find(paper), here.find(paper)
        here.add(number, paper)
        if inside and inside[2]:
            row.update(decision='skip', why=f'the same pages as {inside[0]}')
            continue
        if twin and twin[2]:
            row.update(decision='skip', why=f'already there: the same pages as {twin[0]}')
            continue
        name, kind, doubts = identify_document(texts[number], way, address, heads, scan)
        if twin:
            doubts.append(f'looks like {twin[0]} ({twin[1]} pages)')
            like[number] = _picture(folder, twin[0], paths[twin[0]])
        elif inside:
            doubts.append(f'looks like {inside[0]} ({inside[1]} pages)')
            like[number] = path[inside[0]]
        if kind == 'book':
            doubts.append('a book: may it be shared? In the library for this subject: ' + (', '.join(books.get(tuple(name.split('_')[:2]), [])) or 'none'))
        if not paper[1]:
            doubts.append('the first page is nearly empty')
        if number in solutions:
            row.update(number=f'{number}+{solutions[number]}', facts='solved')
        elif _WITH_SOLUTION.search(fold(' '.join(texts[number]))) and paper[0] > 1:
            row['facts'] = 'solved'
        elif not solved and identify.names_solution(fold(line or text)):
            doubts.append('only a solution?')
        if kind == 'exam' and identify.names_mock(fold(' '.join(texts[number]))) and not any(map(identity.is_mock, heads)):
            row['facts'] = f"{row['facts']} mock".strip()
        if kind in ('lesson', 'resume', 'book'):
            row['title'] = title_of(texts[number])
            if not row['title']:
                doubts.append('no title')
        row.update(decision='look' if doubts else 'add', name=name, why='; '.join(doubts))
    with open(os.path.join(folder, 'plan.tsv'), 'w', encoding='utf-8') as f:
        f.write('\t'.join(COLUMNS) + '\n')
        f.writelines('\t'.join(str(r[c]) for c in COLUMNS) + '\n' for r in plan)
    sheets = draw(folder, plan, like)
    count = collections.Counter(r['decision'] for r in plan)
    print(f"{len(plan)} documents: {count['add']} clear, {count['look']} to decide, {count['skip']} refused. Look at the {sheets} sheets, then correct plan.tsv.")
    for r in plan:
        if r['decision'] != 'add':
            print(f"  {r['number']} {r['decision']}: {r['why']}")
    return plan


if __name__ == '__main__':
    if len(sys.argv) != 2 or not os.path.exists(os.path.join(sys.argv[1], 'found.tsv')):
        sys.exit(__doc__)
    check(sys.argv[1])
