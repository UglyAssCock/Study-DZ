import 'package:flutter_test/flutter_test.dart';
import 'package:study_dz/core/app.dart';
import 'package:study_dz/core/dates.dart';
import 'package:study_dz/data/curriculum.dart';
import 'package:study_dz/data/plan.dart';
import 'package:study_dz/data/study_file.dart';

import 'support.dart';

const everyDay = {1, 2, 3, 4, 5, 6, 7};

App planned(String level, String stream, {DateTime? now, Pace pace = Pace.steady, Set<int> days = everyDay, Set<String> weak = const {}, DateTime? start}) =>
    testApp(now: now, setUp: (a) {
      a.settings.update((s) {
        s.level = level;
        s.stream = stream;
      });
      a.planner.choose(PlanChoice(level: level, stream: stream, pace: pace, days: days, weak: weak, start: start ?? dayOf(a.now())));
    });

void main() {
  final choices = [
    for (final l in levels)
      if (streamsOf(l.code).isEmpty) (l.code, '') else for (final s in streamsOf(l.code)) (l.code, s.code),
  ];

  test('every level and stream gets a plan made of its own subjects', () {
    for (final (level, stream) in choices) {
      final a = planned(level, stream), weights = planWeights(level, stream, const {});
      expect(weights, isNotEmpty, reason: '$level $stream');
      final seen = <String>{};
      for (var i = 0; i < 28; i++) {
        final tasks = a.planner.tasksOn(addDays(a.now(), i));
        expect(tasks.length, 2, reason: '$level $stream day $i');
        expect(tasks.map((t) => t.subject).toSet().length, 2, reason: 'the same subject twice in a day');
        seen.addAll(tasks.map((t) => t.subject));
      }
      expect(seen, weights.keys.toSet(), reason: '$level $stream: a subject was forgotten during four weeks');
    }
  });

  test('important and difficult subjects come back more often', () {
    Map<String, int> count(Set<String> weak) {
      final a = planned('3AS', 'SE', weak: weak), m = <String, int>{};
      for (var i = 0; i < 60; i++) {
        for (final t in a.planner.tasksOn(addDays(a.now(), i))) {
          m[t.subject] = (m[t.subject] ?? 0) + 1;
        }
      }
      return m;
    }

    final normal = count(const {}), weak = count(const {'philo'});
    expect(normal['science']!, greaterThan(normal['english']! * 2));
    expect(weak['philo']!, greaterThan(normal['philo']!));
  });

  test('only the chosen days have work, as many sessions as the chosen pace', () {
    final a = planned('4AM', '', pace: Pace.strong, days: const {DateTime.friday, DateTime.saturday});
    for (var i = 0; i < 14; i++) {
      final d = addDays(a.now(), i), work = d.weekday == DateTime.friday || d.weekday == DateTime.saturday;
      expect(a.planner.tasksOn(d).length, work ? 3 : 0, reason: '$d');
    }
  });

  test('understand first, practise next, full papers when the exam is close', () {
    Set<TaskKind> kinds(DateTime day, String level) => {
          for (var i = 0; i < 8; i++) ...planned(level, level == '3AS' ? 'SE' : '', now: day, start: DateTime(2027, 1, 3)).planner.tasksOn(addDays(day, i)).map((t) => t.kind),
        };
    expect(kinds(DateTime(2027, 1, 10), '2AM'), {TaskKind.learn, TaskKind.practise});
    expect(kinds(DateTime(2027, 2, 21), '2AM'), containsAll([TaskKind.exam, TaskKind.review]));
    expect(kinds(DateTime(2027, 5, 1), '3AS'), contains(TaskKind.official));
  });

  test('the plan stops after the exams and starts again with the school year', () {
    final a = planned('2AM', '', now: DateTime(2027, 7, 1), start: DateTime(2027, 1, 3));
    expect(a.planner.tasksOn(a.now()), isEmpty);
    expect(a.planner.tasksOn(DateTime(2027, 9, 22)), isNotEmpty);
  });

  test('ticking, moving, adding and removing', () {
    var now = DateTime(2026, 12, 29, 17);
    final a = planned('3AS', 'SE', now: now), p = a.planner, first = p.tasksOn(now).first;
    expect(p.toggle(now, first), isTrue);
    expect((p.isDone(now, first), p.doneOn(now)), (true, 1));
    expect(p.toggle(now, first), isFalse);
    expect(p.doneOn(now), 0);

    p.addTask(now, 'math', TaskKind.practise, 20);
    expect(p.tasksOn(now).length, 3);
    p.removeTask(now, p.tasksOn(now).last);
    expect(p.tasksOn(now).length, 2);
  });

  test('yesterday can be caught up once', () async {
    final a = planned('3AS', 'SE', now: DateTime(2026, 12, 28, 17));
    final yesterday = a.planner.tasksOn(a.now());
    a.planner.toggle(a.now(), yesterday.first);
    await a.store.flush();

    final b = testApp(dir: a.store.dir, now: DateTime(2026, 12, 29, 17));
    final missed = b.planner.missedYesterday();
    expect(missed.map((t) => t.id), [yesterday.last.id]);
    b.planner.moveToToday(missed);
    expect(b.planner.missedYesterday(), isEmpty);
    expect(b.planner.tasksOn(b.now()).length, 3);
    expect(b.planner.doneOn(DateTime(2026, 12, 28)), 1);
  });

  test('today keeps the same tasks and the same documents after a restart', () async {
    final a = planned('3AS', 'GE'), tasks = a.planner.tasksOn(a.now());
    final files = [for (final t in tasks) a.planner.fileFor(t)?.path];
    await a.store.flush();
    final b = testApp(dir: a.store.dir);
    expect(b.planner.tasksOn(b.now()).map((t) => t.id), tasks.map((t) => t.id));
    expect([for (final t in tasks) b.planner.fileFor(t)?.path], files);
  });

  test('a task proposes a document of the right subject, level and kind', () {
    for (final (level, stream) in choices) {
      final a = planned(level, stream);
      for (final s in planWeights(level, stream, const {}).keys) {
        for (final k in TaskKind.values) {
          final f = a.planner.fileFor(PlanTask('t$s$k', s, k, 30));
          if (f == null) continue;
          expect((f.level, f.subject), (level, s));
          if (k == TaskKind.learn || k == TaskKind.review) {
            expect(f.type, anyOf(DocType.lesson, DocType.summary));
          } else {
            expect(f.type, anyOf(DocType.test, DocType.exam, DocType.official));
          }
        }
      }
    }
  });

  test('papers written for another stream are only proposed when there is nothing else', () {
    final a = planned('3AS', 'TM'), term = a.calendar.termOf('3AS', a.now());
    StudyFile paper(int n, List<String> streams) => StudyFile.fromPath('files/3as/3as_math_se_t${term}_test_$n.pdf', forStreams: streams)!;
    String? proposed(String id) => a.planner.fileFor(PlanTask(id, 'math', TaskKind.practise, 45))?.number;
    a.library.setFiles([paper(1, ['SE']), paper(2, ['TM']), paper(3, ['SE']), paper(4, const [])]);
    expect({for (var i = 0; i < 12; i++) proposed('a$i')}, {'2', '4'});
    a.library.setFiles([paper(1, ['SE'])]);
    expect(proposed('b'), '1');
  });

  test('another document can be asked for', () {
    final a = planned('3AS', 'SE'), t = const PlanTask('x', 'math', TaskKind.practise, 45);
    final first = a.planner.fileFor(t)!.path;
    a.planner.swapFile(t);
    expect(a.planner.fileFor(t)!.path, isNot(first));
  });

  test('the month adds up', () {
    final a = planned('5AP', '', now: DateTime(2027, 1, 1, 9)), m = a.planner.month(2027, 1);
    expect(m.values.fold<int>(0, (x, e) => x + e.$2), 31 * 2);
    a.planner.toggle(a.now(), a.planner.tasksOn(a.now()).first);
    expect(a.planner.month(2027, 1).values.fold<int>(0, (x, e) => x + e.$1), 1);
    expect(a.planner.month(2027, 1).values.fold<int>(0, (x, e) => x + e.$2), 31 * 2);
  });
}
