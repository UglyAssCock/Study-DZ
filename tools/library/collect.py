"""Downloads the documents behind links: a PDF, a zip, a web page that shows or lists documents, a public
file or folder of Google Drive.

    python3 tools/library/collect.py FOLDER LINK...  [--most 200] [--pages 200] [--deep 3]

FOLDER gets the documents (0001.pdf, 0002.pdf...) and found.tsv, with a line for each: number, title of the
page, line of the list, text of the link, titles of the pages before it, page, address. log.txt says what could
not be read and why.
The same command run again goes on where it stopped.

It asks for one thing at a time, once a second, and leaves out what a site closes to programs (robots.txt)."""
import argparse
import hashlib
import io
import os
import re
import sys
import time
import urllib.parse
import urllib.robotparser
import zipfile

import requests
from bs4 import BeautifulSoup

AGENT = 'Mozilla/5.0 (compatible; document-collector/1.0)'
BIGGEST = 95 * 1024 * 1024  # GitHub refuses files of 100 MB
_STUDY = re.compile(r'اختبار|إختبار|فرض|فروض|امتحان|موضوع|مواضيع|تصحيح|حلول|نموذج|نماذج|درس|دروس|ملخص|كتاب|كتب|مذكر|تمارين|سلسل|بكالوريا|باك|شهادة|حوليات|مادة|الفصل'
                    r'|exam|test|devoir|sujet|composition|corrig|solution|cours|lesson|resum|summar|livre|book|exerci|\bbac|\bbem|annale', re.I)
_NEVER = re.compile(r'/(?:login|register|contact|about|privacy|submit|cart|account|profile|wp-admin|wp-json|feed|author|tag|comment|share)\b|[?&](?:replytocom|share|s|q|sort|filter)=|'
                    r'(?://|\.)(?:facebook|twitter|x|instagram|youtube|t|telegram|pinterest|whatsapp|linkedin)\.(?:com|me)/|\.(?:jpe?g|png|gif|webp|svg|css|js|mp[34]|apk|xml)(?:$|\?)', re.I)
_NEXT = re.compile(r'^(?:\d{1,3}|التالي.*|التالية.*|الصفحة التالية|next.*|suivant.*|»|›|→)$', re.I)
# Texts of links that do not say which document it is.
_PLAIN = re.compile(r'^(?:تحميل|حمل|تنزيل|عرض|معاينة|هنا|اضغط هنا|من هنا|الملف|ملف|pdf|download|t[eé]l[eé]charger|voir|view|open|الموضوع|موضوع|الحل|حل|التصحيح|تصحيح|sujet|corrig[eé]|'
                    r'الموضوع والتصحيح|مع|و|\W)*$', re.I)


def drive_id(link):
    """('file' or 'folder', id) of a Google Drive address, or None."""
    if not re.match(r'https?://(?:drive|docs|drive\.usercontent)\.google\.com/', link):
        return None
    m = re.search(r'/folders/([\w-]{10,})', link) or re.search(r'embeddedfolderview\?id=([\w-]{10,})', link)
    if m:
        return 'folder', m[1]
    m = re.search(r'/file/d/([\w-]{10,})', link) or re.search(r'[?&]id=([\w-]{10,})', link)
    return ('file', m[1]) if m else None


def unwrap(link):
    """The document inside the address of a viewer: "viewer.html?file=/a.pdf", "docs.google.com/viewer?url=..."."""
    query = urllib.parse.parse_qs(urllib.parse.urlparse(link).query)
    for key in ('file', 'url', 'src', 'pdf'):
        inner = query.get(key, [''])[0]
        if re.search(r'\.(?:pdf|zip)\b', inner, re.I) or drive_id(inner):
            return urllib.parse.urljoin(link, inner)
    return link


def same(link):
    """One spelling for each address."""
    link, _ = urllib.parse.urldefrag(link.strip())
    p = urllib.parse.urlsplit(link)
    return urllib.parse.urlunsplit((p.scheme, p.netloc.lower(), urllib.parse.quote(urllib.parse.unquote(p.path), safe="/:@!$&'()*+,;=~-._"), p.query, ''))


def is_document(link):
    return bool(re.search(r'\.(?:pdf|zip)$', urllib.parse.urlsplit(link).path, re.I)) or (drive_id(link) or ('',))[0] == 'file'


def _words(tag):
    return re.sub(r'\s+', ' ', tag.get_text(' ', strip=True))


def _row(tag):
    """The line of the list or table a link stands in, when it is short enough to be a title."""
    for parent in tag.find_parents(['tr', 'li', 'article', 'section', 'div', 'p'], limit=4):
        text = _words(parent)
        if len(text) > 160:
            return ''
        if not _PLAIN.match(text):
            return text
    return ''


def read_page(html, address):
    """(title, documents, pages) of a web page. Documents are (address, line, text), pages (address, text)."""
    soup = BeautifulSoup(html, 'html.parser')
    heading = soup.find('h1')
    title = (_words(heading) if heading else '') or (_words(soup.title) if soup.title else '')
    scripts = html.replace('\\/', '/')
    for tag in soup.find_all(['nav', 'header', 'footer', 'aside', 'script', 'style']):
        # Some themes put the title of the article in a <header>.
        if tag.name != 'header' or not tag.find('h1'):
            tag.decompose()
    documents, pages, seen = [], [], set()
    for tag in soup.find_all(True):
        for name in ('href', 'src', 'data', 'data-url', 'data-src', 'data-href', 'data-pdf', 'data-file'):
            value = tag.get(name)
            if not value or not isinstance(value, str) or value.startswith(('#', 'javascript:', 'mailto:', 'tel:', 'data:')) or tag.name in ('img', 'link', 'meta', 'source'):
                continue
            try:
                link = same(unwrap(urllib.parse.urljoin(address, value.replace('\\/', '/'))))
            except ValueError:
                continue
            if link in seen or not link.startswith('http') or link == same(address):
                continue
            seen.add(link)
            text = _words(tag) or (tag.get('title') or '')
            if is_document(link):
                documents.append((link, _row(tag), text))
            elif drive_id(link):
                pages.append((link, text or _row(tag)))
            elif not _NEVER.search(urllib.parse.unquote(link)):
                pages.append((link, text if not _PLAIN.match(text) else f'{text} {_row(tag)}'.strip()))
    # Viewers written in JavaScript keep the address of the document in a script.
    for link in re.findall(r'https?://[^\s"\'<>\\`]+?\.pdf\b', scripts, re.I) + [urllib.parse.urljoin(address, l) for l in re.findall(r'["\'](/[^\s"\'<>\\`]+?\.pdf)\b', scripts, re.I)]:
        link = same(unwrap(link))
        if link not in seen:
            seen.add(link)
            documents.append((link, '', ''))
    return title, documents, pages


def read_folder(html):
    """(title, entries) of the plain list Google gives for a public folder. Entries are (address, name)."""
    soup = BeautifulSoup(html, 'html.parser')
    entries = []
    for entry in soup.select('.flip-entry'):
        link, name = entry.find('a', href=True), entry.select_one('.flip-entry-title')
        if link and name:
            entries.append((link['href'], _words(name)))
    return _words(soup.title) if soup.title else '', entries


class Refused(Exception):
    pass


class Web:
    """Reads addresses one after the other, with a pause between two requests to the same site."""

    def __init__(self, pause=1.0):
        self.session, self.pause, self.last, self.robots = requests.Session(), pause, {}, {}
        self.session.headers['User-Agent'] = AGENT

    def _get(self, link):
        host = urllib.parse.urlsplit(link).netloc
        for attempt in range(4):
            time.sleep(max(0, self.last.get(host, 0) + self.pause - time.time()))
            try:
                answer = self.session.get(link, timeout=60, stream=True)
            except requests.exceptions.ConnectionError as error:
                if isinstance(error, requests.exceptions.ProxyError) and '403' in str(error):
                    raise Refused(f'the network settings of this machine do not allow {host}') from error
                if attempt == 3:
                    raise Refused(f'no connection to {host}') from error
            else:
                if answer.status_code not in (429, 500, 502, 503, 504) or attempt == 3:
                    return answer
                answer.close()
            finally:
                self.last[host] = time.time()
            time.sleep(5 * 3 ** attempt)

    def _allowed(self, link):
        p = urllib.parse.urlsplit(link)
        if p.netloc not in self.robots:
            rules = urllib.robotparser.RobotFileParser()
            answer = self._get(f'{p.scheme}://{p.netloc}/robots.txt')
            rules.parse(answer.text.splitlines() if answer.status_code == 200 else [])
            self.robots[p.netloc] = rules
        return self.robots[p.netloc].can_fetch(AGENT, link)

    def get(self, link):
        """(content, type) of an address. Raises Refused with the reason."""
        if not self._allowed(link):
            raise Refused('the site closes this address to programs (robots.txt)')
        answer = self._get(link)
        if answer.status_code != 200:
            raise Refused(f'the site answers {answer.status_code}')
        content = io.BytesIO()
        for block in answer.iter_content(1 << 16):
            content.write(block)
            if content.tell() > BIGGEST:
                raise Refused('larger than 95 MB, GitHub would refuse it')
        return content.getvalue(), answer.headers.get('Content-Type', '')


class Collection:
    """The folder with the downloaded documents."""

    def __init__(self, folder):
        os.makedirs(folder, exist_ok=True)
        self.folder, self.list, self.log_file = folder, os.path.join(folder, 'found.tsv'), os.path.join(folder, 'log.txt')
        self.done, self.contents, self.count = set(), set(), 0
        if os.path.exists(self.list):
            with open(self.list, encoding='utf-8') as f:
                lines = f.read().splitlines()
            for line in lines:
                number, *_, link = line.split('\t')
                self.count = max(self.count, int(number))
                self.done.add(link)
                with open(os.path.join(folder, number + '.pdf'), 'rb') as f:
                    self.contents.add(hashlib.sha1(f.read()).digest())

    def log(self, message, link):
        with open(self.log_file, 'a', encoding='utf-8') as f:
            f.write(f'{message}\t{urllib.parse.unquote(link)}\n')
        print('  -', message, urllib.parse.unquote(link)[:110])

    def add(self, content, title, line, text, way, page, link):
        """Keeps a PDF, or the PDFs of a zip. The same content is kept once."""
        if content[:4] == b'PK\x03\x04':
            try:
                with zipfile.ZipFile(io.BytesIO(content)) as z:
                    inside = [i for i in z.infolist() if i.filename.lower().endswith('.pdf') and i.file_size <= BIGGEST]
                    for i in inside:
                        self.add(z.read(i), title, line or text, i.filename.rsplit('/', 1)[-1], way, page, f'{link}#{i.filename}')
                    if not inside:
                        self.log('a zip without PDF', link)
            except (zipfile.BadZipFile, RuntimeError):
                self.log('a damaged or locked zip', link)
            return
        start = content[:1024].find(b'%PDF')
        if start < 0:
            self.log('not a PDF', link)
            return
        digest = hashlib.sha1(content).digest()
        self.done.add(link)
        if digest in self.contents:
            return
        self.contents.add(digest)
        self.count += 1
        number = f'{self.count:04d}'
        with open(os.path.join(self.folder, number + '.pdf'), 'wb') as f:
            f.write(content)
        fields = [re.sub(r'\s+', ' ', s).strip() for s in (number, title, line, text, way, urllib.parse.unquote(page), link)]
        with open(self.list, 'a', encoding='utf-8') as f:
            f.write('\t'.join(fields) + '\n')
        print(number, (line or text or title)[:100])


def collect(links, folder, most, most_pages, deep, web=None):
    web, found = web or Web(), Collection(folder)
    start = found.count
    queue, seen, read = [(same(unwrap(l)), '', 0, '') for l in links], set(), 0
    hosts = {urllib.parse.urlsplit(l).netloc.removeprefix('www.') for l, *_ in queue}

    def document(link, title, line, text, way, page):
        if link in found.done:
            return
        drive = drive_id(link)
        address = f'https://drive.usercontent.google.com/download?id={drive[1]}&export=download&confirm=t' if drive else link
        try:
            content, _ = web.get(address)
        except (Refused, requests.RequestException) as error:
            found.log(str(error) or type(error).__name__, link)
            return
        found.add(content, title, line, text, way, page, link)

    while queue and found.count - start < most and read < most_pages:
        link, text, depth, way = queue.pop(0)
        if link in seen:
            continue
        seen.add(link)
        drive = drive_id(link)
        if is_document(link):
            document(link, '', '', text or urllib.parse.unquote(link.rsplit('/', 1)[-1]), way, link)
            continue
        address = f'https://drive.google.com/embeddedfolderview?id={drive[1]}#list' if drive else link
        try:
            content, kind = web.get(address)
        except (Refused, requests.RequestException) as error:
            found.log(str(error) or type(error).__name__, link)
            continue
        if content[:4] in (b'%PDF', b'PK\x03\x04'):
            found.add(content, '', '', text, way, link, link)
            continue
        if 'html' not in kind.lower() and b'<html' not in content[:2000].lower():
            found.log(f'neither a page nor a PDF ({kind})', link)
            continue
        read += 1
        html = content.decode('utf-8', 'replace')
        if drive:
            title, entries = read_folder(html)
            title = f'{text} {title}'.strip()
            for entry, name in entries:
                entry = same(entry)
                if (drive_id(entry) or ('',))[0] == 'file':
                    if name.lower().endswith(('.pdf', '.zip')) and found.count - start < most:
                        document(entry, title, '', name, way, link)
                elif drive_id(entry):
                    queue.append((entry, f'{title} {name}', depth, way))
            if not entries:
                found.log('an empty or private folder', link)
            continue
        title, documents, pages = read_page(html, link)
        print(f'[{depth}] {title[:90]}: {len(documents)} documents, {len(pages)} links')
        for address, line, words in documents:
            if found.count - start < most:
                document(address, title, line, words, way, link)
        before = f'{way} > {title}' if way else title
        # A page with its own document is the end of the road: its other links lead to other subjects.
        for address, words in pages:
            path = urllib.parse.unquote(address)
            inside = urllib.parse.urlsplit(address).netloc.removeprefix('www.') in hosts
            if drive_id(address):
                queue.append((address, words, depth + 1, before))
            elif inside and _NEXT.match(words) and re.search(r'page|paged', path):
                queue.append((address, text, depth, way))
            elif inside and depth < deep and not documents and (_STUDY.search(words) or path.startswith(urllib.parse.unquote(link).rstrip('/') + '/')):
                queue.append((address, words, depth + 1, before))
    left = [l for l, *_ in queue if l not in seen]
    print(f'{found.count - start} new documents, {read} pages read' + (f', {len(left)} links left (run it again, or with larger --most and --pages)' if left else ''))
    return found


if __name__ == '__main__':
    options = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    options.add_argument('folder')
    options.add_argument('links', nargs='+')
    options.add_argument('--most', type=int, default=200, help='documents to download in this run')
    options.add_argument('--pages', type=int, default=200, help='web pages to read in this run')
    options.add_argument('--deep', type=int, default=3, help='how many clicks away from the first page')
    given = options.parse_args()
    if not all(l.startswith('http') for l in given.links):
        sys.exit('Links start with http.')
    collect(given.links, given.folder, given.most, given.pages, given.deep)
