"""Tells whether a paper comes with its solution."""
import re

from text import clean, fold

_PAPER = r'(?:ال)?(?:اختبار|اختار|امتحان|فرض|تمرين|تمارين|موضوع|وضعيه|وظيفه|مساله|جزء|نشاط|بكالوريا|شهاده)'
_AR = re.compile(
    r'(?:ال)?(?:اجابه|اجابات|اجوبه|تصحيح|حل|حلول) (?:(?:ال)?(?:مقترح|مقترحه|مفصل|مفصله)\b|\w{0,4}موذجي)'
    r'|\bو?(?:سلم|سلالم) (?:ال)?(?:تنقيط|تصحيح)|\bشبكه (?:ال)?تصحيح|عناصر (?:ال)?اجابه|محاور الموضوع'
    r'|\bمجزاه\b|\b(?:العلامه|النقطه|المجموع) (?:ال)?(?:مجزاه|كامله)'
    r'|\b(?:تصحيح|حل|حلول|اجابه) (?:مقترح |نموذجي )?' + _PAPER + r'\b')
_AR_HEAD = re.compile(r'^(?:\W|\d)*(?:ال)?(?:تصحيح|حل|حلول|اجابه|اجابات|اجوبه|تنقيط)(?:\W|\d)*$')
_LATIN = re.compile(
    r"(?i)\b(?:corrig[ée]s?|corrections?(?: type)?|answer[s']* key|key answers?|the key|model answers?|expected answers|answers? sheet correction|"
    r"correcci[óo]n|soluci[óo]n(?:es)?|l[öo]sung(?:en)?|musterl[öo]sung|soluzioni|correzione|r[ée]ponses? (?:type|attendues?)|bar[èe]me de correction)\b")
_LATIN_NOT = re.compile(r'(?i)auto|collecti|maison de|orthogra|make|necessary|errors?|mistakes?')


def is_solution_line(line):
    line = clean(line)
    if not line or len(line) > 95:
        return False
    f = fold(line)
    if _AR.search(f) or _AR_HEAD.match(f):
        return True
    m = _LATIN.search(line)
    return bool(m) and len(line) <= 60 and not _LATIN_NOT.search(line)


def has_solution(pages):
    """[pages] is a list of pages, each a list of lines. A solution starts on a page of its own, or at
    the top of the first page when the document is the solution itself."""
    for i, page in enumerate(pages):
        for j, line in enumerate(page):
            if i == 0 and j > 12:
                break
            if is_solution_line(line):
                return True
    return False
