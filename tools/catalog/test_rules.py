"""python3 -m unittest discover -s tools/catalog"""
import unittest

import identity
from describe import apply, catalogue_lines, changes_of, compose, describe, parse, real_name
from school import Schools, arabic_name, known_school, latin_name
from solution import has_solution
from text import Seg, fold
from topics import simple, topics_of
from year import year_of


def seg(text, y, x0=.1, x1=.9):
    return Seg(x0, x1, y, .012, text)


class Rules(unittest.TestCase):
    def test_names(self):
        p = parse('3as_math_se_t1_exam_186')
        self.assertEqual((p['level'], p['subject'], p['stream'], p['term'], p['kind'], p['rest']), ('3as', 'math', 'se', '1', 'exam', '186'))
        self.assertEqual(compose(p), '3as_math_se_t1_exam_186')
        self.assertEqual(parse('bac_2024_third_lang_le_merged')['year'], 2024)
        # A paper that is really for the second year keeps its stream, one for the first year cannot.
        self.assertEqual(compose(apply(p, changes_of(['2as', 't2'])[0])), '2as_math_se_t2_exam_186')
        self.assertEqual(compose(apply(p, changes_of(['1as'])[0])), '1as_math_t1_exam_186')
        self.assertEqual(changes_of(['solved']), ({}, False))

    def test_years(self):
        self.assertEqual(year_of(['السنة الدراسية: 2023/2024']), 2023)
        self.assertEqual(year_of(['الموسم الدراسي 2019 - 2018']), 2018)
        self.assertEqual(year_of(['مارس 2022'], 2), 2021)
        self.assertEqual(year_of(['ديسمبر 2022'], 1), 2022)
        self.assertIsNone(year_of(['سنة 1954 و 1962']))
        self.assertIsNone(year_of(['2019/2020', '2021/2022']))

    def test_schools(self):
        self.assertEqual(arabic_name('ثانوية: مصطفى بن بولعيد - مسعد'), ('ثانوية', ['مصطفى', 'بن', 'بولعيد', '-', 'مسعد']))
        self.assertEqual(arabic_name('متوسطة علي غزالي الرغاية السنة الدراسية 2020'), ('متوسطة', ['علي', 'غزالي', 'الرغاية']))
        self.assertIsNone(arabic_name('السنة الثانية ثانوي'))
        self.assertIsNone(arabic_name('حدد المواد الابتدائية و النهائية لهذا التحول الكيميائي'))
        self.assertIsNone(arabic_name('اشترت مؤسسة الأمل بضاعة'))
        self.assertEqual(latin_name('C.E.M : Bellarbi Djeloul – Rahouia')[0], 'CEM')
        self.assertEqual(latin_name('Meddah Brothers Middle School')[1], ['Meddah', 'Brothers'])
        self.assertIsNone(latin_name("il fréquente l'école française et obtient un certificat"))
        self.assertEqual(known_school(fold('مدرسة الرجاء والتفوق الخاصة - بوزريعة')), 'مدرسة الرجاء والتفوق الخاصة')
        found = [('ثانوية', ['هواري', 'بومدين'], False, 100)] * 3
        self.assertEqual(Schools(found).label(('ثانوية', ['هواري', 'بوبدين'], True, 80), '3as'), 'ثانوية هواري بومدين')

    def test_identity(self):
        self.assertEqual(identity.terms_of(fold('اختبار الفصل الثاني في مادة العلوم')), {2})
        self.assertEqual(identity.kind_of(fold('الفرض الأول للثلاثي الأول')), 'test')
        self.assertTrue(identity.is_mock(fold('امتحان البكالوريا التجريبي دورة ماي 2022')))
        self.assertFalse(identity.is_mock(fold('اختبار الفصل الأول شعبة علوم تجريبية')))
        self.assertEqual(identity.streams_of('3as', fold('الشعبة: علوم تجريبية')), 'S')
        self.assertEqual(identity.streams_of('1as', fold('جذع مشترك آداب')), 'B')

    def test_solutions(self):
        self.assertTrue(has_solution([['التمرين الأول'], ['التصحيح النموذجي لاختبار الفصل الأول']]))
        self.assertFalse(has_solution([['حل المعادلة التالية في المجموعة'], ['بالتوفيق']]))

    def test_topics(self):
        self.assertIn('المتتاليات العددية', topics_of('math', '3as', simple('لتكن المتتالية العددية المعرفة بحدها الأول. بين أن المتتالية متزايدة ومتقاربة. المتتالية الهندسية')))
        self.assertEqual(topics_of('math', '3as', ''), [])

    def test_a_whole_document(self):
        reading = {'name': '3as_math_mt_t1_exam_12', 'scan': False, 'text': 'المتتالية العددية المتتالية الهندسية متقاربة',
                   'headers': [[seg('ثانوية هواري بومدين', .05), seg('السنة الدراسية 2022/2023', .07), seg('الشعبة: تقني رياضي', .09), seg('الفرض الثاني للثلاثي الثاني في الرياضيات', .12)]],
                   'tops': [['ثانوية هواري بومدين'], ['الإجابة النموذجية']]}
        d = describe(reading)
        self.assertEqual((d['flags'], d['year'], d['change']), ('sT', 2022, {'term': '2', 'kind': 'test'}))
        lines = dict(catalogue_lines([('3as_math_mt_t1_exam_12', 2, 90_000, d, 'ثانوية هواري بومدين')], {'3as_math_mt_t1_exam_12': ['3as_math_se_t1_exam_12']}))
        self.assertEqual(lines['3as_math_mt_t1_exam_12'].split('\t')[7], '3as_math_mt_t2_test_12')
        self.assertEqual(lines['3as_math_se_t1_exam_12'], '3as_math_se_t1_exam_12\t=3as_math_mt_t1_exam_12\t3as_math_se_t2_test_12')

    def test_real_names(self):
        # Only literature and philosophy has philosophy in the second year.
        self.assertEqual(real_name('2as_philo_se_t1_exam_12', {}), '2as_philo_lp_t1_exam_12')
        self.assertEqual(real_name('2as_philo_se_t1_exam_12', {'kind': 'test'}), '2as_philo_lp_t1_test_12')
        for name in ('2as_philo_le_book_c6a41', '3as_philo_se_t1_exam_12', '2as_math_se_t1_exam_12', 'bac_2020_philo_se_merged', 'files/icon.png'):
            self.assertEqual(real_name(name, {}), '', name)


if __name__ == '__main__':
    unittest.main()
