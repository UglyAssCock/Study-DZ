"""Turns what was read in a document into its line of files/catalog.txt.

A reading is a dictionary: name (file name without folder and .pdf), scan (True when the text comes from
character recognition), headers (one or two readings of the top of the first page, each a list of text.Seg:
some documents have a text layer with wrong digits, so they are read a second time from the picture),
tops (for each page the lines of its upper part), text (everything that was read)."""
import functools
import os
import re

import identity
from solution import has_solution
from text import arabic, fold, lines
from topics import simple, topics_of
from year import year_of

HERE = os.path.dirname(os.path.abspath(__file__))
_NAME = re.compile(r'(?P<level>\d(?:ap|am|as))_(?P<subject>[a-z]+(?:_lang)?)(?:_(?P<stream>tc_st|tc_l|se|mt|tm|ge|lp|le))?'
                   r'(?:_t(?P<term>\d))?_(?P<kind>exam|test|lesson|resume|book)s?(?:_(?P<rest>.*))?$')
_OFFICIAL = re.compile(r'(?P<exam>bac|bem|5eme)_(?P<year>\d{4})_(?P<subject>[a-z]+(?:_lang)?)(?:_(?P<stream>se|mt|tm|ge|lp|le))?_merged$')
_LEVEL_OF = {'bac': '3as', 'bem': '4am', '5eme': '5ap'}
_LEVEL = re.compile(r'\d(?:ap|am|as)$')
_KINDS = {'exam', 'test', 'lesson', 'resume', 'book'}
_STREAMS = {'tc_st', 'tc_l', 'se', 'mt', 'tm', 'ge', 'lp', 'le'}
_FULL_EXAM = re.compile(r'\b(?:ال)?(?:اختبار|امتحان|اختبارات)\b(?: \w+){0,2}? (?:ال|لل|بال|وال)?(?:فصل|ثلاثي|سنه|سنوي)|\b(?:ال)?(?:فصل|ثلاثي) (?:ال\w+ )?(?:ل|ال)?اختبار'
                        r'|\bcomposition\b|\b(?:first|second|third|1 ?st|2 ?nd|3 ?rd|\w+) term (?:\w+ )?exam|\bexam(?:ination)? (?:of|for) (?:the )?\w+ term|\bexamen du\b')
_SOLVED_TITLE = re.compile(r'محلول|مع الحل|بالحل|حلول|الاجابات|مع التصحيح|corrig')


def parse(name):
    """The parts of a file name: level, subject, stream, term, kind, number and, for official exams, year."""
    m = _OFFICIAL.match(name)
    if m:
        return {'level': _LEVEL_OF[m['exam']], 'subject': m['subject'], 'stream': m['stream'] or '', 'term': '', 'kind': 'official', 'rest': '', 'year': int(m['year'])}
    m = _NAME.match(name.lower())
    if not m:
        return None
    parts = dict({k: v or '' for k, v in m.groupdict().items()}, year=None)
    parts['subject'] = {'tech': 'engineering'}.get(parts['subject'], parts['subject'])
    return parts


def compose(parts):
    words = [parts['level'], parts['subject'], parts['stream'], 't' + parts['term'] if parts['term'] else '', parts['kind'], parts['rest']]
    return '_'.join(w for w in words if w)


@functools.lru_cache(None)
def _list(file):
    out = {}
    with open(os.path.join(HERE, file), encoding='utf-8') as f:
        for line in f:
            name, equals, value = line.strip().partition(' = ')
            if equals and not line.startswith('#'):
                out[name] = value.strip()
    return out


def fixes():
    return _list('fixes.txt')


def titles():
    return _list('titles.txt')


def changes_of(words):
    """What a line of fixes.txt changes: ({part: new value}, mock)."""
    change = {}
    for w in words:
        if _LEVEL.match(w):
            change['level'] = w
        elif re.fullmatch(r't[123]', w):
            change['term'] = w[1]
        elif w in _KINDS:
            change['kind'] = w
        elif w in _STREAMS:
            change['stream'] = w
        elif w not in ('mock', 'solved', 'hide'):
            change['subject'] = w
    return change, 'mock' in words


def apply(parts, change):
    """The corrected parts of one copy. The stream code goes when it means nothing at the new level."""
    new = dict(parts, **change)
    # In the second year only the stream of philosophy has philosophy. Many papers were imported as sciences.
    if new['level'] == '2as' and new['subject'] == 'philo' and new['stream'] not in ('lp', 'le'):
        new['stream'] = 'lp'
    if new['level'] != parts['level'] and 'stream' not in change:
        first = new['level'] == '1as', parts['level'] == '1as'
        if not new['level'].endswith('as') or first[0] != first[1]:
            new['stream'] = ''
    return new


def real_name(name, change):
    """The name a file should have had, or nothing when its name is right."""
    parts = parse(name)
    if parts is None or change is None:
        return ''
    new = compose(apply(parts, change))
    return new if new != compose(parts) else ''


def headings(reading):
    """The folded top third of the first page, once for each time it was read."""
    return [fold(' '.join(s.text for s in sorted(h, key=lambda s: (round(s.y, 2), -s.x1)) if s.y < .3)) for h in reading['headers']]


def _first(values):
    return next((v for v in values if v), None)


def _year(header, term, latest):
    texts = []
    for l in lines([s for s in header if -.02 <= s.y < .32]):
        texts += [s.text for s in l] + [' '.join(s.text for s in l)]
    year = year_of(texts, term)
    return year if year and (year, term or 1) <= latest else None


def describe(reading, latest=(2026, 1)):
    """{flags, year, topic, change, hide}. [latest] is the newest school year and term a paper can have."""
    name = reading['name']
    old = parse(name)
    fix = fixes().get(name, '').split()
    if 'hide' in fix:
        return {'hide': True}
    if old is None:
        return {'flags': '', 'year': None, 'topic': '', 'change': {}}
    change, mock = changes_of(fix)
    heads = headings(reading)
    now = apply(old, change)
    paper = now['kind'] in ('exam', 'test')
    if paper:
        if 'term' not in change:
            term = str(identity.term_of(heads, reading['scan'], int(now['term'] or 0)))
            if now['term'] and term != now['term']:
                change['term'] = term
        if 'kind' not in change:
            kind = _first(identity.kind_of(h) for h in heads)
            if kind == 'test' and now['kind'] == 'exam' or kind == 'exam' and now['kind'] == 'test' and any(_FULL_EXAM.search(h) for h in heads):
                change['kind'] = kind
        now = apply(old, change)
        mock = mock or any(identity.is_mock(h) for h in heads)
        # A trial exam is an exam, whatever the file is called.
        if mock and now['kind'] == 'test':
            change['kind'] = 'exam'
            now = apply(old, change)
    subject, level = now['subject'], now['level']
    if subject == 'civics' and level.endswith('as'):
        subject = 'engineering'
    topic = title = titles().get(name, '')
    if now['kind'] in ('exam', 'test') or now['kind'] == 'official' and not title:
        topics = topics_of(subject, level, simple(reading['text'][:60000]))
        topic = ('، ' if arabic(''.join(topics)) else ', ').join(topics)
    year = None
    if paper:
        year = _first(_year(h, int(now['term'] or 0), latest) for h in reading['headers'])
    flags = 's' if 'solved' in fix or has_solution(reading['tops']) and now['kind'] != 'book' or _SOLVED_TITLE.search(fold(title)) else ''
    flags += 'm' if mock and paper else ''
    if paper:
        flags += _first(identity.streams_of(level, h) for h in heads) or ''
    return {'flags': flags, 'year': year, 'topic': topic, 'change': change}


def catalogue_lines(papers, copies):
    """[papers] = [(name, pages, bytes, description, school)], [copies] = {name: [names of its copies]}."""
    out = []
    for name, pages, size, d, school in papers:
        kb = max(1, round(size / 1024))
        change = d.get('change')

        def real(n):
            return real_name(n, change)
        if d.get('hide'):
            out.append((name, '\t'.join([name, str(pages), str(kb), '', 'x', '', ''])))
            out += [(c, f'{c}\t={name}') for c in copies.get(name, ())]
            continue
        columns = [name, str(pages), str(kb), str(d['year'] or ''), d['flags'], school, d['topic']]
        if real(name):
            columns.append(real(name))
        out.append((name, '\t'.join(columns)))
        for c in copies.get(name, ()):
            out.append((c, f'{c}\t={name}' + (f'\t{real(c)}' if real(c) else '')))
    return out
