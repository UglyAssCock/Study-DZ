"""python3 -m unittest discover -s tools/library"""
import io
import os
import re
import sys
import tempfile
import textwrap
import unittest
import unittest.mock
import zipfile

from PIL import Image, ImageDraw

sys.path[:0] = [os.path.dirname(os.path.abspath(__file__))]
import add  # noqa: E402
import check  # noqa: E402
import collect  # noqa: E402
import identify  # noqa: E402
import prints  # noqa: E402
from text import fold  # noqa: E402


def pdf(seed, pages=1, watermark=False, size=(620, 877)):
    """A PDF with pages of dark bars like lines of text. Another seed gives other pages."""
    images = []
    for page in range(pages):
        image = Image.new('L', (620, 877), 255)
        pen = ImageDraw.Draw(image)
        x = seed * 7919 + page * 104729 + 1
        for line in range(40):
            for word in range(9):
                x = (x * 1103515245 + 12345) % 2 ** 31
                if x >> 16 & 3:
                    pen.rectangle((30 + word * 62, 20 + line * 21, 30 + word * 62 + (x >> 18 & 31) + 18, 32 + line * 21), fill=20)
        if watermark:
            pen.text((200, 420), 'www.example.org', fill=170, font_size=40)
        images.append(image.resize(size))
    out = io.BytesIO()
    images[0].save(out, 'PDF', save_all=True, append_images=images[1:], quality=60 if watermark else 90)
    return out.getvalue()


class FakeWeb:
    """The pages of a website, without a website."""

    def __init__(self, pages):
        self.pages, self.asked = {collect.same(k): v for k, v in pages.items()}, []

    def get(self, link):
        self.asked.append(link)
        if link not in self.pages:
            raise collect.Refused('the site answers 404')
        content = self.pages[link]
        return (content, 'application/pdf') if isinstance(content, bytes) else (content.encode(), 'text/html; charset=utf-8')


class Links(unittest.TestCase):
    def test_viewers_and_drive(self):
        self.assertEqual(collect.unwrap('https://a.dz/viewer.html?file=/up/x.pdf'), 'https://a.dz/up/x.pdf')
        self.assertEqual(collect.unwrap('https://docs.google.com/viewer?url=https://a.dz/x.pdf&embedded=true'), 'https://a.dz/x.pdf')
        self.assertEqual(collect.drive_id('https://drive.google.com/file/d/1AbCdEfGhIjKlMn/view?usp=sharing'), ('file', '1AbCdEfGhIjKlMn'))
        self.assertEqual(collect.drive_id('https://drive.google.com/open?id=1AbCdEfGhIjKlMn'), ('file', '1AbCdEfGhIjKlMn'))
        self.assertEqual(collect.drive_id('https://drive.google.com/drive/u/0/folders/1AbCdEfGhIjKlMn?usp=sharing'), ('folder', '1AbCdEfGhIjKlMn'))
        self.assertIsNone(collect.drive_id('https://example.org/file/d/1AbCdEfGhIjKlMn'))
        self.assertEqual(collect.same('https://A.dz/فرض 1.pdf#top'), collect.same('https://a.dz/%D9%81%D8%B1%D8%B6%201.pdf'))

    def test_page(self):
        title, documents, pages = collect.read_page('''<html><head><title>x</title></head><body><nav><a href="/other/">اختبارات أخرى</a></nav>
            <h1>اختبارات الرياضيات 3 ثانوي</h1><table><tr><td>اختبار الفصل الأول ثانوية النور 2024</td><td><a href="/a.pdf">الموضوع</a></td><td><a href="/b.pdf">الحل</a></td></tr></table>
            <ul><li><a href="/exam-2/">اختبار الفصل الأول رقم 2</a></li></ul><a href="https://www.facebook.com/x">صفحتنا</a>
            <script>var f = "https:\\/\\/a.dz\\/up\\/c.pdf";</script></body></html>''', 'https://a.dz/list/')
        self.assertEqual(title, 'اختبارات الرياضيات 3 ثانوي')
        self.assertEqual(documents, [('https://a.dz/a.pdf', 'اختبار الفصل الأول ثانوية النور 2024 الموضوع الحل', 'الموضوع'),
                                     ('https://a.dz/b.pdf', 'اختبار الفصل الأول ثانوية النور 2024 الموضوع الحل', 'الحل'), ('https://a.dz/up/c.pdf', '', '')])
        self.assertEqual(pages, [('https://a.dz/exam-2/', 'اختبار الفصل الأول رقم 2')])

    def test_drive_folder(self):
        title, entries = collect.read_folder('''<title>3AS Math</title><div class="flip-entry" id="entry-1"><a href="https://drive.google.com/file/d/1AbCdEfGhIjKlMn/view?usp=drive_web">
            <div class="flip-entry-title">اختبار 1.pdf</div></a></div><div class="flip-entry"><a href="https://drive.google.com/drive/folders/1ZzCdEfGhIjKlMn"><div class="flip-entry-title">الفصل الثاني</div></a></div>''')
        self.assertEqual((title, [n for _, n in entries]), ('3AS Math', ['اختبار 1.pdf', 'الفصل الثاني']))

    def test_collects_once_and_goes_on(self):
        packed = io.BytesIO()
        with zipfile.ZipFile(packed, 'w') as z:
            z.writestr('الفصل 2/فرض 9.pdf', pdf(5))
            z.writestr('../../evil.pdf', pdf(6))
            z.writestr('readme.txt', 'x')
        web = FakeWeb({
            'https://a.dz/': '<h1>السنة 3 ثانوي</h1><a href="/math/">اختبارات الرياضيات</a><a href="/privacy/">سياسة</a><a href="https://b.dz/x/">اختبارات أخرى</a>',
            'https://a.dz/math/': '<h1>اختبارات الرياضيات</h1><a href="/e1/">اختبار 1</a><a href="/e2/">اختبار 2</a><a href="/page/2/">2</a>',
            'https://a.dz/page/2/': '<h1>اختبارات الرياضيات</h1><a href="/e3/">اختبار 3</a><a href="/all.zip">كل الفروض</a>',
            'https://a.dz/e1/': '<h1>اختبار 1</h1><a href="/1.pdf">تحميل</a>', 'https://a.dz/e2/': '<h1>اختبار 2</h1><a href="/2.pdf">تحميل</a>',
            'https://a.dz/e3/': '<h1>اختبار 3</h1><a href="/same.pdf">تحميل</a>',
            'https://a.dz/1.pdf': pdf(1), 'https://a.dz/2.pdf': pdf(2), 'https://a.dz/same.pdf': pdf(1), 'https://a.dz/all.zip': packed.getvalue()})
        with tempfile.TemporaryDirectory() as folder:
            collect.collect(['https://a.dz/'], folder, 1, 50, 2, web)
            self.assertEqual(sorted(os.listdir(folder)), ['0001.pdf', 'found.tsv'])
            collect.collect(['https://a.dz/'], folder, 50, 50, 2, web)
            with open(os.path.join(folder, 'found.tsv'), encoding='utf-8') as f:
                rows = [l.rstrip('\n').split('\t') for l in f]
            self.assertEqual(sorted(os.listdir(folder)), ['0001.pdf', '0002.pdf', '0003.pdf', '0004.pdf', 'found.tsv'])
            self.assertEqual(rows[0][1], 'اختبار 1')
            self.assertEqual(rows[0][4], 'السنة 3 ثانوي > اختبارات الرياضيات')
        self.assertEqual(web.asked.count('https://a.dz/1.pdf'), 1)
        self.assertFalse([a for a in web.asked if 'b.dz' in a or 'privacy' in a])


class Connections(unittest.TestCase):
    @unittest.mock.patch('collect.time.sleep')
    def test_short_failures_are_not_closed_hosts(self, _):
        errors = collect.requests.exceptions

        def web(*answers):
            w = collect.Web(pause=0)
            left = list(answers)

            def get(link, **_):
                answer = left.pop(0)
                if isinstance(answer, Exception):
                    raise answer
                return answer
            w.session.get = get
            return w, left
        good = collect.requests.Response()
        good.status_code = 200
        w, _ = web(errors.ConnectionError('reset'), errors.ProxyError('503'), good)
        self.assertIs(w._get('https://a.dz/1.pdf'), good)
        w, left = web(errors.ProxyError('Tunnel connection failed: 403 Forbidden'), good)
        with self.assertRaisesRegex(collect.Refused, 'do not allow a.dz'):
            w._get('https://a.dz/1.pdf')
        self.assertEqual(left, [good])
        w, left = web(*[errors.ConnectionError('reset')] * 5)
        with self.assertRaisesRegex(collect.Refused, 'no connection'):
            w._get('https://a.dz/1.pdf')
        self.assertEqual(len(left), 1)


class What(unittest.TestCase):
    def test_levels(self):
        for text, level in {'السنة الثالثة ثانوي': '3as', '4متوسط': '4am', 'Niveau 2A M': '2am', 'level: MS3': '3am', '2 ع ت': '2as', 'fourth year middle school': '4am',
                            'المستوى: ثانية تسيير واقتصاد': '2as', 'السنة الخامسة ابتدائي': '5ap', 'شهادة التعليم المتوسط 2019': '4am', '3as.example.com': '3as', 'ج م ع ت': '1as'}.items():
            self.assertEqual(identify.levels_of(fold(text)), {level}, text)
        self.assertEqual(identify.levels_of(fold('الفصل الثاني 2024 السنة الدراسية')), set())

    def test_subjects(self):
        for text, subject in {'فروض الرياضيات': 'math', 'اختبار العلوم الطبيعية شعبة رياضيات': 'science', 'اختبار في العلوم الفيزيائية علوم تجريبية': 'physics',
                              'اللغة العربية شعبة آداب و فلسفة': 'arabic', 'التسيير المحاسبي و المالي': 'accounting', 'الفلسفة شعب تقني رياضي وتسيير واقتصاد': 'philo',
                              'هندسة مدنية 3 ثانوي': 'engineering', 'composition de français': 'french', 'العلوم الإسلامية': 'islamic'}.items():
            self.assertEqual(identify.subjects_of_title(fold(text)), {subject}, text)

    def test_documents(self):
        def name(title, way='', heads=()):
            result, _, doubts = check.identify_document([title], way, 'https://a.dz/x.pdf', [fold(h) for h in heads], False)
            return result, doubts
        self.assertEqual(name('فرض الفصل الأول رقم 139', 'السنة الثالثة ثانوي > فروض الرياضيات 3 ثانوي شعب أدبية الفصل الأول'), ('3as_math_lp+le_t1_test', []))
        self.assertEqual(name('اختبار الفصل الثاني في مادة اللغة العربية 3 ثانوي', '', ['الشعبة: تسيير و اقتصاد اختبار الفصل الثاني في مادة اللغة العربية']), ('3as_arabic_se+mt+tm+ge_t2_exam', []))
        self.assertEqual(name('ملخص درس المناعة علوم طبيعية 4 متوسط'), ('4am_science_t1_resume', []))
        self.assertEqual(name('كتاب التربية المدنية سنة 1 متوسط')[0], '1am_civics_book')
        self.assertEqual(name('موضوع مقترح لبكالوريا 2022 في الرياضيات شعبة تسيير واقتصاد'), ('3as_math_ge_t3_exam', []))
        # The paper is right when the website is wrong, but a person has a look at it.
        result, doubts = name('فرض الفصل الأول رياضيات 2 متوسط', '', ['السنة الثالثة متوسط الفرض الأول في مادة الرياضيات الفصل الأول'])
        self.assertEqual((result, doubts), ('3am_math_t1_test', ['level: the site says 2am, the paper 3am']))
        self.assertIn('level unknown', name('اختبار في الرياضيات الفصل الأول')[1])
        self.assertIn('for teachers?', name('مذكرات الرياضيات 2 متوسط')[1])

    def test_streams(self):
        self.assertEqual(identify.streams_for('3as', 'physics', 'T'), (['mt', 'tm'], False))
        self.assertEqual(identify.streams_for('3as', 'math', ''), (['se'], True))
        self.assertEqual(identify.streams_for('1as', 'arabic', 'B'), (['tc_st', 'tc_l'], False))
        self.assertEqual(identify.streams_for('2as', 'law', ''), (['ge'], False))
        self.assertEqual(identify.streams_for('4am', 'math', 'S'), ([], False))
        self.assertEqual(identify.streams_for('2as', 'philo', ''), (['lp', 'le'], False))
        group = identify.group_of(fold('فروض الفلسفة 3 ثانوي شعب تسيير وتقني الفصل الأول'))
        self.assertEqual(identify.streams_for('3as', 'philo', '', group), (['tm', 'ge'], False))


IMPORTER = os.path.join(add.ROOT, '.github/workflows/auto_import.yml')


@unittest.skipUnless(os.path.exists(IMPORTER), 'the importer is not in this working copy')
class Importer(unittest.TestCase):
    """The importer copies a paper to the streams that share it. The tool has to name the same streams."""

    @classmethod
    def setUpClass(cls):
        with open(IMPORTER, encoding='utf-8') as f:
            text = f.read()
        cls.rules = {'re': re}
        for name in ('get_sibling_streams', 'detect_all_matching_streams'):
            source = re.search(rf'^( +)def {name}\(.*?(?=^\1\S)', text, re.M | re.S)[0]
            exec(textwrap.dedent(source), cls.rules)

    def test_same_streams(self):
        siblings = self.rules['get_sibling_streams']
        for level, streams in (('1as', ['tc_st', 'tc_l']), ('2as', identify._ALL), ('3as', identify._ALL)):
            for subject in identify._SUBJECTS:
                for stream in streams:
                    self.assertEqual(set(siblings(level, subject, stream)), set(identify.shared_with(level, subject, stream)), (level, subject, stream))

    def test_history_of_the_real_exam(self):
        siblings, named = self.rules['get_sibling_streams'], self.rules['detect_all_matching_streams']
        self.assertEqual(siblings('bac', 'hisgeo', 'mt'), ['se', 'mt', 'tm'])
        for stream in ('ge', 'lp', 'le'):
            self.assertEqual(siblings('bac', 'hisgeo', stream), [stream])
        for title, streams in {'بكالوريا 2027 شعبة تسيير واقتصاد': ['ge'], 'بكالوريا 2027 آداب وفلسفة': ['lp'], 'بكالوريا 2027 لغات أجنبية': ['le'],
                               'بكالوريا 2027 علوم تجريبية': ['se', 'mt', 'tm'], 'بكالوريا 2027 الشعب العلمية': ['se', 'mt', 'tm']}.items():
            self.assertEqual(named(title, title, '3as', 'hisgeo', 'bac'), streams, title)
        # An exam of a school is still shared by the four science streams.
        self.assertEqual(named('', 'اختبار تسيير واقتصاد', '3as', 'hisgeo', 'school'), ['se', 'mt', 'tm', 'ge'])


class Prints(unittest.TestCase):
    def test_the_same_paper_from_another_site(self):
        known = prints.Known(['one\t2\t{1:x}\t{2:x}\n'.format(*prints.print_of(pdf(1, 2))), 'two\t1\t{1:x}\t\n'.format(*prints.print_of(pdf(2)))])
        self.assertEqual(known.find(prints.print_of(pdf(1, 2, watermark=True, size=(500, 707)))), ('one', 2, True))
        self.assertEqual(known.find(prints.print_of(pdf(1, 3))), ('one', 2, False))  # now with a solution?
        self.assertIsNone(known.find(prints.print_of(pdf(3))))

    def test_empty_pages_are_not_alike(self):
        out = io.BytesIO()
        Image.new('L', (620, 877), 255).save(out, 'PDF')
        self.assertEqual(prints.print_of(out.getvalue()), (1, 0, 0))
        self.assertIsNone(prints.Known(['empty\t1\t\t']).find((1, 0, 0)))


class Adding(unittest.TestCase):
    def test_names(self):
        self.assertEqual(add.names_for('3as_arabic_se+mt_t2_exam', 'ab12cd34'), ['3as_arabic_mt_t2_exam_ab12cd34', '3as_arabic_se_t2_exam_ab12cd34'])
        self.assertEqual(add.names_for('1as_math_tc_st+tc_l_t1_test', 'ab12cd34'), ['1as_math_tc_l_t1_test_ab12cd34', '1as_math_tc_st_t1_test_ab12cd34'])
        self.assertEqual(add.names_for('bac_2027_math_se_merged', 'x'), ['bac_2027_math_se_merged'])
        for wrong in ('???_math_t1_exam', '3as_math_t1_exam', '2am_math', '../2am_math_t1_exam'):
            with self.assertRaises(ValueError, msg=wrong):
                add.names_for(wrong, 'ab12cd34')

    def test_plan(self):
        with tempfile.TemporaryDirectory() as folder, tempfile.TemporaryDirectory() as root:
            for i in range(1, 5):
                with open(os.path.join(folder, f'000{i}.pdf'), 'wb') as f:
                    f.write(pdf(i))
            os.makedirs(os.path.join(root, 'files'))
            os.makedirs(os.path.join(root, 'tools/catalog'))
            index = os.path.join(root, 'files/index.txt')
            with open(index, 'w', encoding='utf-8') as f:
                f.write('files/1am/1am_math_t1_exam_1.pdf\nfiles/bem/bem_2026_math_merged.pdf')

            def plan(*rows):
                with open(os.path.join(folder, 'plan.tsv'), 'w', encoding='utf-8') as f:
                    f.write('\t'.join(check.COLUMNS) + '\n')
                    f.writelines('\t'.join(r + ('',) * (len(check.COLUMNS) - len(r))) + '\n' for r in rows)
            plan(('0001', 'add', '2am_math_t1_test'), ('0002', 'look', '2am_math_t1_test'))
            with self.assertRaisesRegex(ValueError, '0002'):
                add.add(folder, root)
            plan(('0001', 'add', '2am_math_t1_test'), ('0002', 'add', '3as_math_se_t1_resume'))
            with self.assertRaisesRegex(ValueError, 'title'):
                add.add(folder, root)
            self.assertEqual(os.listdir(os.path.join(root, 'files')), ['index.txt'])  # nothing half done
            plan(('0001+0003', 'add', '2am_math_t1_test', '', 'solved'), ('0002', 'add', '3as_philo_se+mt_t1_resume', 'العقل والتجربة'), ('0004', 'skip', ''))
            self.assertEqual(add.add(folder, root)[1], 3)
            with open(index, encoding='utf-8') as f:
                paths = f.read().split('\n')
            self.assertEqual(paths, sorted(paths))
            self.assertEqual(len(paths), 5)
            first = next(p for p in paths if '2am' in p)
            self.assertEqual(prints.print_of(os.path.join(root, first))[0], 2)
            with open(os.path.join(root, 'tools/catalog/fixes.txt'), encoding='utf-8') as f:
                self.assertEqual(f.read(), f'{os.path.basename(first)[:-4]} = solved\n')
            with open(os.path.join(root, 'tools/catalog/titles.txt'), encoding='utf-8') as f:
                self.assertRegex(f.read(), r'^3as_philo_mt_t1_resume_\w{8} = العقل والتجربة\n$')


if __name__ == '__main__':
    unittest.main()
