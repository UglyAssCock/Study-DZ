import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../ads/ad_widgets.dart';
import '../ads/ads_config.dart';
import '../core/app.dart';
import '../core/dates.dart';
import '../data/curriculum.dart';
import '../data/plan.dart';
import '../data/reminders.dart';
import '../data/school_calendar.dart';
import '../data/study_file.dart';
import '../ui/fennec.dart';
import '../ui/flame.dart';
import '../ui/symbol.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'file_tile.dart';
import 'levels.dart';
import 'official_page.dart';
import 'plan_widgets.dart';
import 'saved_page.dart';
import 'streak_page.dart';
import 'subject_page.dart';
import 'viewer.dart';

void openPage(BuildContext context, Widget page) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

/// "My year": everything for the student's own level and stream.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), s = app.settings, look = Look.of(context), now = app.now();
    final head = look.dark ? Brand.greenDark : Brand.green;
    final national = app.calendar.nationalExam(s.level, now), term = app.calendar.nextTermExam(s.level, now);
    final recent = [for (final m in app.progress.recent) (m, app.library.byPath(m.path))].where((e) => e.$2 != null).toList();
    final unfinished = recent.where((e) => e.$1.pages > 1 && !e.$1.finished).firstOrNull;
    final others = recent.where((e) => e != unfinished).take(10).toList();
    var order = 0;

    final sections = <Widget>[
      if (app.planner.exists) const TodayCard() else const _PlanInvite(),
      if (unfinished != null) _ContinueCard(unfinished.$2!),
      if (others.isNotEmpty)
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _Pad(SectionTitle(
            app.tr('آخر الملفات', 'Fichiers récents', 'Recent files'),
            action: app.tr('الكل', 'Tout', 'All'),
            onAction: () => openPage(context, const SavedPage(tab: 1)),
          )),
          const SizedBox(height: 4),
          SizedBox(
            height: 132 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.4),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: others.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) => RecentCard(others[i].$2!),
            ),
          ),
        ]),
      _Pad(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SectionTitle(app.tr('موادي', 'Mes matières', 'My subjects')),
        const SizedBox(height: 8),
        SubjectGrid(level: s.level, stream: s.stream),
      ])),
      if (const {'3AS', '4AM', '5AP'}.contains(s.level)) _Pad(OfficialCard(level: s.level, stream: s.stream)),
      if (app.ads.ready) const _Pad(_AdFreeCard()),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay(true),
      child: ColoredBox(
        color: look.page,
        child: CustomScrollView(slivers: [
          SliverAppBar(
            pinned: true,
            backgroundColor: head,
            surfaceTintColor: Colors.transparent,
            systemOverlayStyle: overlay(true),
            automaticallyImplyLeading: false,
            titleSpacing: 12,
            centerTitle: false,
            title: Row(children: [
              Expanded(child: Align(alignment: AlignmentDirectional.centerStart, child: _LevelButton(levelLabel(s.level, s.stream, app.lang)))),
              const SizedBox(width: 10),
              _StreakButton(count: app.streak.current, on: app.streak.doneToday),
            ]),
          ),
          SliverToBoxAdapter(
            child: Container(
              decoration: BoxDecoration(color: head, borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30))),
              clipBehavior: Clip.antiAlias,
              child: CustomPaint(
                painter: const TilePattern(Color(0x12FFFFFF)),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [
                      Expanded(
                        child: Text(_greeting(app, now), style: const TextStyle(fontSize: 25, height: 1.35, fontWeight: FontWeight.w800, color: Colors.white)),
                      ),
                      Fennec(size: 74, mood: app.streak.doneToday ? Mood.cheer : now.hour >= 22 || now.hour < 5 ? Mood.sleepy : Mood.happy),
                    ]),
                    if (national != null || term != null) ...[
                      const SizedBox(height: 12),
                      CountdownCard(main: national ?? term!, second: national == null ? null : term, now: now),
                    ],
                  ]),
                ),
              ),
            ),
          ),
          SliverList.list(children: [
            for (final w in sections) Padding(padding: const EdgeInsets.only(top: 18), child: Arrive(order++, child: w)),
            const SizedBox(height: 26),
          ]),
        ]),
      ),
    );
  }

  static String _greeting(App app, DateTime now) {
    final name = app.settings.name, end = name.isEmpty ? '' : app.tr('، $name', ' $name', ', $name');
    if (now.hour < 5 || now.hour >= 18) return app.tr('مساء الخير$end', 'Bonsoir$end', 'Good evening$end');
    if (now.hour < 12) return app.tr('صباح الخير$end', 'Bonjour$end', 'Good morning$end');
    return app.tr('مرحباً$end', 'Salut$end', 'Hello$end');
  }
}

class _Pad extends StatelessWidget {
  const _Pad(this.child);
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: child);
}

class _LevelButton extends StatelessWidget {
  const _LevelButton(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Pop(
        onTap: () => changeMyLevel(context),
        color: Colors.white.withOpacity(.16),
        edge: Colors.white.withOpacity(.22),
        radius: 13,
        depth: 0,
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Flexible(
            child: Text(text,
                maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.5, height: 1.4, fontWeight: FontWeight.w700, color: Colors.white)),
          ),
          const SizedBox(width: 4),
          const Icon(Icons.expand_more_rounded, size: 20, color: Colors.white),
        ]),
      );
}

class _StreakButton extends StatelessWidget {
  const _StreakButton({required this.count, required this.on});
  final int count;
  final bool on;

  @override
  Widget build(BuildContext context) => Pop(
        onTap: () => openPage(context, const StreakPage()),
        label: App.of(context).tr('سلسلة الأيام: ${countDays(count, 'ar')}', 'Série : ${countDays(count, 'fr')}', 'Streak: ${countDays(count, 'en')}'),
        color: on ? Colors.white : Colors.white.withOpacity(.16),
        edge: on ? const Color(0xFFD8E4D9) : Colors.white.withOpacity(.22),
        radius: 13,
        depth: 0,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Flame(size: 24, on: on),
          const SizedBox(width: 5),
          Text('$count', style: TextStyle(fontSize: 17, height: 1.35, fontWeight: FontWeight.w800, color: on ? const Color(0xFFC6430B) : Colors.white)),
        ]),
      );
}

/// Days left before the BAC, the BEM or the next term exams.
class CountdownCard extends StatelessWidget {
  const CountdownCard({super.key, required this.main, this.second, required this.now});
  final SchoolEvent main;
  final SchoolEvent? second;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), lang = app.lang, left = daysBetween(now, main.start), extra = second;
    const ink = Color(0xFF2B2000);
    return Pop(
      color: Brand.gold,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          if (left > 0) ...[
            Column(children: [
              Text('$left', style: const TextStyle(fontSize: 52, height: 1.02, fontWeight: FontWeight.w800, color: ink)),
              Text(withoutNumber(countDays(left, lang)), style: const TextStyle(fontSize: 15, height: 1.2, fontWeight: FontWeight.w700, color: ink)),
            ]),
            const SizedBox(width: 14),
          ],
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                left > 0
                    ? app.tr('حتى ${_with(main.title.ar)}', _avant(main.title.fr), 'until ${main.title.en}')
                    : app.tr('${main.title.ar} جارية الآن. بالتوفيق!', '${main.title.fr} en cours. Bonne chance !', '${main.title.en} is on now. Good luck!'),
                style: const TextStyle(fontSize: 18.5, height: 1.3, fontWeight: FontWeight.w800, color: ink),
              ),
              const SizedBox(height: 2),
              Text(_dates(main, lang), style: const TextStyle(fontSize: 14.5, height: 1.4, fontWeight: FontWeight.w700, color: ink)),
              if (!main.confirmed)
                Text(app.tr('موعد متوقع، لم يُعلن رسمياً بعد', 'Date estimée, pas encore officielle', 'Expected date, not official yet'),
                    style: TextStyle(fontSize: 13, height: 1.4, fontWeight: FontWeight.w500, color: ink.withOpacity(.85))),
            ]),
          ),
        ]),
        if (extra != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(color: Colors.white.withOpacity(.42), borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              const Icon(Icons.assignment_rounded, size: 18, color: ink),
              const SizedBox(width: 8),
              Expanded(
                child: Text(extra.title.of(lang), style: const TextStyle(fontSize: 14, height: 1.35, fontWeight: FontWeight.w700, color: ink)),
              ),
              const SizedBox(width: 8),
              Text(
                daysBetween(now, extra.start) > 0
                    ? app.tr('بعد ${countDays(daysBetween(now, extra.start), 'ar')}', 'dans ${countDays(daysBetween(now, extra.start), 'fr')}', 'in ${countDays(daysBetween(now, extra.start), 'en')}')
                    : app.tr('الآن', 'en cours', 'now'),
                style: const TextStyle(fontSize: 14, height: 1.35, fontWeight: FontWeight.w800, color: ink),
              ),
            ]),
          ),
        ],
      ]),
    );
  }

  /// "بكالوريا 2027" -> "البكالوريا 2027": the article after "حتى".
  static String _with(String t) => t.startsWith('بكالوريا') ? 'ال$t' : t;

  /// "BAC 2027" -> "avant le BAC 2027".
  static String _avant(String t) => t.startsWith('Compositions')
      ? 'avant les c${t.substring(1)}'
      : t.startsWith('BAC') || t.startsWith('BEM')
          ? 'avant le $t'
          : 'avant : $t';

  static String _dates(SchoolEvent e, String lang) {
    if (e.end == e.start) return longDate(e.start, lang);
    if (e.end.month == e.start.month) {
      return lang == 'en'
          ? '${e.start.day}–${e.end.day} ${monthName(e.start.month, lang)} ${e.start.year}'
          : lang == 'fr'
              ? 'Du ${e.start.day} au ${longDate(e.end, lang)}'
              : 'من ${e.start.day} إلى ${longDate(e.end, lang)}';
    }
    return '${shortDate(e.start, lang)} – ${longDate(e.end, lang)}';
  }
}

class _PlanInvite extends StatelessWidget {
  const _PlanInvite();

  @override
  Widget build(BuildContext context) {
    final app = App.of(context);
    return _Pad(Pop(
      onTap: () => app.tab.value = 2,
      color: const Color(0xFFC6430B),
      child: Row(children: [
        const Icon(Icons.event_available_rounded, size: 40, color: Colors.white),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(app.tr('أنشئ خطة مراجعتك', 'Crée ton plan de révision', 'Create your study plan'),
                style: const TextStyle(fontSize: 18.5, height: 1.3, fontWeight: FontWeight.w800, color: Colors.white)),
            Text(app.tr('خطة اليوم والأسبوع والشهر حسب شعبتك', 'Jour, semaine et mois, selon ta filière', 'Day, week and month, for your stream'),
                style: const TextStyle(fontSize: 14.5, height: 1.4, fontWeight: FontWeight.w500, color: Colors.white)),
          ]),
        ),
        const Icon(Icons.arrow_forward_rounded, color: Colors.white),
      ]),
    ));
  }
}

/// Today's tasks, with the first ones that are still open.
class TodayCard extends StatelessWidget {
  const TodayCard({super.key});

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), look = Look.of(context), now = app.now();
    final tasks = app.planner.tasksOn(now), done = tasks.where((t) => app.planner.isDone(now, t)).length;
    final left = tasks.where((t) => !app.planner.isDone(now, t)).toList(), open = left.take(3).toList();
    final minutes = left.fold<int>(0, (a, t) => a + t.minutes);
    final all = tasks.isNotEmpty && open.isEmpty;
    return _Pad(Pop(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Ring(tasks.isEmpty ? 0 : done / tasks.length,
              size: 54,
              stroke: 7,
              child: all
                  ? const Icon(Icons.check_rounded, color: Brand.greenBright, size: 26)
                  : Text('$done/${tasks.length}', textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800))),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(app.tr('خطة اليوم', 'Plan du jour', 'Today\'s plan'), style: const TextStyle(fontSize: 19, height: 1.3, fontWeight: FontWeight.w800)),
              Text(
                tasks.isEmpty
                    ? app.tr('لا مهام اليوم، استرح أو راجع ما تشاء.', 'Rien de prévu aujourd\'hui.', 'Nothing planned today.')
                    : all
                        ? app.tr('أحسنت، أنهيت كل المهام!', 'Bravo, tout est fait !', 'Well done, all finished!')
                        : app.tr('$minutes دقيقة متبقية', 'Encore $minutes min', '$minutes min left'),
                style: TextStyle(fontSize: 14.5, height: 1.4, fontWeight: FontWeight.w500, color: look.soft),
              ),
            ]),
          ),
          TextButton(onPressed: () => app.tab.value = 2, child: Text(app.tr('الخطة', 'Voir', 'Open'))),
        ]),
        for (final t in open) ...[const SizedBox(height: 10), TaskLine(day: now, task: t)],
      ]),
    ));
  }
}

class _ContinueCard extends StatelessWidget {
  const _ContinueCard(this.file);
  final StudyFile file;

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), look = Look.of(context), c = subjectOf(file.subject).color, m = app.progress.markOf(file.path)!;
    return _Pad(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionTitle(app.tr('مواصلة القراءة', 'Reprendre la lecture', 'Continue reading')),
      const SizedBox(height: 8),
      Pop(
        onTap: () => openFile(context, file),
        color: look.wash(c),
        edge: look.onWash(c).withOpacity(.35),
        child: Row(children: [
          Container(
            width: 52,
            height: 62,
            decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(14)),
            child: Icon(iconOf(file.type), color: Colors.white, size: 28),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(subjectName(file.subject, app.lang, file.level), style: TextStyle(fontSize: 14, height: 1.3, fontWeight: FontWeight.w700, color: look.onWash(c))),
              Text([file.title(app.lang), if (!file.isOfficial) file.yearLabel].join(' '),
                  maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16.5, height: 1.35, fontWeight: FontWeight.w800)),
              if (file.about.isNotEmpty)
                Text(file.about, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, height: 1.4, fontWeight: FontWeight.w500, color: look.soft)),
              const SizedBox(height: 7),
              Row(children: [
                Expanded(child: Bar(m.part, height: 9, color: c, track: look.dark ? null : Colors.white)),
                const SizedBox(width: 10),
                Text('${m.page}/${m.pages}', textDirection: TextDirection.ltr, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: look.soft)),
              ]),
            ]),
          ),
          const SizedBox(width: 10),
          Icon(Icons.play_circle_fill_rounded, size: 40, color: look.onWash(c)),
        ]),
      ),
    ]));
  }
}

/// The subjects of a level as coloured tiles, the most important first.
class SubjectGrid extends StatelessWidget {
  const SubjectGrid({super.key, required this.level, required this.stream});
  final String level, stream;

  @override
  Widget build(BuildContext context) {
    final app = App.of(context);
    if (!app.library.ready) {
      return const SizedBox(height: 160, child: Center(child: CircularProgressIndicator()));
    }
    final counts = app.library.countBySubject(level, stream);
    final weights = planWeights(level, stream, const {});
    final ids = counts.keys.toList()
      ..sort((a, b) {
        final w = (weights[b] ?? 0).compareTo(weights[a] ?? 0);
        return w != 0 ? w : counts[b]!.compareTo(counts[a]!);
      });
    if (ids.isEmpty) {
      return FennecSays(app.tr('لا توجد ملفات لهذا المستوى بعد.', 'Pas encore de fichiers pour ce niveau.', 'No files for this level yet.'), mood: Mood.worried);
    }
    return LayoutBuilder(builder: (context, box) {
      final columns = (box.maxWidth / 175).floor().clamp(2, 4), w = (box.maxWidth - 10 * (columns - 1)) / columns;
      final narrow = w / MediaQuery.textScalerOf(context).scale(1) < 145;
      return Wrap(spacing: 10, runSpacing: 10, children: [
        for (final id in ids) SizedBox(width: w, child: _SubjectTile(id: id, level: level, stream: stream, count: counts[id]!, narrow: narrow)),
      ]);
    });
  }
}

class _SubjectTile extends StatelessWidget {
  const _SubjectTile({required this.id, required this.level, required this.stream, required this.count, required this.narrow});
  final String id, level, stream;
  final int count;

  /// The name goes under the picture on small phones and with large letters.
  final bool narrow;

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), s = subjectOf(id), scale = MediaQuery.textScalerOf(context).scale(1);
    final picture = Container(
      width: 42,
      height: 42,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: Colors.white.withOpacity(.2), borderRadius: BorderRadius.circular(13)),
      child: Symbol(s.emoji, size: 23),
    );
    final name = WordText(subjectName(id, app.lang, level), maxLines: 2, style: const TextStyle(fontSize: 15, height: 1.2, fontWeight: FontWeight.w800, color: Colors.white));
    Widget files({AlignmentGeometry alignment = AlignmentDirectional.centerStart}) =>
        FitText(countFiles(count, app.lang), alignment: alignment, style: const TextStyle(fontSize: 12.5, height: 1.4, fontWeight: FontWeight.w500, color: Colors.white));
    return Pop(
      onTap: () => openPage(context, SubjectPage(level: level, stream: stream, subject: id)),
      color: s.color,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: SizedBox(
        height: narrow ? 48 + 38 * scale : 58 * scale,
        child: narrow
            ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [picture, const SizedBox(width: 6), Expanded(child: files(alignment: AlignmentDirectional.centerEnd))]),
                Expanded(child: Align(alignment: AlignmentDirectional.centerStart, child: name)),
              ])
            : Row(children: [
                picture,
                const SizedBox(width: 9),
                Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [name, files()])),
              ]),
      ),
    );
  }
}

/// Entry to the official papers of the BAC, the BEM or the primary certificate.
class OfficialCard extends StatelessWidget {
  const OfficialCard({super.key, required this.level, required this.stream});
  final String level, stream;

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), files = app.library.official(level, stream: stream);
    if (files.isEmpty) return const SizedBox.shrink();
    final years = files.map((f) => f.year).whereType<int>().toList()..sort();
    final name = switch (level) {
      '3AS' => app.tr('مواضيع البكالوريا', 'Sujets du BAC', 'BAC papers'),
      '4AM' => app.tr('مواضيع شهادة المتوسط', 'Sujets du BEM', 'BEM papers'),
      _ => app.tr('مواضيع شهادة الابتدائي', 'Sujets de 5ème', 'Primary certificate papers'),
    };
    return Pop(
      onTap: () => openPage(context, OfficialPage(level: level, stream: stream)),
      color: const Color(0xFF0C4F2A),
      child: Row(children: [
        const Icon(Icons.emoji_events_rounded, size: 40, color: Brand.gold),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: const TextStyle(fontSize: 18.5, height: 1.3, fontWeight: FontWeight.w800, color: Colors.white)),
            Text(
              app.tr('من ${years.first} إلى ${years.last} · ${countFiles(files.length, 'ar')}', 'De ${years.first} à ${years.last} · ${countFiles(files.length, 'fr')}', '${years.first} to ${years.last} · ${countFiles(files.length, 'en')}'),
              style: const TextStyle(fontSize: 14.5, height: 1.4, fontWeight: FontWeight.w500, color: Colors.white),
            ),
          ]),
        ),
        const Icon(Icons.arrow_forward_rounded, color: Colors.white),
      ]),
    );
  }
}

/// One hour without ads in exchange for one that the student chooses to watch.
class _AdFreeCard extends StatelessWidget {
  const _AdFreeCard();

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), look = Look.of(context), left = app.ads.policy.adFreeLeft;
    return Pop(
      onTap: left > Duration.zero ? null : () => offerAdFree(context),
      child: Row(children: [
        Icon(Icons.self_improvement_rounded, size: 32, color: look.onWash(const Color(0xFF2C5FE0))),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            left > Duration.zero
                ? app.tr('بدون إعلانات لمدة ${left.inMinutes + 1} دقيقة أخرى. ركّز!', 'Sans publicité encore ${left.inMinutes + 1} min. Concentre-toi !', 'No ads for ${left.inMinutes + 1} more minutes. Focus!')
                : app.tr('شاهد إعلاناً واحداً، وراجع ${AdsConfig.adFreeMinutes} دقيقة بدون إعلانات', 'Une pub, puis ${AdsConfig.adFreeMinutes} min sans publicité', 'Watch one ad, then study ${AdsConfig.adFreeMinutes} minutes without ads'),
            style: const TextStyle(fontSize: 15, height: 1.4, fontWeight: FontWeight.w700),
          ),
        ),
      ]),
    );
  }
}

Future<void> offerAdFree(BuildContext context) async {
  final app = App.read(context);
  final ok = await offerForAd(
    context,
    title: app.tr('ساعة تركيز بدون إعلانات', 'Une heure sans publicité', 'One hour without ads'),
    body: app.tr('إعلان واحد الآن، ثم لا إعلانات لمدة ${AdsConfig.adFreeMinutes} دقيقة.', 'Une pub maintenant, puis plus rien pendant ${AdsConfig.adFreeMinutes} minutes.', 'One ad now, then none for ${AdsConfig.adFreeMinutes} minutes.'),
    button: app.tr('شاهد الإعلان', 'Voir la publicité', 'Watch the ad'),
  );
  if (ok) app.ads.startAdFree();
}
