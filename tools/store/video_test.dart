import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_dz/core/app.dart';
import 'package:study_dz/data/grades.dart';
import 'package:study_dz/data/plan.dart';
import 'package:study_dz/data/study_file.dart';
import 'package:study_dz/features/home_page.dart';
import 'package:study_dz/features/plan_widgets.dart';
import 'package:study_dz/main.dart';
import 'package:study_dz/ui/fennec.dart';

import '../../test/support.dart';
import 'cast.dart';
import 'stage.dart';

/// Films the app: every frame is drawn and handed to ffmpeg. FROM and TO are frame numbers, so that several
/// runs can each film a part at the same time. The settings come from the environment, because one compiled copy
/// then serves all of them (see film.sh).
String _set(String name, String other) => Platform.environment[name] ?? other;
final wide = _set('SHAPE', 'wide') == 'wide', out = _set('OUT', ''), paper = _set('PAPER', '');
final from = int.parse(_set('FROM', '0')), to = int.parse(_set('TO', '1800'));

/// Instead of a film: one picture every so many frames, to look at.
final every = int.parse(_set('EVERY', '0'));
const fps = 60;
final size = wide ? const Size(1920, 1080) : const Size(1080, 1920), phone = wide ? 1.7 : 2.25;
const glass = Size(360, 580);
const enter = Cubic(.16, 1, .3, 1), glide = Cubic(.6, 0, .25, 1);

final _root = GlobalKey();

class Words {
  const Words(this.label, this.first, this.second);
  final String label, first, second;
}

/// What the stage shows besides the app.
class Script extends ChangeNotifier {
  Words? words;
  Offset? touch;
  bool whiteBar = true, phoneIn = false, end = false;

  /// How close the camera is, and the height on the screen of the phone (in its own units) that it looks at.
  double zoom = 1, look = glass.height / 2;

  void set(void Function() change) {
    change();
    notifyListeners();
  }
}

/// The three lines of text arrive one after the other.
class Lines extends StatefulWidget {
  const Lines(this.words, {super.key});
  final Words words;

  @override
  State<Lines> createState() => _LinesState();
}

class _LinesState extends State<Lines> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _part(double at, Widget child) {
    final a = CurvedAnimation(parent: _c, curve: Interval(at, at + .62, curve: enter));
    return AnimatedBuilder(
      animation: a,
      child: child,
      builder: (_, c) => Opacity(opacity: a.value.clamp(0, 1), child: Transform.translate(offset: Offset(0, 46 * (1 - a.value)), child: c)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.words, big = wide ? 98.0 : 108.0;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      _part(.14, Label(w.label, size: 42)),
      SizedBox(height: wide ? 34 : 26),
      _part(.21, Say(w.first, size: big, height: 1.14)),
      _part(.28, Say(w.second, size: big, height: 1.14, color: stageYellow)),
    ]);
  }
}

class Set extends StatelessWidget {
  const Set(this.script, this.app, this.time, {super.key});
  final Script script;
  final App app;
  final ValueNotifier<double> time;

  @override
  Widget build(BuildContext context) {
    final frame = Frame.outer(glass, phone), left = wide ? 180.0 : (size.width - frame.width) / 2, top = wide ? (size.height - frame.height) / 2 : 566.0;
    final screen = StudyDzApp(app);
    return ListenableBuilder(
      listenable: script,
      builder: (context, _) => Stack(textDirection: TextDirection.ltr, children: [
        Positioned.fill(
          child: ValueListenableBuilder<double>(
            valueListenable: time,
            builder: (_, s, __) => CustomPaint(painter: Backdrop(floor: wide ? 2 : .79, shift: math.sin(s * .55))),
          ),
        ),
        Positioned(
          left: wide ? 900 : 0,
          right: 0,
          top: wide ? 0 : 140,
          bottom: wide ? 0 : null,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 60),
            reverseDuration: const Duration(milliseconds: 120), // gone before the first new line appears
            layoutBuilder: (now, before) => Stack(alignment: wide ? Alignment.center : Alignment.topCenter, textDirection: TextDirection.ltr, children: [...before, if (now != null) now]),
            child: script.words == null ? const SizedBox() : Lines(script.words!, key: ValueKey(script.words)),
          ),
        ),
        Positioned(
          left: left,
          top: top,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 1, end: script.phoneIn ? 0 : 1),
            duration: Duration(milliseconds: script.phoneIn ? 1100 : 420),
            curve: script.phoneIn ? enter : Curves.easeIn,
            builder: (_, v, child) => Transform.translate(offset: Offset(0, v * (size.height - top + 60)), child: child),
            child: TweenAnimationBuilder<Offset>(
              // x: how close, y: where the camera looks.
              tween: Tween(end: Offset(script.zoom, script.look)),
              duration: const Duration(milliseconds: 1000),
              curve: glide,
              builder: (_, c, child) {
                final z = wide ? c.dx : 1 + (c.dx - 1) * .35, middle = (c.dy + Frame.edge) * phone;
                // Up close the point that matters moves to the middle; the upright film keeps the top edge.
                final up = wide ? (frame.height / 2 - middle) * ((z - 1) / .25).clamp(0, 1) : 0.0;
                return Transform(
                  transform: Matrix4.identity()
                    ..translate(frame.width / 2, wide ? middle + up : 0.0)
                    ..scale(z)
                    ..translate(-frame.width / 2, wide ? -middle : 0.0),
                  child: child,
                );
              },
              child: Frame(scale: phone, size: glass, whiteBar: script.whiteBar, child: screen),
            ),
          ),
        ),
        if (script.end) const Positioned.fill(child: End()),
        if (script.touch case final p?)
          Positioned(
            left: p.dx - 46,
            top: p.dy - 46,
            child: IgnorePointer(
              child: TweenAnimationBuilder<double>(
                key: ValueKey(p),
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 260),
                curve: enter,
                builder: (_, v, __) => Opacity(
                  opacity: v * .8,
                  child: Transform.scale(
                    scale: 1.5 - .5 * v,
                    child: Container(
                      width: 92,
                      height: 92,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0x80F7BA00), border: Border.all(color: Colors.white, width: 6)),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

/// The last two seconds: icon, name and one line.
class End extends StatefulWidget {
  const End({super.key});

  @override
  State<End> createState() => _EndState();
}

class _EndState extends State<End> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000))..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _part(double at, Widget child, {double by = 60}) {
    final a = CurvedAnimation(parent: _c, curve: Interval(at, math.min(1, at + .6), curve: enter));
    return AnimatedBuilder(
      animation: a,
      child: child,
      builder: (_, c) => Opacity(opacity: a.value.clamp(0, 1), child: Transform.translate(offset: Offset(0, by * (1 - a.value)), child: c)),
    );
  }

  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          _part(.1, Fennec(size: wide ? 400 : 480, mood: Mood.cheer, cap: true, alive: false), by: 160),
          SizedBox(height: wide ? 14 : 30),
          _part(.24, Say('Study DZ', size: wide ? 150 : 170, height: 1.15)),
          _part(.32, Say('من الابتدائي إلى البكالوريا', size: wide ? 72 : 82, height: 1.4, color: stageYellow)),
          if (!wide) ...[
            const SizedBox(height: 40),
            _part(.4, const Label('التطبيق على Google Play', size: 52)),
          ],
        ]),
      );
}

class Film {
  Film(this.t, this.app, this.script, this.time);
  final WidgetTester t;
  final App app;
  final Script script;
  final ValueNotifier<double> time;
  final sounds = <Map<String, Object>>[];
  int frame = 0;
  Process? _encoder;

  double get now => frame / fps;
  void sound(String kind) => sounds.add({'at': double.parse(now.toStringAsFixed(3)), 'kind': kind});

  /// Milliseconds of real time in every frame, for the pages of the open paper: they are decoded outside of
  /// the test's clock.
  int reading = 0;

  Future<void> step() async {
    time.value = now;
    if (reading > 0) await t.runAsync(() => Future<void>.delayed(Duration(milliseconds: reading)));
    await t.pump(Duration(microseconds: 1000000 * (frame + 1) ~/ fps - 1000000 * frame ~/ fps));
    if (every > 0 ? frame % every == 0 : frame >= from && frame < to && out.isNotEmpty) await _draw();
    frame++;
  }

  Future<void> _draw() => t.runAsync(() async {
        final image = await (_root.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage();
        if (every > 0) {
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          File('$out/${'$frame'.padLeft(5, '0')}.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(data!.buffer.asUint8List());
        } else {
          _encoder ??= await Process.start('ffmpeg', [
            ...['-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgba', '-s', '${size.width.round()}x${size.height.round()}', '-r', '$fps', '-i', '-'],
            ...['-vf', 'scale=out_color_matrix=bt709:out_range=tv,format=yuv420p', '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '10', '-g', '$fps', '-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709', out],
          ]);
          final data = await image.toByteData();
          _encoder!.stdin.add(data!.buffer.asUint8List());
          await _encoder!.stdin.flush();
        }
        image.dispose();
      });

  Future<void> close() async {
    await t.runAsync(() async {
      if (_encoder case final e?) {
        await e.stdin.close();
        final code = await e.exitCode;
        if (code != 0) throw StateError('ffmpeg: $code ${await e.stderr.transform(utf8.decoder).join()}');
      }
    });
  }

  Future<void> until(double second) async {
    expect(now, lessThanOrEqualTo(second + .02), reason: 'the scene before $second is too long');
    while (now < second - .0001) {
      await step();
    }
  }

  Future<void> tap(Finder what, {Offset by = Offset.zero}) async {
    final p = t.getCenter(what.first) + by;
    expect((Offset.zero & size).deflate(20).contains(p), isTrue, reason: '$what is not in the picture: $p');
    script.set(() => script.touch = p);
    for (var i = 0; i < fps * .26; i++) {
      await step();
    }
    sound('tap');
    final finger = await t.startGesture(p);
    for (var i = 0; i < fps * .1; i++) {
      await step();
    }
    await finger.up();
    script.set(() => script.touch = null);
  }

  Future<void> scroll(ScrollPosition p, double end, double seconds, {Curve curve = glide, void Function(double part)? each}) async {
    final start = p.pixels, n = (seconds * fps).round(), goal = end.clamp(p.minScrollExtent, double.infinity);
    for (var i = 1; i <= n; i++) {
      p.jumpTo(math.min(p.maxScrollExtent, start + (goal - start) * curve.transform(i / n)));
      each?.call(i / n);
      await step();
    }
  }

  ScrollPosition get list => (find.byType(Scrollable).hitTestable().evaluate().where((e) => (e.widget as Scrollable).axisDirection == AxisDirection.down).last as StatefulElement).let((e) => (e.state as ScrollableState).position);
}

extension<T> on T {
  R let<R>(R Function(T it) f) => f(this);
}

void main() {
  testWidgets('film', (t) async {
    await t.runAsync(loadFonts);
    mockAndroid(t, answers: {
      'openPdf': (_) => {'pages': 10, 'width': 595, 'height': 842},
      'renderPage': (a) => File('$paper/p-${'${(a!['page']! as int) + 1}'.padLeft(2, '0')}.png').readAsBytesSync(),
    });
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    addTearDown(t.view.reset);

    // Six days in a row, and today's hour is still open: two tasks of 45 minutes reach it.
    final app = student(DateTime(2027, 2, 6, 17, 20), '3AS', 'SE', pace: Pace.strong, streak: 6, open: true);
    app.streak.setGoal(60);
    final recent = app.library.of('3AS', 'SE').where((f) => f.type == DocType.exam && f.topic.isNotEmpty && f.hasSolution && f.subject != 'english').take(4);
    for (final (i, f) in recent.indexed) {
      app.progress
        ..opened(f.path, 9 - i, app.now().subtract(Duration(hours: i)))
        ..atPage(f.path, 6 - i);
    }
    final exam = app.library.official('3AS', stream: 'SE').firstWhere((f) => f.subject == 'math' && f.yearLabel == '2023');
    app.progress
      ..opened(exam.path, 10, app.now().subtract(const Duration(days: 3)))
      ..atPage(exam.path, 2);
    await t.runAsync(() async {
      final f = app.downloads.fileOf(exam);
      await f.parent.create(recursive: true);
      await f.writeAsBytes([1, 2, 3]);
      await app.downloads.load();
    });

    final script = Script(), time = ValueNotifier<double>(0), film = Film(t, app, script, time);
    await t.pumpWidget(RepaintBoundary(key: _root, child: SizedBox.fromSize(size: size, child: Set(script, app, time))));
    await settle(t);
    ScrollPosition down(Finder inside) => t.state<ScrollableState>(find.descendant(of: inside, matching: find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down)).first).position;

    void camera(double zoom, double look) => script.set(() => (script..zoom = zoom).look = look);
    // The label of a tab is the lowest text with this name.
    Future<void> tab(String name) async {
      final all = find.text(name).evaluate().map((e) => find.byElementPredicate((x) => x == e)).toList()..sort((a, b) => t.getCenter(b).dy.compareTo(t.getCenter(a).dy));
      await film.tap(all.first, by: Offset(0, -18 * phone));
    }


    // 0 - 4: the student's year.
    script.set(() {
      script.phoneIn = true;
      script.words = const Words('أكثر من 35,000 ملف لكل المستويات', 'كل دراستك', 'في تطبيق واحد');
    });
    // The first frame is the cover in many places: the phone is already on its way in.
    for (var i = 0; i < 13; i++) {
      await t.pump(const Duration(milliseconds: 16));
    }
    film.sound('rise');
    await film.until(1.4);
    final home = down(find.byType(HomePage));
    await film.scroll(home, 5000, 2.1);
    await film.until(3.6);
    await film.tap(find.textContaining('مواضيع البكالوريا'));

    // 4 - 10: official exams.
    script.set(() {
      script
        ..whiteBar = false
        ..zoom = 1.25
        ..look = 330;
      script.words = const Words('من 2008 إلى 2026', 'مواضيع البكالوريا', 'مع الحلول');
    });
    await film.until(4.8);
    await film.scroll(film.list, 760, 1.4);
    await film.until(6.25);
    final chips = t.state<ScrollableState>(find.ancestor(of: find.text('كل المواد'), matching: find.byType(Scrollable)).first).position;
    await film.scroll(chips, 215, .4);
    await film.tap(find.text('الرياضيات').hitTestable());
    await film.until(7.2);
    await film.scroll(film.list, 330, .9);
    await film.until(9.25);
    await film.tap(find.textContaining('2023').hitTestable());
    film.reading = 60;

    // 10 - 14: the paper and its solution.
    await film.until(9.75);
    script.set(() => script.words = const Words('الموضوع والحل في ملف واحد', 'اقرأ ملفاتك', 'بدون أنترنت'));
    camera(1.2, 320);
    await film.until(10);
    film.reading = 6;
    await film.until(10.8);
    final pages = film.list;
    await film.scroll(pages, pages.pixels + 519 * 3.02, 2.0);
    await film.until(13.3);
    camera(1, 290);
    film.reading = 0;
    final nav = t.state<NavigatorState>(find.byType(Navigator).first);
    script.set(() => script.whiteBar = true);
    nav.popUntil((r) => r.isFirst);
    await film.until(13.65);
    await tab('المعدل');

    // 14 - 20: the average.
    script.set(() {
      script
        ..whiteBar = false
        ..zoom = 1.25
        ..look = 330;
      script.words = const Words('الفصول والبيام والباك', 'احسب معدلك', 'بالمعاملات الصحيحة');
    });
    final marks = [
      for (final (i, r) in app.grades.rows('3AS', 'SE', Sheet.term2).indexed)
        for (final p in r.parts) (r.subject, p, switch (p) { MarkPart.work => 17, MarkPart.test => 14 + i % 3, MarkPart.practical => 16, MarkPart.exam => 15 + i % 3 / 2 }.toDouble()),
    ];
    var next = 0;
    Future<void> fill(int count, double pause) async {
      for (var i = 0; i < count && next < marks.length; i++) {
        final (s, p, v) = marks[next++];
        app.grades.setMark('3AS', 'SE', Sheet.term2, s, p, v);
        film.sound('key');
        for (var k = 0; k < fps * pause; k++) {
          await film.step();
        }
      }
    }

    await film.until(14.5);
    final sheet = film.list;
    await film.scroll(sheet, 215, .7);
    await fill(8, .13);
    camera(1.25, 250);
    await film.scroll(sheet, 0, .7);
    await fill(99, .06);
    film.sound('good');
    await film.until(19.1);
    camera(1, 290);
    await film.until(19.65);
    await tab('خطتي');

    // 20 - 24: the plan.
    script.set(() => script.words = const Words('لليوم والأسبوع والشهر', 'خطة مراجعة', 'حسب شعبتك وسنتك'));
    camera(1.2, 300);
    Finder box(int task) => find.descendant(of: find.byType(TaskLine).at(task), matching: find.byType(AnimatedContainer));
    await film.until(20.85);
    await film.tap(find.text('الأسبوع'));
    await film.until(21.65);
    await film.tap(find.text('الشهر'));
    await film.until(22.6);
    await film.tap(find.text('اليوم'));
    await film.until(23.0);
    await film.tap(box(0));
    await film.until(23.6);
    await film.tap(box(1));

    // 24 - 27.4: the goal is reached, and the app celebrates.
    script.set(() {
      script
        ..whiteBar = true
        ..zoom = 1
        ..look = 290;
      script.words = const Words('هدف يومي وتذكير', 'راجع كل يوم', 'وحافظ على سلسلتك');
    });
    film.sound('win');
    await film.until(24.6);
    expect(find.textContaining('7 أيام'), findsWidgets);
    await film.until(27.3);

    // The end.
    script.set(() {
      script.phoneIn = false;
      script.words = null;
    });
    film.sound('end');
    await film.until(27.55);
    script.set(() => script.end = true);
    await film.until(30);
    await film.close();
    if (every > 0 || from == 0) await t.runAsync(() => File('${out.isEmpty ? '/tmp' : File(out).parent.path}/sounds.json').writeAsString(jsonEncode(film.sounds)));

    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 12));
  }, timeout: const Timeout(Duration(minutes: 9)));
}
