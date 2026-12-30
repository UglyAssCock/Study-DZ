import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_dz/core/app.dart';
import 'package:study_dz/data/grades.dart';
import 'package:study_dz/data/plan.dart';
import 'package:study_dz/data/streak.dart';
import 'package:study_dz/data/study_file.dart';
import 'package:study_dz/features/celebrate.dart';
import 'package:study_dz/features/official_page.dart';
import 'package:study_dz/features/subject_page.dart';
import 'package:study_dz/features/viewer.dart';
import 'package:study_dz/main.dart';
import 'package:study_dz/ui/fennec.dart';

import '../../test/support.dart';
import 'cast.dart';
import 'stage.dart';

const out = String.fromEnvironment('OUT'), paper = String.fromEnvironment('PAPER');
final _root = GlobalKey();

NavigatorState nav(WidgetTester t) => t.state<NavigatorState>(find.byType(Navigator).first);

class Picture {
  const Picture(this.name, this.label, this.first, this.second, this.prepare, {this.whiteBar = false, required this.app, this.stickers = const []});
  final String name, label, first, second;
  final bool whiteBar;
  final App Function() app;
  final Future<void> Function(WidgetTester t, App app) prepare;
  final List<Sticker> stickers;
}

final day = DateTime(2027, 2, 3, 17, 20);

Future<void> scroll(WidgetTester t, double by) async {
  final list = find.byType(Scrollable).evaluate().where((e) => (e.widget as Scrollable).axisDirection == AxisDirection.down).last;
  (list as StatefulElement).state as ScrollableState
    ..position.jumpTo(by);
  await settle(t);
}

final pictures = [
  Picture('1-home', 'أكثر من 35,000 ملف لكل المستويات', 'كل دراستك', 'في تطبيق واحد', (t, app) async {}, whiteBar: true, app: () {
    final app = student(day, '3AS', 'SE');
    final f = app.library.of('3AS', 'SE').firstWhere((f) => f.type == DocType.exam && f.subject == 'math' && f.topic.isNotEmpty && f.hasSolution);
    app.progress
      ..opened(f.path, 9, app.now())
      ..atPage(f.path, 6);
    app.planner.toggle(app.now(), app.planner.tasksOn(app.now()).first);
    return app;
  }),
  Picture('2-bac', 'من 2008 إلى 2026', 'مواضيع البكالوريا', 'مع الحلول', (t, app) async {
    nav(t).push(MaterialPageRoute<void>(builder: (_) => const OfficialPage(level: '3AS', stream: 'SE')));
    await settle(t);
    await scroll(t, 98);
  }, app: () => student(day, '3AS', 'SE')),
  Picture('3-bem', 'شهادة المتوسط والابتدائي', 'البيام والسانكيام', 'لكل المواد', (t, app) async {
    nav(t).push(MaterialPageRoute<void>(builder: (_) => const OfficialPage(level: '4AM')));
    await settle(t);
    await scroll(t, 98);
  }, app: () => student(day, '4AM', '')),
  Picture('4-tests', 'لكل المواد والشعب', 'فروض واختبارات', 'بالموضوع والسنة', (t, app) async {
    nav(t).push(MaterialPageRoute<void>(builder: (_) => const SubjectPage(level: '4AM', stream: '', subject: 'math')));
    await settle(t);
    await t.tap(find.textContaining('مع الحل (').first);
    await settle(t);
  }, whiteBar: true, app: () => student(day, '4AM', '')),
  Picture('5-reader', 'الموضوع والحل في ملف واحد', 'اقرأ ملفاتك', 'بدون أنترنت', (t, app) async {
    final file = app.library.official('3AS', stream: 'SE').firstWhere((f) => f.subject == 'math' && f.yearLabel == '2023');
    app.progress
      ..opened(file.path, 10, app.now())
      ..atPage(file.path, 2);
    await t.runAsync(() async {
      final f = app.downloads.fileOf(file);
      await f.parent.create(recursive: true);
      await f.writeAsBytes([1, 2, 3]);
      await app.downloads.load();
    });
    openFile(t.element(find.byType(Scaffold).first), file);
    for (var i = 0; i < 6; i++) {
      await settle(t);
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
    }
    await settle(t);
  }, app: () => student(day, '3AS', 'SE')),
  Picture('6-average', 'الفصول والبيام والباك', 'احسب معدلك', 'بالمعاملات الصحيحة', (t, app) async {
    app.tab.value = 3;
    await settle(t);
    await t.tap(find.text('الفصل الأول').first);
  }, app: () {
    final app = student(day, '3AS', 'SE');
    for (final (i, r) in app.grades.rows('3AS', 'SE', Sheet.term1).indexed) {
      for (final p in r.parts) {
        app.grades.setMark('3AS', 'SE', Sheet.term1, r.subject, p, switch (p) { MarkPart.work => 17, MarkPart.test => 14 + i % 3, MarkPart.practical => 16, MarkPart.exam => 15 + i % 3 / 2 }.toDouble());
      }
    }
    return app;
  }),
  Picture('7-plan', 'لليوم والأسبوع والشهر', 'خطة مراجعة', 'حسب شعبتك وسنتك', (t, app) async {
    app.tab.value = 2;
  }, app: () {
    final app = student(DateTime(2027, 2, 6, 17, 20), '3AS', 'SE', pace: Pace.strong);
    app.planner.toggle(app.now(), app.planner.tasksOn(app.now()).first);
    return app;
  }),
  Picture('8-streak', 'هدف يومي وتذكير', 'راجع كل يوم', 'وحافظ على سلسلتك', (t, app) async {
    celebrate(t.element(find.byType(Scaffold).first), const StudyResult(goalReached: true, streak: 7, wonFreeze: true));
    await t.pump(const Duration(milliseconds: 300));
    await t.pump(const Duration(milliseconds: 820));
  }, whiteBar: true, app: () => student(day, '3AS', 'SE')),
];

Widget pictureStage(Picture p, App app) {
  const phone = 2.5; // whole pixels for the edges of the app's boxes
  return SizedBox(
    width: 1080,
    height: 1920,
    child: CustomPaint(
      painter: const Backdrop(),
      child: Stack(textDirection: TextDirection.ltr, children: [
        Positioned(
          left: 0,
          right: 0,
          top: 40,
          child: Column(children: [
            Label(p.label, size: 42),
            const SizedBox(height: 26),
            Say(p.first, size: 108, height: 1.14),
            Say(p.second, size: 108, height: 1.14, color: stageYellow),
          ]),
        ),
        Positioned(
          left: (1080 - Frame.outer(const Size(360, 780), phone).width) / 2,
          top: 456,
          child: Frame(scale: phone, whiteBar: p.whiteBar, child: StudyDzApp(app)),
        ),
        ...p.stickers,
      ]),
    ),
  );
}

/// Pages for the tablet sections of the store: the app alone, without words around it.
final tablets = [
  for (final p in pictures)
    if (const {'1-home', '2-bac', '6-average'}.contains(p.name)) p,
  Picture('7-month', '', '', '', (t, app) async {
    app.tab.value = 2;
    await settle(t);
    await t.tap(find.text('الشهر').first);
  }, app: () => student(DateTime(2027, 2, 6, 17, 20), '3AS', 'SE', pace: Pace.strong)),
];

/// The wide banner of the store page (1024 x 500). The middle stays quiet: the play button of the video covers it.
Widget banner() => SizedBox(
      width: 1024,
      height: 500,
      child: CustomPaint(
        painter: const Backdrop(floor: 2),
        child: Stack(textDirection: TextDirection.ltr, children: const [
          Sticker('📐', Color(0xFF2B5CE0), left: -34, top: 28, size: 128, angle: -.22),
          Sticker('🌱', Color(0xFF16803F), left: -26, top: 338, size: 122, angle: .2),
          Sticker('⚛️', Color(0xFF7A3FD6), left: 122, top: -52, size: 112, angle: .16),
          Sticker('🌍', Color(0xFFB4530F), left: 150, top: 424, size: 110, angle: -.14),
          Sticker('📖', Color(0xFF0E7F72), right: -30, top: 24, size: 122, angle: .2),
          Sticker('🔥', Color(0xFFFFE3CC), right: -34, top: 338, size: 128, angle: -.2),
          Sticker('🦉', Color(0xFF8A3E98), right: 140, top: -52, size: 112, angle: -.14),
          Sticker('💬', Color(0xFFD23B3B), right: 156, top: 424, size: 110, angle: .15),
          Positioned(left: 150, top: 104, child: Fennec(size: 292, mood: Mood.cheer, cap: true, alive: false)),
          Positioned(
            right: 86,
            top: 128,
            width: 420,
            child: Column(children: [
              Say('مواضيع وحلول', size: 65, height: 1.2),
              Say('من الابتدائي إلى الباك', size: 46, height: 1.35, color: stageYellow),
              SizedBox(height: 20),
              Label('أكثر من 35,000 ملف', size: 29),
            ]),
          ),
        ]),
      ),
    );

Future<void> save(WidgetTester t, String name, {double ratio = 1}) => t.runAsync(() async {
      final image = await (_root.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: ratio);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$out/$name.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(data!.buffer.asUint8List());
    });

Future<void> show(WidgetTester t, Picture p, Size canvas, Widget Function(App app) stage) async {
  await t.runAsync(loadFonts);
  mockAndroid(t, answers: {
    'openPdf': (_) => {'pages': 10, 'width': 595, 'height': 842},
    'renderPage': (a) => File('$paper/p-${'${(a!['page']! as int) + 1}'.padLeft(2, '0')}.png').readAsBytesSync(),
  });
  t.view
    ..devicePixelRatio = 1
    ..physicalSize = canvas;
  addTearDown(t.view.reset);
  final app = p.app();
  await t.pumpWidget(RepaintBoundary(key: _root, child: stage(app)));
  await settle(t);
  await p.prepare(t, app);
  if (p.name != '8-streak') await settle(t);
}

Future<void> leave(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 12));
}

void main() {
  for (final p in pictures) {
    testWidgets('phone ${p.name}', (t) async {
      await show(t, p, const Size(1080, 1920), (app) => pictureStage(p, app));
      await save(t, 'phone/${p.name}');
      await leave(t);
    });
  }

  for (final p in tablets) {
    testWidgets('tablet ${p.name}', (t) async {
      const size = Size(810, 1440);
      await show(t, p, size, (app) => Screen(size: size, scale: 2, whiteBar: p.whiteBar, child: StudyDzApp(app)));
      await save(t, 'tablet/${p.name}', ratio: 2);
      await leave(t);
    });
  }

  testWidgets('banner', (t) async {
    await t.runAsync(loadFonts);
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(1024, 500);
    addTearDown(t.view.reset);
    await t.pumpWidget(RepaintBoundary(key: _root, child: Directionality(textDirection: TextDirection.ltr, child: banner())));
    await t.pump();
    await save(t, 'banner');
  });
}
