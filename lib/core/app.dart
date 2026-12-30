import 'package:flutter/widgets.dart';

import '../ads/ad_policy.dart';
import '../ads/ad_source.dart';
import '../ads/ads.dart';
import '../ads/google_ads.dart';
import '../data/downloads.dart';
import '../data/grades.dart';
import '../data/library.dart';
import '../data/plan.dart';
import '../data/progress.dart';
import '../data/reminders.dart';
import '../data/school_calendar.dart';
import '../data/streak.dart';
import 'native.dart';
import 'settings.dart';
import 'store.dart';

/// Everything the screens need, in one place.
class App {
  App(this.store, {DateTime Function()? now, AdSource adSource = const GoogleAds()})
      : now = now ?? DateTime.now,
        settings = Settings(store) {
    library = Library(store);
    downloads = Downloads(store.dir);
    progress = Progress(store);
    streak = Streak(store, now: now);
    grades = Grades(store);
    calendar = SchoolCalendar();
    planner = Planner(store, calendar, library, progress, now: now);
    ads = Ads(AdPolicy(store, now: now), source: adSource);
    reminders = Reminders(this);
  }

  static Future<App> open() async => App(Store(await Native.filesDir()));

  final Store store;
  final DateTime Function() now;
  final Settings settings;
  late final Library library;
  late final Downloads downloads;
  late final Progress progress;
  late final Streak streak;
  late final Grades grades;
  late final SchoolCalendar calendar;
  late final Planner planner;
  late final Ads ads;
  late final Reminders reminders;

  /// Tab to show, 0 to 4. A tapped notification can change it.
  final tab = ValueNotifier<int>(0);

  /// Number of open documents: no ad may appear on top of one.
  int reading = 0;

  /// Marks are left out: only the calculator shows them, and it follows [grades] itself. Otherwise every
  /// key typed there would rebuild the other screens.
  late final Listenable changes = Listenable.merge([settings, library, progress, streak, calendar, planner, ads, reminders]);

  /// The shared services. The widget is rebuilt when any of them changes.
  static App of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.app;

  /// The same without rebuilding, for button handlers.
  static App read(BuildContext context) => context.getInheritedWidgetOfExactType<AppScope>()!.app;

  String tr(String ar, String fr, String en) => settings.tr(ar, fr, en);
  String get lang => settings.lang;
}

class AppScope extends InheritedNotifier<Listenable> {
  AppScope({super.key, required this.app, required super.child}) : super(notifier: app.changes);
  final App app;
}
