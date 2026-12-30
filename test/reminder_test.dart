import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_dz/data/reminders.dart';
import 'package:study_dz/features/reminder_row.dart';

import 'support.dart';

const _channel = MethodChannel('dexterous.com/flutter/local_notifications');

/// Android's list of planned notifications. It outlives the app.
class FakePhone {
  final planned = <int>{}, shown = <int>{};

  /// The app is closed after this number of calls: Android answers no more.
  int? closedAfter;
  int calls = 0;

  Future<Object?> answer(MethodCall call) {
    if (calls++ >= (closedAfter ?? 1 << 30)) return Completer<Object?>().future;
    final args = call.arguments;
    switch (call.method) {
      case 'zonedSchedule':
        planned.add((args as Map)['id'] as int);
      case 'cancel':
        planned.remove((args as Map)['id']);
        shown.remove(args['id']);
      case 'cancelAll':
        planned.clear();
        shown.clear();
      case 'pendingNotificationRequests':
        return Future.value([for (final id in planned) {'id': id, 'title': '', 'body': '', 'payload': ''}]);
      case 'getActiveNotifications':
        return Future.value([for (final id in shown) {'id': id}]);
      case 'getNotificationAppLaunchDetails':
        return Future.value();
    }
    return Future.value(true);
  }
}

void main() {
  test('closing the app in the middle of a new plan never loses a reminder', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    Reminders.supported = true;
    addTearDown(() => Reminders.supported = false);
    final phone = FakePhone(), messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_channel, phone.answer);
    addTearDown(() => messenger.setMockMethodCallHandler(_channel, null));
    // Tomorrow morning, because the notification package refuses times that are already over.
    final dir = tempDir(), real = DateTime.now(), now = DateTime(real.year, real.month, real.day + 1, 8);

    var app = testApp(now: now, dir: dir, files: false);
    app.settings.update((s) => s.level = '3AS');
    await app.reminders.start();
    await app.reminders.enable(18, 0);
    await app.store.flush();
    final days = {...phone.planned};
    expect(days.length, Reminders.days);

    // A start of the app sets the reminders again. Close it after every possible number of steps.
    phone.calls = 0;
    app = testApp(now: now, dir: dir, files: false);
    await app.reminders.start();
    final steps = phone.calls;
    expect(steps, greaterThan(Reminders.days));
    for (var n = 0; n < steps; n++) {
      phone
        ..calls = 0
        ..closedAfter = n;
      unawaited(testApp(now: now, dir: dir, files: false).reminders.start());
      await Future<void>.delayed(const Duration(milliseconds: 4));
      expect(phone.planned, days, reason: 'closed after $n steps');
    }

    // The goal of the day is reached: nothing more today. What is still shown on the phone goes too.
    phone
      ..closedAfter = null
      ..shown.add(7);
    app.streak.add(const Duration(minutes: 20));
    await app.reminders.schedule();
    final today = PlannedReminder(now, '', '').id;
    expect(phone.planned, isNot(contains(today)));
    expect(phone.planned, containsAll(days.difference({today})));
    expect(phone.shown, isEmpty);

    await app.reminders.disable();
    expect(phone.planned, isEmpty);
  });

  testWidgets('a refused reminder leads to the phone\'s settings and back', (t) async {
    Reminders.supported = true;
    addTearDown(() => Reminders.supported = false);
    final asked = <String>[];
    var allowed = false;
    mockAndroid(t, answers: {
      'notificationSettings': (_) {
        asked.add('settings');
        return true;
      },
    });
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel, (call) async {
      asked.add(call.method);
      return allowed;
    });
    final app = testApp(setUp: (a) {
      a.settings.update((s) {
        s.onboarded = true;
        s.level = '3AS';
        s.stream = 'SE';
        s.guide = 99;
      });
    });
    await pumpApp(t, app);
    app.tab.value = 4;
    await settle(t);

    Future<void> askAndOpenSettings() async {
      asked.clear();
      await t.tap(find.text('ذكّرني بالمراجعة'));
      await settle(t);
      expect(app.reminders.on, isFalse);
      await t.tap(find.text('السماح بها'));
      await settle(t);
      expect(asked, ['requestNotificationsPermission', 'settings']);
    }

    Future<void> leaveAndComeBack() async {
      for (final s in const [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused, AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
        t.binding.handleAppLifecycleStateChanged(s);
      }
      await settle(t);
    }

    await askAndOpenSettings();
    await leaveAndComeBack();
    expect(app.reminders.on, isFalse, reason: 'the student changed nothing there');
    expect(asked.last, 'areNotificationsEnabled', reason: 'coming back must not ask the question again');

    await askAndOpenSettings();
    allowed = true;
    await leaveAndComeBack();
    expect(app.reminders.on, isTrue);

    // The phone may block the notifications later. The switch must not promise reminders that never come.
    Switch shown() => t.widget<Switch>(find.descendant(of: find.byType(ReminderRow), matching: find.byType(Switch)));
    expect(shown().value, isTrue);
    allowed = false;
    await leaveAndComeBack();
    expect(shown().value, isFalse);
    allowed = true;
    await leaveAndComeBack();
    expect(shown().value, isTrue, reason: 'allowed again, and the student never switched it off');

    app.reminders.disable();
    asked.clear();
    await leaveAndComeBack();
    expect(app.reminders.on, isFalse, reason: 'a reminder that was switched off stays off');
    expect(asked, isEmpty);
  });
}
