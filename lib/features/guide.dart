import 'package:flutter/material.dart';

import '../core/app.dart';
import '../core/settings.dart';
import '../ui/fennec.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

/// Four short slides. Shown once to everybody, then available in the profile screen.
Future<void> showGuide(BuildContext context) async {
  final app = App.read(context);
  await showSheet<void>(context, (_) => const _Guide());
  if (app.settings.guide < Settings.currentGuide) app.settings.update((s) => s.guide = Settings.currentGuide);
}

class _Guide extends StatefulWidget {
  const _Guide();

  @override
  State<_Guide> createState() => _GuideState();
}

class _GuideState extends State<_Guide> {
  final _pages = PageController();
  int _at = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), look = Look.of(context), stream = app.settings.stream.isNotEmpty;
    final slides = <(Widget, String, String)>[
      (
        const Fennec(size: 120, mood: Mood.cheer),
        app.tr('كل ما يخص سنتك في مكان واحد', 'Toute ton année au même endroit', 'Your whole year in one place'),
        app.tr(
          'صفحة «سنتي» تفتح على مستواك${stream ? ' وشعبتك' : ''}: خطة اليوم، آخر ملف قرأته، والعد التنازلي للامتحان.',
          '« Mon année » s\'ouvre sur ton niveau : plan du jour, dernier fichier lu et compte à rebours.',
          '"My year" opens on your own level: today\'s plan, the last file you read and the exam countdown.',
        ),
      ),
      (
        const _GuideIcon(Icons.manage_search_rounded, Color(0xFF2C5FE0)),
        app.tr('اعثر على ما تريد بسرعة', 'Trouve vite ce qu\'il te faut', 'Find what you need fast'),
        app.tr(
          'اكتب مثلاً «فيزياء 3 ثانوي مع الحل»، أو صفِّ حسب الفصل والسنة والحل. كل ملف تفتحه يبقى في هاتفك بدون إنترنت.',
          'Écris par exemple « physique 3AS corrigé », ou filtre par trimestre, année et corrigé. Chaque fichier ouvert reste disponible hors ligne.',
          'Type for example "physics 3AS solution", or filter by term, year and solution. Every file you open stays available offline.',
        ),
      ),
      (
        const _GuideIcon(Icons.local_fire_department_rounded, Brand.ember),
        app.tr('خطة تناسبك وسلسلة أيام', 'Un plan pour toi et une série de jours', 'A plan for you and a daily streak'),
        app.tr(
          'اختر ${stream ? 'شعبتك وأيامك' : 'أيام مراجعتك'}، وتصلك خطة اليوم والأسبوع والشهر. حقق هدفك كل يوم لتكبر سلسلتك 🔥',
          'Choisis ${stream ? 'ta filière et ' : ''}tes jours : ton plan du jour, de la semaine et du mois est prêt. Atteins ton objectif chaque jour 🔥',
          'Choose your ${stream ? 'stream and ' : ''}days to get a plan for the day, week and month. Reach your goal every day to grow your streak 🔥',
        ),
      ),
      (
        const _GuideIcon(Icons.calculate_rounded, Color(0xFF7440D6)),
        app.tr('حاسبة تحفظ علاماتك', 'Une calculatrice qui garde tes notes', 'A calculator that keeps your marks'),
        app.tr(
          'أدخل علاماتك مرة واحدة وتبقى محفوظة. تخبرك الحاسبة بما تحتاجه في الفصول القادمة لتبلغ هدفك.',
          'Saisis tes notes une fois, elles restent enregistrées. Tu vois ce qu\'il te faut aux prochains trimestres.',
          'Type your marks once and they stay saved. You see what you need in the next terms to reach your goal.',
        ),
      ),
    ];
    final last = _at == slides.length - 1;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        // On a short phone the slides give way to the buttons.
        Flexible(
          child: SizedBox(
            height: 300 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.4),
            child: PageView(
              controller: _pages,
              onPageChanged: (i) => setState(() => _at = i),
              children: [
                for (final (art, title, body) in slides)
                  SingleChildScrollView(
                    child: Column(children: [
                      SizedBox(height: 128, child: Center(child: art)),
                      const SizedBox(height: 14),
                      Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 21, height: 1.35, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      Text(body, textAlign: TextAlign.center, style: TextStyle(fontSize: 15.5, height: 1.55, fontWeight: FontWeight.w500, color: look.soft)),
                    ]),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var i = 0; i < slides.length; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: easeOutStrong,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: i == _at ? 26 : 10,
              height: 10,
              decoration: BoxDecoration(color: i == _at ? Brand.greenBright : look.line, borderRadius: BorderRadius.circular(5)),
            ),
        ]),
        const SizedBox(height: 18),
        PopButton(
          last ? app.tr('هيا نبدأ', 'C\'est parti', 'Let\'s go') : app.tr('التالي', 'Suivant', 'Next'),
          onTap: () => last ? Navigator.pop(context) : _pages.nextPage(duration: const Duration(milliseconds: 260), curve: easeOutStrong),
        ),
        if (!last) TextButton(onPressed: () => Navigator.pop(context), child: Text(app.tr('تخطي', 'Passer', 'Skip'))),
      ]),
    );
  }
}

class _GuideIcon extends StatelessWidget {
  const _GuideIcon(this.icon, this.color);
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Pop(
        color: color,
        radius: 30,
        depth: 6,
        padding: const EdgeInsets.all(20),
        child: Icon(icon, size: 60, color: Colors.white),
      );
}
