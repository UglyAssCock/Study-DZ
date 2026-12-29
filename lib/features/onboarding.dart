import 'package:flutter/material.dart';

import '../core/app.dart';
import '../data/streak.dart';
import '../ui/fennec.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'levels.dart';
import 'info_pages.dart';

/// First start: language and name, then level and stream, then the daily goal.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _name = TextEditingController();
  int _step = 0, _goal = 15;
  String _level = '', _stream = '';
  bool _remind = false, _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _canContinue => _step != 1 || LevelChooser.complete(_level, _stream);

  void _back() => setState(() => _step--);

  Future<void> _next() async {
    FocusScope.of(context).unfocus();
    if (_step < 2) return setState(() => _step++);
    if (_busy) return;
    _busy = true;
    final app = App.read(context);
    app.streak.setGoal(_goal);
    if (_remind) await app.reminders.enable(app.reminders.hour, app.reminders.minute);
    app.settings.update((s) {
      s.name = _name.text.trim();
      s.level = _level;
      s.stream = _stream;
      s.onboarded = true;
    });
    await app.ads.setLevel(_level);
  }

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), look = Look.of(context);
    final (mood, says) = switch (_step) {
      0 => (Mood.happy, app.tr('مرحباً! أنا الفنك، سأرافقك في دراستك.', 'Salut ! Je suis le fennec, je t\'accompagne cette année.', 'Hi! I\'m the fennec and I\'ll study with you.')),
      1 => (Mood.happy, app.tr('ما سنتك الدراسية؟', 'Tu es en quelle année ?', 'Which year are you in?')),
      _ => (Mood.cheer, app.tr('كم تريد أن تراجع كل يوم؟', 'Combien veux-tu réviser par jour ?', 'How much do you want to study each day?')),
    };
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _back();
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
                  child: Row(children: [
                    SizedBox(
                      width: 48,
                      height: 48,
                      child: _step == 0 ? null : IconButton(onPressed: _back, tooltip: app.tr('رجوع', 'Retour', 'Back'), icon: const Icon(Icons.arrow_back_rounded)),
                    ),
                    Expanded(child: Bar((_step + 1) / 3, height: 14)),
                  ]),
                ),
                Expanded(
                  child: ListView(padding: const EdgeInsets.fromLTRB(20, 14, 20, 20), children: [
                    Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                      Fennec(size: 104, mood: mood, cap: _step == 2),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(color: look.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: look.line, width: 2)),
                          child: WordText(says, style: const TextStyle(fontSize: 17.5, height: 1.45, fontWeight: FontWeight.w800)),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 22),
                    ...switch (_step) { 0 => _welcome(app, look), 1 => _levels(), _ => _goals(app, look) },
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
                  child: PopButton(
                    _step == 2 ? app.tr('ابدأ الآن', 'Commencer', 'Start') : app.tr('التالي', 'Suivant', 'Next'),
                    onTap: _canContinue ? _next : null,
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _welcome(App app, Look look) => [
        Row(children: [
          for (final (i, (code, label)) in const [('ar', 'العربية'), ('fr', 'Français'), ('en', 'English')].indexed) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: Pop(
                onTap: () => app.settings.update((s) => s.lang = code),
                selected: app.lang == code,
                color: app.lang == code ? Brand.green : look.card,
                edge: app.lang == code ? null : look.line,
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                child: WordText(label,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, height: 1.35, fontWeight: FontWeight.w800, color: app.lang == code ? Colors.white : look.ink)),
              ),
            ),
          ],
        ]),
        const SizedBox(height: 26),
        Text(app.tr('ما اسمك؟', 'Comment tu t\'appelles ?', 'What\'s your name?'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        TextField(
          controller: _name,
          maxLength: 24,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _next(),
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          decoration: InputDecoration(
            counterText: '',
            hintText: app.tr('اختياري', 'Facultatif', 'Optional'),
            prefixIcon: const Icon(Icons.badge_outlined),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          app.tr('لا تحتاج إلى حساب أو بريد إلكتروني. اسمك يبقى في هاتفك.', 'Pas de compte ni d\'e-mail. Ton nom reste sur ton téléphone.', 'No account or email needed. Your name stays on your phone.'),
          style: TextStyle(fontSize: 14.5, height: 1.5, fontWeight: FontWeight.w500, color: look.soft),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PrivacyPage())),
            child: Text(app.tr('سياسة الخصوصية', 'Politique de confidentialité', 'Privacy policy')),
          ),
        ),
      ];

  List<Widget> _levels() => [
        LevelChooser(
          level: _level,
          stream: _stream,
          onChanged: (l, s) => setState(() {
            _level = l;
            _stream = s;
          }),
        ),
      ];

  List<Widget> _goals(App app, Look look) => [
        GoalChooser(value: _goal, onChanged: (g) => setState(() => _goal = g)),
        const SizedBox(height: 20),
        Pop(
          onTap: () => setState(() => _remind = !_remind),
          child: Row(children: [
            Icon(Icons.notifications_active_rounded, size: 30, color: look.onWash(const Color(0xFFC6430B))),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(app.tr('ذكّرني كل يوم', 'Me le rappeler chaque jour', 'Remind me every day'), style: const TextStyle(fontSize: 16.5, height: 1.35, fontWeight: FontWeight.w800)),
                Text(
                  app.tr('الساعة 18:00، ويمكنك تغييرها لاحقاً', 'À 18 h, modifiable plus tard', 'At 18:00, you can change it later'),
                  style: TextStyle(fontSize: 14, height: 1.4, fontWeight: FontWeight.w500, color: look.soft),
                ),
              ]),
            ),
            ExcludeSemantics(child: IgnorePointer(child: Switch(value: _remind, onChanged: (_) {}))),
          ]),
        ),
      ];
}

/// Minutes per day, each with a word that says what it means.
class GoalChooser extends StatelessWidget {
  const GoalChooser({super.key, required this.value, required this.onChanged});
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), look = Look.of(context);
    String word(int m) => switch (m) {
          5 => app.tr('خفيف جداً', 'Très léger', 'Very light'),
          10 => app.tr('خفيف', 'Léger', 'Light'),
          15 => app.tr('منتظم', 'Régulier', 'Regular'),
          30 => app.tr('جاد', 'Sérieux', 'Serious'),
          45 => app.tr('مكثف', 'Intense', 'Intense'),
          _ => app.tr('قوي جداً', 'Très intense', 'Very intense'),
        };
    return LayoutBuilder(builder: (context, box) {
      final w = (box.maxWidth - 20) / 3;
      return Wrap(spacing: 10, runSpacing: 10, children: [
        for (final g in Streak.goals)
          SizedBox(
            width: w,
            child: Pop(
              onTap: () => onChanged(g),
              selected: g == value,
              color: g == value ? Brand.green : look.card,
              edge: g == value ? null : look.line,
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
              child: Column(children: [
                Text(app.tr('$g د', '$g min', '$g min'),
                    style: TextStyle(fontSize: 21, height: 1.25, fontWeight: FontWeight.w800, color: g == value ? Colors.white : look.ink)),
                Text(word(g),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13.5, height: 1.35, fontWeight: FontWeight.w500, color: g == value ? Colors.white.withOpacity(.92) : look.soft)),
              ]),
            ),
          ),
      ]);
    });
  }
}
