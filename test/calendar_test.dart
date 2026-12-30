import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:study_dz/core/dates.dart';
import 'package:study_dz/data/curriculum.dart';
import 'package:study_dz/data/plan.dart';
import 'package:study_dz/data/reminders.dart';
import 'package:study_dz/data/school_calendar.dart';

import 'support.dart';

void main() {
  final cal = SchoolCalendar()..use(File('assets/calendar.json').readAsStringSync());
  final today = DateTime(2026, 12, 29);

  group('Calendar', () {
    test('the file is complete: known kinds, three languages, dates in order', () {
      final raw = jsonDecode(File('assets/calendar.json').readAsStringSync()) as Map;
      expect(cal.events.length, (raw['events'] as List).length);
      for (final e in cal.events) {
        expect(const {'term_exam', 'bac', 'bem', 'mock', 'holiday', 'start', 'info'}, contains(e.kind), reason: e.id);
        expect([e.title.ar, e.title.fr, e.title.en].every((t) => t.isNotEmpty && t != 'null'), isTrue, reason: e.id);
        expect(e.end.isBefore(e.start), isFalse, reason: e.id);
        for (final l in e.levels) {
          expect(levels.map((x) => x.code), contains(l));
        }
      }
      for (final l in levels) {
        for (var t = 1; t <= 3; t++) {
          expect(cal.events.where((e) => e.kind == 'term_exam' && e.term == t && e.concerns(l.code)).length, 1, reason: '${l.code} term $t');
        }
      }
    });

    test('only 3AS and 4AM have a national exam, and unannounced dates are marked', () {
      expect(cal.nationalExam('2AS', today), isNull);
      final bac = cal.nationalExam('3AS', today)!, bem = cal.nationalExam('4AM', today)!;
      expect((dayKey(bac.start), bac.confirmed), ('2027-06-13', false));
      expect((dayKey(bem.start), bem.confirmed), ('2027-06-07', false));
      expect(daysBetween(today, bac.start), 166);
    });

    test('the countdown goes on by itself in the next years', () {
      expect(dayKey(cal.nationalExam('3AS', DateTime(2027, 6, 17))!.start), '2027-06-13'); // still going on
      expect(cal.nationalExam('3AS', DateTime(2027, 6, 18)), isNull); // over, and next year is far away
      final next = cal.nationalExam('3AS', DateTime(2027, 9, 21))!;
      expect((next.start.year, next.start.month, next.start.weekday, next.confirmed), (2028, 6, DateTime.sunday, false));
      expect(next.start.day, inInclusiveRange(8, 14));
    });

    test('knows the term being studied', () {
      expect(cal.termOf('3AS', DateTime(2026, 10, 1)), 1);
      expect(cal.termOf('3AS', DateTime(2026, 12, 10)), 1);
      expect(cal.termOf('3AS', DateTime(2026, 12, 11)), 2);
      expect(cal.termOf('3AS', DateTime(2027, 4, 5)), 3);
      expect(cal.termOf('1AM', DateTime(2027, 9, 25)), 1);
    });

    test('knows the term whose marks are coming back', () {
      final days = {
        DateTime(2026, 10, 1): 1,
        DateTime(2026, 12, 6): 1,
        DateTime(2026, 12, 30): 1, // winter holiday
        DateTime(2027, 1, 6): 2,
        DateTime(2027, 3, 1): 2,
        DateTime(2027, 3, 25): 2, // spring holiday
        DateTime(2027, 4, 5): 3,
        DateTime(2027, 6, 1): 3,
        DateTime(2027, 6, 30): 3,
        DateTime(2027, 9, 25): 1,
      };
      for (final level in ['5AP', '4AM', '3AS']) {
        for (final MapEntry(key: day, value: term) in days.entries) {
          expect(cal.marksTermOf(level, day), term, reason: '$level $day');
        }
      }
    });

    test('a broken or older file is refused and the current one stays', () {
      final c = SchoolCalendar()..use(File('assets/calendar.json').readAsStringSync());
      final n = c.events.length;
      for (final bad in ['', '[]', '{"version":1,"events":[]}', '{"version":2}', '<html>']) {
        expect(c.use(bad), isFalse, reason: bad);
      }
      expect(c.events.length, n);
    });
  });

  group('Dates', () {
    test('days are counted on the calendar', () {
      expect(daysBetween(DateTime(2026, 12, 29, 23, 59), DateTime(2026, 12, 30, 0, 1)), 1);
      expect(dayKey(addDays(DateTime(2027, 2, 27), 2)), '2027-03-01');
      expect(dayKey(weekStart(DateTime(2026, 12, 29))), '2026-12-27'); // Tuesday -> Sunday
      expect(dayKey(weekStart(DateTime(2026, 12, 27))), '2026-12-27');
      expect(parseDay('2027-06-13T10:00:00'), DateTime(2027, 6, 13));
      expect(parseDay('soon'), isNull);
    });

    test('numbers and words agree', () {
      expect([for (final n in [1, 2, 3, 10, 11, 100, 103, 166]) countDays(n, 'ar')],
          ['يوم واحد', 'يومين', '3 أيام', '10 أيام', '11 يوماً', '100 يوم', '103 أيام', '166 يوماً']);
      expect([countDays(1, 'fr'), countDays(5, 'fr'), countDays(1, 'en'), countDays(5, 'en')], ['1 jour', '5 jours', '1 day', '5 days']);
      expect([for (final n in [1, 2, 5, 12, 200]) countFiles(n, 'ar')], ['ملف واحد', 'ملفان', '5 ملفات', '12 ملفاً', '200 ملف']);
      expect([for (final n in [1, 2, 4, 12, 100]) streakDays(n, 'ar')],
          ['يوم واحد', 'يومان متتاليان', '4 أيام متتالية', '12 يوماً متتالياً', '100 يوم متتالٍ']);
      expect(withoutNumber('166 يوماً'), 'يوماً');
    });
  });

  group('Reminders', () {
    test('two weeks at the chosen hour, none in the past, then silence', () {
      final a = testApp(now: DateTime(2026, 12, 29, 17, 20), files: false);
      a.reminders.hour = 18;
      final list = a.reminders.upcoming();
      expect(list.length, Reminders.days);
      expect(list.first.at, DateTime(2026, 12, 29, 18));
      expect(list.map((r) => r.id).toSet().length, list.length);
      expect(list.last.title, contains('اشتقنا'));

      a.reminders.hour = 9;
      expect(a.reminders.upcoming().first.at, DateTime(2026, 12, 30, 9));
    });

    test('the streak is defended on the evening that can break it', () {
      final a = testApp(now: DateTime(2026, 12, 29, 17, 20), files: false);
      a.reminders.hour = 18;
      a.streak.add(const Duration(minutes: 20));
      var danger = a.reminders.upcoming().where((r) => r.id == 200).single;
      expect(danger.at, DateTime(2026, 12, 30, 20, 45)); // today is already won
      expect(a.reminders.upcoming().where((r) => r.at.day == 29), isEmpty);

      a.reminders.hour = 20;
      danger = a.reminders.upcoming().where((r) => r.id == 200).single;
      expect(danger.at, DateTime(2026, 12, 30, 22)); // not right after the daily one
    });

    test('the day after a streak was lost, it says that it can be won back', () {
      final now = DateTime(2026, 12, 29, 17, 20), dir = tempDir();
      File('${dir.path}/study_dz_v7_state.json').writeAsStringSync('{"streak":{"freezes":0,"done":["2026-12-26","2026-12-27","2026-12-28"]}}');
      final a = testApp(now: now, files: false, dir: dir);
      String on(int day) => a.reminders.upcoming().where((r) => r.at.day == day && r.id != 200).single.title;
      expect([for (final day in [29, 30, 31]) on(day).contains('استرجاع')], [false, true, false]);
      a.streak.giveFreeze(); // now a missed day is covered
      expect(on(30), isNot(contains('استرجاع')));
    });

    test('says what is planned, and how many days are left on round numbers', () {
      final a = testApp(now: DateTime(2027, 3, 1, 8), files: false, setUp: (a) => a.settings.update((s) => s.level = '3AS'));
      a.planner.choose(PlanChoice(level: '3AS', stream: 'SE', pace: Pace.steady, days: const {1, 2, 3, 4, 5, 6, 7}, weak: const {}, start: DateTime(2027, 2, 1)));
      final texts = {for (final r in a.reminders.upcoming()) dayKey(r.at): '${r.title} ${r.body}'};
      expect(texts['2027-03-01'], contains('يوم واحد')); // term exams start on 2 March
      expect(texts['2027-03-02'], contains('خطة اليوم'));
      expect(texts['2027-03-05'], contains('100 يوم')); // 100 days before the BAC
    });

    test('Android notifications speak the language of the student', () {
      for (final (lang, word) in [('ar', 'وقت'), ('fr', 'réviser'), ('en', 'study')]) {
        final a = testApp(files: false, setUp: (a) => a.settings.update((s) => s.lang = lang));
        expect(a.reminders.upcoming().map((r) => '${r.title} ${r.body}').join(' '), contains(word));
      }
    });
  });
}
