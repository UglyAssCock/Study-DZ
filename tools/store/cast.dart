import 'dart:io';

import 'package:study_dz/core/app.dart';
import 'package:study_dz/data/plan.dart';

import '../../test/support.dart';

/// The saved streak: [days] days in a row, up to today or, while today's goal is still [open], up to yesterday.
void streakFile(Directory dir, DateTime today, {int days = 9, bool open = false}) {
  String key(DateTime d) => '${d.year}-${'${d.month}'.padLeft(2, '0')}-${'${d.day}'.padLeft(2, '0')}';
  final list = [for (var i = 0; i < days; i++) '"${key(DateTime(today.year, today.month, today.day - i - (open ? 1 : 0)))}"'].join(',');
  final minutes = open ? '' : '"${key(today)}":1500';
  File('${dir.path}/study_dz_v7_state.json').writeAsStringSync('{"streak":{"goal":15,"freezes":1,"best":12,"days":{$minutes},"done":[$list],"frozen":[]}}');
}

/// A student whose plan began nine days ago, and who has done nearly all of it since.
App student(DateTime now, String level, String stream, {String name = 'سارة', Pace pace = Pace.steady, int streak = 9, bool open = false}) {
  final dir = tempDir(), start = now.subtract(const Duration(days: 9));
  streakFile(dir, now, days: streak, open: open);
  var clock = start;
  final app = testApp(clock: () => clock, dir: dir, setUp: (a) {
    a.settings.update((s) {
      s
        ..onboarded = true
        ..guide = 99
        ..name = name
        ..girl = true
        ..lang = 'ar'
        ..theme = 'light'
        ..level = level
        ..stream = stream;
    });
    a.planner.choose(PlanChoice(level: level, stream: stream, pace: pace, days: const {1, 2, 3, 4, 6, 7}, weak: const {'math'}, start: start));
  });
  for (; clock.isBefore(now); clock = clock.add(const Duration(days: 1))) {
    for (final (i, t) in app.planner.tasksOn(clock).indexed) {
      if (i < 2 || clock.day != 4) app.planner.toggle(clock, t);
    }
  }
  return app;
}
