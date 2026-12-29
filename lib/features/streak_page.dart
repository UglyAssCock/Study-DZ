import 'package:flutter/material.dart';

import '../core/app.dart';
import '../core/dates.dart';
import '../data/reminders.dart';
import '../data/streak.dart';
import '../ui/fennec.dart';
import '../ui/flame.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'onboarding.dart';
import 'reminder_row.dart';
import 'rewards.dart';

/// Streak, study days of the month, daily goal and reminder.
class StreakPage extends StatefulWidget {
  const StreakPage({super.key});

  @override
  State<StreakPage> createState() => _StreakPageState();
}

class _StreakPageState extends State<StreakPage> {
  int _offset = 0;

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), look = Look.of(context), s = app.streak, now = app.now(), n = s.current;
    final first = DateTime(now.year, now.month + _offset), days = DateTime(first.year, first.month + 1, 0).day, lead = first.weekday % 7;
    final next = (Streak.milestones.toList()..sort()).where((m) => m > n).firstOrNull;
    return Scaffold(
      appBar: AppBar(title: Text(app.tr('سلسلة الأيام', 'Ma série', 'My streak'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 28), children: [
        Pop(
          color: look.wash(Brand.flame),
          edge: Brand.flame.withOpacity(.5),
          padding: const EdgeInsets.all(18),
          child: Column(children: [
            Row(children: [
              Flame(size: 74, on: s.doneToday),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('$n', style: const TextStyle(fontSize: 52, height: 1.05, fontWeight: FontWeight.w800)),
                  WordText(
                    n == 0 ? app.tr('ابدأ سلسلتك اليوم', 'Commence ta série aujourd\'hui', 'Start your streak today') : withoutNumber(streakDays(n, app.lang)),
                    style: const TextStyle(fontSize: 17, height: 1.3, fontWeight: FontWeight.w700),
                  ),
                ]),
              ),
              Fennec(size: 84, mood: s.doneToday ? Mood.cheer : s.atRisk && now.hour >= 18 ? Mood.worried : Mood.happy),
            ]),
            const SizedBox(height: 16),
            const WeekRow(),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: Bar(s.todayPart, color: Brand.flame, height: 14)),
              const SizedBox(width: 12),
              Text(
                s.doneToday ? app.tr('تم هدف اليوم', 'Objectif atteint', 'Goal reached') : app.tr('${s.minutesToday} من ${s.goalMinutes} د', '${s.minutesToday} / ${s.goalMinutes} min', '${s.minutesToday} of ${s.goalMinutes} min'),
                style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
              ),
            ]),
          ]),
        ),
        if (s.lost != null) const Padding(padding: EdgeInsets.only(top: 14), child: LostStreakCard()),
        const SizedBox(height: 14),
        Row(children: [
          for (final (i, (value, label, icon, color)) in [
            ('${s.best}', app.tr('أطول سلسلة', 'Record', 'Longest'), Icons.emoji_events_rounded, const Color(0xFFB07A00)),
            ('${s.totalDays}', app.tr('أيام دراسة', 'Jours d\'étude', 'Study days'), Icons.calendar_today_rounded, const Color(0xFF2C5FE0)),
            ('${s.freezes}', app.tr('تجميد', 'Gels', 'Freezes'), Icons.ac_unit_rounded, const Color(0xFF0A74A8)),
          ].indexed) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: Pop(
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                child: Column(children: [
                  Icon(icon, color: look.onWash(color), size: 24),
                  Text(value, style: const TextStyle(fontSize: 24, height: 1.25, fontWeight: FontWeight.w800)),
                  Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 13.5, height: 1.3, fontWeight: FontWeight.w500, color: look.soft)),
                ]),
              ),
            ),
          ],
        ]),
        const SizedBox(height: 10),
        Text(
          app.tr(
            'كل 7 أيام متتالية تربح تجميداً يحمي سلسلتك إذا فاتك يوم (${Streak.maxFreezes} كحد أقصى).${next == null ? '' : ' إنجازك القادم: ${countDays(next, 'ar')}.'}',
            'Tous les 7 jours, tu gagnes un gel qui protège ta série (${Streak.maxFreezes} au maximum).${next == null ? '' : ' Prochaine étape : ${countDays(next, 'fr')}.'}',
            'Every 7 days in a row you win a freeze that protects your streak (${Streak.maxFreezes} at most).${next == null ? '' : ' Next milestone: ${countDays(next, 'en')}.'}',
          ),
          style: TextStyle(fontSize: 14, height: 1.55, fontWeight: FontWeight.w500, color: look.soft),
        ),
        if (s.canGetFreeze) const Padding(padding: EdgeInsets.only(top: 12), child: FreezeCard()),
        const SizedBox(height: 20),
        SectionTitle(app.tr('هدفي اليومي', 'Mon objectif quotidien', 'My daily goal')),
        const SizedBox(height: 10),
        GoalChooser(value: s.goalMinutes, onChanged: s.setGoal),
        const SizedBox(height: 14),
        const ReminderRow(),
        const SizedBox(height: 20),
        Row(children: [
          Expanded(child: SectionTitle('${monthName(first.month, app.lang)} ${first.year}')),
          IconButton(tooltip: app.tr('السابق', 'Précédent', 'Previous'), onPressed: () => setState(() => _offset--), icon: const Icon(Icons.chevron_left_rounded, size: 28)),
          IconButton(tooltip: app.tr('التالي', 'Suivant', 'Next'), onPressed: _offset < 0 ? () => setState(() => _offset++) : null, icon: const Icon(Icons.chevron_right_rounded, size: 28)),
        ]),
        const SizedBox(height: 6),
        Pop(
          padding: const EdgeInsets.all(10),
          child: Column(children: [
            for (var row = 0; row * 7 < lead + days; row++)
              Row(children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Builder(builder: (_) {
                      final d = row * 7 + i - lead + 1;
                      if (d < 1 || d > days) return const SizedBox(height: 42);
                      final day = DateTime(first.year, first.month, d), done = s.isDone(day), frozen = s.isFrozen(day);
                      return Container(
                        height: 38,
                        margin: const EdgeInsets.all(2),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: done ? const Color(0xFFF26A1B) : frozen ? const Color(0xFF3AA5E8) : null,
                          border: dayKey(day) == dayKey(now) ? Border.all(color: Brand.flame, width: 2.2) : null,
                        ),
                        child: Text('$d',
                            textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.1),
                            style: TextStyle(fontSize: 14.5, height: 1.2, fontWeight: FontWeight.w700, color: done || frozen ? Colors.white : look.soft)),
                      );
                    }),
                  ),
              ]),
          ]),
        ),
      ]),
    );
  }
}
