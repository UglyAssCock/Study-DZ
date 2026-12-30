import 'package:flutter/material.dart';

import '../core/app.dart';
import '../core/dates.dart';
import '../data/curriculum.dart';
import '../data/plan.dart';
import '../data/streak.dart';
import '../data/study_file.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'celebrate.dart';
import 'viewer.dart';

String kindLabel(App app, TaskKind k, {bool hasFile = true}) => switch (k) {
      TaskKind.learn => hasFile
          ? app.tr('افهم الدرس', 'Comprendre le cours', 'Understand the lesson')
          : app.tr('راجع الدرس من كراسك', 'Revoir le cours dans ton cahier', 'Review the lesson in your notebook'),
      TaskKind.practise => app.tr('حلّ فرضاً', 'Faire un devoir', 'Do a test paper'),
      TaskKind.exam => app.tr('حلّ اختباراً كاملاً', 'Faire une composition', 'Do a full exam'),
      TaskKind.official => app.tr('حلّ موضوعاً رسمياً', 'Faire un sujet officiel', 'Do an official paper'),
      TaskKind.review => hasFile
          ? app.tr('راجع الملخص', 'Revoir le résumé', 'Review the summary')
          : app.tr('راجع أخطاءك السابقة', 'Revoir tes erreurs', 'Go over your mistakes'),
    };

IconData kindIcon(TaskKind k) => switch (k) {
      TaskKind.learn => Icons.menu_book_rounded,
      TaskKind.practise => Icons.edit_note_rounded,
      TaskKind.exam => Icons.assignment_rounded,
      TaskKind.official => Icons.emoji_events_rounded,
      TaskKind.review => Icons.replay_rounded,
    };

/// Ticks a task of today or takes it back, and celebrates when this reaches the daily goal.
Future<void> toggleTask(BuildContext context, PlanTask t) async {
  final app = App.read(context), time = Duration(minutes: t.minutes);
  if (app.planner.toggle(app.now(), t)) {
    final StudyResult r = app.streak.add(time);
    if (r.goalReached) await celebrate(context, r);
  } else {
    app.streak.takeBack(time);
  }
}

/// One task: tick box, subject, what to do and the suggested document.
class TaskLine extends StatelessWidget {
  const TaskLine({super.key, required this.day, required this.task, this.actions = false});
  final DateTime day;
  final PlanTask task;

  /// Shows the menu to change the document or remove the task.
  final bool actions;

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), look = Look.of(context), s = subjectOf(task.subject), lang = app.lang;
    final level = app.planner.choice?.level, today = dayKey(day) == dayKey(app.now());
    final done = app.planner.isDone(day, task);
    final StudyFile? file = app.planner.fileFor(task);
    final name = subjectName(s.id, lang, level);
    void toggle() => toggleTask(context, task);
    return Row(children: [
      Semantics(
        checked: done,
        button: true,
        label: name,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: today ? toggle : null,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(end: 10, top: 6, bottom: 6),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: easeOutStrong,
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: done ? Brand.greenBright : look.card,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: done ? Brand.greenBright : today ? look.onWash(s.color).withOpacity(.6) : look.line, width: 2.4),
              ),
              child: done ? const Icon(Icons.check_rounded, color: Colors.white, size: 24) : null,
            ),
          ),
        ),
      ),
      Expanded(
        child: Pop(
          onTap: file == null ? (today ? toggle : null) : () => openFile(context, file, task: today && !done ? task : null),
          color: look.wash(s.color),
          edge: look.onWash(s.color).withOpacity(.3),
          radius: 15,
          depth: 3,
          padding: const EdgeInsetsDirectional.fromSTEB(11, 8, 6, 8),
          child: Row(children: [
            Icon(kindIcon(task.kind), size: 25, color: look.onWash(s.color)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                WordText(
                  name,
                  maxLines: 2,
                  style: TextStyle(
                    fontSize: 15.5,
                    height: 1.3,
                    fontWeight: FontWeight.w800,
                    color: look.onWash(s.color),
                    decoration: done ? TextDecoration.lineThrough : null,
                    decorationThickness: 2,
                  ),
                ),
                Text(
                  '${kindLabel(app, task.kind, hasFile: file != null)} · ${app.tr('${task.minutes} د', '${task.minutes} min', '${task.minutes} min')}',
                  style: TextStyle(fontSize: 13.5, height: 1.35, fontWeight: FontWeight.w700, color: look.ink),
                ),
                if (file != null)
                  Text(
                    // The subject is already in large letters above.
                    file.isOfficial
                        ? '${file.exam(lang)} ${file.year}'
                        : [file.title(lang), if (file.school.isNotEmpty) file.school, if (file.yearLabel.isNotEmpty) file.yearLabel].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, height: 1.35, fontWeight: FontWeight.w500, color: look.soft),
                  ),
              ]),
            ),
            if (actions)
              PopupMenuButton<int>(
                tooltip: app.tr('خيارات المهمة', 'Options', 'Task options'),
                icon: Icon(Icons.more_vert_rounded, color: look.soft),
                onSelected: (v) => v == 0 ? app.planner.swapFile(task) : app.planner.removeTask(day, task),
                itemBuilder: (_) => [
                  if (file != null) PopupMenuItem(value: 0, child: Text(app.tr('اقترح ملفاً آخر', 'Proposer un autre fichier', 'Suggest another file'))),
                  if (task.extra) PopupMenuItem(value: 1, child: Text(app.tr('حذف المهمة', 'Supprimer la tâche', 'Delete the task'))),
                ],
              )
            else if (file != null)
              Icon(Icons.play_circle_fill_rounded, size: 28, color: look.onWash(s.color)),
          ]),
        ),
      ),
    ]);
  }
}

/// The student's own task.
Future<void> addTask(BuildContext context, DateTime day) async {
  final app = App.read(context), s = app.settings;
  final level = app.planner.choice?.level ?? s.level, stream = app.planner.choice?.stream ?? s.stream;
  final weights = planWeights(level, stream, const {});
  final ids = weights.keys.toList()..sort((a, b) => weights[b]!.compareTo(weights[a]!));
  var subject = ids.first, kind = TaskKind.practise, minutes = PlanChoice.minutesFor(level);
  final ok = await showSheet<bool>(
    context,
    (c) => StatefulBuilder(builder: (c, set) {
      final look = Look.of(c);
      Widget heading(String t) => Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 8),
            child: Text(t, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: look.soft)),
          );
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(app.tr('مهمة جديدة', 'Nouvelle tâche', 'New task'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          heading(app.tr('المادة', 'Matière', 'Subject')),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final id in ids)
              PopChip(subjectName(id, app.lang, level), emoji: subjectOf(id).emoji, color: subjectOf(id).color, selected: id == subject, onTap: () => set(() => subject = id)),
          ]),
          heading(app.tr('ماذا ستفعل؟', 'Que vas-tu faire ?', 'What will you do?')),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final k in TaskKind.values)
              if (k != TaskKind.official || const {'3AS', '4AM', '5AP'}.contains(level))
                PopChip(kindLabel(app, k), icon: kindIcon(k), color: subjectOf(subject).color, selected: k == kind, onTap: () => set(() => kind = k)),
          ]),
          heading(app.tr('المدة', 'Durée', 'Length')),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final m in {15, 20, 30, 45, 60, 90})
              PopChip(app.tr('$m د', '$m min', '$m min'), color: subjectOf(subject).color, selected: m == minutes, onTap: () => set(() => minutes = m)),
          ]),
          const SizedBox(height: 22),
          PopButton(app.tr('إضافة', 'Ajouter', 'Add'), icon: Icons.add_rounded, onTap: () => Navigator.pop(c, true)),
        ]),
      );
    }),
  );
  if (ok == true) app.planner.addTask(day, subject, kind, minutes);
}
