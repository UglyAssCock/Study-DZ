"""Puts the documents that plan.tsv says to add into the library.

    python3 tools/library/add.py FOLDER

Each one gets its name and one copy for each stream that uses it. files/index.txt gets the new names, and
tools/catalog/titles.txt the titles of lessons, summaries and books. What is left to do is printed at the end."""
import collections
import hashlib
import io
import os
import re
import sys

import pypdfium2 as pdfium

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.join(os.path.dirname(HERE), 'catalog')]
from describe import parse  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))
_FOLDER = re.compile(r'(\d(?:ap|am|as)|bac|bem|5eme)_')


def names_for(name, tag):
    """The file names of a document: 3as_arabic_se+mt_t2_exam gives one for se and one for mt."""
    streams = re.search(r'_((?:tc_st|tc_l|se|mt|tm|ge|lp|le)(?:\+(?:tc_st|tc_l|se|mt|tm|ge|lp|le))*)(?=_|$)', name)
    each = [name[:streams.start(1)] + s + name[streams.end(1):] for s in streams[1].split('+')] if streams else [name]
    # An official paper has a fixed name, a school paper gets the first letters of its content as its number.
    names = sorted(n if n.endswith('_merged') else f'{n}_{tag}' for n in each)
    for n in names:
        parts = parse(n)
        if not parts or (parts['level'].endswith('as') and not parts['stream']):
            raise ValueError(f'"{name}" is not a name of the library')
    return names


def joined(files):
    """One PDF with the pages of all [files]."""
    if len(files) == 1:
        with open(files[0], 'rb') as f:
            return f.read()
    out = pdfium.PdfDocument.new()
    for file in files:
        out.import_pages(pdfium.PdfDocument(file))
    content = io.BytesIO()
    out.save(content)
    return content.getvalue()


def add(folder, root=ROOT):
    with open(os.path.join(folder, 'plan.tsv'), encoding='utf-8') as f:
        columns = f.readline().rstrip('\n').split('\t')
        plan = [dict(zip(columns, line.rstrip('\n').split('\t'))) for line in f]
    left = [r['number'] for r in plan if r['decision'] not in ('add', 'skip')]
    if left:
        raise ValueError('Write add or skip for: ' + ', '.join(left))
    index = os.path.join(root, 'files/index.txt')
    with open(index, encoding='utf-8') as f:
        paths = {p.strip() for p in f if p.strip()}
    jobs, titles, facts, count = [], [], [], collections.Counter()
    for row in plan:
        if row['decision'] != 'add':
            continue
        content = joined([os.path.join(folder, n + '.pdf') for n in row['number'].split('+')])
        names = names_for(row['name'], hashlib.sha1(content).hexdigest()[:8])
        # The catalogue describes the first copy, the others point to it.
        if row['facts']:
            if set(row['facts'].split()) - {'solved', 'mock'}:
                raise ValueError(f"{row['number']}: facts are solved and mock, not {row['facts']}")
            facts.append(f"{names[0]} = {row['facts']}\n")
        if row['title']:
            titles.append(f"{names[0]} = {row['title']}\n")
        elif parse(names[0])['kind'] in ('lesson', 'resume', 'book'):
            raise ValueError(f"{row['number']} needs a title")
        for name in names:
            path = f'files/{_FOLDER.match(name)[1]}/{name}.pdf'
            if path in paths:
                raise ValueError(f'{path} exists already')
            jobs.append((path, content))
        count[names[0].rsplit('_', 1)[0]] += 1
    # Nothing is written before everything is known to be right.
    for path, content in jobs:
        os.makedirs(os.path.join(root, os.path.dirname(path)), exist_ok=True)
        with open(os.path.join(root, path), 'wb') as f:
            f.write(content)
    with open(index, 'w', encoding='utf-8') as f:
        f.write('\n'.join(sorted(paths | {p for p, _ in jobs})))
    for file, lines in (('titles.txt', titles), ('fixes.txt', facts)):
        if lines:
            with open(os.path.join(root, 'tools/catalog', file), 'a', encoding='utf-8') as f:
                f.writelines(lines)
    return count, len(jobs)


if __name__ == '__main__':
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    try:
        added, files = add(sys.argv[1])
    except ValueError as error:
        sys.exit(f'Nothing was added. {error}')
    for name, number in sorted(added.items()):
        print(f'{number:5} {name}')
    print(f"""{sum(added.values())} documents added ({files} files). Now:
  git add --sparse files tools/catalog && git commit -m "Add {sum(added.values())} documents [skip ci]"
  python3 tools/catalog/update.py && python3 tools/library/prints.py
  git add --sparse files/catalog.txt tools/library/prints.txt && git commit -m "Describe the new documents [skip ci]"
""")
