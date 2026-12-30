import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_dz/core/app.dart';
import 'package:study_dz/core/app_info.dart';
import 'package:study_dz/data/plan.dart';
import 'package:study_dz/data/study_file.dart';
import 'package:study_dz/features/home_shell.dart';
import 'package:study_dz/features/viewer.dart';
import 'package:study_dz/ui/widgets.dart';

import 'support.dart';

void main() {
  const pages = 600;
  late App app;
  late StudyFile file;
  late List<(int page, int width)> drawn;

  /// The home screen with one downloaded document of 600 pages.
  Future<void> open(WidgetTester t, {PlanTask? task, int goal = 5, Object? Function(Map<Object?, Object?>?)? openPdf}) async {
    drawn = [];
    app = testApp(setUp: (a) {
      a.settings.update((s) {
        s
          ..onboarded = true
          ..guide = 99
          ..lang = 'en'
          ..level = '3AS'
          ..stream = 'SE';
      });
      a.streak.setGoal(goal);
      a.planner.choose(PlanChoice(level: '3AS', stream: 'SE', pace: Pace.steady, days: const {1, 2, 3, 4, 5, 6, 7}, weak: const {}, start: DateTime(2026, 12, 1)));
    });
    file = app.library.of('3AS', 'SE').firstWhere((f) => f.type == DocType.exam);
    await t.runAsync(() async {
      final f = app.downloads.fileOf(file);
      await f.parent.create(recursive: true);
      await f.writeAsBytes([1, 2, 3]);
      await app.downloads.load();
    });
    mockAndroid(t, answers: {
      'openPdf': openPdf ?? (_) => {'pages': pages, 'width': 595, 'height': 842},
      'renderPage': (a) {
        drawn.add((a!['page']! as int, a['width']! as int));
        return whitePage;
      },
      'saveToDownloads': (a) => throw PlatformException(code: a!['name'].toString().contains('/') ? 'BAD' : 'DENIED'),
    });
    await pumpApp(t, app);
    openFile(t.element(find.byType(Scaffold).first), file, task: task);
    await settle(t);
  }

  Future<void> close(WidgetTester t) async {
    t.state<NavigatorState>(find.byType(Navigator).first).pop();
    await settle(t);
  }

  group('the name of a copy for printing', () {
    test('is one that every phone accepts, for all documents', () {
      for (final f in realFiles) {
        final name = printName(f, 'ar');
        expect(utf8.encode(name).length, lessThan(240), reason: name); // Android's limit is 255, and it may add "(1)"
        expect(name, isNot(matches(r'[\\/:*?"<>|\n]')));
        expect(name, endsWith('.${f.path.split('.').last}'));
        expect(name, contains(f.isOfficial ? {'3AS': 'BAC ', '4AM': 'BEM ', '5AP': '5AP '}[f.level]! + '${f.year}' : f.level));
      }
      String of(String path) => printName(StudyFile.fromPath(path)!, 'ar');
      expect(of('files/bac/bac_2026_math_se_merged.pdf'), 'الرياضيات - علوم تجريبية - BAC 2026.pdf');
      expect(of('files/bem/bem_2019_math_merged.pdf'), 'الرياضيات - BEM 2019.pdf');
      expect(of('files/3as/3as_math_se_t1_exam_4.pdf'), 'الرياضيات - اختبار الفصل الأول - 4 - 3AS.pdf');
    });

    testWidgets('is not turned around at its end', (t) async {
      await t.runAsync(loadFonts);
      final f = realFiles.firstWhere((f) => f.year == 2019 && f.school.isNotEmpty && f.type == DocType.exam && !f.isOfficial);
      final name = printName(f, 'ar');
      expect(name, endsWith('${f.level} - 2019-2020.pdf'));
      final p = TextPainter(text: TextSpan(text: name, style: const TextStyle(fontFamily: 'Baloo')), textDirection: TextDirection.rtl)..layout();
      double left(String part) => p.getBoxesForSelection(TextSelection(baseOffset: name.indexOf(part), extentOffset: name.indexOf(part) + part.length)).single.left;
      expect([left('2019'), left('2020'), left('.pdf')], orderedEquals([left('2019'), left('2020'), left('.pdf')]..sort()));
      p.dispose();
    });
  });

  testWidgets('a book of 600 pages only draws the pages around the visible one', (t) async {
    await open(t);
    expect(drawn.map((d) => d.$1).toSet().length, lessThanOrEqualTo(5));
    expect(drawn.map((d) => d.$2), everyElement(inInclusiveRange(480, 1440)));

    drawn.clear();
    await t.tap(find.text('1 / $pages'));
    await settle(t);
    await t.drag(find.byType(Slider), const Offset(60, 0));
    await settle(t);
    await t.tap(find.text('Go'));
    await settle(t);
    final page = app.progress.markOf(file.path)!.page;
    expect(page, greaterThan(300));
    expect(find.text('$page / $pages'), findsOneWidget);
    expect(drawn, isNotEmpty);
    expect(drawn.every((d) => (d.$1 + 1 - page).abs() <= 4), isTrue, reason: 'page $page, drawn $drawn');
    expect(t.widgetList(find.byType(Image)).length, lessThanOrEqualTo(7));
  });

  testWidgets('opens again on the page where the student stopped', (t) async {
    await open(t);
    app.progress.atPage(file.path, 42);
    await close(t);
    openFile(t.element(find.byType(Scaffold).first), file);
    await settle(t);
    expect(find.text('42 / $pages'), findsOneWidget);
  });

  testWidgets('a double tap makes the page larger and sharper, and stays on it', (t) async {
    await open(t);
    app.progress.atPage(file.path, 1);
    final before = drawn.map((d) => d.$2).reduce((a, b) => a > b ? a : b);
    double width() => t.getSize(find.byType(ListView).last).width;
    final normal = width();
    Future<void> doubleTap() async {
      await t.tapAt(const Offset(180, 300));
      await t.pump(const Duration(milliseconds: 80));
      await t.tapAt(const Offset(180, 300));
      await settle(t);
    }

    await doubleTap();
    expect(width(), closeTo(normal * 2.2, 1));
    expect(drawn.map((d) => d.$2).reduce((a, b) => a > b ? a : b), greaterThan(before));
    expect(find.text('1 / $pages'), findsOneWidget);
    await doubleTap();
    expect(width(), closeTo(normal, 1));
  });

  testWidgets('two fingers zoom around the point between them, up to four times', (t) async {
    await open(t);
    final normal = t.getSize(find.byType(ListView).last).width;
    final a = await t.startGesture(const Offset(150, 300), pointer: 7), b = await t.startGesture(const Offset(210, 300), pointer: 8);
    for (var i = 0; i < 10; i++) {
      await a.moveBy(const Offset(-12, 0));
      await b.moveBy(const Offset(12, 0));
      await t.pump(const Duration(milliseconds: 16));
    }
    await a.up();
    await b.up();
    await settle(t);
    expect(t.getSize(find.byType(ListView).last).width, closeTo(normal * 4, 1));
    expect(t.takeException(), isNull);
  });

  testWidgets('reading long enough wins the day, and the fennec says so after closing', (t) async {
    await open(t);
    await t.pump(const Duration(minutes: 2));
    expect(app.streak.minutesToday, 2);
    expect(app.streak.doneToday, isFalse);
    await t.pump(const Duration(minutes: 4));
    expect((app.streak.doneToday, app.streak.current), (true, 1));
    await close(t);
    expect(find.text('Great start!'), findsOneWidget);
    expect(app.reading, 0);
  });

  testWidgets('no celebration, and no lost time, after a short look', (t) async {
    await open(t, goal: 30);
    await t.pump(const Duration(minutes: 1));
    await close(t);
    expect(find.byType(HomeShell), findsOneWidget);
    expect(find.text('Great start!'), findsNothing);
    expect(app.streak.minutesToday, 1);
  });

  testWidgets('"task done" ticks the task of the plan and counts its minutes', (t) async {
    await open(t, goal: 30, task: const PlanTask('mine', 'math', TaskKind.exam, 45));
    await t.pump(const Duration(minutes: 3));
    await t.tap(find.text('Task done'));
    await settle(t);
    expect(app.planner.isDone(app.now(), const PlanTask('mine', 'math', TaskKind.exam, 45)), isTrue);
    expect(app.streak.minutesToday, 45, reason: 'the three minutes of reading are part of the task');
    expect(find.text('Great start!'), findsOneWidget);
  });

  testWidgets('a damaged file is removed so that it can be downloaded again', (t) async {
    await open(t, openPdf: (_) => throw PlatformException(code: 'FAILED'));
    for (var i = 0; i < 6; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20))); // real work on the disk
      await t.pump();
    }
    expect(find.text('Try again'), findsOneWidget);
    expect(app.downloads.has(file), isFalse);
    expect(app.progress.markOf(file.path), isNull);
  });

  testWidgets('"save a copy" says clearly when nothing was saved', (t) async {
    await open(t);
    await t.tap(find.byTooltip('Save a copy to print'));
    await settle(t);
    await t.tap(find.text('Watch the ad and save'));
    await settle(t);
    expect(find.textContaining('Not saved: the app needs permission'), findsOneWidget);
    expect(find.textContaining('The file is on your phone'), findsNothing);
  });

  testWidgets('first start: language, level, stream and goal, then the home screen', (t) async {
    mockAndroid(t);
    final a = testApp();
    await pumpApp(t, a);
    await t.tap(find.text('English'));
    await settle(t);
    await t.enterText(find.byType(TextField), '  Amel ');
    await t.tap(find.text('Next'));
    await settle(t);
    await t.tap(find.text('Next'), warnIfMissed: false); // nothing chosen yet
    await settle(t);
    expect(find.textContaining('Which year'), findsOneWidget);

    Future<void> choose(String text) async {
      await t.ensureVisible(find.textContaining(text).first);
      await settle(t);
      await t.tap(find.textContaining(text).first);
      await settle(t);
    }

    await choose('High');
    await t.tap(find.text('Next'), warnIfMissed: false); // the app does not choose a year for the student
    await settle(t);
    expect(find.textContaining('Which year'), findsOneWidget);
    expect(find.text('Stream'), findsNothing);
    await choose('2AS');
    await choose('Management');
    await t.tap(find.text('Next'));
    await settle(t);
    await t.tap(find.text('30 min'));
    await settle(t);
    await t.tap(find.text('Start'));
    await settle(t);
    expect(find.byType(HomeShell), findsOneWidget);
    expect((a.settings.name, a.settings.level, a.settings.stream, a.settings.lang, a.streak.goalMinutes), ('Amel', '2AS', 'GE', 'en', 30));
  });

  testWidgets('moving to another cycle asks for the year', (t) async {
    mockAndroid(t);
    final a = testApp(setUp: (a) => a.settings.update((s) => s..lang = 'en'..level = '3AS'..stream = 'SE'..guide = 99..onboarded = true));
    await pumpApp(t, a);
    await t.tap(find.textContaining('Experimental').first);
    await settle(t);
    await t.tap(find.text('Middle'));
    await settle(t);
    await t.tap(find.text('Confirm'), warnIfMissed: false);
    await settle(t);
    expect((a.settings.level, a.settings.stream), ('3AS', 'SE'));
    await t.tap(find.text('4AM (BEM)'));
    await settle(t);
    await t.tap(find.text('Confirm'));
    await settle(t);
    expect((a.settings.level, a.settings.stream), ('4AM', ''));
  });

  testWidgets('only students who have a stream read about one', (t) async {
    mockAndroid(t);
    final word = RegExp(r'شعبت|والشعبة|filière|stream');
    for (final (level, stream) in [('4AM', ''), ('5AP', ''), ('3AS', 'SE')]) {
      for (final lang in ['ar', 'fr', 'en']) {
        final a = testApp(setUp: (a) => a.settings.update((s) => s..lang = lang..level = level..stream = stream..onboarded = true));
        await pumpApp(t, a);
        final seen = <String>[];
        void look() => seen.addAll([for (final w in t.widgetList<Text>(find.textContaining(word))) w.data ?? '']);
        look();
        for (var i = 0; i < 4; i++) {
          await t.tap(find.byType(PopButton).last); // through the guide
          await settle(t);
          look();
        }
        a.tab.value = 2;
        await settle(t);
        look();
        await t.tap(find.byType(PopButton).last);
        await settle(t);
        look();
        expect(find.textContaining(RegExp(r'^(السنة|Année|Year)')), findsWidgets, reason: 'the plan is being set up');
        expect(seen, stream.isEmpty ? isEmpty : hasLength(greaterThan(3)), reason: '$level $lang');
        await t.pumpWidget(const SizedBox.shrink()); // the next student opens the app anew
      }
    }
  });

  test('links lead to the pages of Study DZ', () {
    expect(facebookUrl, contains('61597876481906'));
    expect(tiktokUrl, contains('@study.dz40'));
  });
}
