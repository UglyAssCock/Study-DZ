import 'dart:async';

import 'package:flutter/material.dart';

import '../ads/ad_widgets.dart';
import '../core/app.dart';
import '../data/curriculum.dart';
import '../data/file_filter.dart';
import '../data/plan.dart';
import '../data/reminders.dart';
import '../data/search.dart';
import '../data/study_file.dart';
import '../ui/fennec.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'file_tile.dart';
import 'filter_bar.dart';

/// Search in the whole library, by meaning as much as by words: subject, level, term, year, school,
/// topic and "with solution".
class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _text = TextEditingController();
  Timer? _wait;
  List<StudyFile> _found = const [];
  FileFilter _filter = const FileFilter();
  String _asked = '';

  @override
  void dispose() {
    _wait?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _typed(String t) {
    _wait?.cancel();
    _wait = Timer(const Duration(milliseconds: 180), _search);
  }

  void _search() {
    if (!mounted) return;
    final app = App.read(context), s = app.settings;
    setState(() {
      _asked = _text.text.trim();
      _filter = const FileFilter();
      _found = app.library.search(SearchQuery(_asked), level: s.level, stream: s.stream);
    });
  }

  void _use(String t) {
    _text.text = t;
    _text.selection = TextSelection.collapsed(offset: t.length);
    FocusScope.of(context).unfocus();
    _search();
  }

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), look = Look.of(context), lang = app.lang;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsetsDirectional.only(end: 14),
          child: TextField(
            controller: _text,
            autofocus: true,
            textInputAction: TextInputAction.search,
            onChanged: _typed,
            onSubmitted: (_) => _search(),
            style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700),
            decoration: InputDecoration(
              isDense: true,
              hintText: app.tr('مثال: فيزياء 3 ثانوي مع الحل', 'Ex : physique 3AS corrigé', 'e.g. physics 3AS solution'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              suffixIcon: _text.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: app.tr('مسح', 'Effacer', 'Clear'),
                      onPressed: () {
                        _text.clear();
                        _search();
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
            ),
          ),
        ),
      ),
      body: _asked.isEmpty
          ? _ideas(app, look)
          : ListenableBuilder(
              listenable: app.downloads,
              builder: (context, _) {
                final shown = _filter.apply(_found, isSaved: app.downloads.has);
                if (shown.isEmpty) {
                  return Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: FennecSays(
                        app.tr('لم أجد «$_asked». جرّب كلمة أقصر، أو اسم المادة مع السنة.', 'Rien pour « $_asked ». Essaie un mot plus court, ou la matière avec l\'année.', 'Nothing for "$_asked". Try a shorter word, or the subject and year.'),
                        mood: Mood.worried,
                      ),
                    ),
                  );
                }
                return ListView.separated(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.only(top: 6, bottom: 20),
                  itemCount: shown.length + 1,
                  separatorBuilder: (_, __) => const SizedBox(height: 9),
                  itemBuilder: (_, i) => i == 0
                      ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          FilterBar(files: _found, filter: _filter, onChanged: (f) => setState(() => _filter = f), color: Brand.green),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
                            child: Text(countFiles(shown.length, lang), style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: look.soft)),
                          ),
                        ])
                      : Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: FileTile(shown[i - 1], key: ValueKey(shown[i - 1].path), showSubject: true, showLevel: true),
                        ),
                );
              },
            ),
      bottomNavigationBar: const AdBanner(),
    );
  }

  /// Examples made from the student's own subjects.
  Widget _ideas(App app, Look look) {
    final s = app.settings, lang = app.lang, term = app.calendar.termOf(s.level, app.now());
    final weights = planWeights(s.level, s.stream, const {});
    final top = (weights.keys.toList()..sort((a, b) => weights[b]!.compareTo(weights[a]!))).take(3).map((id) => subjectName(id, lang, s.level)).toList();
    final level = levelOf(s.level).short.of(lang);
    final ideas = [
      if (top.isNotEmpty) app.tr('${top[0]} $level مع الحل', '${top[0]} $level corrigé', '${top[0]} $level solution'),
      if (top.length > 1) app.tr('اختبار ${top[1]} الفصل ${const ['الأول', 'الثاني', 'الثالث'][term - 1]} $level', 'composition ${top[1]} trimestre $term $level', 'exam ${top[1]} term $term $level'),
      if (s.level == '3AS') app.tr('بكالوريا ${app.now().year - 1} ${top.first}', 'bac ${app.now().year - 1} ${top.first}', 'bac ${app.now().year - 1} ${top.first}'),
      if (top.length > 2) app.tr('ملخص ${top[2]} $level', 'résumé ${top[2]} $level', 'summary ${top[2]} $level'),
    ];
    return ListView(padding: const EdgeInsets.fromLTRB(20, 20, 20, 20), children: [
      const Center(child: Fennec(size: 100)),
      const SizedBox(height: 14),
      Text(app.tr('اكتب كما تتكلم، والترتيب لا يهم.', 'Écris comme tu parles, dans n\'importe quel ordre.', 'Write it your way, in any order.'),
          textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, height: 1.45, fontWeight: FontWeight.w800)),
      const SizedBox(height: 16),
      for (final i in ideas) ...[
        Pop(
          onTap: () => _use(i),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(children: [
            Icon(Icons.search_rounded, size: 21, color: look.soft),
            const SizedBox(width: 10),
            Expanded(child: Text(i, style: const TextStyle(fontSize: 15.5, height: 1.4, fontWeight: FontWeight.w700))),
          ]),
        ),
        const SizedBox(height: 9),
      ],
    ]);
  }
}
