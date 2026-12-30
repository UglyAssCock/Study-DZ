import 'package:flutter/material.dart';

import '../core/app.dart';
import '../data/curriculum.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

/// "3 ثانوي · علوم تجريبية"
String levelLabel(String level, String stream, String lang) =>
    [levelOf(level).short.of(lang), if (stream.isNotEmpty) streamName(stream, lang)].join(' · ');

/// Cycle, then year, then stream. Everything is on one screen, so changing your mind is one tap.
class LevelChooser extends StatefulWidget {
  const LevelChooser({super.key, required this.level, required this.stream, required this.onChanged});

  /// Empty until the student has chosen.
  final String level, stream;
  final void Function(String level, String stream) onChanged;

  static bool complete(String level, String stream) => level.isNotEmpty && (streamsOf(level).isEmpty || stream.isNotEmpty);

  @override
  State<LevelChooser> createState() => _LevelChooserState();
}

class _LevelChooserState extends State<LevelChooser> {
  /// The cycle that was tapped while no year is chosen yet. The app never picks the year itself: a student in
  /// a hurry would go on with the wrong class.
  Cycle? _cycle;

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), lang = app.lang, look = Look.of(context);
    final level = widget.level, stream = widget.stream, onChanged = widget.onChanged;
    final chosen = level.isEmpty ? null : levelOf(level), cycle = chosen?.cycle ?? _cycle;
    Widget heading(String t) => Padding(
          padding: const EdgeInsets.only(top: 18, bottom: 8),
          child: Text(t, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: look.soft)),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        for (final (i, c) in Cycle.values.indexed) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: Pop(
              onTap: () {
                if (c == cycle) return;
                _cycle = c;
                onChanged('', '');
              },
              selected: c == cycle,
              color: c == cycle ? c.color : look.card,
              edge: c == cycle ? null : look.line,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
              child: Column(children: [
                Text(c.emoji, style: const TextStyle(fontSize: 28, height: 1.2)),
                const SizedBox(height: 4),
                WordText(
                  switch (c) {
                    Cycle.primary => app.tr('ابتدائي', 'Primaire', 'Primary'),
                    Cycle.middle => app.tr('متوسط', 'Moyen', 'Middle'),
                    Cycle.high => app.tr('ثانوي', 'Lycée', 'High'),
                  },
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15.5, height: 1.3, fontWeight: FontWeight.w800, color: c == cycle ? Colors.white : look.ink),
                ),
              ]),
            ),
          ),
        ],
      ]),
      if (cycle != null) ...[
        heading(app.tr('السنة', 'Année', 'Year')),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final l in levels.where((l) => l.cycle == cycle))
            PopChip(
              switch (l.code) {
                '3AS' => app.tr('الثالثة (بكالوريا)', '3AS (BAC)', '3AS (BAC)'),
                '4AM' => app.tr('الرابعة (BEM)', '4AM (BEM)', '4AM (BEM)'),
                _ => lang == 'ar' ? const ['', 'الأولى', 'الثانية', 'الثالثة', 'الرابعة', 'الخامسة'][int.parse(l.code[0])] : l.code,
              },
              selected: l.code == level,
              color: l.cycle.color,
              onTap: () => onChanged(l.code, streamsOf(l.code).any((s) => s.code == stream) ? stream : ''),
            ),
        ]),
        if (chosen != null && chosen.hasStreams) ...[
          heading(app.tr('الشعبة', 'Filière', 'Stream')),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final s in streamsOf(level))
              PopChip(s.name.of(lang), emoji: s.emoji, selected: s.code == stream, color: Cycle.high.color, onTap: () => onChanged(level, s.code)),
          ]),
        ],
      ],
    ]);
  }
}

/// Asks for a level and stream. Null when the student closes the sheet.
Future<(String, String)?> pickLevel(BuildContext context, {required String level, required String stream, required String title}) {
  var l = level, s = stream;
  return showSheet<(String, String)>(
    context,
    (c) => StatefulBuilder(
      builder: (c, set) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, height: 1.35, fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          LevelChooser(
            level: l,
            stream: s,
            onChanged: (a, b) => set(() {
              l = a;
              s = b;
            }),
          ),
          const SizedBox(height: 22),
          PopButton(
            App.of(c).tr('تأكيد', 'Confirmer', 'Confirm'),
            onTap: LevelChooser.complete(l, s) ? () => Navigator.pop(c, (l, s)) : null,
          ),
        ]),
      ),
    ),
  );
}

/// Changes the student's own level everywhere it matters.
Future<void> changeMyLevel(BuildContext context) async {
  final app = App.read(context), s = app.settings;
  final r = await pickLevel(
    context,
    level: s.level,
    stream: s.stream,
    title: app.tr('ما سنتك الدراسية؟', 'Tu es en quelle année ?', 'Which year are you in?'),
  );
  if (r == null) return;
  s.update((s) {
    s.level = r.$1;
    s.stream = r.$2;
  });
  await app.ads.setLevel(r.$1);
}
