import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Color;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../core/app.dart';
import '../core/dates.dart';
import '../core/native.dart';
import 'curriculum.dart';
import 'streak.dart';

/// One notification to be shown at a given time.
class PlannedReminder {
  const PlannedReminder(this.at, this.title, this.body, {this.warning = false});
  final DateTime at;
  final String title, body;

  /// "Your streak is in danger", and not the daily reminder.
  final bool warning;

  /// Always the same for the same evening, so a new plan replaces the old one day by day.
  int get id => daysBetween(DateTime(2024), at) * 2 + (warning ? 1 : 0);
}

/// Daily study reminder and "your streak is in danger" message.
///
/// The next two weeks are set each time the app is used. A student who stops using the app gets a few
/// messages and then no more.
class Reminders extends ChangeNotifier {
  Reminders(this._app) {
    final m = _app.store.section('reminders');
    on = m['on'] == true;
    hour = m['hour'] as int? ?? 18;
    minute = m['minute'] as int? ?? 0;
    _app.store.register('reminders', () => {'on': on, 'hour': hour, 'minute': minute});
    // Reaching the goal cancels tonight's warning at once, even while the student goes on reading.
    var done = _app.streak.doneToday;
    _app.streak.addListener(() {
      if (_app.streak.doneToday == done) return;
      done = !done;
      schedule();
    });
  }

  static const days = 14;
  final App _app;
  final _plugin = FlutterLocalNotificationsPlugin();
  @visibleForTesting
  static bool supported = !kIsWeb && Platform.isAndroid;
  bool _ready = false, _inSettings = false;
  bool on = false;
  int hour = 18, minute = 0;

  /// False when the phone blocks the notifications of this app. That can change at any time: in the phone's
  /// settings, or because Android takes permissions away from apps that were not used for months.
  bool _allowed = true;

  /// The reminder is on and will really appear.
  bool get active => on && _allowed;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  Future<void> start() async {
    if (!supported) return;
    try {
      await _plugin.initialize(
        const InitializationSettings(android: AndroidInitializationSettings('ic_stat_flame')),
        onDidReceiveNotificationResponse: (_) => _open(),
      );
      _ready = true;
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) _open();
      await _check();
      await schedule();
    } catch (_) {}
  }

  /// A tapped notification leads to today's tasks, or to the last documents when there is no plan.
  void _open() => _app.tab.value = _app.planner.exists ? 2 : 0;

  /// Turns the reminders on. False when the student refuses Android's permission.
  Future<bool> enable(int h, int m) async {
    hour = h;
    minute = m;
    if (supported) {
      _allowed = await _android?.requestNotificationsPermission() ?? true;
      if (!_allowed) {
        on = false;
        _changed();
        return false;
      }
    }
    on = true;
    _changed();
    await schedule();
    return true;
  }

  /// Android asks twice at most. After that, notifications can only be allowed in the phone's settings.
  void openSettings() {
    _inSettings = true;
    Native.notificationSettings();
  }

  /// The student is back in the app. Whoever has just allowed the notifications wants the reminder on.
  Future<void> resumed() async {
    if (!on && !_inSettings) return;
    await _check();
    if (_inSettings && _allowed) await enable(hour, minute);
    _inSettings = false;
  }

  Future<void> _check() async {
    if (!supported) return;
    final allowed = await _android?.areNotificationsEnabled() ?? true;
    if (allowed == _allowed) return;
    _allowed = allowed;
    notifyListeners();
  }

  Future<void> disable() async {
    on = false;
    _changed();
    await schedule();
  }

  void _changed() {
    _app.store.save();
    notifyListeners();
  }

  Future<void> _queue = Future.value();

  /// Sets the coming notifications again. Calls run one after the other, never at the same time.
  Future<void> schedule() => _queue = _queue.then((_) => _schedule());

  Future<void> _schedule() async {
    if (!_ready) return;
    try {
      // Android may close the app at any moment, also in the middle of this. What is planned therefore stays
      // until its replacement is set. Deleting everything first could leave the student without reminders.
      final wanted = on ? upcoming() : const <PlannedReminder>[];
      for (final id in (await _known()).difference({for (final r in wanted) r.id})) {
        await _plugin.cancel(id);
      }
      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          'study',
          _app.tr('تذكير المراجعة', 'Rappel de révision', 'Study reminder'),
          channelDescription: _app.tr('تذكير يومي بالمراجعة وسلسلة الأيام', 'Rappel quotidien et série de jours', 'Daily reminder and streak'),
          color: const Color(0xFF147A42),
          styleInformation: const BigTextStyleInformation(''),
        ),
      );
      for (final r in wanted) {
        await _plugin.zonedSchedule(
          r.id,
          r.title,
          r.body,
          tz.TZDateTime.from(r.at, tz.UTC),
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        );
      }
    } catch (_) {}
  }

  /// The notifications that are planned, or still shown on the phone.
  Future<Set<int>> _known() async {
    final ids = {for (final p in await _plugin.pendingNotificationRequests()) p.id};
    try {
      ids.addAll({for (final a in await _plugin.getActiveNotifications()) a.id}.whereType<int>());
    } catch (_) {}
    return ids;
  }

  /// What will be shown in the next two weeks.
  List<PlannedReminder> upcoming() {
    final now = _app.now(), today = dayOf(now), streak = _app.streak;
    final out = <PlannedReminder>[];
    DateTime at(DateTime d, int h, int m) => DateTime(d.year, d.month, d.day, h, m);
    // The day after the one that would break the streak: it can still be won back.
    final broken = streak.doneToday ? addDays(today, 1) : today;
    final rescue = streak.current >= Streak.worthSaving && streak.freezes == 0 && streak.canRepairOn(addDays(broken, 1)) ? addDays(broken, 1) : null;

    for (var i = 0; i < days; i++) {
      final day = addDays(today, i), when = at(day, hour, minute);
      if (!when.isAfter(now) || (i == 0 && streak.doneToday)) continue;
      final (title, body) = day == rescue ? _lost() : _daily(day, i);
      out.add(PlannedReminder(when, title, body));
    }
    // The evening message only makes sense on the next day that can break the streak.
    if (streak.current > 0) {
      final late = hour * 60 + minute >= 19 * 60 + 30;
      final when = late ? at(broken, 22, 0) : at(broken, 20, 45);
      if (when.isAfter(now)) out.add(PlannedReminder(when, _danger().$1, _danger().$2, warning: true));
    }
    return out..sort((a, b) => a.at.compareTo(b.at));
  }

  (String, String) _danger() {
    final n = _app.streak.current, hi = _app.settings.name;
    return (
      _app.tr('🔥 سلسلتك في خطر!', '🔥 Ta série est en danger !', '🔥 Your streak is in danger!'),
      _app.tr(
        '${hi.isEmpty ? '' : '$hi، '}بقيت دقائق قليلة لتحافظ على سلسلتك: ${streakDays(n, 'ar')}. الفنك ينتظرك!',
        '${hi.isEmpty ? '' : '$hi, '}quelques minutes suffisent pour garder tes ${countDays(n, 'fr')}. Le fennec t\'attend !',
        '${hi.isEmpty ? '' : '$hi, '}a few minutes will save your ${countDays(n, 'en')}. The fennec is waiting!',
      ),
    );
  }

  (String, String) _lost() {
    final n = _app.streak.current;
    return (
      _app.tr('🦊 يمكنك استرجاع سلسلتك', '🦊 Ta série peut revenir', '🦊 You can get your streak back'),
      _app.tr('انقطعت أمس سلسلة ${countDays(n, 'ar')}. افتح التطبيق اليوم وأكملها من حيث توقفت.', 'Ta série de ${countDays(n, 'fr')} s\'est arrêtée hier. Ouvre l\'application aujourd\'hui pour la reprendre.',
          'Your streak of ${countDays(n, 'en')} ended yesterday. Open the app today to carry on.'),
    );
  }

  (String, String) _daily(DateTime day, int i) {
    final level = _app.settings.level, lang = _app.lang;
    final national = _app.calendar.nationalExam(level, day), term = _app.calendar.nextTermExam(level, day);
    for (final e in [national, term]) {
      if (e == null) continue;
      final left = daysBetween(day, e.start);
      if (const {100, 60, 30, 14, 7, 3, 1}.contains(left)) {
        final t = e.title.of(lang);
        return (
          _app.tr('⏳ $t بعد ${countDays(left, 'ar')}', '⏳ $t dans ${countDays(left, 'fr')}', '⏳ $t in ${countDays(left, 'en')}'),
          _app.tr('خطوة صغيرة اليوم تصنع الفرق. افتح خطتك وابدأ.', 'Un petit pas aujourd\'hui fait la différence. Ouvre ton plan.',
              'A small step today makes the difference. Open your plan.'),
        );
      }
    }
    if (i == days - 1) {
      return (
        _app.tr('🦊 اشتقنا إليك', '🦊 Tu nous manques', '🦊 We miss you'),
        _app.tr('لن نزعجك أكثر. عندما تكون جاهزاً، خطتك ودروسك في انتظارك.', 'On ne te dérangera plus. Ton plan t\'attend quand tu veux.',
            'We will stop here. Your plan is waiting whenever you are ready.'),
      );
    }
    final tasks = _app.planner.exists ? _app.planner.tasksOn(day) : const [];
    if (tasks.isNotEmpty) {
      final names = {for (final t in tasks) subjectName(t.subject as String, lang, level)}.join(lang == 'ar' ? '، ' : ', ');
      final minutes = tasks.fold<int>(0, (a, t) => a + (t.minutes as int));
      return (
        _app.tr('📚 خطة اليوم جاهزة', '📚 Ton plan du jour est prêt', '📚 Today\'s plan is ready'),
        _app.tr('$names · $minutes دقيقة', '$names · $minutes min', '$names · $minutes min'),
      );
    }
    final pool = [
      (
        _app.tr('📖 وقت المراجعة', '📖 C\'est l\'heure de réviser', '📖 Time to study'),
        _app.tr('${_app.streak.goalMinutes} دقيقة اليوم أفضل من ساعات في آخر أسبوع.', '${_app.streak.goalMinutes} minutes aujourd\'hui valent mieux que des heures la veille.',
            '${_app.streak.goalMinutes} minutes today beat hours at the last moment.')
      ),
      (
        _app.tr('🦊 الفنك جاهز، وأنت؟', '🦊 Le fennec est prêt, et toi ?', '🦊 The fennec is ready. Are you?'),
        _app.tr('ملخص واحد أو تمرين واحد يكفي ليوم ناجح.', 'Un résumé ou un exercice suffit pour une bonne journée.', 'One summary or one exercise is enough for a good day.')
      ),
      (
        _app.tr('✏️ تمرين صغير؟', '✏️ Un petit exercice ?', '✏️ One small exercise?'),
        _app.tr('اختر فرضاً مع الحل وجرّب نفسك.', 'Choisis un devoir corrigé et teste-toi.', 'Pick a test with its solution and try it.')
      ),
    ];
    return pool[(day.day + day.month) % pool.length];
  }
}

/// "8 أيام متتالية", "12 يوماً متتالياً".
String streakDays(int n, String lang) {
  final days = countDays(n, lang);
  if (lang == 'fr') return n == 1 ? days : '$days d\'affilée';
  if (lang == 'en') return n == 1 ? days : '$days in a row';
  if (n == 1) return days;
  if (n == 2) return 'يومان متتاليان';
  return days.endsWith('أيام') ? '$days متتالية' : days.endsWith('يوماً') ? '$days متتالياً' : '$days متتالٍ';
}

/// The word without the number, for large figures.
String withoutNumber(String text) => text.replaceFirst(RegExp(r'^\d+ '), '');

/// "3 أيام", "يومين", "1 jour"...
String countDays(int n, String lang) {
  if (lang == 'fr') return n == 1 ? '1 jour' : '$n jours';
  if (lang == 'en') return n == 1 ? '1 day' : '$n days';
  if (n == 1) return 'يوم واحد';
  if (n == 2) return 'يومين';
  final r = n % 100;
  return r >= 3 && r <= 10 ? '$n أيام' : r == 0 ? '$n يوم' : r >= 11 ? '$n يوماً' : '$n يوم';
}

/// "4 ملفات", "ملفان", "250 ملفاً"...
String countFiles(int n, String lang) {
  if (lang == 'fr') return n == 1 ? '1 fichier' : '$n fichiers';
  if (lang == 'en') return n == 1 ? '1 file' : '$n files';
  if (n == 1) return 'ملف واحد';
  if (n == 2) return 'ملفان';
  final r = n % 100;
  return r >= 3 && r <= 10 ? '$n ملفات' : r >= 11 ? '$n ملفاً' : '$n ملف';
}
