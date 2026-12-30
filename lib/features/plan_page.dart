import 'package:flutter/material.dart';

import '../core/app.dart';
import '../core/dates.dart';
import '../data/curriculum.dart';
import '../data/school_calendar.dart';
import '../ui/fennec.dart';
import '../ui/symbol.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'filter_bar.dart';
import 'home_page.dart';
import 'levels.dart';
import 'plan_setup.dart';
import 'plan_widgets.dart';

const _orange = Brand.ember;

/// "My plan": day, week and month.
class PlanPage extends StatefulWidget {
  const PlanPage({super.key});

  @override
  State<PlanPage> createState() => _PlanPageState();
}

class _PlanPageState extends State<PlanPage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final app = App.of(context);
    if (!app.planner.exists) return const _NoPlan();
    return Scaffold(
      appBar: AppBar(
        title: Text(app.tr('خطتي', 'Mon plan', 'My plan')),
        actions: [
          IconButton(
            tooltip: app.tr('تعديل الخطة', 'Modifier le plan', 'Edit the plan'),
            onPressed: () => openPage(context, const PlanSetupPage()),
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 4),
          child: Segments(
            labels: [app.tr('اليوم', 'Jour', 'Day'), app.tr('الأسبوع', 'Semaine', 'Week'), app.tr('الشهر', 'Mois', 'Month')],
            index: _tab,
            color: _orange,
            onChanged: (i) => setState(() => _tab = i),
          ),
        ),
        Expanded(
          child: switch (_tab) { 0 => const _Day(), 1 => const _Week(), _ => const _Month() },
        ),
      ]),
    );
  }
}

class _NoPlan extends StatelessWidget {
  const _NoPlan();

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), look = Look.of(context), stream = app.settings.stream.isNotEmpty;
    return Scaffold(
      appBar: AppBar(title: Text(app.tr('خطتي', 'Mon plan', 'My plan'))),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            const Fennec(size: 130, cap: true),
            const SizedBox(height: 16),
            Text(app.tr('خطة مراجعة على مقاسك', 'Un plan de révision pour toi', 'A study plan made for you'),
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 23, height: 1.35, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(
              app.tr(
                'اختر سنتك${stream ? ' وشعبتك' : ''} وأيامك، وتحصل على مهام اليوم والأسبوع والشهر. المواد ذات المعامل الكبير تتكرر أكثر، وعند اقتراب الاختبارات تزيد التمارين.',
                'Choisis ton année${stream ? ', ta filière' : ''} et tes jours : tu obtiens les tâches du jour, de la semaine et du mois. Les gros coefficients reviennent plus souvent, et les exercices augmentent avant les examens.',
                'Choose your year${stream ? ', stream' : ''} and days to get tasks for the day, week and month. Bigger coefficients come up more often, and practice increases before exams.',
              ),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15.5, height: 1.6, fontWeight: FontWeight.w500, color: look.soft),
            ),
            const SizedBox(height: 24),
            PopButton(app.tr('أنشئ خطتي', 'Créer mon plan', 'Create my plan'), color: _orange, icon: Icons.event_available_rounded, onTap: () => openPage(context, const PlanSetupPage())),
          ]),
        ),
      ),
    );
  }
}

class _Day extends StatelessWidget {
  const _Day();

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), look = Look.of(context), now = app.now(), s = app.settings, choice = app.planner.choice!;
    final tasks = app.planner.tasksOn(now), done = tasks.where((t) => app.planner.isDone(now, t)).length;
    final missed = app.planner.missedYesterday();
    final other = choice.level != s.level || choice.stream != s.stream;
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
      if (other) ...[
        Pop(
          onTap: () => openPage(context, const PlanSetupPage()),
          color: look.wash(Brand.gold),
          edge: Brand.gold,
          child: Text(
            app.tr('هذه الخطة لمستوى ${levelLabel(choice.level, choice.stream, 'ar')}. اضغط لتحديثها إلى ${levelLabel(s.level, s.stream, 'ar')}.', 'Ce plan est pour ${levelLabel(choice.level, choice.stream, 'fr')}. Touche pour passer à ${levelLabel(s.level, s.stream, 'fr')}.', 'This plan is for ${levelLabel(choice.level, choice.stream, 'en')}. Tap to change it to ${levelLabel(s.level, s.stream, 'en')}.'),
            style: const TextStyle(fontSize: 15, height: 1.45, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 14),
      ],
      Row(children: [
        Ring(tasks.isEmpty ? 0 : done / tasks.length,
            size: 78,
            stroke: 10,
            color: _orange,
            child: Text(tasks.isEmpty ? '–' : '$done/${tasks.length}', textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800))),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${weekdayName(now.weekday, app.lang)} ${shortDate(now, app.lang)}', style: const TextStyle(fontSize: 20, height: 1.35, fontWeight: FontWeight.w800)),
            Text(
              tasks.isEmpty
                  ? app.tr('يوم راحة في خطتك', 'Jour de repos', 'A rest day in your plan')
                  : done == tasks.length
                      ? app.tr('أنهيت كل شيء، أحسنت!', 'Tout est fait, bravo !', 'All done, well done!')
                      : app.tr('${tasks.where((t) => !app.planner.isDone(now, t)).fold<int>(0, (a, t) => a + t.minutes)} دقيقة متبقية', 'Encore ${tasks.where((t) => !app.planner.isDone(now, t)).fold<int>(0, (a, t) => a + t.minutes)} min', '${tasks.where((t) => !app.planner.isDone(now, t)).fold<int>(0, (a, t) => a + t.minutes)} min left'),
              style: TextStyle(fontSize: 15, height: 1.45, fontWeight: FontWeight.w500, color: look.soft),
            ),
          ]),
        ),
      ]),
      const SizedBox(height: 16),
      for (final t in tasks) Padding(padding: const EdgeInsets.only(bottom: 10), child: TaskLine(day: now, task: t, actions: true)),
      if (tasks.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: FennecSays(app.tr('استرح اليوم، أو أضف مهمة إن أردت.', 'Repose-toi, ou ajoute une tâche.', 'Take a rest, or add a task.'), mood: Mood.sleepy),
        ),
      const SizedBox(height: 4),
      PopButton(app.tr('إضافة مهمة', 'Ajouter une tâche', 'Add a task'), icon: Icons.add_rounded, color: look.card, textColor: look.ink, onTap: () => addTask(context, now)),
      if (missed.isNotEmpty) ...[
        const SizedBox(height: 18),
        Pop(
          child: Row(children: [
            Icon(Icons.history_toggle_off_rounded, size: 30, color: look.onWash(_orange)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                app.tr(
                  'لم تكتمل بالأمس: ${missed.map((t) => subjectName(t.subject, 'ar', choice.level)).toSet().join('، ')}',
                  'Pas terminé hier : ${missed.map((t) => subjectName(t.subject, 'fr', choice.level)).toSet().join(', ')}',
                  'Not finished yesterday: ${missed.map((t) => subjectName(t.subject, 'en', choice.level)).toSet().join(', ')}',
                ),
                style: const TextStyle(fontSize: 14.5, height: 1.45, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 8),
            PopButton(app.tr('انقلها لليوم', 'Reporter', 'Move here'), small: true, wide: false, color: _orange, onTap: () => app.planner.moveToToday(missed)),
          ]),
        ),
      ],
    ]);
  }
}

class _Week extends StatefulWidget {
  const _Week();

  @override
  State<_Week> createState() => _WeekState();
}

class _WeekState extends State<_Week> {
  int _offset = 0;

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), look = Look.of(context), today = dayOf(app.now()), first = addDays(weekStart(today), _offset * 7);
    final level = app.planner.choice!.level;
    var planned = 0, done = 0;
    for (var i = 0; i < 7; i++) {
      final d = addDays(first, i), t = app.planner.tasksOn(d);
      planned += t.length;
      done += t.where((x) => app.planner.isDone(d, x)).length;
    }
    return ListView(padding: const EdgeInsets.fromLTRB(16, 6, 16, 24), children: [
      _Stepper(
        title: _offset == 0
            ? app.tr('هذا الأسبوع', 'Cette semaine', 'This week')
            : '${shortDate(first, app.lang)} – ${shortDate(addDays(first, 6), app.lang)}',
        subtitle: planned == 0 ? null : app.tr('أُنجز $done من $planned', 'Faites : $done sur $planned', '$done of $planned done'),
        onBack: _offset > -8 ? () => setState(() => _offset--) : null,
        onNext: _offset < 26 ? () => setState(() => _offset++) : null,
      ),
      const SizedBox(height: 8),
      for (var i = 0; i < 7; i++)
        Builder(builder: (context) {
          final d = addDays(first, i), tasks = app.planner.tasksOn(d), isToday = d == today;
          final events = app.calendar.events.where((e) => e.concerns(level) && !d.isBefore(e.start) && !d.isAfter(e.end)).toList();
          return Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: Pop(
              onTap: () => showDay(context, d),
              border: isToday ? _orange : null,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                SizedBox(
                  width: 66,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    FitText(weekdayName(d.weekday, app.lang),
                        alignment: AlignmentDirectional.centerStart,
                        style: TextStyle(fontSize: 14, height: 1.3, fontWeight: FontWeight.w700, color: isToday ? look.onWash(_orange) : look.soft)),
                    Text('${d.day}', style: TextStyle(fontSize: 24, height: 1.15, fontWeight: FontWeight.w800, color: isToday ? look.onWash(_orange) : look.ink)),
                  ]),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    for (final e in events) Padding(padding: const EdgeInsets.only(bottom: 5), child: Tag(e.title.of(app.lang), color: eventColor(e), icon: eventIcon(e), solid: true)),
                    if (tasks.isEmpty && events.isEmpty)
                      Text(d.isBefore(today) ? '–' : app.tr('راحة', 'Repos', 'Rest'), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: look.soft)),
                    Wrap(spacing: 6, runSpacing: 6, children: [
                      for (final t in tasks)
                        Tag(
                          subjectName(t.subject, app.lang, level),
                          color: subjectOf(t.subject).color,
                          icon: app.planner.isDone(d, t) ? Icons.check_circle_rounded : kindIcon(t.kind),
                        ),
                    ]),
                  ]),
                ),
              ]),
            ),
          );
        }),
    ]);
  }
}

class _Month extends StatefulWidget {
  const _Month();

  @override
  State<_Month> createState() => _MonthState();
}

class _MonthState extends State<_Month> {
  int _offset = 0;

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), look = Look.of(context), today = dayOf(app.now()), level = app.planner.choice!.level;
    final first = DateTime(today.year, today.month + _offset), days = DateTime(first.year, first.month + 1, 0).day, lead = first.weekday % 7;
    final events = app.calendar.inMonth(level, first.year, first.month), subjects = app.planner.month(first.year, first.month).entries.toList()
      ..sort((a, b) => b.value.$2.compareTo(a.value.$2));
    SchoolEvent? eventOn(DateTime d) => events.where((e) => !d.isBefore(e.start) && !d.isAfter(e.end)).firstOrNull;
    return ListView(padding: const EdgeInsets.fromLTRB(16, 6, 16, 24), children: [
      _Stepper(
        title: '${monthName(first.month, app.lang)} ${first.year}',
        onBack: _offset > -6 ? () => setState(() => _offset--) : null,
        onNext: _offset < 9 ? () => setState(() => _offset++) : null,
      ),
      const SizedBox(height: 8),
      Pop(
        padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
        child: Column(children: [
          Row(children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: FitText(weekdayName(i, app.lang, short: true),
                    textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.1),
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: look.soft)),
              ),
          ]),
          const SizedBox(height: 6),
          for (var row = 0; row * 7 < lead + days; row++)
            Row(children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: Builder(builder: (context) {
                    final n = row * 7 + i - lead + 1;
                    if (n < 1 || n > days) return const SizedBox(height: 50);
                    final d = DateTime(first.year, first.month, n), tasks = app.planner.tasksOn(d), done = app.planner.doneOn(d), e = eventOn(d);
                    return _DayCell(
                      day: n,
                      isToday: d == today,
                      event: e,
                      planned: tasks.length,
                      done: done,
                      label: [longDate(d, app.lang), if (e != null) e.title.of(app.lang), if (tasks.isNotEmpty) '$done/${tasks.length}'].join('، '),
                      onTap: () => showDay(context, d),
                    );
                  }),
                ),
            ]),
        ]),
      ),
      if (events.isNotEmpty) ...[
        const SizedBox(height: 18),
        SectionTitle(app.tr('مواعيد الشهر', 'Dates du mois', 'Dates this month')),
        const SizedBox(height: 8),
        for (final e in events)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: eventColor(e), borderRadius: BorderRadius.circular(12)),
                child: Icon(eventIcon(e), color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(e.title.of(app.lang), style: const TextStyle(fontSize: 15.5, height: 1.35, fontWeight: FontWeight.w800)),
                  Text(
                    [
                      e.start == e.end ? longDate(e.start, app.lang) : '${shortDate(e.start, app.lang)} – ${shortDate(e.end, app.lang)}',
                      if (!e.confirmed) app.tr('غير مؤكد', 'non confirmé', 'not confirmed'),
                    ].join(' · '),
                    style: TextStyle(fontSize: 14, height: 1.4, fontWeight: FontWeight.w500, color: look.soft),
                  ),
                ]),
              ),
            ]),
          ),
      ],
      if (subjects.isNotEmpty) ...[
        const SizedBox(height: 14),
        SectionTitle(app.tr('أهداف الشهر', 'Objectifs du mois', 'Goals this month')),
        const SizedBox(height: 8),
        Pop(
          child: Column(children: [
            for (final (i, e) in subjects.indexed) ...[
              if (i > 0) const SizedBox(height: 12),
              Row(children: [
                Symbol(subjectOf(e.key).emoji, size: 19, color: look.ink),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text(subjectName(e.key, app.lang, level), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.5, height: 1.4, fontWeight: FontWeight.w700))),
                      Text(app.tr('${e.value.$1} من ${e.value.$2} حصة', '${e.value.$1} / ${e.value.$2} séances', '${e.value.$1} of ${e.value.$2} sessions'), style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500, color: look.soft)),
                    ]),
                    const SizedBox(height: 3),
                    Bar(e.value.$2 == 0 ? 0 : e.value.$1 / e.value.$2, height: 9, color: subjectOf(e.key).color),
                  ]),
                ),
              ]),
            ],
          ]),
        ),
      ],
    ]);
  }
}

Color eventColor(SchoolEvent e) => switch (e.kind) {
      'bac' || 'bem' => Brand.red,
      'term_exam' => const Color(0xFF7440D6),
      'mock' => const Color(0xFFB4520F),
      'holiday' => const Color(0xFF0B7F73),
      _ => const Color(0xFF2C5FE0),
    };

IconData eventIcon(SchoolEvent e) => switch (e.kind) {
      'bac' || 'bem' => Icons.emoji_events_rounded,
      'term_exam' || 'mock' => Icons.assignment_rounded,
      'holiday' => Icons.beach_access_rounded,
      _ => Icons.event_rounded,
    };

class _DayCell extends StatelessWidget {
  const _DayCell({required this.day, required this.isToday, required this.event, required this.planned, required this.done, required this.label, required this.onTap});
  final int day, planned, done;
  final bool isToday;
  final SchoolEvent? event;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context), all = planned > 0 && done >= planned, e = event;
    final bg = e != null ? eventColor(e) : all ? Brand.greenBright : null;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          height: 46,
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(13),
            border: isToday ? Border.all(color: bg == null ? _orange : look.ink, width: 2.4) : null,
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text('$day',
                textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.15),
                style: TextStyle(fontSize: 15.5, height: 1.15, fontWeight: FontWeight.w800, color: bg != null ? (all && e == null ? Brand.ink : Colors.white) : look.ink)),
            const SizedBox(height: 3),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < planned.clamp(0, 4); i++)
                Container(
                  width: 6,
                  height: 6,
                  margin: const EdgeInsets.symmetric(horizontal: 1),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: bg != null ? (all && e == null ? Brand.ink : Colors.white) : i < done ? Brand.greenBright : look.soft.withOpacity(.45),
                  ),
                ),
              if (planned == 0) const SizedBox(height: 6),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.title, this.subtitle, required this.onBack, required this.onNext});
  final String title;
  final String? subtitle;
  final VoidCallback? onBack, onNext;

  @override
  Widget build(BuildContext context) {
    final app = App.of(context);
    return Row(children: [
      IconButton(tooltip: app.tr('السابق', 'Précédent', 'Previous'), onPressed: onBack, icon: const Icon(Icons.chevron_left_rounded, size: 30)),
      Expanded(
        child: Column(children: [
          Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18.5, height: 1.35, fontWeight: FontWeight.w800)),
          if (subtitle != null) Text(subtitle!, style: TextStyle(fontSize: 14, height: 1.35, fontWeight: FontWeight.w500, color: Look.of(context).soft)),
        ]),
      ),
      IconButton(tooltip: app.tr('التالي', 'Suivant', 'Next'), onPressed: onNext, icon: const Icon(Icons.chevron_right_rounded, size: 30)),
    ]);
  }
}

/// The tasks of any day, with the possibility to add one.
Future<void> showDay(BuildContext context, DateTime day) => showSheet<void>(context, (_) => _DaySheet(day));

class _DaySheet extends StatelessWidget {
  const _DaySheet(this.day);
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), look = Look.of(context), tasks = app.planner.tasksOn(day), today = dayOf(app.now());
    final level = app.planner.choice?.level ?? app.settings.level;
    final events = app.calendar.events.where((e) => e.concerns(level) && !day.isBefore(e.start) && !day.isAfter(e.end));
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('${weekdayName(day.weekday, app.lang)} ${longDate(day, app.lang)}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, height: 1.35, fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        for (final e in events)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Center(child: Tag(e.title.of(app.lang), color: eventColor(e), icon: eventIcon(e), solid: true)),
          ),
        for (final t in tasks) Padding(padding: const EdgeInsets.only(bottom: 10), child: TaskLine(day: day, task: t, actions: true)),
        if (tasks.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              day.isBefore(today) ? app.tr('لم تُسجَّل مهام في هذا اليوم.', 'Aucune tâche ce jour-là.', 'No tasks were done that day.') : app.tr('لا مهام في هذا اليوم.', 'Rien de prévu ce jour-là.', 'Nothing planned that day.'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w500, color: look.soft),
            ),
          ),
        if (!day.isBefore(today)) PopButton(app.tr('إضافة مهمة', 'Ajouter une tâche', 'Add a task'), icon: Icons.add_rounded, color: _orange, onTap: () => addTask(context, day)),
      ]),
    );
  }
}
