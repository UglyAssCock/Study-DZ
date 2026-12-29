import 'package:flutter/material.dart';

import '../core/app.dart';
import '../core/dates.dart';
import '../data/curriculum.dart';
import '../data/plan.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'levels.dart';
import 'reminder_row.dart';

/// The student chooses the level, the pace, the days and the difficult subjects.
class PlanSetupPage extends StatefulWidget {
  const PlanSetupPage({super.key});

  @override
  State<PlanSetupPage> createState() => _PlanSetupPageState();
}

class _PlanSetupPageState extends State<PlanSetupPage> {
  late String _level, _stream;
  late Pace _pace;
  late Set<int> _days;
  late Set<String> _weak;
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final app = App.read(context), c = app.planner.choice;
    _level = app.settings.level;
    _stream = app.settings.stream;
    _pace = c?.pace ?? Pace.steady;
    // Friday is free by default, as in Algerian schools.
    _days = {...c?.days ?? const {7, 1, 2, 3, 4, 6}};
    _weak = {...c?.weak ?? const {}};
  }

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), look = Look.of(context), lang = app.lang, minutes = PlanChoice.minutesFor(_level);
    final subjects = planWeights(_level, _stream, const {});
    final ids = subjects.keys.toList()..sort((a, b) => subjects[b]!.compareTo(subjects[a]!));
    const orange = Color(0xFFC6430B);
    Widget heading(String t, [String? more]) => Padding(
          padding: const EdgeInsets.only(top: 24, bottom: 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t, style: const TextStyle(fontSize: 18.5, height: 1.3, fontWeight: FontWeight.w800)),
            if (more != null) Text(more, style: TextStyle(fontSize: 14, height: 1.45, fontWeight: FontWeight.w500, color: look.soft)),
          ]),
        );
    return Scaffold(
      appBar: AppBar(title: Text(app.planner.exists ? app.tr('تعديل الخطة', 'Modifier le plan', 'Edit the plan') : app.tr('خطة جديدة', 'Nouveau plan', 'New plan'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
        heading(app.tr('السنة والشعبة', 'Année et filière', 'Year and stream')),
        Pop(
          onTap: () async {
            final r = await pickLevel(context, level: _level, stream: _stream, title: app.tr('السنة والشعبة', 'Année et filière', 'Year and stream'));
            if (r == null || !mounted) return;
            setState(() {
              _level = r.$1;
              _stream = r.$2;
              _weak.removeWhere((w) => !planWeights(_level, _stream, const {}).containsKey(w));
            });
          },
          color: levelOf(_level).cycle.color,
          child: Row(children: [
            Text(levelOf(_level).cycle.emoji, style: const TextStyle(fontSize: 24, height: 1.2)),
            const SizedBox(width: 10),
            Expanded(child: Text(levelLabel(_level, _stream, lang), style: const TextStyle(fontSize: 17, height: 1.35, fontWeight: FontWeight.w800, color: Colors.white))),
            const Icon(Icons.expand_more_rounded, color: Colors.white),
          ]),
        ),
        heading(app.tr('وتيرة المراجعة', 'Rythme', 'Pace')),
        Row(children: [
          for (final p in Pace.values) ...[
            if (p != Pace.light) const SizedBox(width: 10),
            Expanded(
              child: Pop(
                onTap: () => setState(() => _pace = p),
                selected: p == _pace,
                color: p == _pace ? orange : look.card,
                edge: p == _pace ? null : look.line,
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
                child: Column(children: [
                  Text(
                    switch (p) {
                      Pace.light => app.tr('خفيفة', 'Léger', 'Light'),
                      Pace.steady => app.tr('متوازنة', 'Équilibré', 'Balanced'),
                      Pace.strong => app.tr('مكثفة', 'Intensif', 'Intense'),
                    },
                    style: TextStyle(fontSize: 16, height: 1.3, fontWeight: FontWeight.w800, color: p == _pace ? Colors.white : look.ink),
                  ),
                  Text(
                    app.tr('${minutes * p.sessions} د في اليوم', '${minutes * p.sessions} min/jour', '${minutes * p.sessions} min a day'),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13.5, height: 1.4, fontWeight: FontWeight.w500, color: p == _pace ? Colors.white : look.soft),
                  ),
                ]),
              ),
            ),
          ],
        ]),
        heading(app.tr('أيام المراجعة', 'Jours de révision', 'Study days')),
        Row(children: [
          for (var i = 0; i < 7; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: Builder(builder: (context) {
                final d = i == 0 ? 7 : i, on = _days.contains(d);
                return Pop(
                  onTap: () => setState(() => on ? (_days.length > 1 ? _days.remove(d) : null) : _days.add(d)),
                  selected: on,
                  label: weekdayName(d, lang),
                  color: on ? orange : look.card,
                  edge: on ? null : look.line,
                  radius: 13,
                  depth: 3,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(weekdayName(d, lang, short: true),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.1),
                      style: TextStyle(fontSize: 13.5, height: 1.3, fontWeight: FontWeight.w800, color: on ? Colors.white : look.soft)),
                );
              }),
            ),
          ],
        ]),
        heading(app.tr('المواد الصعبة عليك', 'Tes matières difficiles', 'Subjects you find hard'), app.tr('ستظهر أكثر في خطتك. اختياري.', 'Elles reviendront plus souvent. Facultatif.', 'They will come up more often. Optional.')),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final id in ids)
            PopChip(subjectName(id, lang, _level),
                emoji: subjectOf(id).emoji,
                color: subjectOf(id).color,
                selected: _weak.contains(id),
                onTap: () => setState(() => _weak.contains(id) ? _weak.remove(id) : _weak.add(id))),
        ]),
        heading(app.tr('التذكير اليومي', 'Rappel quotidien', 'Daily reminder')),
        const ReminderRow(),
        const SizedBox(height: 28),
        PopButton(
          app.planner.exists ? app.tr('حفظ الخطة', 'Enregistrer', 'Save the plan') : app.tr('أنشئ خطتي', 'Créer mon plan', 'Create my plan'),
          color: orange,
          onTap: () {
            app.planner.choose(PlanChoice(level: _level, stream: _stream, pace: _pace, days: _days, weak: _weak, start: dayOf(app.now())));
            app.reminders.schedule();
            Navigator.pop(context);
          },
        ),
        if (app.planner.exists)
          TextButton(
            style: TextButton.styleFrom(foregroundColor: look.onWash(Brand.red)),
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (c) => AlertDialog(
                  title: Text(app.tr('حذف الخطة؟', 'Supprimer le plan ?', 'Delete the plan?')),
                  content: Text(app.tr('تبقى سلسلة أيامك والمهام المنجزة محفوظة.', 'Ta série et les tâches faites sont conservées.', 'Your streak and finished tasks are kept.')),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(c, false), child: Text(app.tr('إلغاء', 'Annuler', 'Cancel'))),
                    FilledButton(style: FilledButton.styleFrom(backgroundColor: Brand.red), onPressed: () => Navigator.pop(c, true), child: Text(app.tr('حذف', 'Supprimer', 'Delete'))),
                  ],
                ),
              );
              if (ok != true || !context.mounted) return;
              app.planner.remove();
              app.reminders.schedule();
              Navigator.pop(context);
            },
            child: Text(app.tr('حذف الخطة', 'Supprimer le plan', 'Delete the plan')),
          ),
      ]),
    );
  }
}
