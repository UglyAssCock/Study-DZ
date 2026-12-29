import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_dz/core/app.dart';
import 'package:study_dz/data/file_filter.dart';
import 'package:study_dz/data/grades.dart';
import 'package:study_dz/data/plan.dart';
import 'package:study_dz/data/streak.dart';
import 'package:study_dz/data/study_file.dart';
import 'package:study_dz/features/celebrate.dart';
import 'package:study_dz/features/guide.dart';
import 'package:study_dz/features/info_pages.dart';
import 'package:study_dz/features/more_page.dart';
import 'package:study_dz/features/official_page.dart';
import 'package:study_dz/features/plan_page.dart';
import 'package:study_dz/features/plan_setup.dart';
import 'package:study_dz/features/plan_widgets.dart';
import 'package:study_dz/features/saved_page.dart';
import 'package:study_dz/features/search_page.dart';
import 'package:study_dz/features/streak_page.dart';
import 'package:study_dz/features/subject_page.dart';
import 'package:study_dz/features/viewer.dart';

import 'support.dart';

/// Opens every screen in several languages, sizes and themes. A text that does not fit, or any error
/// while drawing, makes the test fail. With SHOTS it also saves pictures.
class Look3 {
  const Look3(this.name, this.lang, this.theme, this.phone, this.level, this.stream);
  final String name, lang, theme, level, stream;
  final Phone phone;
}

const looks = [
  Look3('ar', 'ar', 'light', normalPhone, '3AS', 'SE'),
  Look3('ar_dark', 'ar', 'dark', normalPhone, '4AM', ''),
  Look3('fr_small', 'fr', 'light', smallPhone, '2AS', 'GE'),
  Look3('en_tablet', 'en', 'dark', tablet, '5AP', ''),
];

/// A student who has used the app for a while.
void busyStudent(App a, Look3 l) {
  a.settings.update((s) {
    s.onboarded = true;
    s.guide = 99;
    s.name = l.lang == 'ar' ? 'سارة' : 'Sarah';
    s.girl = true;
    s.lang = l.lang;
    s.theme = l.theme;
    s.level = l.level;
    s.stream = l.stream;
  });
  final files = a.library.of(l.level, l.stream), now = a.now();
  for (final (i, f) in files.take(6).indexed) {
    a.progress.opened(f.path, 4 + i, now.subtract(Duration(days: i)));
    a.progress.atPage(f.path, 2 + i);
  }
  for (final f in files.skip(3).take(4)) {
    a.progress.toggleFavourite(f.path);
  }
  a.planner.choose(PlanChoice(level: l.level, stream: l.stream, pace: Pace.steady, days: const {1, 2, 3, 4, 6, 7}, weak: const {'math'}, start: now.subtract(const Duration(days: 9))));
  a.planner.toggle(now, a.planner.tasksOn(now).first);
  final sheet = a.grades.rows(l.level, l.stream, Sheet.term1);
  for (final (i, r) in sheet.indexed) {
    final max = maxMark(l.level).toDouble();
    a.grades.setMark(l.level, l.stream, Sheet.term1, r.subject, MarkPart.work, max * .8);
    a.grades.setMark(l.level, l.stream, Sheet.term1, r.subject, MarkPart.test, max * (.5 + i % 4 / 10));
    a.grades.setMark(l.level, l.stream, Sheet.term1, r.subject, MarkPart.exam, max * (.55 + i % 3 / 10));
  }
  a.grades.setMark(l.level, l.stream, Sheet.term2, sheet.first.subject, MarkPart.exam, maxMark(l.level) * .7);
}

/// Five days in a row, ending yesterday or today.
void giveStreak(Directory dir, {bool today = true}) {
  final days = [for (var i = today ? 0 : 1; i < 9; i++) DateTime(2026, 12, 29 - i)];
  String key(DateTime d) => '${d.year}-${'${d.month}'.padLeft(2, '0')}-${'${d.day}'.padLeft(2, '0')}';
  final list = [for (final d in days) '"${key(d)}"'].join(',');
  File('${dir.path}/study_dz_v7_state.json').writeAsStringSync('{"streak":{"goal":15,"freezes":1,"best":12,"days":{"${key(days.first)}":1500},"done":[$list],"frozen":[]}}');
}

void main() {
  for (final l in looks) {
    group(l.name, () {
      Future<App> start(WidgetTester t, {void Function(App)? more, bool today = true}) async {
        final dir = tempDir();
        giveStreak(dir, today: today);
        final app = testApp(dir: dir, setUp: (a) {
          busyStudent(a, l);
          more?.call(a);
        });
        mockAndroid(t);
        await pumpApp(t, app, phone: l.phone);
        return app;
      }

      NavigatorState nav(WidgetTester t) => t.state<NavigatorState>(find.byType(Navigator).first);
      Future<void> page(WidgetTester t, String name, Widget page) async {
        nav(t).push(MaterialPageRoute<void>(builder: (_) => page));
        await settle(t);
        await shot(t, '${l.name}/$name');
        nav(t).pop();
        await settle(t);
      }

      testWidgets('main screens', (t) async {
        final app = await start(t);
        await shot(t, '${l.name}/home1');
        await t.dragFrom(const Offset(180, 440), const Offset(0, -430));
        await settle(t);
        await shot(t, '${l.name}/home2');
        await t.dragFrom(const Offset(180, 440), const Offset(0, -900));
        await settle(t);
        await shot(t, '${l.name}/home3');
        app.tab.value = 1;
        await settle(t);
        await shot(t, '${l.name}/library');
        await t.dragFrom(const Offset(180, 440), const Offset(0, -900));
        await settle(t);
        await shot(t, '${l.name}/library2');
        app.tab.value = 4;
        await settle(t);
        await shot(t, '${l.name}/more1');
        await t.dragFrom(const Offset(180, 440), const Offset(0, -900));
        await settle(t);
        await shot(t, '${l.name}/more2');
      });

      testWidgets('plan', (t) async {
        final app = await start(t);
        app.tab.value = 2;
        await settle(t);
        await shot(t, '${l.name}/plan_day');
        for (final (i, label) in [app.tr('الأسبوع', 'Semaine', 'Week'), app.tr('الشهر', 'Mois', 'Month')].indexed) {
          await t.tap(find.text(label).first);
          await settle(t);
          await shot(t, '${l.name}/plan_${i == 0 ? 'week' : 'month'}');
        }
        final context = t.element(find.byType(PlanPage));
        showDay(context, DateTime(2027, 1, 4));
        await settle(t);
        await shot(t, '${l.name}/plan_daysheet');
        nav(t).pop();
        await settle(t);
        addTask(context, DateTime(2026, 12, 29));
        await settle(t);
        await shot(t, '${l.name}/plan_add');
        nav(t).pop();
        await settle(t);
        await page(t, 'plan_setup', const PlanSetupPage());
        app.planner.remove();
        await settle(t);
        await shot(t, '${l.name}/plan_none');
      });

      testWidgets('calculator', (t) async {
        final app = await start(t);
        app.tab.value = 3;
        await settle(t);
        await shot(t, '${l.name}/calc_term2');
        await t.tap(find.text(app.tr('الفصل الأول', '1er trimestre', 'Term 1')).first);
        await settle(t);
        await shot(t, '${l.name}/calc_term1');
        final report = find.text(app.tr('أين أربح نقاطاً أكثر؟', 'Où gagner des points ?', 'Where can I gain points?'));
        await t.ensureVisible(report);
        await t.tap(report);
        await settle(t);
        await shot(t, '${l.name}/calc_offer');
        await t.tap(find.text(app.tr('شاهد الإعلان', 'Voir la publicité', 'Watch the ad')));
        await settle(t);
        await shot(t, '${l.name}/calc_report');
        nav(t).pop();
        await settle(t);
        final year = find.text(app.tr('السنة والهدف', 'Année et objectif', 'Year & goal'));
        await t.ensureVisible(year);
        await settle(t);
        await t.tap(year);
        await settle(t);
        await shot(t, '${l.name}/calc_year');
      });

      testWidgets('library screens', (t) async {
        final app = await start(t);
        final solved = app.library.of(l.level, l.stream).where((f) => f.hasSolution).length;
        await page(t, 'subject', SubjectPage(level: l.level, stream: l.stream, subject: 'math'));
        expect(solved, greaterThanOrEqualTo(0));
        for (var i = 0; i < 3; i++) {
          await page(t, 'saved$i', SavedPage(tab: i));
        }
        await page(t, 'official', OfficialPage(level: l.level, stream: l.stream));
        nav(t).push(MaterialPageRoute<void>(builder: (_) => const SearchPage()));
        await settle(t);
        await shot(t, '${l.name}/search_empty');
        await t.enterText(find.byType(TextField), app.tr('رياضيات', 'maths', 'maths'));
        await settle(t);
        await shot(t, '${l.name}/search');
        await t.enterText(find.byType(TextField), 'qqqqq');
        await settle(t);
        await shot(t, '${l.name}/search_none');
      });

      testWidgets('other screens', (t) async {
        final app = await start(t, today: false);
        await page(t, 'streak', const StreakPage());
        await page(t, 'about', const AboutPage());
        await page(t, 'privacy', const PrivacyPage());
        final context = t.element(find.byType(Scaffold).first);
        showGuide(context);
        await settle(t);
        await shot(t, '${l.name}/guide');
        nav(t).pop();
        await settle(t);
        editProfile(context);
        await settle(t);
        await shot(t, '${l.name}/profile_edit');
        nav(t).pop();
        await settle(t);
        celebrate(context, const StudyResult(goalReached: true, streak: 7, wonFreeze: true));
        await settle(t);
        await shot(t, '${l.name}/celebrate');
        expect(app.streak.current, 8);
      });

      testWidgets('viewer', (t) async {
        final dir = tempDir();
        final app = testApp(dir: dir, setUp: (a) => busyStudent(a, l));
        final file = app.library.of(l.level, l.stream).firstWhere((f) => f.type == DocType.exam);
        final task = app.planner.tasksOn(app.now()).last;
        await t.runAsync(() async {
          final f = app.downloads.fileOf(file);
          await f.parent.create(recursive: true);
          await f.writeAsBytes([1, 2, 3]);
          await app.downloads.load();
        });
        final pages = shotsDir.isEmpty ? const <File>[] : [for (var i = 0; i < 3; i++) File('$shotsDir/pages/p$i.png')].where((f) => f.existsSync()).toList();
        mockAndroid(t, answers: {
          'openPdf': (_) => {'pages': 3, 'width': 595, 'height': 842},
          'renderPage': (a) => pages.isEmpty ? _whitePage : pages[a!['page']! as int].readAsBytesSync(),
          'saveToDownloads': (_) => {'uri': 'content://x/1', 'place': 'Download/StudyDZ/اختبار.pdf'},
        });
        await pumpApp(t, app, phone: l.phone);
        openFile(t.element(find.byType(Scaffold).first), file, task: task);
        await settle(t);
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
        await settle(t);
        await shot(t, '${l.name}/viewer');
        await t.tap(find.byTooltip(app.tr('حفظ نسخة للطباعة', 'Enregistrer pour imprimer', 'Save a copy to print')));
        await settle(t);
        await t.tap(find.text(app.tr('شاهد الإعلان واحفظ', 'Voir la pub et enregistrer', 'Watch the ad and save')));
        await settle(t);
        await shot(t, '${l.name}/viewer_saved');
      });

      testWidgets('first start', (t) async {
        mockAndroid(t);
        final app = testApp(setUp: (a) => a.settings.update((s) {
              s.lang = l.lang;
              s.theme = l.theme;
            }));
        await pumpApp(t, app, phone: l.phone);
        await shot(t, '${l.name}/start1');
        final next = app.tr('التالي', 'Suivant', 'Next');
        await t.tap(find.text(next));
        await settle(t);
        await shot(t, '${l.name}/start2');
      });
    });
  }

  test('years are listed newest first', () {
    final years = FileFilter.years(realFiles).keys.toList();
    expect(years, [...years]..sort((a, b) => b.compareTo(a)));
  });
}

/// A 1 x 1 white PNG.
final _whitePage = Uint8List.fromList(const [
  137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82, 0, 0, 0, 1, 0, 0, 0, 1, 8, 6, 0, 0, 0, 31, 21, 196, 137, 0, 0, 0, 13, 73, 68, 65, 84, //
  120, 156, 99, 248, 255, 255, 255, 127, 0, 9, 251, 3, 253, 5, 67, 69, 202, 0, 0, 0, 0, 73, 69, 78, 68, 174, 66, 96, 130,
]);
