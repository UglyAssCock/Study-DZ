"""Fingerprints of the first two pages of every document, to recognise a paper that students already have.

    python3 tools/library/prints.py      adds the documents of files/index.txt that have no line in prints.txt yet

The same paper saved by two websites has other bytes and another watermark, but a very small picture of its
pages hardly changes. A fingerprint has one bit for each of 16 x 16 grey cells: is it darker than the next one?"""
import multiprocessing
import os
import subprocess
import sys

import pypdfium2 as pdfium
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PRINTS = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'prints.txt')
SIDE = 16
# Fewer dark cells than this and the page is empty or nearly so: it looks like any other empty page.
ENOUGH = 16
# Up to SAME different bits of 256 it is the same page. Up to CLOSE it can be a page with the same frame.
SAME, CLOSE = 16, 26


def page_print(page):
    """The fingerprint of a page as a number, 0 when the page is nearly empty."""
    width, _ = page.get_size()
    image = page.render(scale=220 / width, grayscale=True).to_pil().convert('L')
    cells = image.resize((SIDE + 1, SIDE), Image.BOX).tobytes()
    bits = 0
    for i, cell in enumerate(cells):
        if i % (SIDE + 1):
            bits = bits << 1 | (cell > cells[i - 1])
    return bits if bits.bit_count() >= ENOUGH else 0


def print_of(source):
    """(number of pages, fingerprint of page 1, of page 2) of a PDF, given as a path or as bytes."""
    document = pdfium.PdfDocument(source)
    pages = len(document)
    prints = [page_print(document[i]) for i in range(min(pages, 2))]
    return (pages, *prints, *[0] * (2 - len(prints)))


def distance(a, b):
    """How many cells differ, or None when one of the pages says nothing."""
    return (a ^ b).bit_count() if a and b else None


class Known:
    """The documents of the library: finds the one that looks like a new document."""

    def __init__(self, lines):
        self.papers = []
        for line in lines:
            name, pages, first, second = line.rstrip('\n').split('\t')
            self.papers.append((name, int(pages), int(first or '0', 16), int(second or '0', 16)))

    def add(self, name, paper):
        self.papers.append((name, *paper))

    def find(self, paper):
        """(name, its pages, True when it is surely the same paper), or None."""
        pages, first, second = paper
        best = None
        for name, n, a, b in self.papers:
            d = distance(first, a)
            if d is None or d > CLOSE:
                continue
            e = distance(second, b)
            same = d <= SAME and n == pages and (pages == 1 or e is None or e <= CLOSE)
            if best is None or (not same, d) < best[0]:
                best = (not same, d), name, n
        return best and (best[1], best[2], not best[0][0])


def _work(job):
    name, path, sha = job
    try:
        source = os.path.join(ROOT, path)
        if not os.path.exists(source):
            source = subprocess.run(['git', '-C', ROOT, 'cat-file', 'blob', sha], capture_output=True, check=True).stdout
        pages, first, second = print_of(source)
    except Exception as error:
        print('cannot read', name, error, file=sys.stderr)
        pages, first, second = 0, 0, 0
    return '\t'.join([name, str(pages), f'{first:x}' if first else '', f'{second:x}' if second else ''])


def main():
    sys.path.insert(0, os.path.join(ROOT, 'tools/catalog'))
    from update import name_of
    tree = subprocess.run(['git', '-C', ROOT, '-c', 'core.quotepath=off', 'ls-tree', '-r', 'HEAD', 'files/'], capture_output=True, text=True, check=True).stdout
    papers, seen = {}, set()
    for line in tree.splitlines():
        info, path = line.split('\t')
        sha = info.split()[2]
        # The copies of a document for the other streams have the same content.
        if path.endswith('.pdf') and sha not in seen:
            seen.add(sha)
            papers[name_of(path)] = (path, sha)
    known = {}
    if os.path.exists(PRINTS):
        with open(PRINTS, encoding='utf-8') as f:
            known = {l.split('\t')[0]: l.rstrip('\n') for l in f}
    new = [(n, *p) for n, p in papers.items() if n not in known]
    print(len(papers), 'documents,', len(new), 'without a fingerprint')
    lines = {n: l for n, l in known.items() if n in papers}

    def save():
        with open(PRINTS, 'w', encoding='utf-8') as f:
            f.writelines(lines[n] + '\n' for n in papers if n in lines)
    with multiprocessing.Pool() as pool:
        for i, line in enumerate(pool.imap_unordered(_work, new, chunksize=8), 1):
            lines[line.split('\t')[0]] = line
            if i % 2000 == 0:
                print(i, flush=True)
                save()
    save()


if __name__ == '__main__':
    main()
