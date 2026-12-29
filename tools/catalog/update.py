"""Adds new documents to files/catalog.txt, the list that gives the app topics, years, schools and solutions.

    python3 tools/catalog/update.py              describes every document of files/index.txt that has no line
    python3 tools/catalog/update.py NAME...      reads these documents again, after a change in fixes.txt or titles.txt

NAME is a file name without folder and without .pdf. The documents are taken from git, so a partial clone is enough."""
import collections
import datetime
import multiprocessing
import os
import subprocess
import sys
import tempfile

from describe import apply, catalogue_lines, changes_of, compose, describe, fixes, parse
from read_pdf import read
from school import Schools, school_of

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
INDEX, CATALOGUE = os.path.join(ROOT, 'files/index.txt'), os.path.join(ROOT, 'files/catalog.txt')


def name_of(path):
    """files/2as/2as_math_12.pdf is written 2as_math_12; unusual paths stay whole (same rule as in the app)."""
    folder, _, file = path[6:].rpartition('/')
    return file[:-4] if path.startswith('files/') and path.endswith('.pdf') and folder and file.startswith(folder + '_') else path


def latest_term(day):
    """The newest school year and term a paper can belong to."""
    return (day.year if day.month >= 9 else day.year - 1, 1 if day.month >= 9 else 2 if day.month <= 3 else 3)


def _work(job):
    name, sha, latest = job
    with tempfile.NamedTemporaryFile(suffix='.pdf') as f:
        subprocess.run(['git', '-C', ROOT, 'cat-file', 'blob', sha], stdout=f, check=True)
        f.flush()
        reading = read(f.name, os.path.basename(name).removesuffix('.pdf').lower())
    parts = parse(reading['name'])
    school = school_of(reading['headers'], reading['scan']) if parts and parts['kind'] in ('exam', 'test') else None
    return name, reading['pages'], reading['bytes'], describe(reading, latest), school


def main(again):
    paths = [p.strip() for p in open(INDEX, encoding='utf-8') if p.strip().endswith('.pdf')]
    tree = subprocess.run(['git', '-C', ROOT, '-c', 'core.quotepath=off', 'ls-tree', '-r', 'HEAD', 'files/'], capture_output=True, text=True, check=True).stdout
    sha_of = {}
    for line in tree.splitlines():
        info, path = line.split('\t')
        sha_of[path] = info.split()[2]
    names = {name_of(p): sha_of[p] for p in paths if p in sha_of}
    wrong = [n for n in again if n not in names]
    if wrong:
        sys.exit('Not in files/index.txt: ' + ', '.join(wrong))

    known, originals = {}, {}  # original -> its columns, content -> original
    for line in open(CATALOGUE, encoding='utf-8'):
        columns = line.rstrip('\n').split('\t')
        if not columns[1].startswith('=') and columns[0] in names:
            known[columns[0]] = columns
    again = {names[n] for n in again}
    known = {n: c for n, c in known.items() if names[n] not in again}
    for n in known:
        originals[names[n]] = n
    copies = collections.defaultdict(list)
    new = []
    for n, sha in names.items():
        if sha not in originals:
            originals[sha] = n
            new.append(n)
        elif originals[sha] != n:
            copies[originals[sha]].append(n)
    print(len(known), 'documents known,', len(new), 'to read')

    today = latest_term(datetime.date.today())
    with multiprocessing.Pool() as pool:
        read_now = pool.map(_work, [(n, names[n], today) for n in new], chunksize=1)
    seen = []
    for c in known.values():
        kind, _, rest = c[5].partition(' ')
        if rest:
            seen.append((kind, rest.split(), False, 100))
    schools = Schools(seen + [s for *_, s in read_now if isinstance(s, tuple)])

    lines = {}
    for n, line in catalogue_lines([(n, pages, size, d, schools.label(s, (parse(os.path.basename(n).lower()) or {}).get('level', '1as'))) for n, pages, size, d, s in read_now], copies):
        lines[n] = line
    for n, columns in known.items():
        lines[n] = '\t'.join(columns)
    # Copies of known documents keep their line; the new ones get the same corrections as the original.
    for line in open(CATALOGUE, encoding='utf-8'):
        columns = line.rstrip('\n').split('\t')
        if columns[1].startswith('=') and columns[0] in names and columns[1][1:] in known and originals[names[columns[0]]] == columns[1][1:]:
            lines[columns[0]] = '\t'.join(columns)
    for original, others in copies.items():
        for n in others:
            if n not in lines:
                change, _ = changes_of(fixes().get(original, '').split())
                parts = parse(os.path.basename(n).removesuffix('.pdf').lower())
                real = compose(apply(parts, change)) if change and parts else ''
                lines[n] = f'{n}\t={original}' + (f'\t{real}' if real else '')
    with open(CATALOGUE, 'w', encoding='utf-8') as f:
        f.writelines(lines[n] + '\n' for n in names)
    print(len(lines), 'lines written')
    for n in new[:40]:
        print('  ', lines[n])


if __name__ == '__main__':
    main(sys.argv[1:])
