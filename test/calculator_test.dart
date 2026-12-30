import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_dz/core/app.dart';
import 'package:study_dz/data/grades.dart';
import 'package:study_dz/data/plan.dart';
import 'package:study_dz/features/calculator_page.dart';
import 'package:study_dz/ui/widgets.dart';

import 'support.dart';

/// Opens the calculator with the keyboard out, on the first box. The other tabs are open too, and today has
/// tasks: hidden buttons must not get in the way of the "next" key.
Future<App> typing(WidgetTester t, String level, String stream, {Phone phone = const Phone('low', Size(360, 640)), double keyboard = 262}) async {
  mockAndroid(t);
  final app = testApp(setUp: (a) => a.settings.update((s) {
        s.onboarded = true;
        s.guide = 99;
        s.level = level;
        s.stream = stream;
      }));
  app.planner.choose(PlanChoice(level: level, stream: stream, pace: Pace.steady, days: const {1, 2, 3, 4, 5, 6, 7}, weak: const {}, start: app.now()));
  await pumpApp(t, app, phone: phone);
  for (final tab in const [1, 2, 4, 3]) {
    app.tab.value = tab;
    await settle(t);
  }
  await t.tap(find.text('الفصل الأول').first);
  await settle(t);
  await t.ensureVisible(find.byType(MarkField).first);
  await settle(t);
  await t.tap(find.byType(MarkField).first);
  t.view.viewInsets = FakeViewPadding(bottom: keyboard * 2);
  await settle(t);
  return app;
}

MarkField? focused() => FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<MarkField>();

void main() {
  // In high school the reading and project marks add the points above 10.
  for (final (level, stream, average) in const [('5AP', '', '1.20'), ('4AM', '', '12.00'), ('1AS', 'TC_L', '12.15'), ('3AS', 'SE', '12.13')]) {
    testWidgets('$level: the "next" key goes from mark to mark, and nothing moves while typing', (t) async {
      final app = await typing(t, level, stream);
      final rows = app.grades.rows(level, stream, Sheet.term1);
      final names = [
        for (final r in rows)
          for (final p in r.parts) '${r.subject}${p.name}',
      ];
      for (final (i, name) in names.indexed) {
        final box = focused();
        expect(box?.key, ValueKey(name), reason: 'box ${i + 1} of ${names.length}, ${FocusManager.instance.primaryFocus}');
        expect(box!.last, i == names.length - 1, reason: name);
        final before = t.getRect(find.byKey(box.key!));
        expect(before.bottom, lessThan(640 - 262), reason: '$name is above the keyboard');
        for (final typed in ['1', '12']) {
          t.testTextInput.enterText(typed == '12' && maxMark(level) == 10 ? '1.2' : typed);
          await settle(t);
          expect(focused()?.key, box.key, reason: 'still in $name after "$typed"');
          expect((t.getRect(find.byKey(box.key!)).top - before.top).abs(), lessThan(1), reason: '$name moved after "$typed"');
        }
        await t.testTextInput.receiveAction(box.last ? TextInputAction.done : TextInputAction.next);
        await settle(t);
      }
      final r = app.grades.result(level, stream, Sheet.term1);
      expect((r.complete, r.average!.toStringAsFixed(2)), (true, average));
      expect(focused(), isNull, reason: 'the keyboard closes after the last mark');
    });
  }

  testWidgets('the average stays in sight while typing, and the level comes back afterwards', (t) async {
    final app = await typing(t, '3AS', 'SE');
    final level = find.text('3 ثانوي · علوم تجريبية');
    expect(level, findsOneWidget, reason: 'no average yet');
    app.grades.setMark('3AS', 'SE', Sheet.term1, 'math', MarkPart.exam, 15);
    await settle(t);
    expect(level, findsNothing);
    expect(find.text('15.00 / 20').hitTestable(), findsOneWidget);
    await shot(t, 'ar/calc_typing');
    t.view.viewInsets = FakeViewPadding.zero;
    await settle(t);
    expect(level, findsOneWidget);
    expect(find.text('15.00 / 20'), findsNothing);
  });

  testWidgets('optional subjects are on the page, and a tap adds or removes one', (t) async {
    mockAndroid(t);
    final app = testApp(setUp: (a) => a.settings.update((s) {
          s.onboarded = true;
          s.guide = 99;
          s.level = '4AM';
        }));
    await pumpApp(t, app);
    app.tab.value = 3;
    await settle(t);
    Future<void> sheet(String name) async {
      final button = find.widgetWithText(PopChip, name);
      await t.ensureVisible(button);
      await settle(t);
      await t.tap(button);
      await settle(t);
    }

    Finder chip(String id) => find.byKey(ValueKey('optional_$id'));
    List<String> offered() => [for (final s in const ['sport', 'art', 'music', 'cs', 'amazigh']) if (chip(s).evaluate().isNotEmpty) s];
    bool counts(Sheet s, String subject) => app.grades.rows('4AM', '', s).any((r) => r.subject == subject);

    await sheet('الفصل الأول');
    expect(find.text('المواد الاختيارية').hitTestable(), findsWidgets, reason: 'without scrolling');
    expect(offered(), ['sport', 'art', 'music', 'cs', 'amazigh']);
    for (final (id, on) in const [('sport', true), ('art', true), ('music', false), ('cs', false), ('amazigh', false)]) {
      expect(find.descendant(of: chip(id), matching: find.byIcon(on ? Icons.check_circle_rounded : Icons.add_circle_outline_rounded)), findsOneWidget, reason: id);
      expect(counts(Sheet.term1, id), on, reason: id);
    }
    // Tamazight has the coefficient 2.
    app.grades.setMark('4AM', '', Sheet.term1, 'math', MarkPart.exam, 10);
    app.grades.setMark('4AM', '', Sheet.term1, 'amazigh', MarkPart.exam, 16);
    await settle(t);
    double average() => app.grades.result('4AM', '', Sheet.term1).average!;
    expect(average(), 10);
    await t.ensureVisible(chip('amazigh'));
    await settle(t);
    await t.tap(chip('amazigh'));
    await settle(t);
    expect(average(), 12);
    await t.tap(chip('amazigh'));
    await settle(t);
    expect(average(), 10, reason: 'taken out again');
    await t.tap(chip('amazigh'));
    await settle(t);
    expect(average(), 12, reason: 'its mark was kept');

    await sheet('شهادة المتوسط');
    expect(offered(), ['sport', 'art', 'music', 'amazigh'], reason: 'no computer science in the BEM');
  });

  testWidgets('a mark that is too high is not counted, and the box says why', (t) async {
    final app = await typing(t, '3AS', 'SE');
    t.testTextInput.enterText('21');
    await settle(t);
    expect(find.text('الأقصى 20'), findsOneWidget);
    expect(app.grades.marks('3AS', 'SE', Sheet.term1, 'science').whereType<double>(), isEmpty);
    t.testTextInput.enterText('12,5');
    await settle(t);
    expect(find.text('الأقصى 20'), findsNothing);
    expect(app.grades.marks('3AS', 'SE', Sheet.term1, 'science').first, 12.5);
  });
}
